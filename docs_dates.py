# docs_dates.py [--update]: the "Last updated" date of every page that
# https://docs.flop.network/llms.txt lists. A page can change without the page count
# moving, so the dates are compared with the list stored in docs-dates.txt.
#
#   python -I docs_dates.py           print the pages whose date differs from docs-dates.txt
#   python -I docs_dates.py --update  also store the dates read now in docs-dates.txt
#
# Prints "unchanged (N pages)" when nothing differs.
# Since 2026-12-13 the text counts too, and each line of docs-dates.txt is "url date hash":
# the hash is of the page's text (scripts and styles removed, tags removed, whitespace
# collapsed), and a page whose hash differs is printed as "text changed" even when its date
# did not move. On 2026-12-13 two pages carried a new miner installer and still said
# "Last updated 2026-11-24", so the dates alone answered "unchanged (43 pages)". A line
# stored before that day has no hash and is compared by its date only until --update.
import concurrent.futures
import hashlib
import html
import re
import sys
import time
import urllib.request
from pathlib import Path

INDEX = "https://docs.flop.network/llms.txt"
BASELINE = Path(__file__).with_name("docs-dates.txt")


def fetch(url: str) -> str:
    # One SSL handshake timeout aborted the whole scan on 2026-12-17, when the network
    # dropped connections at random: three tries, two seconds apart.
    request = urllib.request.Request(url, headers={"User-Agent": "flop-agent-daily"})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(request, timeout=25) as response:
                return response.read().decode("utf-8", "ignore")
        except OSError:
            if attempt == 2:
                raise
            time.sleep(2)
    raise OSError("unreachable")


def page_date(url: str) -> tuple[str, str, str]:
    markup = fetch(url)
    body = re.sub(r"<script.*?</script>|<style.*?</style>", " ", markup, flags=re.S)
    text = html.unescape(re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", body)))
    found = re.search(r"Last updated (\d{4}-\d{2}-\d{2})", text)
    return url, found.group(1) if found else "?", hashlib.sha256(text.encode("utf-8")).hexdigest()[:12]


def main() -> None:
    pages = sorted(
        {
            match.rstrip("/")
            for match in re.findall(r"https://docs\.flop\.network/[^\s)>\]\"#]+", fetch(INDEX))
            if "/docs/" in match
        }
    )
    old: dict[str, list[str]] = {}
    if BASELINE.exists():
        old = {parts[0]: parts[1:] for parts in (line.split() for line in BASELINE.read_text(encoding="utf-8").splitlines()) if len(parts) >= 2}
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        now = {url: (date, digest) for url, date, digest in pool.map(page_date, pages)}

    def difference(page: str) -> str | None:
        date, digest = now[page]
        before = old.get(page)
        if before is None:
            return f"{page} new, {date}"
        old_date, old_digest = before[0], before[1] if len(before) > 1 else digest
        if old_date != date:
            return f"{page} {old_date} -> {date}" + (" text changed" if digest != old_digest else "")
        return f"{page} text changed ({old_digest} -> {digest})" if digest != old_digest else None

    lines = [found for found in (difference(page) for page in pages) if found]
    lines += [f"{page} removed, was {old[page][0]}" for page in old if page not in now]
    for line in lines:
        print(line)
    if not lines:
        print(f"unchanged ({len(pages)} pages)")
    if "--update" in sys.argv:
        BASELINE.write_text("".join(f"{page} {now[page][0]} {now[page][1]}\n" for page in pages), encoding="utf-8", newline="\n")


main()
