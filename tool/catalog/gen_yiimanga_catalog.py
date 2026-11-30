#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/yiimanga_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json         - every engine with theme=yiimanga contributes a site
  sources_catalog.json - deduped site names, icons, languages and nsfw flags

One generic [YiimangaSource] serves every bundled site. Upstream's multisrc
driver has one base class plus subclasses that override only paths, the search
parameter, an optional popular category, one of three detail-page markup
generations, and the Spanish genre URL. OVERRIDES carries those values into
the generated Dart config so the parser never has to check a host name.

Usage:
  python3 tool/catalog/gen_yiimanga_catalog.py
  python3 tool/catalog/gen_yiimanga_catalog.py --check   # CI / pre-commit
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "yiimanga_catalog.g.dart"

# Keyed by bare host. Values are merged into the generated site config; the
# defaults in YiimangaSiteConfig describe upstream's base Yiimanga class.
OVERRIDES = {
    # mangaPath / searchParam / popularPath from the upstream subclasses.
    "4porncomic.com": {
        "mangaPath": "comic",
        "searchParam": "q",
        "popularPath": "porn-comics",
    },
    "hentai20.lol": {"popularPath": "manga-lists"},
    "manhwa18tx.com": {
        "mangaPath": "manhwa",
        "searchParam": "q",
        "detailStyle": "manga-detail",
    },
    # ManhwaBuddy has no popularPath and overrides getPopularManga with the
    # home page's `.item-move` carousel.
    "manhwabuddy.com": {"mangaPath": "manhwa", "popularStyle": "home"},
    "manhwaddict.com": {
        "searchParam": "q",
        "detailStyle": "post-title",
    },
    "manhwagalaxy.com": {
        "mangaPath": "manhwa",
        "searchParam": "q",
        "detailStyle": "post-title",
    },
    "manhwaonline.org": {"popularPath": "webtoons"},
    "myreadingcomic.com": {
        "mangaPath": "comic",
        "searchParam": "q",
        "popularPath": "porn-comics",
    },
    # ToonGod's genre pages are /genre/<slug>/<page>/, without the `page`
    # segment the base class adds.
    "toongod.cc": {
        "mangaPath": "webtoon",
        "popularPath": "webtoons",
        "genrePageStyle": "number",
    },
    "yaoiscan.me": {
        "mangaPath": "read",
        "searchParam": "q",
        "detailStyle": "post-title",
    },
    # The Spanish sites use /genero/ and upstream's fixed genre list because
    # their pages carry no genre links to scrape.
    "leermanhwas.com": {
        "mangaPath": "manhwa",
        "genrePath": "genero",
        "genreMode": "spanish",
    },
    "tmomanhwa.com": {
        "mangaPath": "manhwa",
        "genrePath": "genero",
        "genreMode": "spanish",
    },
}


def build_entries():
    engines = json.load(open(DATA / "engines.json", encoding="utf-8"))
    catalog = {
        row["host"]: row
        for row in json.load(open(DATA / "sources_catalog.json", encoding="utf-8"))
    }

    entries = []
    for engine in engines:
        if engine.get("theme") != "yiimanga":
            continue
        sources = engine.get("sources") or []
        if not sources:
            continue
        source = sources[0]  # one row per engine; Yiimanga sites are single-language
        url = (source.get("homeUrl") or "").rstrip("/")
        if not url:
            continue
        host = bare_host(url)
        site = catalog.get(host)
        if not site:
            print(f"warning: no sources_catalog.json row for {host}", file=sys.stderr)
            continue
        entry = {
            "id": source["id"],
            "name": site["name"].strip() or host,
            "baseUrl": url,
            "langCode": source.get("language"),
            "language": language_label(site.get("langs")),
            "iconUrl": site.get("icon") or "",
            "nsfw": bool(site.get("nsfw")),
        }
        entry.update(OVERRIDES.get(host, {}))
        entries.append(entry)

    entries.sort(key=lambda entry: entry["name"].lower())
    return entries


def render(entries):
    payload = json.dumps(entries, ensure_ascii=False, separators=(",", ":"))
    return f'''// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: yiimanga) and
// .data/sources_catalog.json (icons + nsfw flags). Every Yiimanga engine
// shares one multisrc driver, so all of these sites are served by the generic
// [YiimangaSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/yiimanga_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw, mangaPath, searchParam, popularPath/Style, detailStyle, genrePath,
/// genrePageStyle and genreMode.
const String kCatalogYiimangaJson = r\'\'\'{payload}\'\'\';

List<YiimangaSiteConfig>? _configs;

/// Every bundled Yiimanga site, parsed once.
List<YiimangaSiteConfig> get catalogYiimangaConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogYiimangaJson) as List)
        YiimangaSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, YiimangaSiteConfig> catalogYiimangaByName = {{
  for (final config in catalogYiimangaConfigs) config.name: config,
}};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`. Yiimanga ids are the long decimal ids from the upstream engines.
final Map<String, YiimangaSiteConfig> catalogYiimangaById = {{
  for (final config in catalogYiimangaConfigs) config.id: config,
}};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogYiimangaSourceRows => [
  for (final config in catalogYiimangaConfigs)
    {{
      'name': config.name,
      'language': config.language,
      'iconUrl': config.iconUrl,
      // The site itself, not the CDN its icon happens to live on.
      'siteUrl': config.baseUrl,
      'isPinned': false,
      'isEnabled': true,
      if (config.baseUrl.isNotEmpty && config.isNsfw) 'nsfw': true,
    }},
];
'''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="fail if the committed .g.dart is not what these inputs generate",
    )
    args = parser.parse_args()

    entries = build_entries()
    dart = render(entries)

    if args.check:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != dart:
            print(f"OUT OF DATE: {OUT.relative_to(ROOT)}", file=sys.stderr)
            return 1
        print(f"OK: {OUT.relative_to(ROOT)} matches {len(entries)} sites")
        return 0

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(dart, encoding="utf-8")
    print(f"wrote {OUT} ({len(entries)} sites, {len(dart)} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
