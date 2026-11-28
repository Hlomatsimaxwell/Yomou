#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/keyoapp_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json         - every engine with theme=keyoapp contributes a site
  sources_catalog.json - deduped site names, icons, languages and nsfw flags

One generic [KeyoappSource] serves every bundled site. Upstream's multisrc
driver has two markup generations and a handful of per-site selector
overrides; OVERRIDES below carries those per-site values into the generated
Dart config so the parser never has to check a host name.

Usage:
  python3 tool/catalog/gen_keyoapp_catalog.py
  python3 tool/catalog/gen_keyoapp_catalog.py --check   # CI / pre-commit
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "keyoapp_catalog.g.dart"

# Keyed by bare host. Values are merged into the generated site config; the
# defaults in KeyoappSiteConfig describe the base Keyoapp v1 theme.
OVERRIDES = {
    # Paginated search listing instead of the home-page carousel; the reader
    # moved to an Alpine immersiveReader JSON payload.
    "artlapsa.com": {
        "layout": "modern",
        "detailStyle": "modern",
        "popularMode": "search",
    },
    "kitsunedawn.com": {
        "layout": "modern",
        "detailStyle": "modern",
        "popularMode": "search",
    },
    "ritharscans.com": {
        "layout": "modern",
        "detailStyle": "modern",
        "popularMode": "search",
    },
    # Genz Toons keeps the legacy markup but uses search as its popular
    # listing. Upstream also rate-limits this site; the shared 20s timeout and
    # per-source settings cover that without a host check in the parser.
    "genztoons.org": {"popularMode": "search"},
    # HTMX "ru" theme sites.
    "asmotoon.com": {"variant": "v2"},
    "lunatoons.net": {"variant": "v2"},
    "mistscans.com": {"variant": "v2"},
    "sirenscans.org": {"variant": "v2"},
    # Detail-page selector overrides from the upstream subclasses.
    "erisscans.com": {"detailStyle": "eris"},
    "nyanukafe.com": {
        "detailStyle": "nyanukafe",
        "popularStrategy": "selector",
        "popularSelector": (
            ".series-splide .splide__slide:not(.splide__slide--clone)"
        ),
    },
    "meitoon.org": {
        "popularStrategy": "selector",
        "popularSelector": (
            ".series-splide .splide__slide:not(.splide__slide--clone)"
        ),
    },
    "timelesstoons.org": {
        "popularStrategy": "headingNext",
        "popularHeading": "Trending",
        "popularHeadingTag": "h2",
        "popularSelector": ".group",
        "latestSelector": "div.grid > div.group.latest-poster",
    },
    "writerscans.com": {
        "popularStrategy": "headingNext",
        "popularHeading": "Trending",
        "popularSelector": ".group.overflow-hidden",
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
        if engine.get("theme") != "keyoapp":
            continue
        sources = engine.get("sources") or []
        if not sources:
            continue
        source = sources[0]  # one row per engine; keyoapp sites are single-language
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
// Built from .data/engines.json (theme: keyoapp) and
// .data/sources_catalog.json (icons + nsfw flags). Every Keyoapp engine shares
// one of two markup generations, so all of these sites are served by the
// generic [KeyoappSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/keyoapp_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw, variant, layout, detailStyle, popularMode/Strategy/Heading/Selector
/// and latestSelector.
const String kCatalogKeyoappJson = r\'\'\'{payload}\'\'\';

List<KeyoappSiteConfig>? _configs;

/// Every bundled Keyoapp site, parsed once.
List<KeyoappSiteConfig> get catalogKeyoappConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogKeyoappJson) as List)
        KeyoappSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, KeyoappSiteConfig> catalogKeyoappByName = {{
  for (final config in catalogKeyoappConfigs) config.name: config,
}};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`. Keyoapp ids are the long decimal ids from the upstream engines.
final Map<String, KeyoappSiteConfig> catalogKeyoappById = {{
  for (final config in catalogKeyoappConfigs) config.id: config,
}};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogKeyoappSourceRows => [
  for (final config in catalogKeyoappConfigs)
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
