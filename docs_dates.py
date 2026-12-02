# docs_dates.py [--update]: the "Last updated" date of every page that
# https://docs.flop.network/llms.txt lists. A page can change without the page count
# moving, so the dates are compared with the list stored in docs-dates.txt.
#
#   python -I docs_dates.py           print the pages whose date differs from docs-dates.txt
#   python -I docs_dates.py --update  also store the dates read now in docs-dates.txt
#
# Prints "unchanged (N pages)" when nothing differs.
import concurrent.futures
import html
import re
import sys
import urllib.request
from pathlib import Path

INDEX = "https://docs.flop.network/llms.txt"
BASELINE = Path(__file__).with_name("docs-dates.txt")


def fetch(url: str) -> str:
    request = urllib.request.Request(url, headers={"User-Agent": "flop-agent-daily"})
    with urllib.request.urlopen(request, timeout=25) as response:
        return response.read().decode("utf-8", "ignore")


def page_date(url: str) -> tuple[str, str]:
    text = re.sub(r"<[^>]+>", " ", fetch(url))
    text = html.unescape(re.sub(r"\s+", " ", text))
    found = re.search(r"Last updated (\d{4}-\d{2}-\d{2})", text)
    return url, found.group(1) if found else "?"


def main() -> None:
    pages = sorted(
        {
            match.rstrip("/")
            for match in re.findall(r"https://docs\.flop\.network/[^\s)>\]\"#]+", fetch(INDEX))
            if "/docs/" in match
        }
    )
    old: dict[str, str] = {}
    if BASELINE.exists():
        old = dict(line.split(" ", 1) for line in BASELINE.read_text(encoding="utf-8").splitlines() if " " in line)
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        now = dict(pool.map(page_date, pages))

    changed = [f"{page} {old[page]} -> {now[page]}" for page in pages if page in old and old[page] != now[page]]
    added = [f"{page} new, {now[page]}" for page in pages if page not in old]
    removed = [f"{page} removed, was {old[page]}" for page in old if page not in now]
    for line in changed + added + removed:
        print(line)
    if not (changed or added or removed):
        print(f"unchanged ({len(pages)} pages)")
    if "--update" in sys.argv:
        BASELINE.write_text("".join(f"{page} {now[page]}\n" for page in pages), encoding="utf-8", newline="\n")


main()
