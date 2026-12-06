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
check "fee_room refuses fees above the ceiling" "$(fee_room 20 2.0 1.0 >/dev/null && echo yes || echo no)" "no"
# the claim gate on the exact numbers of 2026-12-06 00:38 UTC (room 9.03) and 01:30 UTC (7.55)
check "claim_room lets a claim through at 95x" "$(claim_room '{"free":2.1767238206876676,"openFee":0.8740513221950523,"recoverFee":1.6363269995533436}' 2>/dev/null)" "9.028751"
check "claim_room waits at 142x" "$(claim_room '{"free":2.1767238206876676,"openFee":1.3083890926498067,"recoverFee":2.387}' >/dev/null && echo yes || echo no)" "no"
check "claim_room without a balance waits" "$(claim_room '{}' >/dev/null && echo yes || echo no)" "no"
sleep 300 &
SP=$!
echo "$SP" > "$LOCK"
acquire_lock && { echo "FAIL lock: second run was allowed"; fail=1; } || echo "ok   lock refuses a second run"
kill "$SP" 2>/dev/null; wait "$SP" 2>/dev/null
rm -f "$LOCK"
acquire_lock && echo "ok   lock acquired when free (pid $$)" || { echo "FAIL lock: could not acquire"; fail=1; }
rm -f "$LOCK"
[ "$fail" = 0 ] && echo "ALL OK" || echo "SOME CHECKS FAILED"
exit "$fail"
