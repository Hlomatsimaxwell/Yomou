#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/uzaymanga_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json         - every engine with theme=uzaymanga contributes a site
  sources_catalog.json - deduped site names, icons, languages and nsfw flags

One generic [UzayMangaSource] serves every bundled site.

Usage:
  python3 tool/catalog/gen_uzaymanga_catalog.py
  python3 tool/catalog/gen_uzaymanga_catalog.py --check   # CI / pre-commit
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "uzaymanga_catalog.g.dart"


def build_entries():
    engines = json.load(open(DATA / "engines.json", encoding="utf-8"))
    catalog = {
        row["host"]: row
        for row in json.load(open(DATA / "sources_catalog.json", encoding="utf-8"))
    }

    entries = []
    for engine in engines:
        if engine.get("theme") != "uzaymanga":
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
            site = {}
        name = (site.get("name") or engine.get("name") or host).strip()
        langs = site.get("langs") or []
        if not langs or langs == ['all'] or source.get('language') == 'all':
            language = 'Manga, All'
            lang_code = 'all'
        else:
            language = language_label(langs)
            lang_code = source.get('language') or 'tr'
        entries.append(
            {
                "id": source["id"],
                "name": name,
                "baseUrl": url,
                "langCode": lang_code,
                "language": language,
                "iconUrl": site.get("icon") or "",
                "nsfw": bool(site.get("nsfw", False)),
            }
        )

    entries.sort(key=lambda entry: entry["name"].lower())
    return entries


def render(entries):
    payload = json.dumps(entries, ensure_ascii=False, separators=(",", ":"))
    return f"""// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: uzaymanga) and
// .data/sources_catalog.json (icons + nsfw flags). Every UzayManga engine
// shares one SvelteKit/UzayManga driver, so all of these sites are served by
// the generic [UzayMangaSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/uzaymanga_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl, nsfw.
const String kCatalogUzaymangaJson = r'''{payload}''';

List<UzayMangaSiteConfig>? _configs;

/// Every bundled UzayManga site, parsed once.
List<UzayMangaSiteConfig> get catalogUzaymangaConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogUzaymangaJson) as List)
        UzayMangaSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, UzayMangaSiteConfig> catalogUzaymangaByName = {{
  for (final config in catalogUzaymangaConfigs) config.name: config,
}};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, UzayMangaSiteConfig> catalogUzaymangaById = {{
  for (final config in catalogUzaymangaConfigs) config.id: config,
}};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogUzaymangaSourceRows => [
  for (final config in catalogUzaymangaConfigs)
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
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()

    entries = build_entries()
    content = render(entries)
    if args.check:
        if not OUT.exists() or OUT.read_text(encoding='utf-8') != content:
            print(f'{OUT} is out of date. Run: python3 tool/catalog/gen_uzaymanga_catalog.py')
            sys.exit(1)
        print(f'{OUT} is up to date ({len(entries)} entries)')
        return

    OUT.write_text(content, encoding='utf-8')
    print(f'Wrote {OUT} ({len(entries)} entries)')


if __name__ == '__main__':
    main()
