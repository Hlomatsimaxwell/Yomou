#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/initmanga_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json         - every engine with theme=initmanga contributes a site
  sources_catalog.json - deduped site names, icons, languages and nsfw flags

One generic [InitmangaSource] serves every bundled site.

Usage:
  python3 tool/catalog/gen_initmanga_catalog.py
  python3 tool/catalog/gen_initmanga_catalog.py --check   # CI / pre-commit
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "initmanga_catalog.g.dart"


def build_entries():
    engines = json.load(open(DATA / "engines.json", encoding="utf-8"))
    catalog = {
        row["host"]: row
        for row in json.load(open(DATA / "sources_catalog.json", encoding="utf-8"))
    }

    entries = []
    for engine in engines:
        if engine.get("theme") != "initmanga":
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
        entries.append(
            {
                "id": source["id"],
                "name": name,
                "baseUrl": url,
                "langCode": source.get("language") or "en",
                "language": language_label(site.get("langs")) if site.get("langs") else (
                    "Manga, Turkish" if source.get("language") == "tr" else "Manga, English"
                ),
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
// Built from .data/engines.json (theme: initmanga) and
// .data/sources_catalog.json (icons + nsfw flags). Every InitManga engine
// shares one WP/InitManga driver, so all of these sites are served by the
// generic [InitmangaSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/initmanga_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl, nsfw.
const String kCatalogInitmangaJson = r'''{payload}''';

List<InitmangaSiteConfig>? _configs;

/// Every bundled InitManga site, parsed once.
List<InitmangaSiteConfig> get catalogInitmangaConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogInitmangaJson) as List)
        InitmangaSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, InitmangaSiteConfig> catalogInitmangaByName = {{
  for (final config in catalogInitmangaConfigs) config.name: config,
}};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, InitmangaSiteConfig> catalogInitmangaById = {{
  for (final config in catalogInitmangaConfigs) config.id: config,
}};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogInitmangaSourceRows => [
  for (final config in catalogInitmangaConfigs)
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
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    content = render(build_entries())
    if args.check:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != content:
            print(f"{OUT.relative_to(ROOT)} is out of date. Run: python3 tool/catalog/gen_initmanga_catalog.py")
            sys.exit(1)
        print("initmanga catalog OK")
        return
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(content, encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)} ({len(build_entries())} sites)")


if __name__ == "__main__":
    main()
