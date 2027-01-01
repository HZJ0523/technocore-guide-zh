#!/bin/bash
# Self-test for agent_daily.sh helpers (no network calls): field, pending nonce, lock.
# Usage: bash agent_daily_selftest.sh
# The state and lock files of the real daemon are never touched: the checks run on
# copies under the shell's temporary directory (an earlier version wrote the real
# agent_state.json, which would have dropped a pending claim nonce).
set -u
cd /e/flop || exit 1
source <(sed -n '1,/^# ---------------------------------------------------------------- main/p' agent_daily.sh | sed '$ d')
# run_cycle sits below that marker (it is the body of the main loop); its definition is
# needed for the claim check of 2026-12-19
source <(sed -n '/^run_cycle() {/,/^}/p' agent_daily.sh)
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
# cli_json (2026-12-27): the CLI's answer is the last object that starts a line. The chain
# library's logger prints its own lines to the same stream before or after it, braces
# included: at 14:05 UTC that day a line with a brace came first, the answer read as
# NO_OUTPUT and the channel the CLI named was not remembered.
check "cli_json reads a pretty-printed answer" "$(printf '%s\n' '{' '  "ok": false,' '  "channel": "0xaaaa"' '}' | cli_json)" '{"ok": false, "channel": "0xaaaa"}'
check "cli_json reads an answer after a logger line" "$(printf '%s\n' '2026-12-27 22:00:37          API-WS: disconnected from wss://testnet.flop.network: 1006:: Abnormal Closure' '{' '  "ok": false,' '  "channel": "0xaaaa",' '  "diagnostics": {' '    "failure": {"stage": "acknowledgement"}' '  }' '}' | cli_json)" $'{"ok": false, "channel": "0xaaaa", "diagnostics": {"failure": {"stage": "acknowledgement"}}}\n{"rpc_log": ["API-WS: disconnected from wss://testnet.flop.network: 1006:: Abnormal Closure"]}'
check "cli_json leaves text with braces out of the answer and keeps the logger line apart" "$(printf '%s\n' 'error {"code":1}' '{' '  "ok": false,' '  "message": "a } b",' '  "channel": "0xaaaa"' '}' '2026-12-27 22:00:37   RPC-CORE: call {"id":2} failed' | cli_json)" $'{"ok": false, "message": "a } b", "channel": "0xaaaa"}\n{"rpc_log": ["RPC-CORE: call {\\"id\\":2} failed"]}'
check "cli_json reads a compact answer" "$(printf '%s\n' '{"ok":true,"settle_tx":"0x11"}' | cli_json)" '{"ok": true, "settle_tx": "0x11"}'
check "cli_json reports text without an object" "$(printf '%s\n' 'nothing here' | cli_json)" '{"code": "NO_OUTPUT", "message": "nothing here\n"}'
# The chain library's logger lines (API-WS, RPC-CORE) say what the RPC did while the CLI
# ran (2027-01-01: two sessions failed with an unclassified error and a recovery that did not
# get past its first read; a read-only monitor saw the public WebSocket drop once in 24
# minutes). cli_json prints them as a second line so that spend_one can write them to the log
# next to the answer; ordinary text is still left out.
check "cli_json keeps no other text" "$(printf '%s\n' '2027-01-01 12:00:00   logger: WebSocket is not connected' '{"ok":false}' | cli_json)" '{"ok": false}'
check "cli_json reads the logger line without a timestamp" "$(printf '%s\n' '{"ok":false}' '  API-WS: connected' | cli_json)" $'{"ok": false}\n{"rpc_log": ["API-WS: connected"]}'
many='{"ok":false,"channel":null}'
for n in 1 2 3 4 5 6 7; do many+=$'\n2027-01-01 12:00:00          RPC-CORE: storage '$n; done
many+=$'\n2027-01-01 12:00:01          RPC-CORE: long '"$(printf 'x%.0s' $(seq 1 200))"
check "cli_json keeps the last six logger lines, each cut to 160 characters" "$(printf '%s\n' "$many" | cli_json | sed -n 2p)" '{"rpc_log": ["RPC-CORE: storage 3", "RPC-CORE: storage 4", "RPC-CORE: storage 5", "RPC-CORE: storage 6", "RPC-CORE: storage 7", "RPC-CORE: long '"$(printf 'x%.0s' $(seq 1 145))"'"]}'
check "cli_json names a logger line once however often it repeats" "$(printf '%s\n' '{"ok":false}' 'API-WS: disconnected' 'API-WS: disconnected' 'API-WS: connected' 'API-WS: disconnected' | cli_json | sed -n 2p)" '{"rpc_log": ["API-WS: disconnected", "API-WS: connected"]}'
# spend_one writes those lines next to its own; the answer itself is what it was, so every
# decision below is taken as before (the refusal on chain still ends the run at once)
ws_line='2027-01-01 12:06:44          API-WS: disconnected from wss://testnet.flop.network: 1006:: Abnormal Closure'
refused='{"ok":false,"code":"SESSION_FAILED","message":"computeChannel.OfferNonceUsed: already accepted.","channel":null,"recovery":"no channel reported"}'
out=$( f=$(mktemp -u /tmp/agent_selftest_rpc.XXXXXX); : > "$f"
  powershell() { echo "$ws_line"; echo "$refused"; }
  log() { echo "$1" >> "$f"; }; sleep() { :; }
  spend_one 1.3 5HHA https://m23.flopmesh.com qwen/qwen3-14b offer; echo "rc=$?"
  echo "lines=$(wc -l < "$f") same=$([ "$(cat "$f")" = '{"step":"spend","result":"failed","miner":"5HHA","via":"offer","escrow":1.3,"try":1,"answer":{"ok": false, "code": "SESSION_FAILED", "message": "computeChannel.OfferNonceUsed: already accepted.", "channel": null, "recovery": "no channel reported"},"rpc_log": ["API-WS: disconnected from wss://testnet.flop.network: 1006:: Abnormal Closure"]}' ] && echo 1 || echo 0) crs=$(tr -cd '\r' < "$f" | wc -c)"
  # the same through the real log(): the line must parse
  : > "$LOG"; log() { python -I -c "import json,sys,datetime
print(json.dumps({'ts':datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),**json.loads(sys.argv[1])}))" "$1" >> "$LOG"; }
  spend_one 1.3 5HHA https://m23.flopmesh.com qwen/qwen3-14b offer; echo "real=$(python -I -c "import json,sys
rows=[json.loads(l) for l in open(sys.argv[1],encoding='utf-8') if l.strip()]
print(len(rows), rows[-1]['result'], len(rows[-1]['rpc_log']))" "$LOG" 2>&1 | tr -d '\r' | tr '\n' ' ')"
  rm -f "$f" )
check "spend_one writes the RPC logger lines after the answer of a failed session" "$out" $'rc=1\nlines=1 same=1 crs=0\nreal=1 failed 1 '
# Python's print ends a line with a carriage return and a line feed on Windows; a carriage
# return inside a line of the log is hard to see and hard to grep
check "cli_json ends its lines with a line feed only" "$(printf '%s\n' '{"ok":false}' 'API-WS: x' | cli_json | tr -cd '\r' | wc -c)" "0"
out=$( f=$(mktemp -u /tmp/agent_selftest_rpc.XXXXXX); : > "$f"
  powershell() { echo '{"ok":true,"settle_tx":"0x11","channel":"0xaaaa"}'; }
  log() { echo "$1" >> "$f"; }; sleep() { :; }
  spend_one 1.3 5HHA https://m23.flopmesh.com qwen/qwen3-14b offer; echo "rc=$?"
  echo "as_before=$([ "$(cat "$f")" = '{"step":"spend","result":"settled","miner":"5HHA","via":"offer","escrow":1.3,"channel":"0xaaaa","settle_tx":"0x11"}' ] && echo 1 || echo 0)"; rm -f "$f" )
check "spend_one writes a settled line as before when the CLI printed no logger line" "$out" $'rc=0\nas_before=1'



set_pending 1700000000000
check "pending nonce stored" "$(pending_nonce)" "1700000000000"
set_pending ""
check "pending nonce cleared" "$(pending_nonce)" ""
check "state file removed" "$([ -f "$STATE" ] && echo yes || echo no)" "no"
check "spendable above minimum" "$(spendable 4.11 && echo yes || echo no)" "yes"
check "spendable below reserve" "$(spendable 4.0 && echo yes || echo no)" "no"
# since 2026-12-27 the tip of the open (TIP_FLOP) and, since 2027-01-01, the tip of the
# recovery (RECOVER_TIP; TIP_FLOP until that afternoon) are held back with the fees: a
# transaction without a tip is not included. The ceiling is still read on the fees alone. The
# numbers are those of the earlier checks less 1.25 x 1.40 (0.40 and 1.00 since 2027-01-01;
# two of 0.12 from 2026-12-27 to that morning): 20 - 0.01 - 1.25 x (1.4 + 1.40) = 16.49
check "fee_room holds fees and tips back" "$(fee_room 20 0.5 0.9)" "16.490000"
check "fee_room enough for a session" "$(fee_room 20 0.5 0.9 >/dev/null && echo yes || echo no)" "yes"
check "fee_room too small for a session" "$(fee_room 5 0.9 1.6 >/dev/null && echo yes || echo no)" "no"
# a wallet left with about 9.6 FLOP after a failed session can still open one and so earn the
# settled payment the faucet wants (2026-12-06): room 9.6 - 0.01 - 1.25 x (2.5 + 1.40) = 4.715
check "fee_room lets a smaller session through" "$(fee_room 9.6 0.9 1.6)" "4.715000"
check "fee_room without fees is unaffordable" "$(fee_room 20 >/dev/null && echo yes || echo no)" "no"
check "fee_room refuses fees above the ceiling on a small balance" "$(fee_room 9.6 1.4 1.3 >/dev/null && echo yes || echo no)" "no"
# above the ceiling a session is opened only when losing its fees still leaves a 3.5-FLOP
# session at the ceiling (2026-12-07): the room must then be at least 3.5 + 1.25 x 2.6
check "fee_room lets a full grant pay fees above the ceiling" "$(fee_room 20 2.0 1.0)" "14.490000"
check "fee_room refuses 211x even on a full grant" "$(fee_room 12.1767238206876676 1.7623334966214175 3.0920581451000997 >/dev/null && echo yes || echo no)" "no"
# the claim gate on the numbers of 2026-12-06 00:38 UTC (room 9.03), 2026-12-05 23:26 UTC
# (fees 2.65, room 8.85; refused by the ceiling until 2026-12-07), 2026-12-06 01:30 UTC (fees
# 3.69, room 7.55; the same) and 2026-12-06 04:23 UTC (fees 4.85, room 6.10; too much),
# each less the tips held back with the fees since 2026-12-27
check "claim_room lets a claim through at 95x" "$(claim_room '{"free":2.1767238206876676,"openFee":0.8740513221950523,"recoverFee":1.6363269995533436}' 2>/dev/null)" "7.278751"
check "claim_room lets a claim through at 115x" "$(claim_room '{"free":2.1767238206876676,"openFee":0.9411395074684251,"recoverFee":1.709041247754791}' 2>/dev/null)" "7.103998"
check "claim_room lets a claim through at 161x" "$(claim_room '{"free":2.1767238206876676,"openFee":1.3083890922909225,"recoverFee":2.386527029833978}' 2>/dev/null)" "5.798079"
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
# retry_later (2026-12-20): the faucet asks to come back later while it cannot serve a claim
# (signing_held while it cannot see the chain, indexer_unavailable while its indexer is not
# ready); nothing was reserved, so the request is asked again with the same nonce after the
# faucet's own wait
claim_once() { echo '{"http":503,"success":false,"error":"The faucet is not signing grants right now (fence); nothing was reserved. Retry later","reason":"signing_held","action":"retry_later","retryAfterSeconds":60}'; }
set_pending 1797741609427; : > "$LOG"; claim_step
check "claim_step waits out a held signer with the same nonce" "$CLAIM_RC $(pending_nonce) $NEXT_WAIT" "2 1797741609427 105"
check "claim_step names the held signer in its line" "$(tail -n 1 "$LOG" | python -I -c "import json,sys; d=json.load(sys.stdin); print(d['result'], d['reason'], d['wait_seconds'])")" "retry_later signing_held 105"
claim_once() { echo '{"http":503,"success":false,"error":"Indexer unavailable; retry later","reason":"indexer_unavailable","action":"retry_later","retryAfterSeconds":60}'; }
set_pending 1797741609427; claim_step
check "claim_step waits out a missing indexer the same way" "$CLAIM_RC $(pending_nonce) $NEXT_WAIT" "2 1797741609427 105"
# a busy queue answers retry_later as well: it still forgets the nonce, as the Agent Guide says
claim_once() { echo '{"http":503,"reason":"faucet_busy","error":"The claim queue is full","action":"retry_later","retryAfterSeconds":21}'; }
set_pending 1797741609427; claim_step
check "claim_step still takes a busy queue for a free retry" "$CLAIM_RC $(pending_nonce)$([ -f "$STATE" ] && echo kept)" "3 "
set_pending ""
# plan_session on faked readings (2026-12-12): the official SDK opens nothing above 50x from
# runtime 1014049 and the CLI has no override (the local copy of the SDK has allowed the
# runtime's 100x since the evening of 2026-12-19: see FALLBACK_MULTIPLIER), and the daemon
# stops lower still because a refused open costs its fee, so such a reading waits like a
# fee that leaves no room, while 4.5x plans the preferred size and a reading without a
# multiplier is no read
rm -f "$GRANTED"
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014049","openFee":0.4576,"recoverFee":0.682,"mult":51.37275145631084}'; }
pick_miners() { echo "m10.flopmesh.com|0.98|5H6P|https://m10.flopmesh.com|0x4f8f|offer"; }
plan_session >/dev/null
check "plan_session waits above the SDK fee ceiling" "$? $ESCROW" "4 "
check "plan_session names the ceiling in its line" "$(tail -n 1 "$LOG" | python -I -c "import json,sys; print(json.load(sys.stdin)['result'])")" "multiplier_high"
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014049","openFee":0.0458,"recoverFee":0.0682,"mult":4.5}'; }
plan_session >/dev/null
check "plan_session plans a session under the fee ceiling" "$? $ESCROW" "0 1.299999"
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014049","openFee":0.4576,"recoverFee":0.682}'; }
plan_session >/dev/null
check "plan_session treats a reading without a multiplier as no read" "$?" "2"
# Which size comes first, and the one session a day above the ceiling (2026-12-18). The
# grant is two hours old: a session settled since then unblocks the refill, one settled
# before it does not.
an_hour_ago=$(date -u -d '1 hour ago' '+%Y-%m-%dT%H:%M:%SZ'); three_hours_ago=$(date -u -d '3 hours ago' '+%Y-%m-%dT%H:%M:%SZ')
printf '%s\n' "$(date -u -d '2 hours ago' '+%s')" > "$GRANTED"
: > "$LOG"
check "refill_blocked without a settlement since the grant" "$(refill_blocked; echo $?)" "0"
printf '{"ts": "%s", "step": "spend", "result": "settled", "channel": "0xaaaa"}\n' "$three_hours_ago" > "$LOG"
check "refill_blocked after a settlement older than the grant" "$(refill_blocked; echo $?)" "0"
printf '{"ts": "%s", "step": "spend", "result": "settled", "channel": "0xaaaa"}\n' "$an_hour_ago" > "$LOG"
check "refill_blocked passes after a settlement since the grant" "$(refill_blocked; echo $?)" "1"
rm -f "$GRANTED"
check "refill_blocked passes without the time of the grant" "$(refill_blocked; echo $?)" "1"
printf '%s\n' "$(date -u -d '2 hours ago' '+%s')" > "$GRANTED"
pick_miners() { case "$1" in 89.258359) echo "edge-53.f.tensormesh.app|9.00|5GbT|https://edge-53.f.tensormesh.app|qwen/qwen3-14b|force" ;; 1.299999) echo "m10.flopmesh.com|0.98|5H6P|https://m10.flopmesh.com|0x4f8f|offer" ;; esac; }
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014049","openFee":0.0458,"recoverFee":0.0682,"mult":4.5}'; }
: > "$LOG"; plan_session >/dev/null
check "plan_session plans the large size first while the grant is blocked" "$? $ESCROW $FALLBACK" "0 89.258359 "
printf '{"ts": "%s", "step": "spend", "result": "settled", "channel": "0xaaaa"}\n' "$an_hour_ago" > "$LOG"; plan_session >/dev/null
check "plan_session plans the small size first once a session settled" "$? $ESCROW" "0 1.299999"
pick_miners() { case "$1" in 1.299999) echo "m10.flopmesh.com|0.98|5H6P|https://m10.flopmesh.com|0x4f8f|offer" ;; esac; }
: > "$LOG"; plan_session >/dev/null
check "plan_session falls back to the small size when no miner takes the large one" "$? $ESCROW" "0 1.299999"
# at 17x the one session a day is planned while the grant is blocked, as the large size or
# not at all, and not any more once it was tried, after a settlement, or above
# FALLBACK_MULTIPLIER
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014049","openFee":0.15,"recoverFee":0.23,"mult":17}'; }
plan_session >/dev/null
check "plan_session takes the small size for nothing at 17x" "$? $ESCROW" "3 88.925859"
pick_miners() { case "$1" in 88.925859|87.976359|87.988734|87.705109|86.574425) echo "edge-53.f.tensormesh.app|9.00|5GbT|https://edge-53.f.tensormesh.app|qwen/qwen3-14b|force" ;; 1.299999) echo "m10.flopmesh.com|0.98|5H6P|https://m10.flopmesh.com|0x4f8f|offer" ;; esac; }
plan_session >/dev/null
check "plan_session plans the one session a day at 17x" "$? $ESCROW $FALLBACK" "0 88.925859 1"
check "fallback_used before any try" "$(fallback_used)" "0"
printf '{"ts": "%s", "step": "spend", "result": "fallback_try", "escrow": "49.999999"}\n' "$an_hour_ago" > "$LOG"
check "fallback_used counts a try of the last day" "$(fallback_used)" "1"
plan_session >/dev/null
check "plan_session waits at 17x once the session a day was tried" "$? $ESCROW" "4 "
printf '{"ts": "%s", "step": "spend", "result": "fallback_try"}\n' "$(date -u -d '30 hours ago' '+%Y-%m-%dT%H:%M:%SZ')" > "$LOG"
check "fallback_used leaves an old try out" "$(fallback_used)" "0"
# a try that left no channel and cost nothing is taken back (fallback_unused, 2026-12-21):
# it does not use up the day's single try, and the session a day is planned again
printf '{"ts": "%s", "step": "spend", "result": "fallback_try"}\n{"ts": "%s", "step": "spend", "result": "fallback_unused"}\n' "$an_hour_ago" "$an_hour_ago" > "$LOG"
check "fallback_used takes back a try that cost nothing" "$(fallback_used)" "0"
plan_session >/dev/null
check "plan_session plans the session a day again after a try that cost nothing" "$? $ESCROW $FALLBACK" "0 88.925859 1"
printf '{"ts": "%s", "step": "spend", "result": "fallback_unused"}\n' "$an_hour_ago" > "$LOG"
check "fallback_used stays at zero for a take-back without its try" "$(fallback_used)" "0"
printf '{"ts": "%s", "step": "spend", "result": "fallback_try"}\n' "$an_hour_ago" > "$LOG"
printf '{"ts": "%s", "step": "spend", "result": "settled", "channel": "0xaaaa"}\n' "$an_hour_ago" > "$LOG"
plan_session >/dev/null
check "plan_session waits at 17x after a settlement since the grant" "$? $ESCROW" "4 "
: > "$LOG"
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014049","openFee":0.4576,"recoverFee":0.682,"mult":25}'; }
plan_session >/dev/null
check "plan_session plans the one session a day at 25x" "$? $ESCROW $FALLBACK" "0 87.976359 1"
# up to the runtime's own cap (2026-12-19, evening: the local copy of the SDK was raised
# from its 50x): fees 1.13 at 49.9x, 1.36 at 60x and 2.26 at 100x, so the wallet of that
# day after its grant carries the large session. The ceiling was 50 from 2026-12-20 (19.99
# the evening before); since 2027-01-01 it is 5,000, because the faucet's cap of 100 in 24
# hours rose to 10,000, and the balance less its fees is the large session at every
# multiplier up to FALLBACK_MULTIPLIER
: > "$LOG"; printf '%s\n' "$(date -u -d '2 hours ago' '+%s')" > "$GRANTED"
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014057","openFee":0.4519,"recoverFee":0.6778,"mult":49.9}'; }
plan_session >/dev/null
check "plan_session plans the one session a day at 49.9x" "$? $ESCROW $FALLBACK" "0 87.988734 1"
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014057","openFee":0.543,"recoverFee":0.8136,"mult":60}'; }
plan_session >/dev/null
check "plan_session plans the one session a day at 60x" "$? $ESCROW $FALLBACK" "0 87.705109 1"
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014057","openFee":0.9048929110859202,"recoverFee":1.3562544457,"mult":100}'; }
plan_session >/dev/null
check "plan_session plans the one session a day at 100x" "$? $ESCROW $FALLBACK" "0 86.574425 1"
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014057","openFee":0.9048929110859202,"recoverFee":1.3562544457,"mult":100.01}'; }
plan_session >/dev/null
check "plan_session waits above FALLBACK_MULTIPLIER" "$? $ESCROW" "4 "
# the cap (2026-12-19, evening): after FALLBACK_MAX_PAID tries that cost money and no
# settlement since, the one session a day is not opened again
check "fallback_paid_count before any paid try" "$(fallback_paid_count)" "0"
printf '{"ts": "%s", "step": "spend", "result": "fallback_paid"}\n' "$an_hour_ago" > "$LOG"
check "fallback_paid_count counts a paid try" "$(fallback_paid_count)" "1"
printf '{"ts": "%s", "step": "spend", "result": "settled", "channel": "0xaaaa"}\n' "$an_hour_ago" >> "$LOG"
check "fallback_paid_count starts afresh after a settlement" "$(fallback_paid_count)" "0"
printf '{"ts": "%s", "step": "spend", "result": "fallback_paid"}\n' "$an_hour_ago" "$an_hour_ago" "$an_hour_ago" > "$LOG"
check "fallback_paid_count counts every paid try since the last settlement" "$(fallback_paid_count)" "3"
state() { echo '{"free":91.16086044511478,"lag":1,"spec":"1014057","openFee":0.9048929110859202,"recoverFee":1.3562544457,"mult":99.13}'; }
plan_session >/dev/null
check "plan_session opens nothing more above the ceiling after three paid tries" "$? $ESCROW" "4 "
check "plan_session names the paid tries in its line" "$(tail -n 1 "$LOG" | python -I -c "import json,sys; d=json.load(sys.stdin); print(d['result'], d['fallback_paid'])")" "multiplier_high 3"
rm -f "$GRANTED"; : > "$LOG"
# the level is only worth something while the local copy of the SDK signs up to it: a
# reinstalled CLI brings the SDK's own 50x back, and a try between 50x and 100x would then
# be refused before signing
sdk_ceiling=$(sed -n 's/^export const DEFAULT_SDK_MAX_FEE_MULTIPLIER_RAW = \([0-9]*\)n \* FEE_MULTIPLIER_SCALE;.*/\1/p' cli/node_modules/@flop-labs/sdk/dist/compute-channel/fee-guard.js 2>/dev/null)
check "the local SDK signs up to the daemon's level" "$(python -I -c "import sys; print('yes' if sys.argv[1] and float(sys.argv[1]) >= float(sys.argv[2]) else 'no')" "${sdk_ceiling:-}" "$FALLBACK_MULTIPLIER")" "yes"
# the local SDK tips the transactions it submits and signs them for FLOP_LOCAL_ERA blocks
# when FLOP_LOCAL_TIP is set (2026-12-27), and signs as before without it: a transaction
# without a tip was no longer included. The SDK's own signer module is run on a fake
# extrinsic and on both kinds of account (a keypair and an external signer).
sdk_signer='file:///E:/flop/cli/node_modules/@flop-labs/sdk/dist/transaction-signer.js'
sdk_submit() { node --input-type=module -e "
import { signAndSend } from '$sdk_signer';
const seen = [];
const tx = { signAndSend: (...args) => seen.push(args.slice(1).map((a) => typeof a === 'function' ? 'cb' : JSON.stringify(a, (_k, v) => typeof v === 'bigint' ? v.toString() + 'n' : v)).join(' ')) };
const cb = () => {};
signAndSend(tx, { address: '5' }, cb); signAndSend(tx, { address: '5', signer: {} }, cb);
console.log(seen.join('|'));" 2>/dev/null; }
check "the local SDK tips and shortens what it submits when FLOP_LOCAL_TIP is set" "$(export FLOP_LOCAL_TIP=0.12 FLOP_LOCAL_ERA=32; sdk_submit)" '{"tip":"120000000000000000n","era":32} cb|{"tip":"120000000000000000n","era":32,"signer":{}} cb'
check "the local SDK hands the library an empty option set without FLOP_LOCAL_TIP" "$(unset FLOP_LOCAL_TIP FLOP_LOCAL_ERA; sdk_submit)" '{} cb|{"signer":{}} cb'
# the local SDK tries a read of the chain again when it throws and FLOP_LOCAL_READ_RETRY
# holds a number of seconds (2027-01-01), and neither without the variable, nor for a call
# that submits or subscribes: on 31 December 2026 and 1 January 2027 the one paid session a
# day ended the same way, an unclassified error in the session and a recovery that stopped
# at its first read, which is what one dropped socket does, since every read throws at once
# until the socket is back. The SDK's runtime module is run on a fake provider whose send
# fails a chosen number of times.
sdk_runtime='file:///E:/flop/cli/node_modules/@flop-labs/sdk/dist/compute-channel/direct-session-chain.js'
sdk_reads() { node --input-type=module -e "
import { installLocalReadRetry } from '$sdk_runtime';
const [fails, method, watch] = process.argv.slice(1);
const provider = { calls: [], async send(name) { this.calls.push(name); if (this.calls.length <= Number(fails)) throw new Error('down ' + this.calls.length); return 'ok ' + this.calls.length; } };
const given = provider.send;
installLocalReadRetry(provider); installLocalReadRetry(provider);
let out;
try { out = await provider.send(method, [], false, watch ? () => {} : undefined); }
catch (error) { out = 'threw ' + error.message; }
console.log(out + ' calls=' + provider.calls.length + ' wrapped=' + (provider.send !== given));" "$@" 2>/dev/null; }
check "the local SDK tries a failed read again within FLOP_LOCAL_READ_RETRY" "$(export FLOP_LOCAL_READ_RETRY=5; sdk_reads 2 chain_getFinalizedHead)" "ok 3 calls=3 wrapped=true"
check "the local SDK gives a read up after FLOP_LOCAL_READ_RETRY seconds" "$(export FLOP_LOCAL_READ_RETRY=0.2; sdk_reads 99 state_getStorage)" "threw down 2 calls=2 wrapped=true"
check "the local SDK sends a submission once however it ends" "$(export FLOP_LOCAL_READ_RETRY=5; sdk_reads 9 author_submitAndWatchExtrinsic)" "threw down 1 calls=1 wrapped=true"
check "the local SDK sends a subscription once however it ends" "$(export FLOP_LOCAL_READ_RETRY=5; sdk_reads 9 chain_subscribeNewHeads 1)" "threw down 1 calls=1 wrapped=true"
check "the local SDK leaves the provider alone without FLOP_LOCAL_READ_RETRY" "$(unset FLOP_LOCAL_READ_RETRY; sdk_reads 1 chain_getFinalizedHead)" "threw down 1 calls=1 wrapped=false"
# sdk_local_read_retry.py puts the read retry back into the SDK's runtime module after an
# upgrade of the CLI: on a copy of the installed file with the patch taken out it must give
# the installed file again, and on the installed file it must refuse, since the patch is in
sdk_rt=cli/node_modules/@flop-labs/sdk/dist/compute-channel/direct-session-chain.js
sdk_rebuild() { tmp=$(mktemp -u /tmp/agent_selftest_sdk.XXXXXX).js
  python -I -X utf8 -c "import sys
t = open(sys.argv[1], encoding='utf-8', newline='').read()
a = t.index('/**\n * LOCAL CHANGE (2027-01-01'); b = t.index('async function beforeDeadline(')
t = t[:a] + t[b:]
hook = '    installLocalReadRetry(api._options?.provider ?? api._rpcCore?.provider);\n'
assert t.count(hook) == 1
open(sys.argv[2], 'w', encoding='utf-8', newline='').write(t.replace(hook, ''))" "$sdk_rt" "$tmp" || return
  python -I -X utf8 sdk_local_read_retry.py "$tmp" >/dev/null 2>&1
  echo "rc=$? same=$(cmp -s "$tmp" "$sdk_rt" && echo yes || echo no)"; rm -f "$tmp"; }
check "sdk_local_read_retry.py rebuilds the installed read retry" "$( sdk_rebuild )" "rc=0 same=yes"
out=$( python -I -X utf8 sdk_local_read_retry.py "$sdk_rt" >/dev/null 2>&1; echo "rc=$?" )
check "sdk_local_read_retry.py refuses a file that has the patch already" "$out" "rc=2"
# do_spend asks one miner, with the short prompt, for the session a day above the fee
# ceiling, and the next miner, with the long one, for any other session (the planner and
# the spend are replaced in subshells)
do_spend_fake() {
  calls=$(mktemp -u /tmp/agent_selftest_calls.XXXXXX); : > "$calls"; : > "$LOG"
  local want=$1
  plan_session() { ESCROW=49.999999; CANDIDATES='edge-53.f.tensormesh.app|9.00|5GbT|https://edge-53.f.tensormesh.app|qwen/qwen3-14b|force
m6.flopminer.org|9.00|5GnV|https://m6.flopminer.org|qwen/qwen3-8b|force'; FREE=10; FALLBACK=$want; return 0; }
  spend_one() { echo "$2:${6:-}" >> "$calls"; return 1; }
  do_spend; local rc=$?
  echo "rc=$rc miners=$(tr '\n' ' ' < "$calls")tries=$(grep -c fallback_try "$LOG")"
  rm -f "$calls"
}
check "do_spend asks one miner, with the short prompt, for the session a day" "$( do_spend_fake 1 )" "rc=1 miners=5GbT:short tries=1"
check "do_spend asks the next miner, with the long prompt, for any other session" "$( do_spend_fake '' )" "rc=1 miners=5GbT: 5GnV: tries=0"
# do_spend marks the session a day as paid when the balance moved while it ran, and not
# when nothing was signed or the session settled (the planner, the spend and the state
# read are replaced in a subshell; 10 is the balance the planner read). A try that left no
# channel and cost nothing is taken back (fallback_unused, 2026-12-21); one that left a
# channel unresolved (2) or was recovered (3) is not.
do_spend_paid_fake() {
  local spend_rc=$1 balance=$2
  : > "$LOG"
  plan_session() { ESCROW=49.999999; CANDIDATES='edge-53.f.tensormesh.app|9.00|5GbT|https://edge-53.f.tensormesh.app|qwen/qwen3-14b|force'; FREE=10; FALLBACK=1; return 0; }
  spend_one() { return "$spend_rc"; }
  # not named after: do_spend reads the balance into a local of that name, and the fake
  # state would see that one instead of this value
  state() { echo "{\"free\":\"$balance\"}"; }
  do_spend
  echo "paid=$(grep -c fallback_paid "$LOG") unused=$(grep -c fallback_unused "$LOG")"
}
check "do_spend marks the session a day as paid when the balance moved" "$( do_spend_paid_fake 1 7.5 )" "paid=1 unused=0"
check "do_spend takes back the session a day when nothing was signed" "$( do_spend_paid_fake 1 10 )" "paid=0 unused=1"
check "do_spend takes back the session a day on a rounding difference" "$( do_spend_paid_fake 1 10.0000000001 )" "paid=0 unused=1"
check "do_spend counts a try whose balance cannot be read as paid" "$( do_spend_paid_fake 1 '' )" "paid=1 unused=0"
check "do_spend marks nothing when the session settled" "$( do_spend_paid_fake 0 7.5 )" "paid=0 unused=0"
check "do_spend does not take back a try that left a channel unresolved" "$( do_spend_paid_fake 2 10 )" "paid=0 unused=0"
check "do_spend does not take back a recovered channel" "$( do_spend_paid_fake 3 10 )" "paid=0 unused=0"
# spend_one passes -ShortPrompt when its sixth argument says so, the tip to every call
# (2026-12-27) and the seconds of the read retry (2027-01-01); the CLI call is replaced in
# a subshell and what it is given is written to a file
out=$( calls=$(mktemp -u /tmp/agent_selftest_calls.XXXXXX); : > "$calls"
  powershell() { echo "FLOP_LOCAL_TIP=${FLOP_LOCAL_TIP:-none} FLOP_LOCAL_ERA=${FLOP_LOCAL_ERA:-none} FLOP_LOCAL_READ_RETRY=${FLOP_LOCAL_READ_RETRY:-none} $*" >> "$calls"; echo '{"ok":true,"settle_tx":"0x11","channel":"0xaaaa"}'; }; log() { :; }
  spend_one 1.3 5HHA https://m10.flopmesh.com 0x4f8f offer short; spend_one 1.3 5HHA https://m10.flopmesh.com 0x4f8f offer
  echo "short=$(grep -c -- '-ShortPrompt' "$calls") calls=$(wc -l < "$calls") tipped=$(grep -c "^FLOP_LOCAL_TIP=$TIP_FLOP FLOP_LOCAL_ERA=$TIP_ERA " "$calls") retried=$(grep -c "^FLOP_LOCAL_TIP=$TIP_FLOP FLOP_LOCAL_ERA=$TIP_ERA FLOP_LOCAL_READ_RETRY=$READ_RETRY " "$calls")"; rm -f "$calls" )
check "spend_one passes -ShortPrompt only when told, the tip and the read retry to every call" "$out" "short=1 calls=2 tipped=2 retried=2"
# settled_after_grant and the claim (2026-12-19): once a session has settled since the
# last grant the next grant is asked for at once, although the wallet could still carry a
# session; above the fee ceiling that rest cannot be spent first
printf '%s\n' "$(date -u -d '30 hours ago' '+%s')" > "$GRANTED"; : > "$LOG"
check "settled_after_grant is empty without a settlement" "$(settled_after_grant)" ""
printf '{"ts": "%s", "step": "spend", "result": "settled", "channel": "0xaaaa"}\n' "$(date -u -d '40 hours ago' '+%Y-%m-%dT%H:%M:%SZ')" > "$LOG"
check "settled_after_grant is empty for a settlement before the grant" "$(settled_after_grant)" ""
printf '{"ts": "%s", "step": "spend", "result": "settled", "channel": "0xaaaa"}\n' "$an_hour_ago" > "$LOG"
check "settled_after_grant names a settlement after the grant" "$(python -I -c "import sys; print(1 if sys.argv[1] and int(sys.argv[1]) > int(sys.argv[2]) else 0)" "$(settled_after_grant)" "$(cat "$GRANTED")")" "1"
out=$( SPEND_ONLY=0; state() { echo '{"free":6.1,"lag":1,"mult":99}'; }
  claim_room() { echo 9; }; do_claim() { echo claim >> "$calls"; return 0; }
  unresolved_channels() { return 0; }; do_spend() { echo spend >> "$calls"; return 4; }
  calls=$(mktemp -u /tmp/agent_selftest_calls.XXXXXX); : > "$calls"
  run_cycle; a=$(tr '\n' ' ' < "$calls"); : > "$calls"
  : > "$LOG"; run_cycle; b=$(tr '\n' ' ' < "$calls")
  echo "after a settlement: $a| without: $b"; rm -f "$calls" )
check "run_cycle asks for the grant after a settlement with 6 FLOP left" "$out" "after a settlement: claim spend | without: spend "
rm -f "$GRANTED"; : > "$LOG"
# do_claim (2026-12-19, 04:16 UTC): a grant that lands while the queue answers busy is taken
# for landed only when the balance has risen since the asking began. A spendable balance
# that did not move is the rest of an earlier grant (6.16 were left of 19 after a session of
# 9.99), and the old check on spendable alone took that for a grant. Every busy answer is
# faked and the waits are skipped; twelve tries end in gave_up_for_now.
do_claim_fake() {
  local base=$1 later=$2
  : > "$LOG"; rm -f "$GRANTED"
  MAX_TRIES=12; sleep() { :; }
  claim_once() { echo '{"http":503,"reason":"faucet_busy"}'; }
  state() { echo "{\"free\":$later}"; }
  do_claim "{\"free\":$base}"; local rc=$?
  echo "rc=$rc granted=$([ -f "$GRANTED" ] && echo yes || echo no) tries=$(grep -c still_trying "$LOG")"
}
check "do_claim goes on asking on a spendable balance that did not move" "$( do_claim_fake 6.16 6.16 )" "rc=3 granted=no tries=1"
check "do_claim takes a risen balance for the grant" "$( do_claim_fake 6.16 26.16 )" "rc=0 granted=yes tries=1"
check "do_claim takes nothing for a grant without the opening balance" "$( do_claim_fake '' 26.16 )" "rc=3 granted=no tries=1"
: > "$LOG"
# unresolved_channels on a faked chain read (2026-12-12): a channel the RPC did not describe
# is not known to be closed, a closed one is forgotten, an open one is kept and stops spending
# (the timeout of an expired channel is a no-op in these three and is tested on its own below)
real_recover=$(declare -f expired_channel recover_expired)
recover_expired() { return 1; }
CHANNELS=$(mktemp -u /tmp/agent_selftest_channels.XXXXXX)
printf '0xaaaa\n0xbbbb\n' > "$CHANNELS"
describe_channels() { printf '0xbbbb\n1\n'; }
unresolved_channels; check "unresolved_channels keeps the list when the RPC described too little" "$? $(wc -l < "$CHANNELS")" "2 2"
describe_channels() { printf '\n2\n'; }
unresolved_channels; check "unresolved_channels forgets closed channels" "$? $([ -f "$CHANNELS" ] && echo kept || echo removed)" "0 removed"
printf '0xaaaa\n0xbbbb\n' > "$CHANNELS"
describe_channels() { printf '0xaaaa\n2\n'; }
unresolved_channels; check "unresolved_channels keeps an open channel and stops" "$? $(tr '\n' ' ' < "$CHANNELS")" "1 0xaaaa "
# remember_channel (2026-12-13): an id the CLI named in an "outcome unknown" answer stays in
# the list, once, even when the chain does not hold it yet
printf '0xaaaa\n' > "$CHANNELS"
remember_channel 0xaaaa; remember_channel 0xcccc; remember_channel 0xcccc
check "remember_channel keeps each id once" "$(tr '\n' ' ' < "$CHANNELS")" "0xaaaa 0xcccc "
# (2026-12-21) with a balance the line is "id free", once, the first balance it was given
printf '0xaaaa\n' > "$CHANNELS"
remember_channel 0xaaaa 1.99; remember_channel 0xdddd 2.5; remember_channel 0xdddd 3.5
check "remember_channel keeps an id once, with its first balance" "$(tr '\n' ' ' < "$CHANNELS")" "0xaaaa 0xdddd 2.5 "
check "live_channels names the closed channels on a third line" "$(printf 'channel 0xaaaa {"state":{"closed":null}}\nchannel 0xbbbb {"state":{"open":null}}\n' | live_channels | tr '\n' '|')" "0xbbbb|2|0xaaaa|"
# settled_unseen (2026-12-21, 05:39 UTC: the CLI lost the RPC while it waited for a settlement
# that the miner then submitted): a channel the chain holds as closed is recorded as settled
# when the balance written next to its id has not moved, the escrow having been paid out; one
# that got its escrow back is only forgotten; an unreadable balance keeps the list. The list
# starts as "0xaaaa <recorded>" and "0xcccc" (the chain read and the state read are replaced
# in a subshell)
settled_unseen_fake() {
  # not named live or closed: unresolved_channels reads the chain into locals of those names
  local live_ids=$1 closed_ids=$2 balance=$3 recorded=$4
  : > "$LOG"
  printf '0xaaaa %s\n0xcccc\n' "$recorded" > "$CHANNELS"
  state() { [ -n "$balance" ] && echo "{\"free\":\"$balance\"}" || echo '{}'; }
  describe_channels() { printf '%s\n2\n%s\n' "$live_ids" "$closed_ids"; }
  unresolved_channels; local rc=$?
  echo "rc=$rc settled=$(grep -c '"result": "settled"' "$LOG") $([ -s "$CHANNELS" ] && echo "kept $(tr '\n' ' ' < "$CHANNELS")" || echo removed)"
}
check "unresolved_channels records a settlement the CLI lost" "$( settled_unseen_fake '' 0xaaaa 1.99 1.99 )" "rc=0 settled=1 removed"
check "unresolved_channels records nothing when the escrow came back" "$( settled_unseen_fake '' 0xaaaa 42.44 1.99 )" "rc=0 settled=0 removed"
check "unresolved_channels keeps the list when the balance cannot be read" "$( settled_unseen_fake '' 0xaaaa '' 1.99 )" "rc=2 settled=0 kept 0xaaaa 1.99 0xcccc "
check "unresolved_channels forgets a closed id without a balance and keeps an open one" "$( settled_unseen_fake 0xaaaa 0xcccc 1.99 1.99 )" "rc=1 settled=0 kept 0xaaaa 1.99 "
check "unresolved_channels forgets a closed id without a balance when nothing can be read" "$( settled_unseen_fake '' 0xaaaa '' '' )" "rc=0 settled=0 removed"
# a channel the daemon recovered itself was refunded, not settled: at a low multiplier the
# fees and tips of its open and of its recovery stay within 0.5 FLOP, and the balance alone
# would read as a settlement (2026-12-27). Its id is in agent_recovered.txt.
out=$( RECOVERED=$(mktemp -u /tmp/agent_selftest_recovered.XXXXXX); printf '0xaaaa\n' > "$RECOVERED"; settled_unseen_fake '' 0xaaaa 82.99 82.99; rm -f "$RECOVERED" )
check "unresolved_channels records no settlement for a channel the daemon recovered" "$out" "rc=0 settled=0 removed"
out=$( printf 'channel 0xaaaa {"state":{"closed":null}}\nchannel 0xbbbb not on chain\n' | live_channels | tr '\n' '|' )
check "live_channels leaves a channel that is not on chain out of both lists" "$out" "|2|0xaaaa|"
# sweep_open (2026-12-18): the channels the reader backend lists as open go into the list,
# once each; "open none" and "open unknown" add nothing. The read is replaced in subshells.
out=$( node() { printf '%s\n' 'head 1' 'open none (7 channels opened in the latest 30 transactions, all closed)' 'open unknown (reader backend: reader 503)'; }; : > "$CHANNELS"; sweep_open; echo "rc=$? lines=$(wc -l < "$CHANNELS")" )
check "sweep_open adds nothing from an empty or unreadable listing" "$out" "rc=0 lines=0"
# a channel id is 0x and 64 hexadecimal digits
long_a=0x$(printf 'a%.0s' $(seq 1 64)); long_b=0x$(printf 'b%.0s' $(seq 1 64))
out=$( node() { printf '%s\n' 'head 1' "open $long_a open escrow 1.3 FLOP miner 5H openedAt 1" "open $long_b pendingAck escrow 6.35 FLOP miner 5H openedAt 2" "open $long_a open escrow 1.3 FLOP miner 5H openedAt 1" 'open 0xaaaa not-a-channel-id escrow 1 FLOP miner 5H openedAt 3'; }; : > "$CHANNELS"; sweep_open; tr '\n' ' ' < "$CHANNELS" )
check "sweep_open lists each open channel once" "$out" "$long_a $long_b "
# spend_one on an "outcome unknown" answer (2026-12-13): the CLI, the wait and the chain read
# are replaced inside a subshell. When the chain does not hold the channel the same miner is
# asked three times; when the chain holds it or cannot tell, spend_one stops with 2 at once.
unknown_answer='{"ok":false,"code":"SESSION_FAILED","message":"offer open outcome unknown; reconcile this channel at finality before retrying (channel 0xdddd)","channel":"0xdddd","recovery":"inspect finalized channel and terminal events before retrying"}'
spend_one_fake() { local answer="$1" calls; calls=$(mktemp -u /tmp/agent_selftest_calls.XXXXXX); : > "$calls"; powershell() { echo x >> "$calls"; echo "$answer"; }; log() { :; }; sleep() { :; }; spend_one 1.3 5HHA https://m23.flopmesh.com qwen/qwen3-14b offer; echo "rc=$? calls=$(tr -d ' ' < <(wc -l < "$calls"))"; rm -f "$calls"; }
check "spend_one asks the same miner three times when the channel is not on chain" "$( ( channel_on_chain() { return 1; }; spend_one_fake "$unknown_answer" ) | tr '\n' ' ')" "rc=1 calls=3 "
check "spend_one stops at once when the chain cannot tell" "$( ( channel_on_chain() { return 2; }; spend_one_fake "$unknown_answer" ) | tr '\n' ' ')" "rc=2 calls=1 "
check "spend_one stops at once when the channel is on chain" "$( ( channel_on_chain() { return 0; }; spend_one_fake "$unknown_answer" ) | tr '\n' ' ')" "rc=2 calls=1 "
# A miner without a free offer, or an unreadable listing, is asked again: nothing was
# submitted. A refusal on chain cost its fee, so that miner is not asked again here.
no_offer_answer='{"ok":false,"code":"SESSION_FAILED","message":"no live signed offer matches the miner, model, escrow and duration; verify the offer source or wait for fresh terms. No channel was submitted","channel":null,"recovery":"no channel reported"}'
check "spend_one asks again while the miner has no free offer" "$( ( spend_one_fake "$no_offer_answer" ) | tr '\n' ' ')" "rc=1 calls=3 "
check "spend_one asks again when the offer listing was unreadable" "$( ( spend_one_fake '{"ok":false,"code":"SESSION_FAILED","message":"session offer discovery HTTP 503; check that this indexer serves GET /api/session-offers","channel":null,"recovery":"no channel reported"}' ) | tr '\n' ' ')" "rc=1 calls=3 "
check "spend_one does not ask again after a refusal on chain" "$( ( spend_one_fake '{"ok":false,"code":"SESSION_FAILED","message":"computeChannel.OfferNonceUsed: This miner-scoped offer nonce was already accepted.","channel":null,"recovery":"no channel reported"}' ) | tr '\n' ' ')" "rc=1 calls=1 "
# refused_24h (2026-12-13): both refusals on chain count, only those of the last day
recent=$(date -u -d '1 hour ago' '+%Y-%m-%dT%H:%M:%SZ'); old=$(date -u -d '30 hours ago' '+%Y-%m-%dT%H:%M:%SZ')
printf '{"ts": "%s", "step": "spend", "result": "failed", "answer": {"message": "computeChannel.OfferNonceUsed: This miner-scoped offer nonce was already accepted."}}\n' "$recent" > "$LOG"
printf '{"ts": "%s", "step": "spend", "result": "failed", "answer": {"message": "computeChannel.MinerCapacityFullyReserved: D-0542"}}\n' "$recent" >> "$LOG"
printf '{"ts": "%s", "step": "spend", "result": "failed", "answer": {"message": "no live signed offer matches the miner, model, escrow and duration"}}\n' "$recent" >> "$LOG"
printf '{"ts": "%s", "step": "spend", "result": "failed", "answer": {"message": "computeChannel.OfferNonceUsed: This miner-scoped offer nonce was already accepted."}}\n' "$old" >> "$LOG"
printf '{"ts": "%s", "step": "spend", "result": "settled", "channel": "0xaaaa"}\n' "$recent" >> "$LOG"
check "refused_24h counts the refused opens of the last day only" "$(refused_24h)" "2"
# a channel the miner never served and the CLI recovered cost both fees as well (2026-12-18)
printf '{"ts": "%s", "step": "spend", "result": "failed", "answer": {"message": "direct session failed", "diagnostics": {"recovery": {"outcome": "confirmed"}}}}\n' "$recent" >> "$LOG"
printf '{"ts": "%s", "step": "spend", "result": "failed", "answer": {"message": "open submission outcome unknown", "diagnostics": {"recovery": {"outcome": "unknown"}}}}\n' "$recent" >> "$LOG"
check "refused_24h counts a recovered session the miner never served" "$(refused_24h)" "3"
: > "$LOG"
printf '0xaaaa\n0xbbbb\n' > "$CHANNELS"
rm -f "$CHANNELS"
unresolved_channels; check "unresolved_channels passes without a list" "$?" "0"
check "live_channels reads an open channel" "$(printf '%s\n' 'head 1' 'channel 0xaaaa {"state":{"open":null},"escrow":"1"}' | live_channels | tr '\n' ' ')" "0xaaaa 1  "
check "live_channels reads a closed and a missing channel" "$(printf '%s\n' 'channel 0xaaaa {"state":{"closed":null}}' 'channel 0xbbbb not on chain' | live_channels | tr '\n' ' ')" " 2 0xaaaa "
# expired_channel (2026-12-18): only a channel that is open, has no work locked and is at
# least RECOVER_MARGIN blocks past the end of its lifetime names its last block. The chain
# read is replaced in a subshell.
expired_fake() { ( eval "$real_recover"; node() { printf '%s\n' "$LOOK"; }; expired_channel 0xaaaa ); }
open_channel='channel 0xaaaa {"openedAt":1586700,"sla":{"maxTurns":1024,"maxDuration":1200},"state":{"open":null},"lockedComputeConsumed":0,"escrow":"0x0000000000000000120a8633eb5cf000"}'
# the same shape as the channel of 2026-12-25 (0xf80ae94d: a force-open the miner never
# acknowledged, 49.999999 in escrow, two days in pendingAck)
ack_channel='channel 0xaaaa {"openedAt":1586700,"sla":{"maxTurns":1,"maxDuration":1200},"state":{"pendingAck":{"ackDeadline":1587100}},"lockedComputeConsumed":0,"escrow":"0x0000000000000002b5e3ae2ddce2f000"}'

LOOK="head 1588000
$open_channel"; check "expired_channel names the last block and the escrow of an expired open channel" "$(expired_fake)" "1587900 1.299999 timeout"
LOOK="head 1587930
$open_channel"; check "expired_channel waits for the margin past the deadline" "$(expired_fake)" ""
LOOK="head 1587960
$open_channel"; check "expired_channel passes at the margin" "$(expired_fake)" "1587900 1.299999 timeout"
LOOK="head 1588000
channel 0xaaaa {\"openedAt\":1586700,\"sla\":{\"maxDuration\":1200},\"state\":{\"closed\":null},\"lockedComputeConsumed\":0}"
check "expired_channel leaves a closed channel alone" "$(expired_fake)" ""
LOOK="head 1588000
channel 0xaaaa {\"openedAt\":1586700,\"sla\":{\"maxDuration\":1200},\"state\":{\"pendingAck\":{\"deadline\":1586800}},\"lockedComputeConsumed\":7}"
check "expired_channel leaves a channel with delivered work alone" "$(expired_fake)" ""
LOOK='channel 0xaaaa not on chain'
check "expired_channel reads nothing from a channel that is not on chain" "$(expired_fake)" ""
# a force-open the miner never acknowledged ends with its ackDeadline and is closed by
# expireForceOpen, not by timeout (2026-12-27); the margin is waited for there as well
LOOK="head 1588000
$ack_channel"
check "expired_channel names the ack deadline and expireForceOpen for an unacknowledged open" "$(expired_fake)" "1587100 49.999999 expireForceOpen"
LOOK="head 1587140
$ack_channel"
check "expired_channel waits for the margin past the ack deadline" "$(expired_fake)" ""
# recover_expired (2026-12-18): a channel past its lifetime gets one timeout, and only while
# the multiplier is within the ceiling; a timeout the chain refused is not repeated. The
# chain read, the state read, the recovery call and the log are replaced in subshells, and
# recover_expired runs twice on the same channel in each check.
recover_fake() {
  local calls a b; calls=$(mktemp -u /tmp/agent_selftest_calls.XXXXXX); : > "$calls"; : > "$calls.log"
  eval "$real_recover"
  RECOVERED=$(mktemp -u /tmp/agent_selftest_recovered.XXXXXX); : > "$RECOVERED"
  # FBLOG, when set, is the content of the log fallback_unpaid reads (2026-12-27)
  local fblog; fblog=$(mktemp -u /tmp/agent_selftest_fblog.XXXXXX); : > "$fblog"; [ -z "${FBLOG:-}" ] || printf '%s\n' "$FBLOG" > "$fblog"
  LOG=$fblog
  node() { printf '%s\n' "$LOOK"; }
  state() { echo "$ST"; }
  powershell() { echo "FLOP_TIP=${FLOP_TIP:-none} FLOP_ERA=${FLOP_ERA:-none} $*" >> "$calls"; echo "$ANSWER"; }
  log() { echo "$1" >> "$calls.log"; }
  recover_expired 0xaaaa; a=$?
  recover_expired 0xaaaa; b=$?
  echo "rc=$a,$b calls=$(wc -l < "$calls") fee_high=$(grep -c fee_high "$calls.log") sent=$(grep -c '"ok": true' "$calls.log") remembered=$(wc -l < "$RECOVERED") timeout=$(grep -c -- '-Call timeout -ChannelId 0xaaaa' "$calls") expire=$(grep -c -- '-Call expireForceOpen -ChannelId 0xaaaa' "$calls") tipped=$(grep -c "^FLOP_TIP=$RECOVER_TIP FLOP_ERA=$TIP_ERA " "$calls") opentip=$(grep -c "^FLOP_TIP=$TIP_FLOP " "$calls") paid=$(grep -c '"result":"fallback_paid"' "$calls.log")"
  rm -f "$calls" "$calls.log" "$RECOVERED" "$CHANNELS" "$fblog"
}
LOOK="head 1588000
$open_channel"
out=$( ST='{"mult":100}' ANSWER='{"ok":true,"txHash":"0x11"}'; recover_fake ); check "recover_expired sends nothing above the fee ceiling" "$out" "rc=1,1 calls=0 fee_high=2 sent=0 remembered=0 timeout=0 expire=0 tipped=0 opentip=0 paid=0"
out=$( ST='{"mult":2.5}' ANSWER='{"ok":true,"call":"timeout","channel":"0xaaaa","at":"finalized","txHash":"0x11","events":[]}' ; recover_fake ); check "recover_expired times out an expired channel once" "$out" "rc=0,1 calls=1 fee_high=0 sent=1 remembered=1 timeout=1 expire=0 tipped=1 opentip=0 paid=0"
out=$( ST='{"mult":2.5}' ANSWER='{"ok":false,"code":"REFUSED","message":"computeChannel.TooEarly"}'; recover_fake ); check "recover_expired does not repeat a refused timeout" "$out" "rc=1,1 calls=1 fee_high=0 sent=0 remembered=1 timeout=1 expire=0 tipped=1 opentip=0 paid=0"
out=$( ST='{"mult":2.5}' ANSWER=''; recover_fake ); check "recover_expired logs a recovery that did not answer" "$out" "rc=1,1 calls=1 fee_high=0 sent=0 remembered=1 timeout=1 expire=0 tipped=1 opentip=0 paid=0"
out=$( ST='{}' ANSWER='{"ok":true}'; recover_fake ); check "recover_expired sends nothing without a multiplier reading" "$out" "rc=1,1 calls=0 fee_high=0 sent=0 remembered=0 timeout=0 expire=0 tipped=0 opentip=0 paid=0"
# above the ceiling the timeout goes out for an escrow of at least three times its fee
# (2026-12-19): 9.99 at 99x yes, 1.3 at 99x no, 1.3 at 20x yes
LOOK="head 1588000
channel 0xaaaa {\"openedAt\":1586700,\"sla\":{\"maxDuration\":1200},\"state\":{\"open\":null},\"lockedComputeConsumed\":0,\"escrow\":\"0x8aa39b294581f000\"}"
out=$( ST='{"mult":99,"recoverFee":1.356}' ANSWER='{"ok":true,"txHash":"0x11"}'; recover_fake ); check "recover_expired frees a large escrow far above the ceiling" "$out" "rc=0,1 calls=1 fee_high=0 sent=1 remembered=1 timeout=1 expire=0 tipped=1 opentip=0 paid=0"
LOOK="head 1588000
$open_channel"
out=$( ST='{"mult":99,"recoverFee":1.356}' ANSWER='{"ok":true,"txHash":"0x11"}'; recover_fake ); check "recover_expired leaves a small escrow above three times the fee" "$out" "rc=1,1 calls=0 fee_high=2 sent=0 remembered=0 timeout=0 expire=0 tipped=0 opentip=0 paid=0"
out=$( ST='{"mult":20,"recoverFee":0.2712}' ANSWER='{"ok":true,"txHash":"0x11"}'; recover_fake ); check "recover_expired frees a small escrow at three times the fee" "$out" "rc=0,1 calls=1 fee_high=0 sent=1 remembered=1 timeout=1 expire=0 tipped=1 opentip=0 paid=0"
# an unacknowledged open is closed with expireForceOpen, with the tip (2026-12-27)
LOOK="head 1588000
$ack_channel"
out=$( ST='{"mult":99,"recoverFee":1.356}' ANSWER='{"ok":true,"txHash":"0x11"}'; recover_fake ); check "recover_expired expires an unacknowledged open with the tip" "$out" "rc=0,1 calls=1 fee_high=0 sent=1 remembered=1 timeout=0 expire=1 tipped=1 opentip=0 paid=0"
# the recover line itself parses as JSON and carries the deadline and the call apart (2026-12-28:
# ${line% * } twice left "deadline escrow" in the deadline and the line was never written)
out=$( LOOK="head 1588000
$ack_channel"; eval "$real_recover"; f=$(mktemp -u /tmp/agent_selftest_fblog.XXXXXX); : > "$f"; LOG=$f; RECOVERED=$(mktemp -u /tmp/agent_selftest_recovered.XXXXXX); rm -f "$CHANNELS"; node() { printf '%s\n' "$LOOK"; }; state() { echo '{"mult":2.5}'; }; powershell() { echo '{"ok":true,"at":"inBlock","txHash":"0x11"}'; }; recover_expired 0xaaaa >/dev/null; LOG=$f python -I -X utf8 -c "import json,sys
for line in open(sys.argv[1],encoding='utf-8'):
    d=json.loads(line)
    if d.get('step')=='recover': print(d.get('deadline'), d.get('escrow'), d.get('call'), d.get('answer',{}).get('ok'))" "$f"; rm -f "$f" "$RECOVERED" "$CHANNELS" )
check "recover_expired writes a valid recover line with the fields apart" "$out" "1587100 49.999999 expireForceOpen True"
# a try whose open landed after the CLI gave it up was taken for free (fallback_unused)
# although its open was paid: it is counted when the daemon closes the channel, and only
# when the last of fallback_try / fallback_paid / fallback_unused / settled is the unused
# one (2026-12-27). The log the checker reads is replaced.
LOOK="head 1588000
$open_channel"
out=$( FBLOG='{"step":"spend","result":"fallback_unused"}' ST='{"mult":2.5}' ANSWER='{"ok":true,"txHash":"0x11"}'; recover_fake ); check "recover_expired counts a channel that landed after the CLI gave it up as a paid try" "$out" "rc=0,1 calls=1 fee_high=0 sent=1 remembered=1 timeout=1 expire=0 tipped=1 opentip=0 paid=1"
out=$( FBLOG='{"step":"spend","result":"fallback_paid"}' ST='{"mult":2.5}' ANSWER='{"ok":true,"txHash":"0x11"}'; recover_fake ); check "recover_expired does not count a paid try again" "$out" "rc=0,1 calls=1 fee_high=0 sent=1 remembered=1 timeout=1 expire=0 tipped=1 opentip=0 paid=0"
out=$( FBLOG='{"step":"spend","result":"fallback_unused"}
{"step":"spend","result":"fallback_try"}' ST='{"mult":2.5}' ANSWER='{"ok":true,"txHash":"0x11"}'; recover_fake ); check "recover_expired counts nothing once a newer try has begun" "$out" "rc=0,1 calls=1 fee_high=0 sent=1 remembered=1 timeout=1 expire=0 tipped=1 opentip=0 paid=0"
# the whole step: the timeout is sent, the chain is read again, and a channel it closed does
# not stop the cycle
out=$( eval "$real_recover"
  calls=$(mktemp -u /tmp/agent_selftest_calls.XXXXXX); : > "$calls"
  reads=$(mktemp -u /tmp/agent_selftest_reads.XXXXXX); : > "$reads"
  RECOVERED=$(mktemp -u /tmp/agent_selftest_recovered.XXXXXX)
  printf '0xaaaa\n' > "$CHANNELS"
  describe_channels() { if [ -s "$reads" ]; then printf '\n1\n'; else echo x > "$reads"; printf '0xaaaa\n1\n'; fi; }
  node() { printf '%s\n' 'head 1588000' "$open_channel"; }
  state() { echo '{"mult":2.5}'; }
  powershell() { echo "$*" >> "$calls"; echo '{"ok":true,"txHash":"0x11"}'; }
  log() { :; }; sleep() { :; }
  unresolved_channels; rc=$?
  echo "rc=$rc calls=$(wc -l < "$calls") $([ -f "$CHANNELS" ] && echo kept || echo removed) timeout=$(grep -c -- '-Call timeout -ChannelId 0xaaaa' "$calls")"
  rm -f "$calls" "$reads" "$RECOVERED" )
check "unresolved_channels times out an expired channel and goes on" "$out" "rc=0 calls=1 removed timeout=1"
# the same for a force-open the miner never acknowledged (2026-12-25): expireForceOpen
# with the tip, and a channel the chain then holds as closed does not stop the cycle
out=$( eval "$real_recover"
  calls=$(mktemp -u /tmp/agent_selftest_calls.XXXXXX); : > "$calls"
  reads=$(mktemp -u /tmp/agent_selftest_reads.XXXXXX); : > "$reads"
  RECOVERED=$(mktemp -u /tmp/agent_selftest_recovered.XXXXXX)
  printf '0xaaaa\n' > "$CHANNELS"
  describe_channels() { if [ -s "$reads" ]; then printf '\n1\n'; else echo x > "$reads"; printf '0xaaaa\n1\n'; fi; }
  node() { printf '%s\n' 'head 1588000' "$ack_channel"; }
  state() { echo '{"mult":100,"recoverFee":1.3920699457}'; }
  powershell() { echo "FLOP_TIP=${FLOP_TIP:-none} $*" >> "$calls"; echo '{"ok":true,"txHash":"0x11"}'; }
  log() { :; }; sleep() { :; }
  unresolved_channels; rc=$?
  echo "rc=$rc calls=$(wc -l < "$calls") $([ -f "$CHANNELS" ] && echo kept || echo removed) expire=$(grep -c -- '-Call expireForceOpen -ChannelId 0xaaaa' "$calls") tipped=$(grep -c "^FLOP_TIP=$RECOVER_TIP " "$calls")"
  rm -f "$calls" "$reads" "$RECOVERED" )
check "unresolved_channels expires an unacknowledged channel with the tip and goes on" "$out" "rc=0 calls=1 removed expire=1 tipped=1"
# fit_candidates on a faked capacity read (2026-12-12): a miner with the larger channel rate
# comes first, a full miner is dropped, NONE means the read answered and nobody has room, and
# no line at all means the RPC did not answer
cands='m23.flopmesh.com|1.18|5HHA|https://m23.flopmesh.com|0x4f8f|offer
m57.flopmesh.com|0.98|5HHB|https://m57.flopmesh.com|0x4f8f|offer'
capread='{"miner":"5HHA","fits":true,"rate":"4657"}
{"miner":"5HHB","fits":true,"rate":"20605"}'
check "fit_candidates puts the larger channel rate first" "$(fit_candidates "$cands" "$capread" | cut -d'|' -f1 | tr '\n' ' ')" "m57.flopmesh.com m23.flopmesh.com "
check "fit_candidates orders by rate below 15,000 too" "$(fit_candidates "$cands" '{"miner":"5HHA","fits":true,"rate":"3824"}
{"miner":"5HHB","fits":true,"rate":"7207"}' | cut -d'|' -f1 | tr '\n' ' ')" "m57.flopmesh.com m23.flopmesh.com "
check "fit_candidates keeps the list order between equal rates" "$(fit_candidates "$cands" '{"miner":"5HHA","fits":true,"rate":"3824"}
{"miner":"5HHB","fits":true,"rate":"3824"}' | cut -d'|' -f1 | tr '\n' ' ')" "m23.flopmesh.com m57.flopmesh.com "
check "fit_candidates drops a full miner" "$(fit_candidates "$cands" '{"miner":"5HHA","fits":true,"rate":"4657"}
{"miner":"5HHB","fits":false,"reason":"fully_reserved"}')" "m23.flopmesh.com|1.18|5HHA|https://m23.flopmesh.com|0x4f8f|offer"
check "fit_candidates says NONE when every miner is full" "$(fit_candidates "$cands" '{"miner":"5HHA","fits":false,"reason":"fully_reserved"}')" "NONE"
fit_candidates "$cands" '' > /dev/null 2>&1; check "fit_candidates exits 3 when the read did not answer" "$?" "3"
check "fit_candidates output carries no carriage return" "$(fit_candidates "$cands" "$capread" | od -An -c | grep -c '\\r')" "0"
# pick_miners.py on faked indexes (2027-01-01). The success rate the list used to be ordered
# by leaves timeouts out: nearly every miner reads 1.00, so on 31 December 2026 the one
# session a day went to a miner that had timed out on 19 of its 155 sessions, and the six
# miners of the list were all full on the morning of 1 January. The done rate (settled of
# settled plus timeout in 24 h) decides the order and keeps out what times out often, and up
# to sixteen miners are listed. The module is loaded with its main guarded, so nothing is read
# from the network here: get() is replaced and the two indexes are faked.
pick_order() { python -I -B -X utf8 - "$1" <<'PY'
import contextlib, importlib.util, io, json, sys
rows = json.loads(sys.argv[1])
spec = importlib.util.spec_from_file_location("pick_miners", "pick_miners.py")
pm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pm)
pm.get = lambda url, timeout: {"miners": rows} if url == pm.OUTCOMES else {"data": []}
buf = io.StringIO()
with contextlib.redirect_stdout(buf):
    pm.pick(50.0, set())
print(' '.join(line.split('|')[0] for line in buf.getvalue().splitlines()))
PY
}
pick_row() { python -I -B -c "
import json,sys
# host, done rate (doneRate24h; '' when the index gives none), sessions settled in 24 h, timeouts in 24 h
host, done, settled, timeout = sys.argv[1].split(',')
settled, timeout = int(settled), int(timeout)
row = {'address': '5FAKE' + host, 'endpoint': 'https://' + host, 'status': 'settling', 'lastSettledMin': 1, 'acceptRate24h': 1,
       'successRate24h': 1, 'opened24h': max(20, settled + timeout), 'waiting': 0, 'settled24h': settled, 'latestModel': 'qwen/qwen3-4b',
       'outcomes24h': {'settled': settled, 'timeout': timeout, 'noack': 0}}
if done: row['doneRate24h'] = float(done)
print(json.dumps(row))" "$1"; }
pick_rows() { local out='[' first=1 r; for r in "$@"; do r=$(pick_row $r); [ -n "$first" ] && first= || out+=,; out+="$r"; done; printf '%s]' "$out"; }
check "pick_miners.py puts the miner without timeouts before one that times out" "$(pick_order "$(pick_rows a.slow.test,0.88,136,19 b.clean.test,1.0,28,0)")" "b.clean.test a.slow.test"
check "pick_miners.py keeps out a miner that times out on two sessions in five" "$(pick_order "$(pick_rows m60.flopmesh.com,0.6,86,61)")" ""
check "pick_miners.py orders by the done rate and keeps out what is below 0.80" "$(pick_order "$(pick_rows a.test,0.94,100,6 b.test,0.86,60,10 c.test,0.99,400,4 d.test,0.75,40,13)")" "c.test a.test b.test"
check "pick_miners.py reads the done rate from the outcomes when the index gives none" "$(pick_order "$(pick_rows a.half.test,,10,10 b.whole.test,,20,0)")" "b.whole.test"
check "pick_miners.py lists sixteen miners" "$(pick_order "$(pick_rows m01.o01.test,1.0,40,0 m01.o02.test,1.0,40,0 m01.o03.test,1.0,40,0 m01.o04.test,1.0,40,0 m01.o05.test,1.0,40,0 m01.o06.test,1.0,40,0 m01.o07.test,1.0,40,0 m01.o08.test,1.0,40,0 m01.o09.test,1.0,40,0 m01.o10.test,1.0,40,0 m01.o11.test,1.0,40,0 m01.o12.test,1.0,40,0 m01.o13.test,1.0,40,0 m01.o14.test,1.0,40,0 m01.o15.test,1.0,40,0 m01.o16.test,1.0,40,0 m01.o17.test,1.0,40,0)")" "m01.o01.test m01.o02.test m01.o03.test m01.o04.test m01.o05.test m01.o06.test m01.o07.test m01.o08.test m01.o09.test m01.o10.test m01.o11.test m01.o12.test m01.o13.test m01.o14.test m01.o15.test m01.o16.test"
check "pick_miners.py keeps at most two machines of one operator" "$(pick_order "$(pick_rows m1.one.test,1.0,30,0 m2.one.test,1.0,20,0 m3.one.test,1.0,10,0)")" "m1.one.test m2.one.test"
check "pick_miners.py leaves no bytecode cache behind" "$([ -d __pycache__ ] && echo yes || echo no)" "no"

sleep 300 &
SP=$!
echo "$SP" > "$LOCK"
acquire_lock && { echo "FAIL lock: second run was allowed"; fail=1; } || echo "ok   lock refuses a second run"
kill "$SP" 2>/dev/null; wait "$SP" 2>/dev/null
rm -f "$LOCK"
acquire_lock && echo "ok   lock acquired when free (pid $$)" || { echo "FAIL lock: could not acquire"; fail=1; }
rm -f "$LOCK"
rm -f "$LOG" "$GRANTED" "$CHANNELS"
[ "$fail" = 0 ] && echo "ALL OK" || echo "SOME CHECKS FAILED"
exit "$fail"
