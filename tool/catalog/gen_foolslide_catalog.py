#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/foolslide_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json         - every engine with theme=foolslide contributes a site
  sources_catalog.json - deduped site names, icons, languages and nsfw flags

One generic [FoolslideSource] serves every bundled site. Upstream's multisrc
driver has a handful of per-site overrides (reader path prefix, selectors and
the adult-content gate); OVERRIDES below carries those values into the generated
Dart config so the parser never has to check a host name.

Usage:
  python3 tool/catalog/gen_foolslide_catalog.py
  python3 tool/catalog/gen_foolslide_catalog.py --check   # CI / pre-commit
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "foolslide_catalog.g.dart"

# Keyed by bare host. Values are merged into the generated site config; the
# defaults in FoolslideSiteConfig describe the base FoolSlide theme.
OVERRIDES = {
    # The reader is mounted under /slide.
    "menudo-fansub.com": {"urlModifier": "/slide"},
    "read-nifteam.info": {"urlModifier": "/slide"},
    # The directory and reader answer an "adult content notice" until the page
    # is requested with `adult=true`.
    "reader.deathtollscans.net": {"adultGate": True},
    "lector.lolivault.net": {"adultGate": True},
    "lector.pzykosis666hfansub.com": {"adultGate": True},
    # Juin Jutsu uses a different directory/search/detail markup and drops the
    # numeric-only volume rows from its chapter list.
    "juinjutsureader.ovh": {
        "popularSelector": "div.series_element",
        "searchSelector": "div.series_element",
        "chapterListSelector": "div.group_comic div.element",
        "detailTitleSelector": "div.title_high",
        "detailInfoSelector": "div.info_comic",
        "detailThumbnailSelector": "div.thumbnail_comic img",
        "stripNumericChapterTitles": True,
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
        if engine.get("theme") != "foolslide":
            continue
        sources = engine.get("sources") or []
        if not sources:
            continue
        # FoolSlide Customizable is a user-entered-URL source pointing at
        # 127.0.0.1, not a real site; there is nothing to bundle.
        if "customizable" in (engine.get("name") or "").lower():
            continue
        source = sources[0]  # one row per engine; foolslide sites are single-language
        url = (source.get("homeUrl") or "").rstrip("/")
        if not url:
            continue
        host = bare_host(url)
        if host in ("127.0.0.1", "localhost"):
            continue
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
// Built from .data/engines.json (theme: foolslide) and
// .data/sources_catalog.json (icons + nsfw flags). Every FoolSlide engine
// shares one driver, so all of these sites are served by the generic
// [FoolslideSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/foolslide_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw and any per-site overrides from the upstream subclasses.
const String kCatalogFoolslideJson = r\'\'\'{payload}\'\'\';

List<FoolslideSiteConfig>? _configs;

/// Every bundled FoolSlide site, parsed once.
List<FoolslideSiteConfig> get catalogFoolslideConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogFoolslideJson) as List)
        FoolslideSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, FoolslideSiteConfig> catalogFoolslideByName = {{
  for (final config in catalogFoolslideConfigs) config.name: config,
}};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, FoolslideSiteConfig> catalogFoolslideById = {{
  for (final config in catalogFoolslideConfigs) config.id: config,
}};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogFoolslideSourceRows => [
  for (final config in catalogFoolslideConfigs)
    {{
      'name': config.name,
      'language': config.language,
      'iconUrl': config.iconUrl,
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
