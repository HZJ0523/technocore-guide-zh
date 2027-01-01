#!/bin/bash
# FLOP Testnet agent wallet, scored phase. The voucher campaign is live since block
# 448,897 (2026-11-30 06:51 UTC, until 2027-02-28): an agent earns vouchers equal to the
# escrow of each session that settles cooperatively (ledger.Issued on chain), so the
# escrow is what counts and the reply text does not.
#
# One cycle, run with the stored keystore password (DPAPI blob, no prompt):
#   1. RPC gate : finalized head within GATE_LAG blocks of best, else wait
#   2. Claim    : the daily faucet grant, asked for only when the balance it would give
#                 could carry a session and its recovery at the current transaction
#                 fees (skipped while an earlier grant is unspent)
#   3. Spend    : direct force sessions on independent miners until what is left is
#                 below MIN_ESCROW (one session per 10-FLOP grant, as large as the
#                 transaction fees leave room for)
#
# The faucet answers `faucet_busy` ("The claim queue is full") to most requests: its
# queue holds 28 claims and is drained 14 at a time, so a claim lands by arriving in
# the short moment a slot is free. Each request has the same small chance, so the odds
# per day grow with the number of requests: about 320 refusals in a row at one request
# every 60 to 97 seconds (2026-12-01 and 12-02), then a grant within seven minutes at
# about three a minute (2026-12-02 06:31 UTC). The pace has a ceiling: about 25 claims
# within ten minutes from one IP drew an hour of 429 answers without a reason code on
# 2026-12-02, while one claim a minute never did. So the daemon asks about one and a
# half times a minute, with a jittered interval so the attempts do not lock onto the
# drain cycle, and drops to one a minute for the rest of its run after the first such
# answer. The faucet's own answer to `faucet_busy` is `Retry-After: 1`.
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
#   option:  --spend-only      spend what the wallet holds and do not claim
# Files (all gitignored): agent_daily.log (one JSON line per step), agent_state.json
# (pending nonce), agent_granted_at (epoch seconds of the last grant),
# agent_channels.txt (channels whose recovery the CLI could not finish, or that a killed
# run left open and sweep_open found at the next start),
# agent_recovered.txt (channels this daemon has already timed out once),
# agent_daily.lock (prevents two runs at once).
# Do not edit the file while a run is in progress: bash reads it line by line.
ROOT=/e/flop
LOG="$ROOT/agent_daily.log"
STATE="$ROOT/agent_state.json"
LOCK="$ROOT/agent_daily.lock"
GRANTED="$ROOT/agent_granted_at"
CHANNELS="$ROOT/agent_channels.txt"
RECOVERED="$ROOT/agent_recovered.txt"
# The largest session the planner opens, and the size the grant that follows is tied to:
# the faucet paid 19.0 after a session of 9.99 on 2026-12-11 and again on 2026-12-19,
# about twice the settled escrow, although its formula is not published. 9.99 was one
# grant of ten in a single session. It is 19.99 from the evening of 2026-12-19 with the
# wallet owner's consent, to measure what a session of that size is paid. The fees of a
# session that is not served do not depend on the escrow (2.26 FLOP at 100x); if the next
# grant turns out not to be about twice the escrow, the session has cost about 1.9 against
# the 8 that 9.99 gained. The grant was 39.0 (2026-12-20 09:26 UTC), and the same rule read
# on two public accounts: a grant is twice the escrow settled since the previous grant, up to
# what is left of 100 in the previous 24 hours and at least 10, in whole FLOP. A cycle
# therefore gains about the smaller of its settled spend and 50, less the fees, and anything
# settled beyond 50 in one cycle is spent for nothing. So the ceiling is 50 from the
# afternoon of 2026-12-20 with the wallet owner's consent, and fee_room keeps it to what the
# balance can carry. The fees of a session do not depend on its escrow; what does grow with
# it is the amount locked while the session runs, and for some twenty minutes when the miner
# does not serve and the channel has to be timed out.
# From 2027-01-01 the ceiling is 5,000, on the wallet owner's standing word that day to
# follow the recommendations without asking. The faucet's rolling 24-hour cap for an agent
# rose from 100 to 10,000 after the reading of 30 December 2026 01:38 UTC and by that of
# 31 December 08:05 UTC (its /limits: rolling24HourCapFlop; refillSpendMultiplier is still
# 2), so a grant is the double of the escrow settled since the previous grant, up to what is
# left of 10,000 in the previous 24 hours, and a cycle gains its settled spend up to 5,000.
# Our own grants confirm the doubling up to 99 (49.999999 was paid 99 on 30 December); the
# first session above that size shows whether it holds further up. fee_room keeps the
# session to what the balance can carry after its fees and two tips, so the large session is
# the whole wallet less those: what is locked while it runs is the whole wallet, and for
# about twenty minutes longer when the miner does not serve and the channel has to be timed
# out. The fees of a session that is not served do not depend on the escrow.
MAX_ESCROW=5000
# Since 2026-12-09 a voucher is min(escrow, G_n x 2e-8 FLOP): the escrow is only a cap, and
# what earns is the compute a session buys. Several small sessions therefore earn more than
# one large one, because every session's G_n adds up. 1.3 FLOP is the smallest published
# minimum escrow with candidates on 2026-12-10 (two flopmesh machines at 1.28), so one
# grant opens about nine of them; when no miner takes that size the planner falls back to
# MAX_ESCROW instead of waiting.
PREFERRED_ESCROW=1.3
# The smallest session worth opening. 3.5 FLOP was the lowest escrow miners took until
# 2026-12-03. That day three miners of one operator (m2/m8/m9.138-201-203-184.sslip.io)
# refused 6.5-FLOP opens with 503 busy "try again in a few minutes, or open with 9 FLOP
# or more", and each refusal cost a fee on the open plus one on the refund (0.08 to 0.30
# FLOP, and 22 minutes while the open expired). The official announcement of a higher
# minimum session size was taken as the source, and the floor went to 9.0 on 2026-12-04.
# That generalised from miners which had published no minimum escrow: on 2026-12-06, of
# 198 miners that had settled within the hour, 160 published one and only 8 were at 9 or
# above (63 at 4.5). pick_miners.py now counts an unpublished minimum as 9.0, and the
# floor is back at 3.5 because a session below 9 is the way out of a failed one: after a
# session that was opened and never served, a wallet left with about 9.6 FLOP could not
# pass the fee gate at 9.0, and would never have earned the settled payment the faucet
# requires for the next grant.
MIN_ESCROW=3.5
# fee_room also refuses while the fee of an open and the fee of a recovery together cost
# more than this (about 100 times the base multiplier on 2026-12-05 and 2026-12-06). At
# that level one failed session costs about 2.5 FLOP and two in a row leave too little
# to open another; the 90 readings of 2026-12-05 were between 95 and 836 times.
# Since 2026-12-07 it is the level any balance may pay, not a ceiling for all: above it a
# session is opened when the room it leaves is at least MIN_ESCROW plus FEE_SAFETY times
# MAX_FEES, so that a session which is opened and never served still leaves a 3.5-FLOP
# session at these fees. One grant on a 2.18-FLOP wallet can then pay up to about 4.3
# FLOP in fees (about 190 times). The ceiling refused 15 of the 217 readings of
# 2026-12-05 09:55 to 2026-12-07 02:12 UTC that had that room while one passed it, among
# them 2026-12-05 23:05 to 23:26 UTC (fees 2.65 to 3.18, room 8.19 to 8.85) and
# 2026-12-06 01:30 UTC (fees 3.69, room 7.55).
MAX_FEES=2.6
# The chain's fee multiplier the daemon opens a session under. The official SDK refuses above
# 50x from runtime 1014049 ("direct session open refused: chain fee multiplier 51.37x exceeds
# ceiling 50x"; the runtime caps the multiplier at 100x) and the CLI passes no override, so 50
# is the most any client will do. The daemon stops at 5: an open costs about 0.0113 FLOP per
# unit of the multiplier (0.5645 at 50x through an offer on 2026-12-12), an open the chain
# refuses has already cost that, and a settled one-shot session earns about 0.015 FLOP of
# voucher under the formula of 2026-12-09. On 2026-12-12 between 20:06 and 21:52 UTC four
# opens were refused (three times MinerCapacityFullyReserved, once OfferNonceUsed) for 1.91
# FLOP in fees, and not one session settled. At 5 a refused open costs about 0.06.
MAX_MULTIPLIER=5
# Opens the chain refused during the last 24 hours, each of them paid in full. At this many
# the daemon opens nothing until the oldest one leaves the window (a refused_limit line,
# then another look in thirty minutes). Eight cost about 0.4 FLOP at the ceiling of 5: on
# 2026-12-13 06:47 and 06:48 UTC two opens through an offer were refused with
# OfferNonceUsed in two minutes (0.0966 FLOP), because a miner's one free offer is taken
# by another agent before this open lands; the three of 2026-12-12 20:06 to 21:47 UTC
# were still inside the window, five in all.
MAX_REFUSED=8
# A channel that was opened, never settled and whose recovery the CLI could not finish is
# timed out by the daemon once the head is this many blocks past the end of its lifetime
# (openedAt + maxDuration; 60 blocks are about two minutes). The read and the inclusion of
# the timeout are at least two blocks apart, and the chain keeps the fee of a timeout that
# arrives before the channel has expired.
RECOVER_MARGIN=60
# Above MAX_MULTIPLIER and up to this level one session a day is opened while the next
# grant is blocked (refill_blocked). The faucet pays a refill only after a session has
# settled since the last grant, a cooperative close pays the miner the whole escrow, and
# the grant that follows was worth about twice the escrow (19 FLOP after 9.99 on
# 2026-12-11): one settled session is therefore worth fees of this size. On a cooperative
# close the miner submits the settlement and the agent pays the open only (0.009 FLOP per
# unit of the multiplier: the wallet's own transactions on the reader backend are the
# opens and the timeouts, no settle). A miner that does not serve costs the open and the
# refund, 0.0226 per unit: 1.13 FLOP at this level, against about 8.5 gained when the
# session settles (19 FLOP after 9.99 on 2026-12-11, less the open fee). The miners of the
# list settled 72 to 77 percent of their channels on 2026-12-18 and 2026-12-19
# (trackingport), so the try pays for itself from about one settlement in eight. The
# ceiling of 5 was set against the 0.015 of voucher a session mints, which is not what
# the session is opened for. This level was 20 on 2026-12-18, when the multiplier had a
# daily low of 15 to 21x; it was the SDK's own from the morning of 2026-12-19 (fee-guard.js,
# 50x, which the CLI does not override), so nothing above it was signed at all: from
# 2026-12-18 04:17 to 2026-12-19 02:27 UTC the multiplier stayed between 72 and 100x (105
# readings, one every fifteen minutes) and nothing could be opened. From the evening of
# 2026-12-19 it is the runtime's own cap of 100x: the local copy of the SDK was raised from
# its 50x (the note in fee-guard.js says so; a reinstall of the CLI puts the 50x back) with
# the wallet owner's consent, because the multiplier sat at the cap at three of the four
# daily checks before that and the CLI opened nothing for eight days. At 100x a miner that
# does not serve costs 2.26 FLOP and a settlement gains about 8.1 (19 less 9.99 and the
# open fee of 0.9), so the try pays for itself from about one settlement in five. The
# session is the one that settled eleven times by 2026-12-10 (9.99, force-opened, the short
# prompt: see spend_one), with one try a day whatever comes of it.
FALLBACK_MULTIPLIER=100
# The sessions opened above the fee ceiling that cost money (a fallback_paid line each,
# see do_spend) since the last settled session. Once there are this many, the one session a
# day is not opened again until a session settles: at 100x three failed tries cost 6.78
# FLOP of the 16.997 of 2026-12-19, and the wallet has to keep enough to open a session
# when the multiplier is low again. A try that signed nothing leaves the balance as it was
# and does not count.
FALLBACK_MAX_PAID=3
# The tip the agent's own transactions carry, in FLOP, and the lifetime they are signed for,
# in blocks (2026-12-27, with the wallet owner's consent). Since 2026-12-25 every signed
# extrinsic in the finalized blocks carries a tip: 1,685 of 1,685 in the 15 blocks read at
# 12:44 UTC that day, the lowest 0.044 on a forceOpen and 0.0692 on a timeout
# (flop-labs/network#4398, #4567). The official SDK signs without one, so the opens of
# 2026-12-25 either expired in the pool or, once, landed after the CLI had given them up
# (channel 0xf80ae94d: its escrow stayed in pendingAck for two days). A tip past a small
# amount buys no more priority (#4361), and among those at the top the pool takes the
# transaction that expires first (#4422): on 2026-12-27 opens valid for 32 blocks had
# waited a median of 5 to 15 blocks and those valid for 64 a median of 37 to 48, longer
# than the 120 s the CLI waits for an inclusion. A tip is paid on top of the fee whatever
# the fee multiplier: fee_room holds back two, one for the open and one for the recovery.
# The session gets the tip through FLOP_LOCAL_TIP, read by a local change in the SDK's
# transaction-signer.js (a reinstall of the CLI removes it; the self-test runs that module
# and looks for it).
# From 2027-01-01 the tip is 0.40, on the wallet owner's standing word that day to follow
# the recommendations without asking. After the runtime moved to 1014062 the blocks filled
# again and the tips rose: in 25 finalized blocks that day forceOpen carried 0.25 at the
# tenth percentile and 0.36 at the median (0.85 at most), and timeout 0.11, 0.12 and 0.61;
# the daemon's own timeout with 0.12 was not included within 180 s at 12:19:24 UTC, and the
# same call with 0.30 landed in 42 s. A transaction signed for 32 blocks has about 67
# seconds, so a tip below the market is not retried: it expires. 0.40 is above the median
# of the opens. The tips of the latest blocks are read every day with their percentiles
# (block_tips.js): the lowest one read 0.055 that day while the median was 0.36, and the
# timeouts carry more than the opens (see RECOVER_TIP).
TIP_FLOP=0.40
TIP_ERA=32
# Tip of the two calls that close a channel the CLI left open, timeout and expireForceOpen
# (2027-01-01). They share the pool with the timeouts of the whole network, and those carry
# more than the opens: in 15 finalized blocks read at 14:13 UTC that day the tips of timeout
# were 0.20 at the tenth percentile, 0.84 at the twenty-fifth, 0.87 at the median and 0.99 at
# the seventy-fifth (0.11, 0.12, 0.61 and 0.98 in 25 blocks at 12:xx UTC), against 0.25, 0.25,
# 0.36 and 0.48 for forceOpen. The daemon's timeout with a tip of 0.12 was not included
# within 180 s at 12:19:24 UTC, and the channel stayed open until it was closed by hand
# with 0.30. A channel is tried once, and since the ceiling rose to 5,000 the escrow of the
# one session a day is the whole wallet, so the recovery is tipped above three quarters of
# the timeouts of both readings. The open keeps TIP_FLOP.
RECOVER_TIP=1.00
# Seconds for which the CLI tries a read of the chain again when it throws, through a local
# change in the SDK's direct-session-chain.js (FLOP_LOCAL_READ_RETRY; a reinstall of the CLI
# removes it; the self-test runs that module and looks for it). On 31 December 2026 and
# 1 January 2027 the one paid session a day ended the same way: an unclassified error in the
# session and a recovery that stopped at its first read. Every read of a session throws at
# once while the RPC's socket is down, the public RPC's socket dropped once in 24 minutes on
# 1 January 2027 and was back three seconds later, and the SDK tries no read twice. 180
# seconds leave room for a longer drop and are shorter than the lifetime of a channel (1,200
# blocks, about 42 minutes). Only reads are tried again: a transaction is submitted once, as
# before.
READ_RETRY=180
# FLOP held back when deciding whether an earlier grant is still unspent (spendable). It
# was the fee reserve until 2026-12-05: 0.10 covered the 0.02 to 0.075 fees seen through
# 2026-12-03; after runtime 1014047 the forceOpen fee was 0.5365 (2026-12-04 07:47 UTC,
# TransactionFeePaid), so 0.60. On 2026-12-05 the fee multiplier moved between 119 and
# 780 times its base within minutes and no fixed number was safe any more, so the room
# a session needs is priced from the chain instead (fee_room).
RESERVE=0.60
# A session is opened only when the balance also covers this many times the fees of its
# open and of its recovery. The multiplier moved by about 50 percent within 40 seconds
# on 2026-12-05, so 1 covers the road from signature to block only just and 1.5 left no
# room for a session from one grant unless fees were near the day's lowest; 1.25 admits a
# session from 10 FLOP at a multiplier near 100 and a full one near 50 (the 58 of
# 2026-12-04 07:47 UTC). After a failed open the rest still pays 1.25 recoveries.
FEE_SAFETY=1.25
GATE_LAG=60
MAX_SESSIONS=10
MAX_TRIES=240
BUSY_MIN=28                 # seconds before the next claim after faucet_busy, plus 0 to 6
SLOW_BUSY_MIN=55            # the same after a limiter in front of the faucet refused us
CLAIM_COOLDOWN=86460        # faucet cooldownSeconds 86400 plus a margin, counted from the grant
DAEMON=0
SPEND_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --daemon) DAEMON=1 ;;
    --spend-only) SPEND_ONLY=1 ;;
  esac
  shift
done

log() { python -I -c "import json,sys,datetime
print(json.dumps({'ts':datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),**json.loads(sys.argv[1])}))" "$1" >> "$LOG"; }
# field <key> <json>: one value of a JSON line, with dots for nested keys ("a.b.c");
# a missing key or a value that is null prints an empty line
field() { python -I -c "import json,sys
try:
    d=json.loads(sys.argv[2])
    for k in sys.argv[1].split('.'): d=d[k]
    print('' if d is None else d if isinstance(d,(str,int,float)) else json.dumps(d))
except Exception: print('')" "$1" "$2"; }
# cli_json: the answer of the official CLI, read from everything it printed, as one JSON
# line. The CLI prints one pretty-printed object, and the chain library's logger prints its
# own lines to the same stream before or after it, braces included. The answer is the last
# object that starts a line and parses; text without one is reported as NO_OUTPUT with its
# tail (2026-12-27, 14:05 UTC: a line with a brace came first, the first brace to the last
# was read as the answer, and the channel the CLI named was not remembered).
# Since 2027-01-01 the chain library's logger lines (API-WS, RPC-CORE) that came with the
# output are printed as a second line, {"rpc_log": [...]}, when there are any: the last six
# distinct ones, each without its timestamp and cut to 160 characters. On that day two
# sessions failed with an unclassified error and a recovery that stopped at its first read,
# and the only record of what the RPC did was in these lines, which were thrown away.
# spend_one writes them next to its own line; the answer on the first line is unchanged.
cli_json() { python -I -c "import json,re,sys
t=sys.stdin.read()
starts=[m.start() for m in re.finditer(r'(?m)^\{', t)][-6:]
ends=[m.start() for m in re.finditer(r'\}', t)][-6:]
obj=None
for j in reversed(ends):
    for i in reversed(starts):
        if i<j:
            try: o=json.loads(t[i:j+1])
            except Exception: continue
            if isinstance(o,dict): obj=o; break
    if obj is not None: break
line=json.dumps(obj) if obj is not None else json.dumps({'code':'NO_OUTPUT','message':t[-600:]})
rpc=[]
for m in re.finditer(r'(?m)^[ \t]*(?:\d{4}-\d\d-\d\d[ T]\d\d:\d\d:\d\d[ \t]+)?((?:API-WS|RPC-[A-Z]+):.*)$', t):
    s=' '.join(m.group(1).split())[:160]
    if s not in rpc: rpc.append(s)
if rpc: line+='\n'+json.dumps({'rpc_log': rpc[-6:]})
sys.stdout.buffer.write((line+'\n').encode())"; }
now_ms() { python -I -c "import time; print(int(time.time()*1000))"; }
# state: wallet balance, finalized lag, the chain's fee multiplier and the fees of an open
# and of a recovery, as JSON; {} when the RPC does not answer
state() { node "$ROOT/channel_state.js" --quick 2>/dev/null | python -I -c "import json,sys
t=sys.stdin.read(); i=t.find('{')
try:
    d=json.loads(t[i:]); print(json.dumps({'free':d['freeFlop'],'lag':int(d['head'])-int(d['finalized']),'spec':d['spec'],'openFee':d['forceOpenFee'],'recoverFee':d['timeoutFee'],'mult':d['feeMultiplier']}))
except Exception: print('{}')"; }
# spendable <free balance>: MIN_ESCROW is left once the reserve is held back
spendable() { python -I -c "import sys; sys.exit(0 if float(sys.argv[1]) - $RESERVE >= $MIN_ESCROW else 1)" "${1:-0}"; }
# fee_room <free balance> <fee of an open> <fee of a recovery>: prints the largest escrow
# this balance can carry and exits 0; exits 1 when that is below MIN_ESCROW or when the
# two fees together cost more than MAX_FEES. The balance must still be able to pay the
# recovery of a session that is never served: with fees at 300 to 780 times their base on
# 2026-12-05, agents whose grant went whole into the escrow could not pay the timeout and
# their channels stayed locked (flop-labs/network#2793, #2856, #2867). Missing fees count
# as unaffordable. Since 2026-12-07 fees above MAX_FEES pass when the room is at least
# MIN_ESCROW plus FEE_SAFETY times MAX_FEES (see MAX_FEES). Since 2026-12-27 the tips
# are held back with the fees, one for the open (TIP_FLOP) and one for the recovery
# (RECOVER_TIP since 2027-01-01); the ceiling is still read on the fees alone.
fee_room() { python -I -c "import sys
free, opening, recovery = float(sys.argv[1]), float(sys.argv[2]), float(sys.argv[3])
fees = opening + recovery
room = free - 0.01 - $FEE_SAFETY * (fees + $TIP_FLOP + $RECOVER_TIP)
floor = $MIN_ESCROW if fees <= $MAX_FEES else $MIN_ESCROW + $FEE_SAFETY * $MAX_FEES
print('%.6f' % room)
sys.exit(0 if room >= floor else 1)" "${1:-0}" "${2:-1e9}" "${3:-1e9}"; }
# claim_room <state>: fee_room for the claim that is about to be asked for, counted on the
# balance plus one grant. It is a function of its own so that the self-test can run it: the
# first version of this gate (2026-12-05) added the grant in an inline snippet that lacked
# "import sys", failed silently into the hidden window, and refused every claim, including
# the 00:38 UTC one on 2026-12-06 that had room for a session.
claim_room() { fee_room "$(python -I -c "import sys; print(float(sys.argv[1]) + 10)" "$(field free "$1")")" "$(field openFee "$1")" "$(field recoverFee "$1")"; }
# granted: epoch seconds of the last grant, 0 when there was none
granted() { local t; t=$(cat "$GRANTED" 2>/dev/null); case "$t" in ''|*[!0-9]*) t=0 ;; esac; echo "$t"; }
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
CLAIM_RC=1; NEXT_WAIT=0
# grant_paid <faucet answer>: prints the transaction hash when the answer is a grant the
# faucet has paid (a 0x hash of 64 hex digits, the shape the official SDK requires too), and
# nothing when the request was only taken into the claim queue. The faucet serves agent
# claims asynchronously since 2026-12-09 05:48 UTC (/chain says asyncClaims, /limits has
# agent.queue): an accepted request is paid when its turn comes, and the same nonce asked
# again returns that request until it is included. Until then the grant is not spendable.
grant_paid() { echo "$1" | grep -oE '"txHash": ?"0x[0-9a-fA-F]{64}"'; }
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
    200) if [ -n "$(grant_paid "$out")" ]; then set_pending ""; date +%s > "$GRANTED"; CLAIM_RC=0
           log "{\"step\":\"claim\",\"result\":\"granted\",\"nonce\":\"$nonce\",\"answer\":$out}"
         else # taken into the claim queue, not paid yet: wait, then ask again with the same nonce
           set_pending "$nonce"; CLAIM_RC=2
           [ -z "$retry" ] && retry=60
           NEXT_WAIT=$(( retry + 45 ))
           log "{\"step\":\"claim\",\"result\":\"pending\",\"nonce\":\"$nonce\",\"wait_seconds\":$NEXT_WAIT,\"answer\":$out}" ; fi ;;
    202) # accepted for later payment: the same request is asked again after the wait
         set_pending "$nonce"; CLAIM_RC=2
         [ -z "$retry" ] && retry=60
         NEXT_WAIT=$(( retry + 45 ))
         log "{\"step\":\"claim\",\"result\":\"pending\",\"nonce\":\"$nonce\",\"wait_seconds\":$NEXT_WAIT,\"http\":202,\"answer\":$out}" ;;
    401|400|403|404) set_pending ""; CLAIM_RC=1
         log "{\"step\":\"claim\",\"result\":\"refused\",\"nonce\":\"$nonce\",\"answer\":$out}" ;;
    429) if [ "$reason" = "address_cooldown" ]; then
           # "Address funded recently": the grant has been paid, so this is the grant, not a
           # wait. On 2026-12-10 07:22 UTC the wallet already held 12.18 FLOP while the
           # daemon took this answer for a 24-hour wait and would have left the grant unspent
           # for a day, and then asked again with a fresh nonce all day.
           set_pending ""; date +%s > "$GRANTED"; CLAIM_RC=0
           log "{\"step\":\"claim\",\"result\":\"granted\",\"nonce\":\"$nonce\",\"answer\":$out}"
         else # the wallet's own limit, a cooldown, or the shared cap: wait, then ask again with the same nonce
           set_pending "$nonce"; CLAIM_RC=2
           [ -z "$retry" ] && retry=60
           NEXT_WAIT=$(( retry + 45 ))
           # no reason code: not the faucet but a limiter in front of it, so ask more slowly from now on
           [ -z "$reason" ] && BUSY_MIN=$SLOW_BUSY_MIN
           log "{\"step\":\"claim\",\"result\":\"waiting\",\"reason\":\"$reason\",\"wait_seconds\":$NEXT_WAIT,\"nonce\":\"$nonce\",\"answer\":$out}"
         fi ;;
    *) case "$reason" in
         # The faucet could not serve the claim at all: signing_held while it cannot see the
         # chain (2026-12-20 04:40 UTC onward), indexer_unavailable while its claim indexer is
         # not ready (08:12 UTC the same day). Nothing was reserved, so the same request is
         # asked again, after the wait the faucet names instead of every half minute. A busy
         # queue answers retry_later as well and is not one of these: there the nonce may be
         # recorded as failed, so the next attempt signs a higher one (Agent Guide).
         signing_held|indexer_unavailable)
           set_pending "$nonce"; CLAIM_RC=2
           [ -z "$retry" ] && retry=60
           NEXT_WAIT=$(( retry + 45 ))
           log "{\"step\":\"claim\",\"result\":\"retry_later\",\"reason\":\"$reason\",\"wait_seconds\":$NEXT_WAIT,\"nonce\":\"$nonce\"}" ;;
         *) case "$out" in
              *busy*|*Busy*|*transfer_failed*)   # nothing was paid; the next attempt signs a higher nonce
                set_pending ""; CLAIM_RC=3 ;;
              *) set_pending "$nonce"; CLAIM_RC=3   # unknown outcome: same nonce next time
                log "{\"step\":\"claim\",\"result\":\"unknown\",\"nonce\":\"$nonce\",\"http\":$http,\"answer\":$out}" ;;
            esac ;;
       esac ;;
  esac
}
# do_claim [<state>]: 0 granted, 1 refused for good, 2 not eligible yet (NEXT_WAIT), 3 still
# busy. The state read before the first request names the balance a grant has to raise.
do_claim() {
  local tries=0 base
  base=$(field free "${1:-}")
  while :; do
    claim_step
    case "$CLAIM_RC" in
      0|1) return "$CLAIM_RC" ;;
      2) # a short wait is taken here; a long one is left to the caller
         [ "$NEXT_WAIT" -le 900 ] && sleep_until $(( $(date +%s) + NEXT_WAIT )) || return 2 ;;
      3) tries=$(( tries + 1 ))
         [ "$tries" -ge "$MAX_TRIES" ] && { log "{\"step\":\"claim\",\"result\":\"gave_up_for_now\",\"tries\":$tries}"; return 3; }
         if [ $(( tries % 10 )) -eq 0 ]; then
           log "{\"step\":\"claim\",\"result\":\"still_trying\",\"tries\":$tries}"
           # A grant can arrive (asynchronously) while the queue still answers busy. On
           # 2026-12-11 07:50 UTC 19 FLOP landed and the daemon kept asking a busy queue
           # instead of spending them. The claim has landed when the balance has risen since
           # the asking began, not when it is spendable: on 2026-12-19 04:16 UTC 6.16 FLOP
           # were left of the grant of 2026-12-11 after a session of 9.99, which is
           # spendable, and the old check took ten busy answers for a grant and would have
           # held the next claim back for a day.
           local free; free=$(field free "$(state)")
           if [ -n "$free" ] && [ -n "$base" ] \
             && python -I -c "import sys; sys.exit(0 if float(sys.argv[1]) - float(sys.argv[2]) >= 0.5 else 1)" "$free" "$base"; then
             set_pending ""; date +%s > "$GRANTED"
             log "{\"step\":\"claim\",\"result\":\"granted\",\"via\":\"balance\",\"free\":$free}"
             return 0
           fi
         fi
         sleep $(( BUSY_MIN + RANDOM % 7 )) ;;
    esac
  done
}

# ---------------------------------------------------------------- spend
# pick_miners <escrow>: the independent miners worth this escrow, best first, as
# name|minimum escrow|miner account|session endpoint|model|force (see pick_miners.py:
# miners that are acknowledging and settling sessions now, with their current terms).
# Miners change their terms and their health from hour to hour (minimum escrows of
# 3.0 to 9.5 FLOP were seen on 2026-12-02), so the list is read at spend time. The CLI
# still checks the miner's signed terms before paying. Prints nothing when no miner
# qualifies or no index can be read.
# SKIP: miners whose channel had to be recovered in this run; they are not tried again
SKIP=""
pick_miners() { python -I "$ROOT/pick_miners.py" "$1" "$SKIP" 2>/dev/null; }
# fit_candidates <candidates> <lines of miner_capacity.js>: the candidates whose miner has
# room for one more channel, those with the larger channel rate first. Every open reserves
# capacity on the miner and one the chain refuses (MinerCapacityFullyReserved) has already
# cost its full fee: on 2026-12-12 the daemon paid 1.51 FLOP for three, each to a miner whose
# reservations filled its capacity. The channel rate is also what the chain credits work
# against (G_n <= rate x blocks since the open), and the miners at about 4,500 timed out on
# 33 to 48 percent of their sessions that day against 22 to 28 for those at 15,000 and more.
# The order follows the rate itself and no fixed line: the operators lowered the rates overnight
# (20,605 to 6,868 on m57 between 2026-12-12 21:59 and 2026-12-13 06:08 UTC), and a line at
# 15,000 then ordered nobody.
# Prints NONE when the read answered and no miner has room, and exits 3 when the read gave
# no line for any miner (the RPC did not answer); with_capacity then keeps the list as it is.
fit_candidates() { python -I -X utf8 -c "import json,sys
fits=set(); rates={}; answered=False
for line in sys.argv[2].splitlines():
    try: d=json.loads(line)
    except Exception: continue
    if not isinstance(d,dict) or 'fits' not in d: continue
    answered=True
    if d['fits'] is True:
        fits.add(d.get('miner'))
        try: rates[d.get('miner')]=int(d.get('rate'))
        except Exception: pass
if not answered: raise SystemExit(3)
rows=[r for r in sys.argv[1].splitlines() if len(r.split('|'))>2 and r.split('|')[2] in fits]
rows.sort(key=lambda r: rates.get(r.split('|')[2],0), reverse=True)
# bytes, not print: a Windows text stream would end each line with a carriage return
sys.stdout.buffer.write((('\n'.join(rows)) if rows else 'NONE').encode()+b'\n')" "$1" "$2"; }
# with_capacity <candidates>: fit_candidates on what the chain holds at the finalized head
with_capacity() {
  local read kept
  read=$(node "$ROOT/miner_capacity.js" $(echo "$1" | cut -d'|' -f3) 2>/dev/null | tr -d '\r') || { echo "$1"; return 0; }
  kept=$(fit_candidates "$1" "$read") || { echo "$1"; return 0; }
  [ "$kept" != NONE ] || kept=
  echo "$kept"
}
# live_channels <output of channel_lookup.js with ids>: prints the ids of the channels that
# are still open, then the number of channels the output describes, then (2026-12-21) the
# ids of those the chain holds as closed
live_channels() { python -I -c "import json,sys
live=[]; closed=[]; seen=0
for line in sys.stdin:
    if not line.startswith('channel '): continue
    seen+=1
    head, _, body=line[8:].partition(' ')
    if 'not on chain' in body: continue
    try: d=json.loads(body)
    except Exception: live.append(head); continue
    state=d.get('state'); state=next(iter(state),'') if isinstance(state,dict) else str(state)
    if state!='closed': live.append(head)
    else: closed.append(head)
# written as bytes: a Windows text stream would end each line with a carriage return, and
# the ids are written back to the list and compared with what was asked for
sys.stdout.buffer.write((' '.join(live)+'\n'+str(seen)+'\n'+' '.join(closed)+'\n').encode())"; }
# describe_channels <channel id>...: live_channels on what the chain holds for these ids
describe_channels() { node "$ROOT/channel_lookup.js" "$@" 2>/dev/null | live_channels; }
# unresolved_channels: 0 no channel of this daemon is waiting for a recovery, 1 one is
# still open, 2 the RPC did not describe every channel (then nothing is known). spend_one
# writes the id of a channel whose recovery the CLI could not finish to agent_channels.txt;
# the chain then says whether it is still open (the id stays and no second channel is
# opened) or closed (the id is dropped). A channel still open past the end of its lifetime
# is timed out first (recover_expired). The reader backend is not asked here: on
# 2026-12-12 it answered 503 for at least one of ten transaction details in most reads, and
# a check that waits for it holds the balance back for as long as the backend does. It
# still lists what a killed run may have left behind (channel_lookup.js --open, daily check).
unresolved_channels() {
  local out live seen closed
  [ -s "$CHANNELS" ] || return 0
  # a line of the list is the id, and for a channel the CLI named the free balance next to it
  out=$(describe_channels $(cut -d' ' -f1 "$CHANNELS" | tr '\n' ' '))
  live=$(echo "$out" | sed -n 1p); seen=$(echo "$out" | sed -n 2p); closed=$(echo "$out" | sed -n 3p)
  # a channel the RPC did not describe is not known to be closed
  [ "$seen" = "$(wc -l < "$CHANNELS")" ] || return 2
  # A channel the chain holds as closed is recorded when it settled after the CLI lost it,
  # and taken out of the list. A balance that cannot be read leaves the list as it is.
  if [ -n "$closed" ]; then settled_unseen "$closed" || return 2; fi
  # A timeout was sent: the chain is read again, so that a channel it closed does not hold
  # spending back until the next cycle (thirty minutes).
  if [ -n "$live" ] && recover_expired $live; then sleep 30; unresolved_channels; return $?; fi
  [ -n "$live" ] || { rm -f "$CHANNELS"; return 0; }
  list_channels keep $live
  log "{\"step\":\"spend\",\"result\":\"channel_open\",\"channels\":\"$live\"}"
  return 1
}
# list_channels <keep|drop> <ids>: rewrites the list, keeping or dropping the lines whose
# id is among those given, balance included
list_channels() {
  local mode="$1" id rest kept=; shift
  while read -r id rest; do
    case " $* " in
      *" $id "*) [ "$mode" = keep ] && kept+="$id${rest:+ $rest}"$'\n' ;;
      *) [ "$mode" = drop ] && kept+="$id${rest:+ $rest}"$'\n' ;;
    esac
  done < "$CHANNELS"
  printf '%s' "$kept" > "$CHANNELS"
}
# settled_unseen <ids the chain holds as closed>: records the settlement of a channel the CLI
# lost while it waited for it (2026-12-21, 05:39 UTC: RECONCILIATION_UNKNOWN, and the miner
# settled 2 min 46 s later), so that it counts as settled and not as a paid try. The free
# balance was written next to the id when the CLI named the channel, the escrow already gone
# from the wallet: a closed channel whose balance has not moved since was paid out, one that
# got its escrow back was refunded. An id without a balance (sweep_open) is only forgotten.
# The ids are taken out of the list. 1 when a balance is to be read and it cannot be: then
# the list is left as it is. A channel the daemon has recovered (its id is in
# agent_recovered.txt) got its escrow back and is only forgotten: at a low multiplier the
# fees and tips of its open and of its recovery stay within 0.5 FLOP, and its balance alone
# would read as a settlement (2026-12-27).
settled_unseen() {
  local now id free
  grep -q -E '^0x[0-9a-fA-F]+ [0-9]' "$CHANNELS" 2>/dev/null || { list_channels drop "$@"; return 0; }
  now=$(field free "$(state)"); [ -n "$now" ] || return 1
  while read -r id free; do
    case " $* " in *" $id "*) ;; *) continue ;; esac
    if [ -n "${free:-}" ] && ! grep -qxF "$id" "$RECOVERED" 2>/dev/null \
      && python -I -c "import sys; sys.exit(0 if abs(float(sys.argv[1]) - float(sys.argv[2])) < 0.5 else 1)" "$free" "$now"; then
      log "{\"step\":\"spend\",\"result\":\"settled\",\"channel\":\"$id\",\"free\":\"$now\",\"recorded_free\":\"$free\",\"note\":\"seen on chain after the CLI lost it\"}"
    fi
  done < "$CHANNELS"
  list_channels drop "$@"
}
# channel_on_chain <channel id>: 0 held by the chain, 1 known not to be, 2 the RPC did
# not answer (then nothing is known)
channel_on_chain() {
  local line
  line=$(node "$ROOT/channel_lookup.js" "$1" 2>/dev/null | grep '^channel ')
  case "$line" in ''|*'error'*) return 2 ;; *'not on chain') return 1 ;; esac
  return 0
}
# expired_channel <channel id>: the last block of the channel's lifetime, its escrow in FLOP
# and the call that closes it, when the channel is open, has no work locked and the head is
# at least RECOVER_MARGIN blocks past that block; nothing otherwise (closed, still within its
# lifetime, work delivered, a read that did not answer). channel_lookup.js prints the head
# it read and the chain's record of the channel: state, openedAt, sla.maxDuration,
# lockedComputeConsumed and escrow. A channel the miner acknowledged ends with openedAt +
# maxDuration and is closed by timeout. A force-open the miner never acknowledged is in
# pendingAck until its ackDeadline and is closed by expireForceOpen (2026-12-25: channel
# 0xf80ae94d, landed after the CLI had given it up, stayed there for two days).
expired_channel() {
  node "$ROOT/channel_lookup.js" "$1" 2>/dev/null | python -I -c "import json,sys
head = None
for line in sys.stdin:
    if line.startswith('head '):
        head = int(line.split()[1])
    elif line.startswith('channel '):
        try:
            c = json.loads(line.split(' ', 2)[2])
            state = c.get('state')
            if isinstance(state, dict): state = next(iter(state), None)
            if int(c.get('lockedComputeConsumed') or 0) != 0: break
            if state == 'pendingAck':
                deadline = int(c['state']['pendingAck']['ackDeadline']); call = 'expireForceOpen'
            elif state == 'open':
                deadline = int(c['openedAt']) + int(c['sla']['maxDuration']); call = 'timeout'
            else: break
            escrow = str(c.get('escrow') or '0')
            escrow = int(escrow, 16) if escrow.startswith('0x') else int(escrow.split()[0])
            if head is not None and head - $RECOVER_MARGIN >= deadline: print(deadline, escrow / 1e18, call)
        except Exception: pass
"
}
# recover_expired <channel ids>: sends the timeout for every channel that expired without
# a settle, and exits 0 when at least one was sent. The CLI times out its own channel
# after a failed session; when that recovery fails too (2026-12-11 0x4d1e45fe, 2026-12-17
# 0x533ba8d3: 1.3 FLOP stayed locked until the timeout was sent by hand), the channel sat
# in agent_channels.txt and the daemon opened nothing else. Each channel is timed out once:
# its id goes to agent_recovered.txt before the call, so a timeout the chain refused is not
# repeated, and a channel still open afterwards is left to be looked at by hand. Under
# MAX_MULTIPLIER the timeout is always sent. Above it only for an escrow of at least three
# times the fee of the timeout (2026-12-19), because a large escrow that waits for a low
# multiplier is the whole balance locked while the multiplier stays high for days: 9.99 is
# recovered at 0.68 of fee at 50x, 1.3 at 0.023 is not (1.36 against 1.3 at 100x). A
# multiplier or a fee that was not read counts as too high.
# Since 2026-12-27 the call is the one expired_channel names, timeout or expireForceOpen,
# and it carries a tip and is signed for TIP_ERA blocks: TIP_FLOP until 2027-01-01 and
# RECOVER_TIP since (see RECOVER_TIP). An untipped
# expireForceOpen was not included within 180 s that day, and the same call with the tip
# was included at once.
# A channel whose open landed after the CLI had given it up was closed here for the first
# time on 2026-12-27 14:43 UTC (0xf9b8ee38: opened 74 s after the second submission, the CLI
# gave up 13 minutes later without a readable answer, do_spend saw the balance moved and
# logged fallback_paid). The first version of this function took the three fields with
# ${line% * } twice, which strips only the last word and leaves "deadline escrow" in the
# deadline: the log line was not valid JSON, log() wrote nothing (its stderr goes to the
# hidden console), and the recovery itself went unrecorded. The fields are read with read(1)
# now. A try that do_spend took back as free (fallback_unused) because the balance had not
# moved yet, and whose open landed afterwards, is counted as a paid try when the daemon
# closes its channel: fallback_unpaid looks at the last of fallback_try, fallback_paid,
# fallback_unused and settled in the log.
recover_expired() {
  local id line deadline escrow call mult fee answer sent=0 s
  s=$(state); mult=$(field mult "$s"); fee=$(field recoverFee "$s"); [ -n "$mult" ] || return 1
  for id in "$@"; do
    grep -qxF "$id" "$RECOVERED" 2>/dev/null && continue
    line=$(expired_channel "$id"); [ -n "$line" ] || continue
    read -r deadline escrow call <<< "$line"
    [ -n "$call" ] && [ -n "$escrow" ] && [ -n "$deadline" ] || continue
    if ! python -I -c "import sys
multiplier = float(sys.argv[1])
sys.exit(0 if multiplier <= $MAX_MULTIPLIER else (0 if float(sys.argv[2]) >= 3 * float(sys.argv[3]) else 1))" "$mult" "$escrow" "$fee"; then
      log "{\"step\":\"recover\",\"result\":\"fee_high\",\"channel\":\"$id\",\"call\":\"$call\",\"multiplier\":$mult}"
      continue
    fi
    echo "$id" >> "$RECOVERED"
    answer=$(FLOP_TIP=$RECOVER_TIP FLOP_ERA=$TIP_ERA powershell -NoProfile -ExecutionPolicy Bypass -File "$ROOT/channel_recover.ps1" -Call "$call" -ChannelId "$id" 2>&1 | tr -d '\r' | grep -m1 '"ok"' | python -I -c "import json,sys
try: print(json.dumps({k: v for k, v in json.load(sys.stdin).items() if k in ('ok', 'code', 'at', 'txHash', 'message')}))
except Exception: print('{\"code\": \"NO_OUTPUT\"}')")
    log "{\"step\":\"recover\",\"channel\":\"$id\",\"call\":\"$call\",\"deadline\":$deadline,\"escrow\":$escrow,\"multiplier\":$mult,\"tip\":$RECOVER_TIP,\"answer\":${answer:-null}}"
    case "$answer" in
      *'"ok": true'*)
        sent=1
        if fallback_unpaid; then
          log "{\"step\":\"spend\",\"result\":\"fallback_paid\",\"channel\":\"$id\",\"note\":\"its open landed after the CLI gave it up; the daemon closed it\"}"
        fi ;;
    esac
  done
  [ "$sent" = 1 ]
}
# fallback_unpaid: 0 when the last of fallback_try, fallback_paid, fallback_unused and
# settled in the log is a try taken back as free (fallback_unused) — a channel closed by
# recover_expired then belongs to that try and it was a paid one after all (2026-12-27);
# 1 otherwise or when the log cannot be read.
fallback_unpaid() { python -I -X utf8 -c "import json,sys
last=''
try:
    for line in open(sys.argv[1],encoding='utf-8',errors='replace'):
        try: d=json.loads(line)
        except Exception: continue
        r=d.get('result')
        if r in ('fallback_try','fallback_paid','fallback_unused','settled'): last=r
except OSError: pass
sys.exit(0 if last=='fallback_unused' else 1)" "$LOG" 2>/dev/null; }
# remember_channel <id> [free balance]: an unresolved channel id is kept once in the list
# until unresolved_channels has read the chain for it. With a balance the line is "id free"
# (2026-12-21): settled_unseen reads it back.
remember_channel() { grep -q -E "^$1( |\$)" "$CHANNELS" 2>/dev/null || { [ -n "${2:-}" ] && echo "$1 $2" || echo "$1"; } >> "$CHANNELS"; }
# sweep_open: a run that was killed in the middle of a session leaves a channel that is in
# no list, because spend_one names the channel only once the CLI has answered (2026-12-03:
# 6.35 FLOP stayed locked for a day; 2026-12-11: 1.3 FLOP for 26 hours). At start the
# reader backend is asked for the wallet's opens that are not closed on chain, and each id
# goes into the list, where unresolved_channels reads the chain for it and times it out
# once it has expired. A backend that does not answer leaves the list as it is.
sweep_open() {
  local id
  node "$ROOT/channel_lookup.js" --open 2>/dev/null | awk '$1 == "open" && $2 ~ /^0x[0-9a-fA-F]{64}$/ { print $2 }' | while read -r id; do remember_channel "$id"; done
}
# spend_one <escrow> <miner> <endpoint> <model> <force|offer>:
#   0 settled, 1 failed before any channel existed and another miner can be tried,
#   2 a channel may be open and unresolved, 3 a channel was opened, never served and
#   recovered (the escrow is back): the miner is not to be trusted in this run
# The public RPC drops connections and sometimes answers with an incomplete registry
# (2026-12-02: "model must resolve to one verified registry identity" for the same
# miner and model that resolved a minute later), so those answers are retried on the
# same miner before it is given up.
# A sixth argument "short" sends the short prompt ("Reply with exactly: OK", 32 tokens)
# instead of long_prompt.txt. It is the configuration that settled eleven times by
# 2026-12-10; no session with the long prompt has settled yet, so the one session a day
# above the fee ceiling (2026-12-19) is opened with it: its purpose is the grant that a
# settlement unlocks, and the voucher of either prompt is negligible next to that.
spend_one() {
  local escrow="$1" miner="$2" endpoint="$3" model="$4" via="$5" out tries outcome look short= raw rpc
  [ "${6:-}" = short ] && short=-ShortPrompt
  for tries in 1 2 3; do
    # every transaction of the session carries the tip and the short lifetime of TIP_FLOP,
    # read by the SDK's transaction-signer.js (2026-12-27)
    raw=$(FLOP_LOCAL_TIP=$TIP_FLOP FLOP_LOCAL_ERA=$TIP_ERA FLOP_LOCAL_READ_RETRY=$READ_RETRY powershell -NoProfile -ExecutionPolicy Bypass -File "$ROOT/spend_once.ps1" -Miner "$miner" -Endpoint "$endpoint" -Model "$model" -MaxFlop "$escrow" -Via "$via" $short 2>&1 | tr -d '\r' | cli_json)
    # The first line is the CLI's answer, as before; the second holds the chain library's
    # logger lines (cli_json, 2027-01-01) and is only written to the log, as "rpc_log"
    # inside the line: what the RPC did during a session that failed is otherwise not recorded.
    out=$(echo "$raw" | sed -n 1p); rpc=$(echo "$raw" | sed -n 2p); rpc=${rpc#\{}; rpc=${rpc%\}}
    if [ -n "$(field settle_tx "$out")" ]; then
      log "{\"step\":\"spend\",\"result\":\"settled\",\"miner\":\"$miner\",\"via\":\"$via\",\"escrow\":$escrow,\"channel\":\"$(field channel "$out")\",\"settle_tx\":\"$(field settle_tx "$out")\"${rpc:+,$rpc}}"
      return 0
    fi
    log "{\"step\":\"spend\",\"result\":\"failed\",\"miner\":\"$miner\",\"via\":\"$via\",\"escrow\":$escrow,\"try\":$tries,\"answer\":$out${rpc:+,$rpc}}"
    # The chain refused the open because the miner had no room, and the fee is gone: the
    # miner is not asked again in this run.
    case "$out" in *MinerCapacityFullyReserved*) SKIP="$SKIP $miner" ;; esac
    if [ -n "$(field channel "$out")" ]; then
      outcome=$(field diagnostics.recovery.outcome "$out")
      if [ "$outcome" = confirmed ]; then return 3; fi
      # The recovery did not finish: remember the channel until the chain says it is closed
      # (2026-12-11: channel 0x4d1e45fe stayed open with 1.3 FLOP for a day).
      remember_channel "$(field channel "$out")" "$(field free "$(state)")"
      # A force-open the miner never acknowledged expires on chain and the escrow comes
      # back; once the CLI confirms that, the miner is given up. "Open submission
      # outcome unknown" means the CLI lost the RPC before the answer arrived: on
      # 2026-12-02 both such opens had been refused on chain and only the fee was gone.
      # Anything else leaves the escrow locked, and opening more channels would lock more.
      case "$out" in *outcome\ unknown*)
        sleep 60; channel_on_chain "$(field channel "$out")"; look=$?
        # 1 = known not on chain: another miner can be tried; on chain or unknown: stop
        [ "$look" -eq 1 ] || return 2
        # The CLI says the same when it refused to sign at all. On 2026-12-13 four of
        # eight connections to the public RPC landed on a backend whose finalized head
        # was 46 minutes old, and the SDK answers such a head with "the RPC node's
        # finalized head is 2777.9 s old (limit 16 s, a quarter of the 64-block spend
        # era) ... Refusing to sign a spend". Nothing was signed, so nothing was paid
        # (nine such answers overnight, nonce and balance unchanged): the same miner is
        # asked again on a new connection. The id is in the list (above) in case the
        # transaction did go out and lands after this look; unresolved_channels reads
        # the chain for it before the next cycle spends anything.
        [ "$tries" -lt 3 ] && { sleep 60; continue; }
        return 1 ;;
      esac
      return 2
    fi
    # A miner with no free offer is asked again too (2026-12-13): the miners publish a few
    # signed offers every few minutes and other agents use them within seconds (m50 had
    # 4 free at 06:40:02 UTC and none at 06:40:52; the one it listed at 06:39 was used by
    # 06:38). Nothing is submitted for either answer, so the retry is free.
    case "$out" in *RPC\ unreachable*|*timed\ out*|*WebSocket\ is\ not\ connected*|*Failed\ WS\ Request*|*must\ resolve\ to\ one\ verified\ registry\ identity*|*no\ live\ signed\ offer*|*offer\ discovery\ HTTP\ 503*) sleep 60 ;; *) return 1 ;; esac
  done
  return 1
}
# refused_24h: the opens of the last 24 hours that were paid for and got no session, from
# the log: those the chain refused (MinerCapacityFullyReserved and OfferNonceUsed, each
# costs its fee) and those the miner never served, where the CLI recovered the channel
# (recovery outcome confirmed: the fee of the open and of the refund). The second kind is
# counted since 2026-12-18, when the large force-opened session comes first: a miner that
# does not acknowledge leaves the escrow waiting for its refund and costs both fees. An
# unreadable log counts as none.
refused_24h() { python -I -X utf8 -c "import datetime,json,sys
since=(datetime.datetime.now(datetime.timezone.utc)-datetime.timedelta(hours=24)).strftime('%Y-%m-%dT%H:%M:%SZ')
n=0
try:
    for line in open(sys.argv[1],encoding='utf-8',errors='replace'):
        try: d=json.loads(line)
        except Exception: continue
        if d.get('step')!='spend' or d.get('result')!='failed' or d.get('ts','')<since: continue
        answer=d.get('answer')
        if not isinstance(answer,dict): continue
        message=str(answer.get('message',''))
        recovery=(answer.get('diagnostics') or {}).get('recovery')
        if 'OfferNonceUsed' in message or 'MinerCapacityFullyReserved' in message: n+=1
        if isinstance(recovery,dict) and recovery.get('outcome')=='confirmed': n+=1
except OSError: pass
print(n)" "$LOG" 2>/dev/null || echo 0; }
# fallback_used: the sessions opened above the fee ceiling during the last 24 hours, from
# the log (a fallback_try line each, less a fallback_unused line for each try that left no
# channel and cost nothing, 2026-12-21). An unreadable log counts as none.
fallback_used() { python -I -X utf8 -c "import datetime,json,sys
since=(datetime.datetime.now(datetime.timezone.utc)-datetime.timedelta(hours=24)).strftime('%Y-%m-%dT%H:%M:%SZ')
n=0
try:
    for line in open(sys.argv[1],encoding='utf-8',errors='replace'):
        try: d=json.loads(line)
        except Exception: continue
        if d.get('ts','')<since: continue
        if d.get('result')=='fallback_try': n+=1
        if d.get('result')=='fallback_unused': n-=1
except OSError: pass
print(max(n,0))" "$LOG" 2>/dev/null || echo 0; }
# fallback_paid_count: the sessions opened above the fee ceiling since the last settled
# session that cost money (a fallback_paid line each, written by do_spend when the balance
# moved during the try), from the log. Every settled line starts the count afresh. An
# unreadable log counts as none.
fallback_paid_count() { python -I -X utf8 -c "import json,sys
n=0
try:
    for line in open(sys.argv[1],encoding='utf-8',errors='replace'):
        try: d=json.loads(line)
        except Exception: continue
        if d.get('step')!='spend': continue
        if d.get('result')=='settled': n=0
        if d.get('result')=='fallback_paid': n+=1
except OSError: pass
print(n)" "$LOG" 2>/dev/null || echo 0; }
# refill_blocked: 0 no session has settled since the last grant, so the faucet pays no
# refill yet (rolloverRequiresSpend, minimumRefillSpendFlop 0.425 of settled minerPaid
# since that grant), 1 one has. Without the time of the grant, or when the log cannot be
# read, it does not count as blocked.
refill_blocked() {
  local since; since=$(granted)
  case "$since" in ''|*[!0-9]*|0) return 1 ;; esac
  python -I -X utf8 -c "import datetime,json,sys
since=datetime.datetime.fromtimestamp(int(sys.argv[2]),datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
n=0
try:
    for line in open(sys.argv[1],encoding='utf-8',errors='replace'):
        try: d=json.loads(line)
        except Exception: continue
        if d.get('step')=='spend' and d.get('result')=='settled' and d.get('ts','')>=since: n+=1
except OSError: pass
print(n)" "$LOG" "$since" 2>/dev/null | grep -qx 0
}
# settled_after_grant: the time (epoch seconds) of the latest session settled since the
# last grant, when no grant came after it; nothing otherwise. run_cycle asks for the next
# grant as soon as it is set (2026-12-19): the faucet pays it for that settlement, and the
# claim used to wait until the balance could carry no session, which above the fee ceiling
# it can: 6 FLOP stayed in the wallet and the grant stayed unpaid until the multiplier
# fell.
settled_after_grant() {
  local since; since=$(granted)
  case "$since" in ''|*[!0-9]*|0) return 0 ;; esac
  python -I -X utf8 -c "import datetime,json,sys
last=0
try:
    for line in open(sys.argv[1],encoding='utf-8',errors='replace'):
        try: d=json.loads(line)
        except Exception: continue
        if d.get('step')=='spend' and d.get('result')=='settled':
            last=max(last, datetime.datetime.strptime(d['ts'],'%Y-%m-%dT%H:%M:%SZ').replace(tzinfo=datetime.timezone.utc).timestamp())
except OSError: pass
if last>int(sys.argv[2]): print(int(last))" "$LOG" "$since" 2>/dev/null
}
# plan_session: sizes the next session from the balance on chain and fills ESCROW and
# CANDIDATES. A session takes what the balance can carry once the fees of the open and of
# a recovery are held back (fee_room), up to one of two sizes: MIN_ESCROW or less waits,
# because pick_miners.py offers no miner for it (see MIN_ESCROW: miners that published no
# minimum escrow are only offered 9 and above). The half-split into two equal sessions was
# removed on 2026-12-04: a 6.6-FLOP half is now below the floor, and the session loop in
# do_spend already re-plans from the balance after each session.
# Which size is tried first (2026-12-18): while the next grant is blocked, the large one
# (MAX_ESCROW, a force-open on a miner that is settling sessions now), and the small one
# only when no miner takes that; otherwise the small one first and the large one when no
# miner takes that. From 2026-12-10 the small one came first and no session settled for
# eight days, although force-opens of 9.99 had settled eleven times by 2026-12-10: the
# offer path the small size takes was refused by snatched offers, full miners and a session
# that failed after the open (2026-12-17). The large session is also what the grant that
# follows is sized by; the small ones are kept for the vouchers, which count the compute of
# every session and so add up over many small ones.
# Returns 0 ready, 1 nothing left to spend, 2 RPC down, 3 no miner for this escrow,
# 4 the fees leave no room for a session or the multiplier is too high (a fee_high or a
# multiplier_high line is written), 5 every candidate's capacity is full (a miners_full
# line is written). FREE and FEES hold the balance and the fees read, FALLBACK is 1 when
# the session is the one a day that is opened above MAX_MULTIPLIER.
plan_session() {
  local s free room mult blocked first second paid
  ESCROW= CANDIDATES= FREE= FEES= FALLBACK= blocked= paid=
  s=$(state); free=$(field free "$s")
  [ -z "$free" ] && return 2
  mult=$(field mult "$s")
  [ -z "$mult" ] && return 2
  FREE=$free
  FEES="\"free\":$free,\"open_fee\":$(field openFee "$s"),\"recover_fee\":$(field recoverFee "$s")"
  spendable "$free" || return 1
  # logged here and not by the caller so that the two reasons for waiting can be told apart
  # in the log: multiplier_high opens nothing at any balance, fee_high depends on the balance
  if ! python -I -c "import sys; sys.exit(0 if float(sys.argv[1]) <= $MAX_MULTIPLIER else 1)" "$mult"; then
    # Above the ceiling: one session a day, only while the next grant is blocked and only up
    # to FALLBACK_MULTIPLIER, and not once FALLBACK_MAX_PAID of them have cost money
    # without a settlement since. do_spend opens no second miner for it (fallback_try).
    refill_blocked && blocked=1
    paid=$(fallback_paid_count)
    if [ -z "$blocked" ] || [ "$(fallback_used)" != 0 ] \
      || ! python -I -c "import sys; sys.exit(0 if float(sys.argv[1]) <= $FALLBACK_MULTIPLIER else 1)" "$mult" \
      || [ "${paid:-0}" -ge "$FALLBACK_MAX_PAID" ]; then
      log "{\"step\":\"spend\",\"result\":\"multiplier_high\",$FEES,\"multiplier\":$mult,\"fallback_paid\":${paid:-0}}"; return 4
    fi
    FALLBACK=1
  fi
  room=$(fee_room "$free" "$(field openFee "$s")" "$(field recoverFee "$s")") \
    || { log "{\"step\":\"spend\",\"result\":\"fee_high\",$FEES}"; return 4; }
  if [ -n "$FALLBACK" ] || refill_blocked; then first=$MAX_ESCROW; second=$PREFERRED_ESCROW
  else first=$PREFERRED_ESCROW; second=$MAX_ESCROW; fi
  ESCROW=$(python -I -c "import sys; print(round(min(float(sys.argv[1]), $first) - 0.000001, 6))" "$room")
  CANDIDATES=$(pick_miners "$ESCROW")
  # the one session a day above the ceiling is the large one or nothing
  if [ -z "$CANDIDATES" ] && [ -z "$FALLBACK" ] && python -I -c "import sys; sys.exit(0 if float(sys.argv[1]) > $second else 1)" "$room"; then
    ESCROW=$(python -I -c "import sys; print(round(min(float(sys.argv[1]), $second) - 0.000001, 6))" "$room")
    CANDIDATES=$(pick_miners "$ESCROW")
  fi
  [ -n "$CANDIDATES" ] || return 3
  CANDIDATES=$(with_capacity "$CANDIDATES")
  [ -n "$CANDIDATES" ] || { log "{\"step\":\"spend\",\"result\":\"miners_full\",\"escrow\":\"$ESCROW\"}"; return 5; }
  return 0
}
# do_spend: 0 all spent that can be, 1 stopped (no miner, or a channel may be open and
# unresolved), 2 RPC down (looked at again in two minutes), 4 stopped because the fees
# leave no room for a session or the multiplier is above MAX_MULTIPLIER (ten minutes)
do_spend() {
  local rc plan cand name min miner endpoint model via n fallback
  for n in $(seq 1 "$MAX_SESSIONS"); do
    plan_session; rc=$?
    case "$rc" in
      1) log "{\"step\":\"spend\",\"result\":\"done\",\"free\":\"$FREE\"}"; return 0 ;;
      # 2, not 1: on 2026-12-12 the public RPC answered one read and missed the next, and
      # a 19.8-FLOP balance waited half an hour for each missed read.
      2) log "{\"step\":\"spend\",\"result\":\"rpc_down\"}"; return 2 ;;
      3) log "{\"step\":\"spend\",\"result\":\"no_miner\",\"escrow\":\"$ESCROW\"}"; return 1 ;;
      # every miner picked is full (miners_full was written by plan_session): others may
      # have room later, so the list is read again in thirty minutes
      5) return 1 ;;
      # looked at again in ten minutes: the fee multiplier moves within minutes. The line
      # (fee_high or multiplier_high) was written by plan_session.
      4) return 4 ;;
    esac
    # A refused open has been paid in full. After MAX_REFUSED of them in 24 hours nothing
    # is opened until the oldest one leaves the window.
    local refused; refused=$(refused_24h)
    if [ "${refused:-0}" -ge "$MAX_REFUSED" ]; then
      log "{\"step\":\"spend\",\"result\":\"refused_limit\",\"refused_24h\":\"$refused\"}"
      return 1
    fi
    rc=1; fallback=$FALLBACK
    for cand in $CANDIDATES; do
      IFS='|' read -r name min miner endpoint model via <<< "$cand"
      python -I -c "import sys; sys.exit(0 if $ESCROW >= $min else 1)" || continue
      # The one session a day above the fee ceiling is counted before it is opened, and
      # no second miner is asked for it, whatever came of it.
      if [ -n "$fallback" ]; then
        log "{\"step\":\"spend\",\"result\":\"fallback_try\",\"escrow\":\"$ESCROW\",\"miner\":\"$miner\",\"via\":\"$via\"}"
        fallback=
        spend_one "$ESCROW" "$miner" "$endpoint" "$model" "$via" short; rc=$?
        # The try counts towards FALLBACK_MAX_PAID when it cost money, which is when the
        # balance moved while it ran: a try that signed nothing leaves the balance exactly
        # as it was, and a settled session has written its settled line, which starts the
        # count afresh. A balance that cannot be read counts as moved.
        if [ "$rc" -ne 0 ]; then
          local after; after=$(field free "$(state)")
          if [ -z "$after" ] || ! python -I -c "import sys; sys.exit(0 if abs(float(sys.argv[1]) - float(sys.argv[2])) < 1e-9 else 1)" "$FREE" "$after"; then
            log "{\"step\":\"spend\",\"result\":\"fallback_paid\",\"free\":\"${after:-NA}\"}"
          fi
        fi
        # A try that left no channel and cost nothing (answer 1, and the balance read and
        # unchanged) does not use up the day's single try: fallback_used takes it back, and
        # the next cycle may try again (2026-12-21: the public RPC refused 37 of 38
        # WebSocket connections, and such a try would have cost the day). The other answers
        # count as before.
        [ "$rc" -eq 1 ] && [ -n "$after" ] && python -I -c "import sys; sys.exit(0 if abs(float(sys.argv[1]) - float(sys.argv[2])) < 1e-9 else 1)" "$FREE" "$after" \
          && log "{\"step\":\"spend\",\"result\":\"fallback_unused\"}"
        [ "$rc" -eq 3 ] && { SKIP="$SKIP $miner"; rc=1; }
        break
      fi
      spend_one "$ESCROW" "$miner" "$endpoint" "$model" "$via"; rc=$?
      # A miner whose channel had to be recovered is left out of the next picks.
      [ "$rc" -eq 3 ] && { SKIP="$SKIP $miner"; rc=1; }
      [ "$rc" -ne 1 ] && break
      # A refused open costs its fee (0.02 to 0.075 FLOP on 2026-12-02, 0.54 on 2026-12-04),
      # so the next miner is offered an escrow sized from the balance as it is now.
      plan_session; plan=$?
      [ "$plan" -eq 0 ] || { [ "$plan" -eq 4 ] && rc=4; break; }
    done
    if [ "$rc" -ne 0 ]; then log "{\"step\":\"spend\",\"result\":\"stopped\"}"; [ "$rc" -eq 4 ] && return 4; return 1; fi
  done
  log "{\"step\":\"spend\",\"result\":\"done\",\"free\":\"$(field free "$(state)")\"}"
}

# ---------------------------------------------------------------- main
run_cycle() {
  local s lag rc
  NEXT_WAIT=0
  s=$(state); lag=$(field lag "$s")
  if [ -z "$lag" ] || [ "$lag" -gt "$GATE_LAG" ]; then
    log "{\"step\":\"gate\",\"result\":\"wait\",\"state\":$s}"; return 2
  fi
  # Within 24 hours of the last grant the faucet refuses this wallet, so spend only.
  # An earlier grant that was never spent comes first: it earns nothing while it sits,
  # and the faucet pays the next one only after this one has paid a miner. A session that
  # settled since the last grant has paid a miner, and then the grant is asked for at
  # once, whatever is left in the wallet (settled_after_grant, 2026-12-19).
  local settled; settled=$(settled_after_grant)
  if [ "$SPEND_ONLY" != 1 ] && [ $(( $(granted) + CLAIM_COOLDOWN )) -le "$(date +%s)" ] && { ! spendable "$(field free "$s")" || [ -n "$settled" ]; }; then
    # The grant is asked for only when the balance it would give can carry a session and
    # its recovery: at a high fee multiplier the grant would sit unspent for its day.
    claim_room "$s" > /dev/null \
      || { log "{\"step\":\"gate\",\"result\":\"fee_high\",\"free\":$(field free "$s"),\"open_fee\":$(field openFee "$s"),\"recover_fee\":$(field recoverFee "$s")}"; return 4; }
    do_claim "$s"; rc=$?; [ "$rc" -eq 0 ] || return "$rc"
  fi
  # Never open a second channel while one is unresolved: a session whose recovery failed
  # leaves its escrow locked (2026-12-11 08:57 UTC, channel 0x4d1e45fe, when the public RPC
  # went down mid-session), and spending again would lock a second escrow on top.
  unresolved_channels; rc=$?; [ "$rc" -eq 0 ] || return "$rc"
  do_spend
}
acquire_lock || exit 3
log "{\"step\":\"start\",\"mode\":\"$([ "$DAEMON" = 1 ] && echo daemon || echo once)\",\"pid\":$$}"
sweep_open
if [ "$DAEMON" = 0 ]; then
  run_cycle; exit $?
fi
while :; do
  run_cycle; rc=$?
  case "$rc" in
    0) sleep_until $(( $(granted) + CLAIM_COOLDOWN )) ;;  # granted and spent: next grant in 24 hours
    2) # not eligible yet; the gate or the RPC: look again in two minutes
       if [ "$NEXT_WAIT" -gt 0 ]; then sleep_until $(( $(date +%s) + NEXT_WAIT )); else sleep 120; fi ;;
    1) sleep 1800 ;;                                       # refused for good, no miner, or a channel is open and unresolved
    4) sleep 600 ;;                                        # the fees leave no room for a session: the multiplier moves within minutes
    *) sleep 120 ;;                                        # busy: try again shortly
  esac
done
