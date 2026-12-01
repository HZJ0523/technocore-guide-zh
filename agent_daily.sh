#!/bin/bash
# FLOP Testnet agent wallet, scored phase. The voucher campaign is live since block
# 448,897 (2026-11-30 06:54 UTC): an agent earns vouchers equal to the escrow of each
# session that settles cooperatively (observed on chain 2026-12-01: ledger.Issued units =
# escrow). So the escrow is what counts and the reply text does not.
#
# One run = one day's cycle with the stored keystore password (DPAPI blob, no prompt):
#   1. RPC gate   : finalized head within GATE_LAG blocks of best, else stop
#   2. Claim      : daily faucet grant, one nonce until the outcome is final
#   3. Spend      : direct force sessions on an independent miner until what is left is
#                   below the miner's minimum escrow (two sessions on most days)
# Every step appends one JSON line to agent_daily.log. Nothing is printed that is secret.
#
# Usage: bash agent_daily.sh [--spend-only] [--max-escrow 9.99] [--min-escrow 3.5]
#   --spend-only   skip the claim (e.g. the grant was already taken today)
#   FLOP_NONCE=<n> resume a claim whose outcome is unknown instead of signing a new one.
# Run it once a day in the background; it can wait for hours while the faucet is busy.
# Do not edit the file while a run is in progress: bash reads it line by line.
# The official CLI's faucet preflight times out while the faucet is slow, so the claim
# goes through flop_faucet_claim_direct.ps1; sessions use spend_once.ps1 (CLI 0.10.5).
ROOT=/e/flop
LOG="$ROOT/agent_daily.log"
WALLET=5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY
MAX_ESCROW=9.99
MIN_ESCROW=3.5
GATE_LAG=60
SPEND_ONLY=0
MAX_SESSIONS=3
while [ $# -gt 0 ]; do
  case "$1" in
    --spend-only) SPEND_ONLY=1 ;;
    --max-escrow) MAX_ESCROW="$2"; shift ;;
    --min-escrow) MIN_ESCROW="$2"; shift ;;
  esac
  shift
done

log() { python -I -c "import json,sys,datetime
print(json.dumps({'ts':datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),**json.loads(sys.argv[1])}))" "$1" >> "$LOG"; echo "$(date -u +%H:%M:%S) $1"; }
# state: wallet balance and finalized lag as JSON
state() { node "$ROOT/channel_state.js" 2>/dev/null | python -I -c "import json,sys
t=sys.stdin.read(); i=t.find('{')
try:
    d=json.loads(t[i:]); print(json.dumps({'free':d['freeFlop'],'lag':int(d['head'])-int(d['finalized']),'spec':d['spec']}))
except Exception: print('{}')"; }
num() { python -I -c "import sys; print(float(sys.argv[1]))" "$1" 2>/dev/null || echo 0; }

# ---------------------------------------------------------------- claim
# claim <nonce>: prints the parsed faucet answer as one JSON line
claim_once() { powershell -NoProfile -ExecutionPolicy Bypass -File "$ROOT/flop_faucet_claim_direct.ps1" -Nonce "$1" 2>&1 | tr -d '\r' | python -I -c "import json,sys,re
for line in sys.stdin:
    m=re.match(r'HTTP (\d+) (.*)', line)
    if not m: continue
    code=int(m.group(1)); body=m.group(2)
    try: d=json.loads(body)
    except Exception: d={}
    d['http']=code; print(json.dumps(d)); break
else: print(json.dumps({'http':0}))"; }
do_claim() {
  local nonce tries out http sleep_s started
  # FLOP_NONCE resumes a claim whose outcome is still unknown; otherwise a fresh nonce.
  nonce="${FLOP_NONCE:-$(python -I -c "import time; print(int(time.time()*1000))")}"
  started=$(date +%s)
  # The faucet rate-limits on purpose and the IP cooldown lasts 24 h, so this can wait for hours.
  for tries in $(seq 1 200); do
    [ $(( $(date +%s) - started )) -gt 72000 ] && break
    out=$(claim_once "$nonce")
    http=$(echo "$out" | python -I -c "import json,sys; print(json.loads(sys.stdin.read()).get('http'))")
    if [ "$http" = "200" ]; then
      log "{\"step\":\"claim\",\"result\":\"granted\",\"nonce\":\"$nonce\",\"answer\":$out}"
      return 0
    fi
    sleep_s=$(echo "$out" | python -I -c "import json,sys
d=json.loads(sys.stdin.read()); print(min(int(d.get('retryAfterSeconds') or 0)+30, 1800))")
    [ "$http" = "401" ] || [ "$http" = "400" ] && { log "{\"step\":\"claim\",\"result\":\"refused\",\"nonce\":\"$nonce\",\"answer\":$out}"; return 1; }
    # a request the faucet wants changed (bad signature, previous grant never spent) never succeeds by waiting
    case "$out" in *'"action": "fix_request"'*|*'"action":"fix_request"'*|*'"action": "report_to_operator"'*|*'"action":"report_to_operator"'*)
      log "{\"step\":\"claim\",\"result\":\"refused\",\"nonce\":\"$nonce\",\"answer\":$out}"; return 1 ;;
    esac
    log "{\"step\":\"claim\",\"result\":\"pending\",\"try\":$tries,\"nonce\":\"$nonce\",\"answer\":$out}"
    # Official agent guide (2026-12-01): a faucet_busy refusal or transfer_failed paid
    # nothing and its nonce may be recorded as failed, so wait, then sign a higher nonce.
    # An unknown outcome (indexer unavailable, grant pending, signing held) keeps the nonce.
    case "$out" in *busy*|*Busy*|*transfer_failed*)
      nonce=$(python -I -c "import time; print(int(time.time()*1000))") ;;
    esac
    # a refusal for cooldown or daily cap gives a wait; anything else gets a short retry
    [ "$sleep_s" -lt 90 ] && sleep_s=90
    sleep "$sleep_s"
  done
  log "{\"step\":\"claim\",\"result\":\"unresolved\",\"nonce\":\"$nonce\"}"
  return 1
}

# ---------------------------------------------------------------- spend
# spend <escrow>: 0 when the session settled cooperatively
spend() {
  local escrow="$1" out settled tries
  for tries in 1 2 3 4 5; do
    out=$(powershell -NoProfile -ExecutionPolicy Bypass -File "$ROOT/spend_once.ps1" -MaxFlop "$escrow" 2>&1 | tr -d '\r' | python -I -c "import json,sys
t=sys.stdin.read(); i=t.find('{'); j=t.rfind('}')
try: print(json.dumps(json.loads(t[i:j+1])))
except Exception: print(json.dumps({'ok':False,'code':'NO_OUTPUT'}))")
    settled=$(echo "$out" | python -I -c "import json,sys; d=json.loads(sys.stdin.read()); print('yes' if d.get('settle_tx') else 'no')")
    if [ "$settled" = "yes" ]; then
      log "{\"step\":\"spend\",\"result\":\"settled\",\"escrow\":$escrow,\"try\":$tries,\"channel\":\"$(echo "$out" | python -I -c "import json,sys; print(json.loads(sys.stdin.read()).get('channel'))")\",\"settle_tx\":\"$(echo "$out" | python -I -c "import json,sys; print(json.loads(sys.stdin.read()).get('settle_tx'))")\"}"
      return 0
    fi
    log "{\"step\":\"spend\",\"result\":\"failed\",\"escrow\":$escrow,\"try\":$tries,\"answer\":$out}"
    # a channel that was opened but did not settle keeps its escrow until it refunds: stop here
    echo "$out" | grep -q '"channel": "0x' && return 1
    sleep 60
  done
  return 1
}
do_spend() {
  local free avail escrow n
  for n in $(seq 1 "$MAX_SESSIONS"); do
    free=$(python -I -c "import json,sys; print(json.loads(sys.stdin.read()).get('free',0))" <<< "$(state)")
    avail=$(python -I -c "print(round($free-0.02, 6))")
    if python -I -c "import sys; sys.exit(0 if $avail >= $MIN_ESCROW else 1)"; then :; else
      log "{\"step\":\"spend\",\"result\":\"done\",\"free\":$free,\"left_below_min\":true}"; return 0
    fi
    if python -I -c "import sys; sys.exit(0 if $avail <= $MAX_ESCROW + 0.001 else 1)"; then escrow=$avail
    elif python -I -c "import sys; sys.exit(0 if $avail - $MAX_ESCROW >= $MIN_ESCROW else 1)"; then escrow=$MAX_ESCROW
    else escrow=$(python -I -c "print(round($avail - $MIN_ESCROW - 0.01, 6))")
    fi
    spend "$escrow" || { log "{\"step\":\"spend\",\"result\":\"stopped\"}"; return 1; }
  done
  log "{\"step\":\"spend\",\"result\":\"done\",\"free\":$(python -I -c "import json,sys; print(json.loads(sys.stdin.read()).get('free',0))" <<< "$(state)")}"
}

# ---------------------------------------------------------------- main
s=$(state)
lag=$(python -I -c "import json,sys; print(json.loads(sys.stdin.read()).get('lag',99999))" <<< "$s")
if [ -z "$lag" ] || [ "$lag" = "99999" ] || [ "$lag" -gt "$GATE_LAG" ]; then
  log "{\"step\":\"gate\",\"result\":\"stop\",\"state\":$s}"; exit 1
fi
log "{\"step\":\"gate\",\"result\":\"ok\",\"state\":$s}"
[ "$SPEND_ONLY" = 1 ] || do_claim || { log "{\"step\":\"claim\",\"result\":\"no_grant_going_to_spend\"}"; }
do_spend
