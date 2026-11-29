#!/usr/bin/env python3
"""Refresh tool/catalog/mangacatalog_covers.json from the bundled sites.

MangaCatalog's upstream source lists only carry (title, path) pairs, so the
fixed catalogue has no covers. This fetches each detail page once and records
the same image the runtime parser reads from that page, letting the generator
bake covers into the committed Dart catalog. No extra requests at runtime.

Usage:
  python3 tool/catalog/fetch_mangacatalog_covers.py
"""
import argparse
import json
import sys
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urljoin

from catalog_common import DATA, ROOT, bare_host
from gen_mangacatalog_catalog import OVERRIDES

OUT = ROOT / "tool/catalog/mangacatalog_covers.json"
SOURCES = DATA / "mangacatalog_sources.json"
HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
        "(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
    ),
}
VOID = {
    "area", "base", "br", "col", "embed", "hr", "img", "input", "link",
    "meta", "param", "source", "track", "wbr",
}


class CoverParser(HTMLParser):
    """The subset of the runtime selectors needed by _detailCover."""

    def __init__(self, style):
        super().__init__(convert_charrefs=True)
        self.style = style
        self.stack = []
        self.cover = ""

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        classes = set((attrs.get("class") or "").split())
        if not self.cover:
            if (self.style == "default" and tag == "img" and self.stack
                    and self.stack[-1][0] == "div"
                    and "flex" in self.stack[-1][1]):
                self.cover = attrs.get("src", "")
            elif (self.style == "card" and tag == "img"
                  and "card-img-right" in classes):
                self.cover = attrs.get("src", "")
            elif (self.style == "tower" and tag == "meta"
                  and attrs.get("property") == "og:image"):
                self.cover = attrs.get("content", "")
        if tag not in VOID:
            self.stack.append((tag, classes))

    def handle_startendtag(self, tag, attrs):
        self.handle_starttag(tag, attrs)

    def handle_endtag(self, tag):
        for i in range(len(self.stack) - 1, -1, -1):
            if self.stack[i][0] == tag:
                del self.stack[i:]
                break


def cover_from_body(body, style):
    parser = CoverParser(style)
    parser.feed(body)
    if not parser.cover:
        meta = CoverParser("tower")
        meta.feed(body)
        return meta.cover
    return parser.cover


def detail_style(base_url):
    host = bare_host(base_url)
    return OVERRIDES.get(host, {}).get("detailStyle", "default")


def fetch(url):
    req = urllib.request.Request(url, headers={**HEADERS, "Referer": url})
    with urllib.request.urlopen(req, timeout=30) as response:
        return response.read().decode("utf-8", errors="replace")


def cover_for(slug, base_url, entry):
    path = entry["path"]
    url = urljoin(base_url.rstrip("/") + "/", path.lstrip("/"))
    style = detail_style(base_url)
    for attempt in range(2):
        try:
            body = fetch(url)
            cover = cover_from_body(body, style).strip()
            if not cover or cover.startswith("data:"):
                return path, None, f"no {style} cover on {url}"
            return path, urljoin(url, cover), None
        except (urllib.error.URLError, OSError, TimeoutError) as exc:
            error = f"{type(exc).__name__}: {exc}"
    return path, None, error


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--workers", type=int, default=6, help="parallel page fetches (default 6)"
    )
    args = parser.parse_args()

    sites = json.load(open(SOURCES, encoding="utf-8"))
    jobs = [
        (slug, site["baseUrl"], entry)
        for slug, site in sites.items()
        for entry in site["entries"]
    ]
    covers = {}
    failures = []
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = {
            pool.submit(cover_for, slug, base, entry): (slug, entry["title"])
            for slug, base, entry in jobs
        }
        for future in as_completed(futures):
            slug, title = futures[future]
            path, cover, error = future.result()
            if cover:
                covers.setdefault(slug, {})[path] = cover
            else:
                failures.append(f"{slug} / {title}: {error}")

    OUT.write_text(
        json.dumps(covers, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    print(f"wrote {OUT}: {sum(len(v) for v in covers.values())}/{len(jobs)} covers")
    for failure in sorted(failures):
        print(f"  miss: {failure}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
