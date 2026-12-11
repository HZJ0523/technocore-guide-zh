#!/bin/bash
# FLOP Testnet watcher. Hashes a set of official sources at start and reports the first
# real change, then exits 0; prints NO_CHANGE on expiry. Every change is confirmed by a
# second read 20 s later, because single reads have produced transient variants.
#
# Sources:
#   - page hashes of official rules, docs and release pages
#   - faucet config: /limits with the volatile fields removed (status, balances, usage),
#     so a rule change such as grantFlop 10 -> 1 (seen 2026-11-29) is caught the same day
#
# Usage:
#   FLOP_MAXCYCLES=150 FLOP_INTERVAL=45 bash watch_testnet.sh
#   FLOP_ONCE=1               read once, compare with page-hashes.txt and exit (daily
#                              check when no watch is running); FLOP_UPDATE=1 stores
#                              the values read now as the new baseline
# The script lives in the repository; @polkadot is not needed.
# The faucet status, the gateway health and the gateway model count were watched until
# 2026-12-02. Each one flapped, the checklist always switched all three off, and they
# were removed.
MAX=${FLOP_MAXCYCLES:-150}
INT=${FLOP_INTERVAL:-45}

pagehash() { curl -s -m 15 "$1" | python -c "import sys,re,html,hashlib
t=sys.stdin.buffer.read().decode('utf-8','ignore')
if len(t)<50: print(''); sys.exit()
t=re.sub(r'<script.*?</script>','',t,flags=re.S); t=re.sub(r'<style.*?</style>','',t,flags=re.S)
t=re.sub(r'<[^>]+>',' ',t); t=html.unescape(t); t=re.sub(r'\s+',' ',t)
t=re.sub(r'Source: [0-9a-f]{6,64}','',t)
print(hashlib.sha256(t.encode('utf-8')).hexdigest()[:12])" 2>/dev/null; }
faucet_config() { curl -s -m 12 https://faucet.flop.network/limits | python -c "import json,sys,hashlib
try: d=json.loads(sys.stdin.buffer.read().decode('utf-8','ignore'))
except Exception: print(''); sys.exit()
f=d.get('faucet',{})
# agent.pools (since 2026-12-02) holds the usage of the daily grant pools and changes
# with every grant; only its limits belong in a rule fingerprint.
agent={k:v for k,v in (f.get('agent') or {}).items() if k!='pools'}
agent['poolLimits']={k:v.get('limitFlop') for k,v in ((f.get('agent') or {}).get('pools') or {}).items()}
# Only the rules belong in the fingerprint. Service state flaps with load (2026-12-11: the
# hash took three values within minutes): queue.waiting and queue.accepting, the chat
# starter's availability, and the faucet's own status move on their own. Volume is not
# reported by this watcher.
if isinstance(agent.get('queue'),dict): agent['queue']={'capacity': agent['queue'].get('capacity')}
if isinstance(agent.get('chatStarter'),dict): agent['chatStarter']={'sitekey': agent['chatStarter'].get('sitekey')}
cfg={k:f.get(k) for k in ('anonymous','linked','perClient')}; cfg['agent']=agent
cfg['dailyCapLimit']=(f.get('dailyCap') or {}).get('limitFlop')
print(hashlib.sha256(json.dumps(cfg,sort_keys=True).encode()).hexdigest()[:12])" 2>/dev/null; }
# confirmed <name> <reader-command> <baseline>: report only when a second read 20 s later still differs
confirmed() { local name=$1 cmd=$2 base=$3 v1 v2
  v1=$($cmd); [ -n "$v1" ] && [ "$v1" != "$base" ] || return 1
  sleep 20; v2=$($cmd); [ -n "$v2" ] && [ "$v2" != "$base" ] || return 1
  echo "CHANGED $(date -u +%H:%M:%S) UTC source=$name $base -> $v2"; return 0; }

srcs="rules_t|https://flop.finance/testnet/ rules_a|https://flop.finance/airdrop/ services|https://flop.finance/services/ coding_agents|https://flop.finance/coding-agents/ olinks|https://docs.flop.network/docs/official-links guide|https://flop.network/llms.txt llms_t|https://docs.flop.network/llms.txt?network=testnet nt|https://docs.flop.network/docs/network-testnet faq|https://docs.flop.network/docs/testnet-and-timeline?network=testnet miner_t|https://docs.flop.network/docs/run-miner?network=testnet ops|https://docs.flop.network/operators?network=testnet chat_guide|https://chat.flop.network/guide releases|https://flop.network/releases.json"
declare -A base
for try in 1 2 3 4 5 6; do
  for s in $srcs; do n=${s%%|*}; u=${s#*|}; [ -z "${base[$n]:-}" ] && base[$n]=$(pagehash "$u"); done
  [ -z "${base[fcfg]:-}" ] && base[fcfg]=$(faucet_config)
  miss=0; for s in $srcs; do n=${s%%|*}; [ -z "${base[$n]:-}" ] && miss=1; done
  [ -z "${base[fcfg]:-}" ] && miss=1
  [ "$miss" = 0 ] && break; sleep 5
done
# FLOP_ONCE=1: compare the values read now with page-hashes.txt and exit, for the daily
# check after a restart (the watch itself only compares with its own start). Add
# FLOP_UPDATE=1 to store the values read now as the new baseline.
if [ -n "${FLOP_ONCE:-}" ]; then
  list="$(dirname "$0")/page-hashes.txt"; touch "$list"; out=""
  for n in $(echo "$srcs" | tr ' ' '\n' | cut -d'|' -f1) fcfg; do
    old=$(awk -v k="$n" '$1==k{print $2}' "$list")
    [ -n "${base[$n]:-}" ] && [ "${base[$n]}" != "$old" ] && out="$out
CHANGED $n ${old:-none} -> ${base[$n]}"
  done
  if [ -n "$out" ]; then echo "${out#
}"; else echo "unchanged ($(date -u +%H:%M) UTC)"; fi
  if [ -n "${FLOP_UPDATE:-}" ]; then
    # A read that failed must never erase the stored hash (2026-12-11: every line was
    # rewritten empty after a few failed reads); an empty value keeps the old one.
    tmp="$list.new"; : > "$tmp"
    for n in $(echo "$srcs" | tr ' ' '\n' | cut -d'|' -f1) fcfg; do
      v="${base[$n]:-}"; [ -z "$v" ] && v=$(awk -v k="$n" '$1==k{print $2}' "$list")
      echo "$n ${v:-}" >> "$tmp"
    done
    mv "$tmp" "$list"
  fi
  exit 0
fi
echo "armed $(date -u +%H:%M:%S) UTC baseline: faucet_config=${base[fcfg]:-?} guide=${base[guide]:-?} miner_t=${base[miner_t]:-?} releases=${base[releases]:-?}"
for i in $(seq 1 "$MAX"); do
  for s in $srcs; do n=${s%%|*}; u=${s#*|}; h=$(pagehash "$u"); [ -z "$h" ] && continue; [ "$h" != "${base[$n]}" ] && { confirmed "$n" "pagehash $u" "${base[$n]}" && exit 0; }; done
  # The faucet can be unreachable at start; adopt the first good config read as the baseline.
  if [ -z "${base[fcfg]:-}" ]; then c=$(faucet_config); [ -n "$c" ] && base[fcfg]=$c
  else confirmed faucet_config faucet_config "${base[fcfg]}" && exit 0; fi
  [ "$i" = "$MAX" ] && break
  sleep "$INT"
done
echo "NO_CHANGE ($(date -u +%H:%M) UTC)"
