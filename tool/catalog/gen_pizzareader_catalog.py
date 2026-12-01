#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/pizzareader_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json         - every engine with theme=pizzareader contributes a site
  sources_catalog.json - deduped site names, icons, languages and nsfw flags

One generic [PizzareaderSource] serves every bundled site. Upstream PizzaReader
subclasses only vary base URL, source id and display name, so the generated
config keeps the small JSON API path fields available without host checks.

Usage:
  python3 tool/catalog/gen_pizzareader_catalog.py
  python3 tool/catalog/gen_pizzareader_catalog.py --check   # CI / pre-commit
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "pizzareader_catalog.g.dart"

# Keyed by bare host. Values are merged into the generated site config. The
# bundled subclasses carry only base URL and numeric source id.
OVERRIDES = {}


def build_entries():
    engines = json.load(open(DATA / "engines.json", encoding="utf-8"))
    catalog = {
        row["host"]: row
        for row in json.load(open(DATA / "sources_catalog.json", encoding="utf-8"))
    }

    entries = []
    for engine in engines:
        if engine.get("theme") != "pizzareader":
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
// Built from .data/engines.json (theme: pizzareader) and
// .data/sources_catalog.json (icons + nsfw flags). Every PizzaReader engine
// shares one JSON API driver, so all of these sites are served by the generic
// [PizzareaderSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/pizzareader_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw and any path overrides from the upstream subclasses.
const String kCatalogPizzareaderJson = r\'\'\'{payload}\'\'\';

List<PizzareaderSiteConfig>? _configs;

/// Every bundled PizzaReader site, parsed once.
List<PizzareaderSiteConfig> get catalogPizzareaderConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogPizzareaderJson) as List)
        PizzareaderSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, PizzareaderSiteConfig> catalogPizzareaderByName = {{
  for (final config in catalogPizzareaderConfigs) config.name: config,
}};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, PizzareaderSiteConfig> catalogPizzareaderById = {{
  for (final config in catalogPizzareaderConfigs) config.id: config,
}};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogPizzareaderSourceRows => [
  for (final config in catalogPizzareaderConfigs)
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
