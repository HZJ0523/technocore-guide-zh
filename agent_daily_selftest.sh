#!/bin/bash
# Self-test for agent_daily.sh helpers (no network calls): field, pending nonce, lock.
# Usage: bash agent_daily_selftest.sh
set -u
cd /e/flop || exit 1
source <(sed -n '1,/^# ---------------------------------------------------------------- main/p' agent_daily.sh | sed '$ d')
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got [$2] want [$3]"; fail=1; fi; }
j='{"http":429,"reason":"address_cooldown","retryAfterSeconds":6229,"success":false}'
check "field http" "$(field http "$j")" "429"
check "field reason" "$(field reason "$j")" "address_cooldown"
check "field retryAfterSeconds" "$(field retryAfterSeconds "$j")" "6229"
check "field missing" "$(field nope "$j")" ""
check "field on non-JSON" "$(field http 'not json')" ""
set_pending 1700000000000
check "pending nonce stored" "$(pending_nonce)" "1700000000000"
set_pending ""
check "pending nonce cleared" "$(pending_nonce)" ""
check "state file removed" "$([ -f agent_state.json ] && echo yes || echo no)" "no"
sleep 300 &
SP=$!
echo "$SP" > agent_daily.lock
acquire_lock && { echo "FAIL lock: second run was allowed"; fail=1; } || echo "ok   lock refuses a second run"
kill "$SP" 2>/dev/null; wait "$SP" 2>/dev/null
rm -f agent_daily.lock
acquire_lock && echo "ok   lock acquired when free (pid $$)" || { echo "FAIL lock: could not acquire"; fail=1; }
rm -f agent_daily.lock
[ "$fail" = 0 ] && echo "ALL OK" || echo "SOME CHECKS FAILED"
exit "$fail"
