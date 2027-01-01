# pick_miners.py <escrow FLOP> [miner accounts to skip, space separated]
#
# Independent miners to spend <escrow> FLOP on by a force-opened session, best first.
#
# Sources:
#   https://flop.trackingport.com/api/miners   community outcome index: session
#                                              endpoints and which miners are
#                                              acknowledging and settling sessions now
#   https://flopmesh.com/api/miners            community index: ready, paused,
#                                              minimum escrow, model hash
# A miner that is not acknowledging anyone looks idle in a load index (2026-12-02: the
# four "least loaded" miners had acknowledgement rates of 22 to 32 percent and the
# day's grant stayed unspent), so the outcome index decides the order. The CLI checks the
# miner's signed terms when the channel is opened, but a miner that wants more than the
# escrow can still answer the session request with 503 after the channel is on chain, and
# the escrow then waits up to 22 minutes for its refund: on 2026-12-03 three such refusals
# came from miners whose minimum escrow the community index did not publish, which this
# script read as 0. So an unpublished minimum counts as 9 FLOP (2026-12-06: of 198 miners
# that had settled within the hour, 160 published one and only 8 were at 9 or above).
#
# Opens against a signed offer (the official mailbox,
# https://mailbox.testnet.flop.network) were tried on 2026-12-02: the busy miner that
# offered a low minimum answered MinerCapacityFullyReserved on chain and the failed
# extrinsic cost 0.15 FLOP in fees, against 0.02 for a force-open. So offers are left
# to a manual run (spend_once.ps1 -Via offer) and this list is for force-opens only.
#
# Prints up to sixteen lines: host|minimum escrow|miner account|session endpoint|model|force
# with at most two machines of one operator: on 2026-12-03 the four candidates were
# m2/m5/m3/m6 of one operator, it stopped serving and all four sessions failed. A model
# is named by its registry hash where one is known: the CLI can refuse a slug as ambiguous.
# Prints nothing (exit 0) when no miner qualifies or no index can be read.
import json
import sys
import urllib.parse
import urllib.request
from typing import Any

OUTCOMES = "https://flop.trackingport.com/api/miners"
TERMS = "https://flopmesh.com/api/miners"
UNPUBLISHED_MINIMUM = 9.0
PER_OPERATOR = 2
# Domains that hand out subdomains to anyone: there the operator is the part in front of
# the domain (m7.138-201-203-184.sslip.io), elsewhere the domain itself (m06.flopmesh.com).
SHARED_SUFFIXES = {
    "sslip.io", "duckdns.org", "trycloudflare.com", "sytes.net", "ts.net", "nip.io",
    "loca.lt", "myddns.rocks", "dynamic-dns.net", "cloudns.org", "ddns.net",
}
# (accept rate, done rate, sessions opened in 24 h, sessions waiting): strict first,
# then looser passes until LIST miners are found, so that a busy network still gives
# candidates. On 2026-12-03 the first two passes were empty at 02:06 UTC (the best success
# rate was 0.81 while the network settled 14,171 sessions in six hours), held four
# miners of one operator at about 02:22 UTC and had two above a 0.60 success rate at
# 05:40 UTC.
# The order below puts a strict miner before a loose one; a session that fails costs a
# fee of 0.02 to 0.15 FLOP and the miner is skipped. About half of all sessions on the
# network end in a timeout, so the last pass only asks for a miner that settles most of
# the sessions it is offered, acknowledges them and is not far behind.
PASSES = ((0.95, 0.95, 20, 10), (0.90, 0.90, 10, 40), (0.80, 0.80, 20, 150))
# Since 2027-01-01 the second number of a pass is the done rate: the share of a miner's
# sessions of the last 24 hours that settled and did not time out (doneRate24h of the index,
# else settled of settled plus timeout in outcomes24h, else the success rate). The success
# rate leaves timeouts out and read 1.00 for nearly every miner, 0.585 done on m60.flopmesh.com
# included, so the order it gave was no order: on 2026-12-31 the one session a day went to a
# miner at 0.88 and timed out. The list was six miners until that day; on the morning of
# 2027-01-01 all six were fully reserved while two of the first thirty had room.
LIST = 16
# Since 2026-12-09 a voucher is min(escrow, G_n x 2e-8): a session on a bigger model earns
# more for the same tokens, so among miners of equal done rate the denser model comes
# first. G_n per token by model slug (2026-12-10; the index reports these slugs).
MODEL_GN = {
    "qwen/qwen3-32b-fp8": 66, "qwen/qwen3.8-27b": 54,
    "qwen/qwen3-14b": 28, "qwen/qwen2.5-14b-instruct": 28,
    "qwen/qwen3-8b": 16, "qwen/qwen2.5-7b-instruct": 14, "qwen/qwen2.5-coder-7b-instruct": 14,
    "qwen/qwen3-4b": 8, "qwen/qwen3-1.7b": 3.4,
}
# Models whose context cannot hold the prompt agent_daily.sh sends (about 25k tokens plus
# 4,096 of completion): the miner refuses such a request after the channel is open, and the
# escrow waits for its refund (2026-12-12, a coding-agent session: "rendered chat leaves no
# completion context"). qwen3-32b-fp8 serves 16,384 tokens, the other models of the index
# 32,768 or more (gateway catalog, 2026-12-18). Named by slug and by registry hash.
TOO_SHORT_CONTEXT = {"qwen/qwen3-32b-fp8", "0x68ea6d37ba07a5725bd9ec63053ea7b3cca2a224282b816b66fd43e73696bd8e"}


def get(url: str, timeout: int) -> dict[str, Any]:
    request = urllib.request.Request(url, headers={"User-Agent": "flop-agent-daily"})
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return json.load(response)


def num(value: object, default: float = 0.0) -> float:
    try:
        return float(value)  # type: ignore[arg-type]
    except (TypeError, ValueError):
        return default


def integer(value: object) -> int:
    try:
        return int(value)  # type: ignore[arg-type]
    except (TypeError, ValueError):
        return 0


def done_rate(m: dict[str, Any]) -> float:
    # The share of the miner's sessions of the last 24 hours that settled and did not time
    # out (see PASSES). An index that publishes none is read from its outcomes.
    value = num(m.get("doneRate24h"), -1.0)
    if value >= 0.0:
        return value
    outcomes = m.get("outcomes24h") or {}
    settled = num(outcomes.get("settled"))
    ended = settled + num(outcomes.get("timeout"))
    return settled / ended if ended else num(m.get("successRate24h"))


def operator(endpoint: str) -> str:
    parts = (urllib.parse.urlparse(endpoint).hostname or endpoint).split(".")
    if len(parts) >= 3 and ".".join(parts[-2:]) in SHARED_SUFFIXES:
        return ".".join(parts[-3:])
    return ".".join(parts[-2:])


def main() -> None:
    try:
        pick(float(sys.argv[1]), set(sys.argv[2].split()) if len(sys.argv) > 2 else set())
    except Exception as error:
        # No index, a changed layout, a bad number: nothing is printed and the caller
        # keeps its FLOP for a later cycle.
        print(f"pick_miners: {type(error).__name__}: {error}", file=sys.stderr)


def pick(escrow: float, skip: set[str]) -> None:
    # The outcome index answered in 10 to 17 seconds on 2026-12-03 (once slower than 25).
    rows = get(OUTCOMES, 60)["miners"]
    try:
        terms = {m.get("miner"): m for m in get(TERMS, 30)["data"]}
    except Exception:
        terms = {}

    ok = []
    for m in rows:
        endpoint = m.get("endpoint") or ""
        if not endpoint or ".ts.net" in endpoint or m["address"] in skip:
            continue
        term = terms.get(m["address"])
        if ((term or {}).get("modelHash") or m.get("latestModel") or "") in TOO_SHORT_CONTEXT:
            continue
        if ((term or {}).get("model") or m.get("latestModel") or "") in TOO_SHORT_CONTEXT:
            continue
        if term and not (term.get("ready") and not term.get("gasPaused")):
            continue
        # A miner that publishes offers only refuses a force-open: the channel opens on chain
        # and then waits out its lifetime (2026-12-11: m27 refused a 1.3 force open for about
        # 40 minutes). Such a miner is taken through its signed offer instead. One whose
        # capacity does not fit the escrow is full either way.
        if term and term.get("capacity_fits") is False:
            continue
        published = (term or {}).get("minEscrowFlop")
        minimum = UNPUBLISHED_MINIMUM if published in (None, "") else num(published)
        if minimum > escrow:
            continue
        if m.get("status") != "settling" or m.get("lastSettledMin") is None:
            continue
        if integer(m["lastSettledMin"]) > 60:
            continue
        ok.append((m, endpoint, minimum, term))

    picked = []
    for accept, done, opened, waiting in PASSES:
        picked += [
            x
            for x in ok
            if x not in picked
            and num(x[0].get("acceptRate24h")) >= accept
            and done_rate(x[0]) >= done
            and integer(x[0].get("opened24h")) >= opened
            and integer(x[0].get("waiting")) <= waiting
        ]
        if len(picked) >= LIST:
            break
    def model_gn(item: tuple) -> float:
        m, _, _, term = item
        slug = (term or {}).get("model") or m.get("latestModel") or ""
        return MODEL_GN.get(slug, 16.0)

    picked.sort(
        key=lambda x: (
            -round(done_rate(x[0]), 2),
            -model_gn(x),
            integer(x[0].get("waiting")),
            -integer(x[0].get("settled24h")),
        )
    )
    spread, machines = [], {}
    for item in picked:
        name = operator(item[1])
        machines[name] = machines.get(name, 0) + 1
        if machines[name] <= PER_OPERATOR:
            spread.append(item)
        if len(spread) == LIST:
            break
    for m, endpoint, minimum, term in spread:
        model = (term or {}).get("modelHash") or m.get("latestModel") or ""
        host = urllib.parse.urlparse(endpoint).hostname or endpoint
        via = "offer" if (term or {}).get("offerOnly") else "force"
        print("|".join([host, "%.2f" % minimum, m["address"], endpoint, model, via]))


if __name__ == "__main__":
    main()
