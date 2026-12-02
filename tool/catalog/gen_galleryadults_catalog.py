#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/galleryadults_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json         - every engine with theme=galleryadults contributes sources
  sources_catalog.json - deduped site names, icons, languages and nsfw flags

One generic [GalleryAdultsSource] serves every bundled site. Upstream
GalleryAdults engines share a common gallery shape with per-engine overrides;
the generated config keeps engine and language so the parser has no host checks.

Usage:
  python3 tool/catalog/gen_galleryadults_catalog.py
  python3 tool/catalog/gen_galleryadults_catalog.py --check
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "galleryadults_catalog.g.dart"

ENGINE_BY_NAME = {
    "AsmHentai": "asmhentai",
    "HentaiEnvy": "hentaienvy",
    "HentaiEra": "hentaiera",
    "HentaiFox": "hentaifox",
    "HentaiRox": "hentairox",
    "HentaiZap": "hentaizap",
    "IMHentai": "imhentai",
    "NHentai.to": "nhentaito",
    "NHentai.xxx": "nhentaixxx",
}


def build_entries():
    engines = json.load(open(DATA / "engines.json", encoding="utf-8"))
    catalog = {
        row["host"]: row
        for row in json.load(open(DATA / "sources_catalog.json", encoding="utf-8"))
    }

    entries = []
    for engine in engines:
        if engine.get("theme") != "galleryadults":
            continue
        engine_name = engine.get("name")
        engine_key = ENGINE_BY_NAME.get(engine_name)
        if not engine_key:
            print(f"warning: unknown galleryadults engine {engine_name}", file=sys.stderr)
            continue
        for source in engine.get("sources") or []:
            url = (source.get("homeUrl") or "").rstrip("/")
            if not url:
                continue
            host = bare_host(url)
            site = catalog.get(host)
            if not site:
                print(f"warning: no sources_catalog.json row for {host}", file=sys.stderr)
                continue
            lang = source.get("language") or "all"
            entry = {
                "id": source["id"],
                "name": site["name"].strip() or engine_name,
                "baseUrl": url,
                "engine": engine_key,
                "langCode": lang,
                "language": language_label([lang]),
                "iconUrl": site.get("icon") or "",
                "nsfw": bool(site.get("nsfw", True)),
            }
            entries.append(entry)

    entries.sort(key=lambda e: (e["name"].lower(), e["langCode"]))
    return entries


def render(entries):
    payload = json.dumps(entries, ensure_ascii=False, separators=(",", ":"))
    return f'''// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: galleryadults) and
// .data/sources_catalog.json (icons + nsfw flags). Every GalleryAdults engine
// shares a common gallery shape, so all of these sites are served by the
// generic [GalleryAdultsSource] with per-engine config.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/galleryadults_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, engine, langCode, language,
/// iconUrl, nsfw.
const String kCatalogGalleryAdultsJson = r\'\'\'{payload}\'\'\';

List<GalleryAdultsSiteConfig>? _configs;

/// Every bundled GalleryAdults site, parsed once.
List<GalleryAdultsSiteConfig> get catalogGalleryAdultsConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogGalleryAdultsJson) as List)
        GalleryAdultsSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name. Language variants share a name;
/// resolve to English, then all, then first.
final Map<String, GalleryAdultsSiteConfig> catalogGalleryAdultsByName = () {{
  final byName = <String, List<GalleryAdultsSiteConfig>>{{}};
  for (final config in catalogGalleryAdultsConfigs) {{
    byName.putIfAbsent(config.name, () => []).add(config);
  }}
  return {{
    for (final entry in byName.entries)
      entry.key: entry.value.firstWhere(
        (c) => c.langCode == 'en',
        orElse: () => entry.value.firstWhere(
          (c) => c.langCode == 'all',
          orElse: () => entry.value.first,
        ),
      ),
  }};
}}();

/// All variants keyed by display name.
final Map<String, List<GalleryAdultsSiteConfig>>
    catalogGalleryAdultsVariantsByName = () {{
  final byName = <String, List<GalleryAdultsSiteConfig>>{{}};
  for (final config in catalogGalleryAdultsConfigs) {{
    byName.putIfAbsent(config.name, () => []).add(config);
  }}
  return byName;
}}();

/// The same sites keyed by id.
final Map<String, GalleryAdultsSiteConfig> catalogGalleryAdultsById = {{
  for (final config in catalogGalleryAdultsConfigs) config.id: config,
}};

/// Source-list rows for the catalog. One row per engine/site, not per language.
List<Map<String, dynamic>> get catalogGalleryAdultsSourceRows {{
  final seen = <String>{{}};
  final rows = <Map<String, dynamic>>[];
  for (final config in catalogGalleryAdultsConfigs) {{
    if (!seen.add(config.name)) continue;
    rows.add({{
      'name': config.name,
      'language': 'Manga, Multi-language',
      'iconUrl': config.iconUrl,
      'siteUrl': config.baseUrl,
      'isPinned': false,
      'isEnabled': true,
      if (config.isNsfw) 'nsfw': true,
    }});
  }}
  return rows;
}}
'''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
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


if __name__ == '__main__':
    raise SystemExit(main())
