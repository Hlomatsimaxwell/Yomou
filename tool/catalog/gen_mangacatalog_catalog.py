#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/mangacatalog_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json              - every engine with theme=mangacatalog contributes a site
  sources_catalog.json      - deduped site names, icons, languages and nsfw flags
  mangacatalog_sources.json - per-site (title, path) lists from the upstream
                              extension classes
  mangacatalog_covers.json  - committed detail-page covers, keyed by the same
                              site slug and path (refreshed by
                              fetch_mangacatalog_covers.py)

One generic [MangaCatalogSource] serves every bundled site. Upstream's
multisrc driver has a few per-site markup overrides; OVERRIDES below carries
those into the generated Dart config so the parser never checks a host name.

Usage:
  python3 tool/catalog/gen_mangacatalog_catalog.py
  python3 tool/catalog/gen_mangacatalog_catalog.py --check   # CI / pre-commit
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "mangacatalog_catalog.g.dart"
COVERS = ROOT / "tool/catalog/mangacatalog_covers.json"

# Keyed by bare host. Values are merged into the generated site config; the
# defaults in MangaCatalogSiteConfig describe the base MangaCatalog theme.
OVERRIDES = {
    "ww12.readsnk.com": {"chapterStyle": "column"},
    "readberserk.com": {
        "detailStyle": "card",
        "chapterStyle": "table",
        "chapterLinkSelector": "a.btn-primary",
        "pageStyle": "pages",
    },
    "ww7.readopm.com": {
        "detailStyle": "card",
        "titlePrefix": "Manga: ",
        "chapterStyle": "table",
    },
    "w82.thetowerofgod.com": {
        "detailStyle": "tower",
        "chapterStyle": "tower",
        "pageStyle": "lazy",
    },
}


def build_entries():
    engines = json.load(open(DATA / "engines.json", encoding="utf-8"))
    catalog = {
        row["host"]: row
        for row in json.load(open(DATA / "sources_catalog.json", encoding="utf-8"))
    }
    source_lists = json.load(
        open(DATA / "mangacatalog_sources.json", encoding="utf-8")
    )
    covers = json.load(open(COVERS, encoding="utf-8"))

    entries = []
    for engine in engines:
        if engine.get("theme") != "mangacatalog":
            continue
        sources = engine.get("sources") or []
        if not sources:
            continue
        source = sources[0]  # one row per engine; these sites are single-language
        url = (source.get("homeUrl") or "").rstrip("/")
        if not url:
            continue
        host = bare_host(url)
        site = catalog.get(host)
        if not site:
            print(f"warning: no sources_catalog.json row for {host}", file=sys.stderr)
            continue
        slug = engine["path"].rsplit("/", 1)[-1]
        site_list = source_lists.get(slug)
        if not site_list:
            print(f"warning: no mangacatalog_sources.json row for {slug}", file=sys.stderr)
            continue
        site_covers = covers.get(slug, {})
        site_entries = [
            {**item, "cover": site_covers[item["path"]]}
            if item["path"] in site_covers else item
            for item in site_list["entries"]
        ]
        entry = {
            "id": source["id"],
            "name": site["name"].strip() or host,
            "baseUrl": url,
            "langCode": source.get("language"),
            "language": language_label(site.get("langs")),
            "iconUrl": site.get("icon") or "",
            "nsfw": bool(site.get("nsfw")),
            "entries": site_entries,
        }
        entry.update(OVERRIDES.get(host, {}))
        entries.append(entry)

    entries.sort(key=lambda entry: entry["name"].lower())
    return entries


def render(entries):
    payload = json.dumps(entries, ensure_ascii=False, separators=(",", ":"))
    return f'''// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: mangacatalog),
// .data/sources_catalog.json (icons + nsfw flags) and
// .data/mangacatalog_sources.json (each site's fixed manga list) and
// tool/catalog/mangacatalog_covers.json (baked detail-page covers). Every
// MangaCatalog engine is served by the generic [MangaCatalogSource] rather
// than one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/mangacatalog_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw, each site's fixed manga entries (title, path, cover), and the markup
/// overrides.
const String kCatalogMangaCatalogJson = r\'\'\'{payload}\'\'\';

List<MangaCatalogSiteConfig>? _configs;

/// Every bundled MangaCatalog site, parsed once.
List<MangaCatalogSiteConfig> get catalogMangaCatalogConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogMangaCatalogJson) as List)
        MangaCatalogSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, MangaCatalogSiteConfig> catalogMangaCatalogByName = {{
  for (final config in catalogMangaCatalogConfigs) config.name: config,
}};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`. These ids are the long decimal ids from the upstream engines.
final Map<String, MangaCatalogSiteConfig> catalogMangaCatalogById = {{
  for (final config in catalogMangaCatalogConfigs) config.id: config,
}};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogMangaCatalogSourceRows => [
  for (final config in catalogMangaCatalogConfigs)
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
