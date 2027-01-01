# fee_summary.py [hours]
#
# What the daemon saw of the transaction fees, from agent_daily.log. Read-only.
#
# The gate reads the fees of an open and of a recovery before every claim and every
# session and logs one fee_high line whenever it waits. A single line says whether the
# gate is working; only the period says whether it is set right. On 2026-12-06 a ceiling
# of 2.6 FLOP was added to a gate that had refused every claim for 16 hours, and it then
# refused readings that had room for a session of 7.5 to 8.9 FLOP (2026-12-07: 15 of the
# 217 readings since 2026-12-05, against one that passed). Nothing looked wrong in any one
# line.
#
# Prints, for the last <hours> hours (24 without an argument):
#   readings  the fee_high lines, with the first and the last
#   lowest    the five readings with the smallest fees and the room each one left
#   room      the readings that pass the gate, and when each run of them begins
#   multiplier the multiplier_high lines (2026-12-18): how many, the lowest and when it
#             was read, and the last. The multiplier has a daily low around 21:00 to
#             04:00 UTC and sits at its 100x cap through the day, so this line says
#             whether the daemon was running at the low and how low it got.
#   acted     grants, settlements, failed sessions and the sessions opened above the
#             fee ceiling (fallback_try, 2026-12-18) logged in the period, with those
#             of them that cost money (fallback_paid, 2026-12-19) and those that left
#             no channel and cost nothing (fallback_unused, 2026-12-21)
#   off       gaps longer than 15 minutes that end in a start line (the daemon was not
#             running), and the age of the last line; a gap that follows a grant is
#             counted from the end of the claim cooldown, which the daemon sleeps through
# A run under "room" without a line under "acted" is a gate that waits when it should
# not. The rule and its numbers are read from agent_daily.sh, so they cannot drift apart.
import datetime
import json
import re
import sys
from typing import Any

LOG = "E:/flop/agent_daily.log"
SCRIPT = "E:/flop/agent_daily.sh"
# FLOP of fees (an open plus a recovery) per unit of the multiplier, read next to it on
# 2026-12-07: 5.59 and 10.40 at 696 times.
PER_UNIT = 0.022974
GAP_MINUTES = 15


def constants() -> tuple[float, float, float, float, float, float, float]:
    text = open(SCRIPT, encoding="utf-8").read()
    values = [float(re.search("^%s=([0-9.]+)" % name, text, re.M).group(1))  # type: ignore[union-attr]
              for name in ("MIN_ESCROW", "MAX_FEES", "TIP_FLOP", "FEE_SAFETY", "CLAIM_COOLDOWN", "MAX_MULTIPLIER", "RECOVER_TIP")]
    return values[0], values[1], values[2], values[3], values[4], values[5], values[6]


def main() -> None:
    hours = float(sys.argv[1]) if len(sys.argv) > 1 else 24.0
    floor, ceiling, tip, safety, cooldown, multiplier_ceiling, recover_tip = constants()
    full = floor + safety * ceiling
    now = datetime.datetime.now(datetime.timezone.utc)
    since = now - datetime.timedelta(hours=hours)
    rows: list[dict[str, Any]] = []
    for line in open(LOG, encoding="utf-8", errors="replace"):
        try:
            row = json.loads(line)
            row["at"] = datetime.datetime.strptime(row["ts"], "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=datetime.timezone.utc)
        except (ValueError, KeyError, TypeError):
            continue
        rows.append(row)
    period = [row for row in rows if row["at"] >= since]

    def stamp(when: datetime.datetime) -> str:
        return when.strftime("%m-%d %H:%M")

    def minutes(span: float) -> str:
        return "%dh%02dm" % divmod(int(span // 60), 60)

    def fees_of(row: dict[str, Any]) -> float:
        return row["open_fee"] + row["recover_fee"]

    # a gate line is logged before the claim, so its balance is the one the grant will add to;
    # the tip of the open and, since 2027-01-01, the tip of the recovery are held back
    # with the fees, as fee_room does
    def room_of(row: dict[str, Any]) -> float:
        return row["free"] + (10 if row.get("step") == "gate" else 0) - 0.01 - safety * (fees_of(row) + tip + recover_tip)

    gates = [row for row in period if row.get("result") == "fee_high"]
    if gates:
        print("readings %d from %s to %s UTC" % (len(gates), stamp(gates[0]["at"]), stamp(gates[-1]["at"])))
        lowest = sorted(gates, key=fees_of)[:5]
        print("lowest   " + "; ".join("%s fees %.2f (%.0fx) room %.2f" % (stamp(row["at"]), fees_of(row), fees_of(row) / PER_UNIT, room_of(row))
                                      for row in lowest))
        passing = [row for row in gates if room_of(row) >= (floor if fees_of(row) <= ceiling else full)]
        print("room     %d of %d pass the gate (a session of %s, plus %s x fees when they are above %s)" % (
            len(passing), len(gates), floor, safety, ceiling))
        previous: dict[str, Any] | None = None
        for row in passing:
            if previous is None or (row["at"] - previous["at"]).total_seconds() > GAP_MINUTES * 60:
                print("  run from %s UTC (room %.2f)" % (stamp(row["at"]), room_of(row)))
            previous = row
    else:
        print("readings none since %s UTC" % stamp(since))
    highs = [row for row in period if row.get("result") == "multiplier_high" and isinstance(row.get("multiplier"), (int, float))]
    if highs:
        low = min(highs, key=lambda row: row["multiplier"])
        print("multiplier %d readings, lowest %.1fx at %s UTC, last %.1fx at %s UTC (nothing is opened above %sx)" % (
            len(highs), low["multiplier"], stamp(low["at"]), highs[-1]["multiplier"], stamp(highs[-1]["at"]), multiplier_ceiling))
    print("acted    " + " ".join("%s %d" % (kind, sum(1 for row in period if row.get("result") == kind))
                                 for kind in ("granted", "settled", "failed", "fallback_try", "fallback_paid", "fallback_unused")))
    granted = [row["at"] for row in rows if row.get("result") == "granted"]
    for before, after in zip(rows, rows[1:]):
        span = (after["at"] - before["at"]).total_seconds()
        if after["at"] >= since and after.get("step") == "start" and span > GAP_MINUTES * 60:
            # after a grant the daemon has nothing to do until the claim cooldown is over
            idle = before["at"]
            past = [at for at in granted if at <= idle]
            if past and (idle - past[-1]).total_seconds() < cooldown:
                idle = max(idle, past[-1] + datetime.timedelta(seconds=cooldown))
            print("off      %s -> %s UTC (%s), beyond the claim cooldown %s" % (
                stamp(before["at"]), stamp(after["at"]), minutes(span),
                minutes(max(0.0, (after["at"] - idle).total_seconds()))))
    if rows:
        print("last line %s UTC, %s ago" % (stamp(rows[-1]["at"]), minutes((now - rows[-1]["at"]).total_seconds())))


main()
