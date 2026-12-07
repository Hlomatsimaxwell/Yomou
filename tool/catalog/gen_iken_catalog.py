#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/iken_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json         - every engine with theme=iken contributes a site
  sources_catalog.json - deduped site names, icons, languages and nsfw flags

One generic [IkenSource] serves every bundled site. Iken sites share the same
Next.js JSON API, so no per-host overrides are needed.

Usage:
  python3 tool/catalog/gen_iken_catalog.py
  python3 tool/catalog/gen_iken_catalog.py --check   # CI / pre-commit
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "iken_catalog.g.dart"


def build_entries():
    engines = json.load(open(DATA / "engines.json", encoding="utf-8"))
    catalog = {
        row["host"]: row
        for row in json.load(open(DATA / "sources_catalog.json", encoding="utf-8"))
    }

    entries = []
    for engine in engines:
        if engine.get("theme") != "iken":
            continue
        sources = engine.get("sources") or []
        if not sources:
            continue
        source = sources[0]
        url = (source.get("homeUrl") or "").rstrip("/")
        if not url:
            continue
        host = bare_host(url)
        site = catalog.get(host)
        if not site:
            print(f"warning: no sources_catalog.json row for {host}", file=sys.stderr)
            continue
        entries.append(
            {
                "id": source["id"],
                "name": site["name"].strip() or host,
                "baseUrl": url,
                "langCode": source.get("language"),
                "language": language_label(site.get("langs")),
                "iconUrl": site.get("icon") or "",
                "nsfw": bool(site.get("nsfw")),
            }
        )

    entries.sort(key=lambda entry: entry["name"].lower())
    return entries


def render(entries):
    payload = json.dumps(entries, ensure_ascii=False, separators=(",", ":"))
    return f"""// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: iken) and
// .data/sources_catalog.json (icons + nsfw flags). Every Iken engine shares
// one Next.js JSON API driver, so all of these sites are served by the generic
// [IkenSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/iken_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl, nsfw.
const String kCatalogIkenJson = r'''{payload}''';

List<IkenSiteConfig>? _configs;

/// Every bundled Iken site, parsed once.
List<IkenSiteConfig> get catalogIkenConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogIkenJson) as List)
        IkenSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, IkenSiteConfig> catalogIkenByName = {{
  for (final config in catalogIkenConfigs) config.name: config,
}};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, IkenSiteConfig> catalogIkenById = {{
  for (final config in catalogIkenConfigs) config.id: config,
}};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogIkenSourceRows => [
  for (final config in catalogIkenConfigs)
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
"""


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
