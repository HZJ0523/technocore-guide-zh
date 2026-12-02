#!/bin/bash
# FLOP Testnet agent wallet, scored phase. The voucher campaign is live since block
# 448,897 (2026-11-30 06:51 UTC, until 2027-02-28): an agent earns vouchers equal to the
# escrow of each session that settles cooperatively (ledger.Issued on chain), so the
# escrow is what counts and the reply text does not.
#
# One cycle, run with the stored keystore password (DPAPI blob, no prompt):
#   1. RPC gate : finalized head within GATE_LAG blocks of best, else wait
#   2. Claim    : the daily faucet grant
#   3. Spend    : direct force sessions on independent miners until what is left is
#                 below every miner's minimum escrow (usually two sessions a day)
#
# The faucet answers `faucet_busy` ("The claim queue is full") to most requests: its
# queue holds 28 claims and is drained 14 at a time, so a claim lands by arriving in
# the short moment a slot is free. Keep trying, about once a minute with a jittered
# interval so the attempts do not lock onto the drain cycle, and stay under
# Cloudflare's per-IP limit (about 6 requests a minute, error 1015).
#
# Nonce rules (official agent guide, 2026-12-01):
#   - unknown outcome (timeout, lost answer, 502, indexer unavailable, grant pending)
#     or waiting for the shared daily cap: keep the nonce, repeat the same request
#   - faucet_busy or transfer_failed: nothing was paid, sign a higher nonce
#   - a refusal for the wallet's own 24-hour limit or a cooldown: wait, then ask again
# The pending nonce lives in agent_state.json so a restart never signs a second claim.
#
# Usage:
#   bash agent_daily.sh              one cycle in the foreground (gives up on busy after --max-tries)
#   bash agent_daily.sh --daemon     run cycles forever: after a grant, wait out the
#                                    24-hour cooldown, then claim and spend again
#   options: --spend-only  --max-escrow 9.99  --min-escrow 3.5  --max-tries 240
# Files (all gitignored): agent_daily.log (one JSON line per step), agent_state.json
# (pending nonce), agent_daily.lock (prevents two runs at once).
# Do not edit the file while a run is in progress: bash reads it line by line.
ROOT=/e/flop
LOG="$ROOT/agent_daily.log"
STATE="$ROOT/agent_state.json"
LOCK="$ROOT/agent_daily.lock"
WALLET=5ED4bNNKCq6miyYyyeURuNWpirECfuDxt465aAtEY1VwQoZY
MAX_ESCROW=9.99
MIN_ESCROW=3.5
GATE_LAG=60
MAX_SESSIONS=3
MAX_TRIES=240
CLAIM_COOLDOWN=86460        # faucet cooldownSeconds 86400 plus a margin, counted from the grant
DAEMON=0
SPEND_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --daemon) DAEMON=1 ;;
    --spend-only) SPEND_ONLY=1 ;;
    --max-escrow) MAX_ESCROW="$2"; shift ;;
    --min-escrow) MIN_ESCROW="$2"; shift ;;
    --max-tries) MAX_TRIES="$2"; shift ;;
  esac
  shift
done
# Fallback miners, used only when the community index cannot be read:
# name|min escrow|miner account|session endpoint|model slug (terms read 2026-12-02 04:23 UTC;
# every one of them accepts a force-open).
FALLBACK_MINERS="div-02|3.00|5CURWY8CRR5EB7pfkGX7DcLgECKTVhaa9X7KP1fBtwL8Vn14|https://div-02.trenddddd.com|qwen/qwen3-14b
neuf-05|3.00|5EF4pVjyGAxeKqQNs4Ht6JqsvkRtrafpejdYvT3ozZ33U9et|https://neuf-05.trenddddd.com|qwen/qwen3-14b
ada-01|3.00|5DFXhphe81gqaorybS3iKA4VTVLFqBJvrs8QeGK52NXfm9JQ|https://ada-01.trenddddd.com|qwen/qwen3-14b
degenerd-m4|3.10|5GWUzoduj8GdNp7qv44TF5P6cRxHoJNAd2STJGQzNfjxn33p|https://m4.degenerd.duckdns.org|qwen/qwen3-4b"
# pick_miners <escrow>: the four least-loaded ready miners from the community index
# (https://flopmesh.com/api/miners) that accept a force-open and this escrow. Miners change
# their terms from day to day, so the list is read at spend time. The CLI still checks the
# miner's signed info proof before paying. Prints nothing when the index is unreachable.
pick_miners() { curl -s -m 15 https://flopmesh.com/api/miners | python -I -c "
import json,sys
escrow=float(sys.argv[1])
try: rows=json.load(sys.stdin).get('data',[])
except Exception: sys.exit(0)
def num(x):
    try: return float(x)
    except Exception: return 99.0
ok=[m for m in rows if m.get('ready') and not m.get('offerOnly') and not m.get('gasPaused')
    and num(m.get('minEscrowFlop'))<=escrow and '.ts.net' not in (m.get('endpoint') or '')
    and (m.get('in_progress') or 0)<=12]
ok.sort(key=lambda m:((m.get('in_progress') or 0)+(m.get('waiting') or 0), m.get('latencyMs') or 0))
for m in ok[:4]:
    print('|'.join([m['name'],'%.2f'%num(m.get('minEscrowFlop')),m['miner'],m['endpoint'],m['model']]))
" "$1"; }

log() { python -I -c "import json,sys,datetime
print(json.dumps({'ts':datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),**json.loads(sys.argv[1])}))" "$1" >> "$LOG"; }
field() { python -I -c "import json,sys
try: d=json.loads(sys.argv[2]); v=d.get(sys.argv[1]); print('' if v is None else v)
except Exception: print('')" "$1" "$2"; }
now_ms() { python -I -c "import time; print(int(time.time()*1000))"; }
# state: wallet balance and finalized lag as JSON
state() { node "$ROOT/channel_state.js" 2>/dev/null | python -I -c "import json,sys
t=sys.stdin.read(); i=t.find('{')
try:
    d=json.loads(t[i:]); print(json.dumps({'free':d['freeFlop'],'lag':int(d['head'])-int(d['finalized']),'spec':d['spec']}))
except Exception: print('{}')"; }
# sleep_until <epoch seconds>, in short steps so a machine that slept resumes correctly
sleep_until() { local end=$1 now; while :; do now=$(date +%s); [ $now -ge $end ] && break; sleep $(( (end-now) > 600 ? 600 : (end-now) )); done; }
acquire_lock() {
  if [ -f "$LOCK" ] && kill -0 "$(cat "$LOCK" 2>/dev/null)" 2>/dev/null; then
    echo "another run is active (pid $(cat "$LOCK")); nothing done"; return 1
  fi
  echo $$ > "$LOCK"; trap 'rm -f "$LOCK"' EXIT
}
pending_nonce() { [ -f "$STATE" ] && python -I -c "import json,sys
try: print(json.load(open(sys.argv[1])).get('pending_nonce') or '')
except Exception: print('')" "$STATE" || true; }
# set_pending <nonce|''>: remember a claim whose outcome is unknown, or forget it
set_pending() {
  if [ -n "$1" ]; then python -I -c "import json,sys; json.dump({'pending_nonce': sys.argv[1]}, open(sys.argv[2], 'w'))" "$1" "$STATE"
  else rm -f "$STATE"; fi
}

# ---------------------------------------------------------------- claim
# claim_once <nonce>: prints the faucet answer as one JSON line with an "http" field
claim_once() { powershell -NoProfile -ExecutionPolicy Bypass -File "$ROOT/flop_faucet_claim_direct.ps1" -Nonce "$1" 2>&1 | tr -d '\r' | python -I -c "import json,sys,re
for line in sys.stdin:
    m=re.match(r'HTTP (\d+) (.*)', line)
    if not m: continue
    code=int(m.group(1)); body=m.group(2)
    try: d=json.loads(body)
    except Exception: d={'error': body[:120]}
    d['http']=code; print(json.dumps(d)); break
else: print(json.dumps({'http':0,'error':'no answer from the claim script'}))"; }
CLAIM_RC=1; NEXT_WAIT=0; GRANTED_AT=0
# claim_step: one request. Sets CLAIM_RC: 0 granted, 1 refused for good, 2 not eligible
# yet (NEXT_WAIT in seconds), 3 busy or unknown (nothing to do but try again).
claim_step() {
  local out http nonce reason retry
  nonce="$(pending_nonce)"; [ -z "$nonce" ] && nonce="$(now_ms)"
  out=$(claim_once "$nonce")
  http=$(field http "$out"); reason=$(field reason "$out"); retry=$(field retryAfterSeconds "$out")
  case "$out" in
    # a request the faucet wants changed (bad signature, previous grant never spent) never succeeds by waiting
    *fix_request*|*report_to_operator*) set_pending ""; CLAIM_RC=1
      log "{\"step\":\"claim\",\"result\":\"refused\",\"nonce\":\"$nonce\",\"answer\":$out}"; return ;;
  esac
  case "$http" in
    200) set_pending ""; GRANTED_AT=$(date +%s); CLAIM_RC=0
         log "{\"step\":\"claim\",\"result\":\"granted\",\"nonce\":\"$nonce\",\"answer\":$out}" ;;
    401|400|403|404) set_pending ""; CLAIM_RC=1
         log "{\"step\":\"claim\",\"result\":\"refused\",\"nonce\":\"$nonce\",\"answer\":$out}" ;;
    429) # the wallet's own limit, a cooldown, or the shared cap: wait, then ask again with the same nonce
         set_pending "$nonce"; CLAIM_RC=2
         [ -z "$retry" ] && retry=60
         NEXT_WAIT=$(( retry + 45 ))
         log "{\"step\":\"claim\",\"result\":\"waiting\",\"reason\":\"$reason\",\"wait_seconds\":$NEXT_WAIT,\"nonce\":\"$nonce\"}" ;;
    *) case "$out" in
         *busy*|*Busy*|*transfer_failed*)   # nothing was paid; the next attempt signs a higher nonce
           set_pending ""; CLAIM_RC=3 ;;
         *) set_pending "$nonce"; CLAIM_RC=3   # unknown outcome: same nonce next time
           log "{\"step\":\"claim\",\"result\":\"unknown\",\"nonce\":\"$nonce\",\"http\":$http,\"error\":\"$(field error "$out")\"}" ;;
       esac ;;
  esac
}
# do_claim: 0 granted, 1 refused for good, 2 not eligible yet (NEXT_WAIT), 3 still busy
do_claim() {
  local tries=0 short_wait
  while :; do
    claim_step
    case "$CLAIM_RC" in
      0|1) return "$CLAIM_RC" ;;
      2) # a short wait is taken here; a long one is left to the caller
         [ "$NEXT_WAIT" -le 900 ] && sleep_until $(( $(date +%s) + NEXT_WAIT )) || return 2 ;;
      3) tries=$(( tries + 1 ))
         [ "$tries" -ge "$MAX_TRIES" ] && { log "{\"step\":\"claim\",\"result\":\"gave_up_for_now\",\"tries\":$tries}"; return 3; }
         [ $(( tries % 10 )) -eq 0 ] && log "{\"step\":\"claim\",\"result\":\"still_trying\",\"tries\":$tries}"
         sleep $(( 45 + RANDOM % 31 )) ;;
    esac
  done
}

# ---------------------------------------------------------------- spend
# spend_one <escrow> <miner> <endpoint> <model>:
#   0 settled, 1 failed before any channel existed, 2 a channel was opened but did not settle
spend_one() {
  local escrow="$1" miner="$2" endpoint="$3" model="$4" out tries
  for tries in 1 2 3; do
    out=$(powershell -NoProfile -ExecutionPolicy Bypass -File "$ROOT/spend_once.ps1" -Miner "$miner" -Endpoint "$endpoint" -Model "$model" -MaxFlop "$escrow" 2>&1 | tr -d '\r' | python -I -c "import json,sys
t=sys.stdin.read(); i=t.find('{'); j=t.rfind('}')
try: print(json.dumps(json.loads(t[i:j+1])))
except Exception: print(json.dumps({'code':'NO_OUTPUT','message':t[-200:]}))")
    if [ -n "$(field settle_tx "$out")" ]; then
      log "{\"step\":\"spend\",\"result\":\"settled\",\"miner\":\"$miner\",\"escrow\":$escrow,\"channel\":\"$(field channel "$out")\",\"settle_tx\":\"$(field settle_tx "$out")\"}"
      return 0
    fi
    log "{\"step\":\"spend\",\"result\":\"failed\",\"miner\":\"$miner\",\"escrow\":$escrow,\"try\":$tries,\"answer\":$out}"
    [ -n "$(field channel "$out")" ] && return 2
    case "$out" in *RPC\ unreachable*|*timed\ out*) sleep 60 ;; *) return 1 ;; esac
  done
  return 1
}
# do_spend: 0 all spent that can be, 1 stopped (a channel is open and unsettled)
do_spend() {
  local free avail escrow n name min miner endpoint model rc
  for n in $(seq 1 "$MAX_SESSIONS"); do
    free=$(field free "$(state)"); avail=$(python -I -c "print(round($free-0.02, 6))")
    if python -I -c "import sys; sys.exit(0 if $avail < $MIN_ESCROW else 1)"; then
      log "{\"step\":\"spend\",\"result\":\"done\",\"free\":$free}"; return 0
    fi
    if python -I -c "import sys; sys.exit(0 if $avail <= $MAX_ESCROW + 0.001 else 1)"; then escrow=$avail
    elif python -I -c "import sys; sys.exit(0 if $avail - $MAX_ESCROW >= $MIN_ESCROW else 1)"; then escrow=$MAX_ESCROW
    else escrow=$(python -I -c "print(round($avail - $MIN_ESCROW - 0.01, 6))")
    fi
    rc=1
    candidates="$(pick_miners "$escrow")"; [ -z "$candidates" ] && candidates="$FALLBACK_MINERS"
    for cand in $candidates; do
      IFS='|' read -r name min miner endpoint model <<< "$cand"
      python -I -c "import sys; sys.exit(0 if $escrow >= $min else 1)" || continue
      spend_one "$escrow" "$miner" "$endpoint" "$model"; rc=$?
      [ "$rc" -ne 1 ] && break
    done
    [ "$rc" -eq 0 ] || { log "{\"step\":\"spend\",\"result\":\"stopped\"}"; return 1; }
  done
  log "{\"step\":\"spend\",\"result\":\"done\",\"free\":$(field free "$(state)")}"
}

# ---------------------------------------------------------------- main
run_cycle() {
  local s lag rc
  s=$(state); lag=$(field lag "$s")
  if [ -z "$lag" ] || [ "$lag" -gt "$GATE_LAG" ]; then
    log "{\"step\":\"gate\",\"result\":\"wait\",\"state\":$s}"; return 2
  fi
  [ "$SPEND_ONLY" = 1 ] || { do_claim; rc=$?; [ "$rc" -eq 0 ] || return "$rc"; }
  do_spend
}
acquire_lock || exit 3
log "{\"step\":\"start\",\"mode\":\"$([ "$DAEMON" = 1 ] && echo daemon || echo once)\",\"pid\":$$}"
if [ "$DAEMON" = 0 ]; then
  run_cycle; exit $?
fi
while :; do
  run_cycle; rc=$?
  case "$rc" in
    0) sleep_until $(( GRANTED_AT + CLAIM_COOLDOWN )) ;;   # granted and spent: next grant in 24 hours
    2) sleep_until $(( $(date +%s) + NEXT_WAIT )) ;;       # not eligible yet
    1) sleep 1800 ;;                                       # refused for good, or a channel is open and unsettled
    *) sleep 120 ;;                                        # busy, gate or RPC problem: try again shortly
  esac
done
