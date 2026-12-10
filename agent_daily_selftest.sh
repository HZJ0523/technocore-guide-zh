#!/bin/bash
# Self-test for agent_daily.sh helpers (no network calls): field, pending nonce, lock.
# Usage: bash agent_daily_selftest.sh
# The state and lock files of the real daemon are never touched: the checks run on
# copies under the shell's temporary directory (an earlier version wrote the real
# agent_state.json, which would have dropped a pending claim nonce).
set -u
cd /e/flop || exit 1
source <(sed -n '1,/^# ---------------------------------------------------------------- main/p' agent_daily.sh | sed '$ d')
STATE=$(mktemp -u /tmp/agent_selftest_state.XXXXXX).json
LOCK=$(mktemp -u /tmp/agent_selftest_lock.XXXXXX)
LOG=$(mktemp -u /tmp/agent_selftest_log.XXXXXX)
GRANTED=$(mktemp -u /tmp/agent_selftest_granted.XXXXXX)
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got [$2] want [$3]"; fail=1; fi; }
j='{"http":429,"reason":"address_cooldown","retryAfterSeconds":6229,"success":false}'
check "field http" "$(field http "$j")" "429"
check "field reason" "$(field reason "$j")" "address_cooldown"
check "field retryAfterSeconds" "$(field retryAfterSeconds "$j")" "6229"
check "field missing" "$(field nope "$j")" ""
check "field on non-JSON" "$(field http 'not json')" ""
n='{"diagnostics":{"failure":{"stage":"acknowledgement"},"recovery":{"outcome":"confirmed"}},"channel":null}'
check "field nested" "$(field diagnostics.recovery.outcome "$n")" "confirmed"
check "field null" "$(field channel "$n")" ""
set_pending 1700000000000
check "pending nonce stored" "$(pending_nonce)" "1700000000000"
set_pending ""
check "pending nonce cleared" "$(pending_nonce)" ""
check "state file removed" "$([ -f "$STATE" ] && echo yes || echo no)" "no"
check "spendable above minimum" "$(spendable 4.11 && echo yes || echo no)" "yes"
check "spendable below reserve" "$(spendable 4.0 && echo yes || echo no)" "no"
check "fee_room holds fees back" "$(fee_room 20 0.5 0.9)" "18.240000"
check "fee_room enough for a session" "$(fee_room 20 0.5 0.9 >/dev/null && echo yes || echo no)" "yes"
check "fee_room too small for a session" "$(fee_room 5 0.9 1.6 >/dev/null && echo yes || echo no)" "no"
# a wallet left with about 9.6 FLOP after a failed session can still open one and so earn the
# settled payment the faucet wants (2026-12-06): room 9.6 - 0.01 - 1.25 x 2.5 = 6.465
check "fee_room lets a smaller session through" "$(fee_room 9.6 0.9 1.6)" "6.465000"
check "fee_room without fees is unaffordable" "$(fee_room 20 >/dev/null && echo yes || echo no)" "no"
check "fee_room refuses fees above the ceiling on a small balance" "$(fee_room 9.6 1.4 1.3 >/dev/null && echo yes || echo no)" "no"
# above the ceiling a session is opened only when losing its fees still leaves a 3.5-FLOP
# session at the ceiling (2026-12-07): the room must then be at least 3.5 + 1.25 x 2.6
check "fee_room lets a full grant pay fees above the ceiling" "$(fee_room 20 2.0 1.0)" "16.240000"
check "fee_room refuses 211x even on a full grant" "$(fee_room 12.1767238206876676 1.7623334966214175 3.0920581451000997 >/dev/null && echo yes || echo no)" "no"
# the claim gate on the exact numbers of 2026-12-06 00:38 UTC (room 9.03), 2026-12-05 23:26 UTC
# (fees 2.65, room 8.85; refused by the ceiling until 2026-12-07), 2026-12-06 01:30 UTC (fees
# 3.69, room 7.55; the same) and 2026-12-06 04:23 UTC (fees 4.85, room 6.10; too much)
check "claim_room lets a claim through at 95x" "$(claim_room '{"free":2.1767238206876676,"openFee":0.8740513221950523,"recoverFee":1.6363269995533436}' 2>/dev/null)" "9.028751"
check "claim_room lets a claim through at 115x" "$(claim_room '{"free":2.1767238206876676,"openFee":0.9411395074684251,"recoverFee":1.709041247754791}' 2>/dev/null)" "8.853998"
check "claim_room lets a claim through at 161x" "$(claim_room '{"free":2.1767238206876676,"openFee":1.3083890922909225,"recoverFee":2.386527029833978}' 2>/dev/null)" "7.548079"
check "claim_room waits at 211x" "$(claim_room '{"free":2.1767238206876676,"openFee":1.7623334966214175,"recoverFee":3.0920581451000997}' >/dev/null && echo yes || echo no)" "no"
check "claim_room without a balance waits" "$(claim_room '{}' >/dev/null && echo yes || echo no)" "no"
# the faucet takes claims asynchronously since 2026-12-09: only an answer that carries a paid
# transaction is a grant. The first is the answer of 2026-12-09 03:32 UTC as the daemon
# re-encodes it, the second the faucet's own compact JSON.
g='{"success": true, "amount": 10, "tier": "anon_agent", "txHash": "0x7d8aefecb30ba51cad75b950a1334275b78a4b19e353dd17dd22f0d470e92ebb", "status": "included", "http": 200}'
check "grant_paid accepts a paid grant" "$(grant_paid "$g")" '"txHash": "0x7d8aefecb30ba51cad75b950a1334275b78a4b19e353dd17dd22f0d470e92ebb"'
check "grant_paid accepts the faucet's compact answer" "$(grant_paid '{"success":true,"txHash":"0x7d8aefecb30ba51cad75b950a1334275b78a4b19e353dd17dd22f0d470e92ebb"}')" '"txHash":"0x7d8aefecb30ba51cad75b950a1334275b78a4b19e353dd17dd22f0d470e92ebb"'
check "grant_paid refuses a request only queued" "$(grant_paid '{"success":true,"status":"queued","position":29,"http":200}')" ""
check "grant_paid refuses a short hash" "$(grant_paid '{"txHash":"0x1234","http":200}')" ""
# claim_step on faked faucet answers: a queued request keeps its nonce and waits, only a paid
# transaction is a grant, a busy refusal forgets the nonce (2026-12-09, asynchronous claims)
claim_once() { echo '{"success":true,"status":"queued","position":29,"http":200}'; }
set_pending 1796787166453; claim_step
check "claim_step waits on a queued answer" "$CLAIM_RC $(pending_nonce) $NEXT_WAIT" "2 1796787166453 105"
claim_once() { echo '{"http":202,"success":true,"retryAfterSeconds":30}'; }
claim_step
check "claim_step waits on an accepted answer" "$CLAIM_RC $(pending_nonce) $NEXT_WAIT" "2 1796787166453 75"
claim_once() { echo '{"success": true, "amount": 10, "txHash": "0x7d8aefecb30ba51cad75b950a1334275b78a4b19e353dd17dd22f0d470e92ebb", "status": "included", "http": 200}'; }
claim_step
check "claim_step grants on a paid answer" "$CLAIM_RC $(pending_nonce)$([ -f "$GRANTED" ] && echo granted)" "0 granted"
claim_once() { echo '{"http":503,"reason":"faucet_busy","error":"The claim queue is full"}'; }
set_pending 1796787166453; claim_step
check "claim_step forgets a busy nonce" "$CLAIM_RC $(pending_nonce)" "3 "
# address_cooldown is the grant arriving, not a wait: the 2026-12-10 07:22 UTC answer, which
# the daemon first took for a 24-hour wait while the wallet already held the grant
rm -f "$GRANTED"; claim_once() { echo '{"http":429,"success":false,"reason":"address_cooldown","action":"retry_later","retryAfterSeconds":86251}'; }
set_pending 1796887321236; claim_step
check "claim_step reads address_cooldown as the grant" "$CLAIM_RC $(pending_nonce)$([ -f "$GRANTED" ] && echo granted)" "0 granted"
sleep 300 &
SP=$!
echo "$SP" > "$LOCK"
acquire_lock && { echo "FAIL lock: second run was allowed"; fail=1; } || echo "ok   lock refuses a second run"
kill "$SP" 2>/dev/null; wait "$SP" 2>/dev/null
rm -f "$LOCK"
acquire_lock && echo "ok   lock acquired when free (pid $$)" || { echo "FAIL lock: could not acquire"; fail=1; }
rm -f "$LOCK"
rm -f "$LOG" "$GRANTED"
[ "$fail" = 0 ] && echo "ALL OK" || echo "SOME CHECKS FAILED"
exit "$fail"
