#!/usr/bin/env python3
"""Generate lib/data/sources/catalog/wpcomics_catalog.g.dart.

Input (all local, gitignored under .data/):
  engines.json         - every engine with theme=wpcomics contributes a site
  sources_catalog.json - deduped site names, icons, languages and nsfw flags

One generic [WpcomicsSource] serves every bundled site. Upstream ships one
multisrc driver for these WordPress-theme sites; the generated config carries
the per-site paths, selectors, detail/chapter markup family and date style so
the parser never has to check a host name.

Usage:
  python3 tool/catalog/gen_wpcomics_catalog.py
  python3 tool/catalog/gen_wpcomics_catalog.py --check   # CI / pre-commit
"""
import argparse
import json
import sys

from catalog_common import CATALOG_DIR, DATA, ROOT, bare_host, language_label

OUT = CATALOG_DIR / "wpcomics_catalog.g.dart"

# Sites that moved to a new domain since the extension metadata was written.
# The engine still points at the old host, but every request must go to the
# live one; the old host now only prints a migration banner.
BASE_URL_OVERRIDES = {
    "raw18.pink": "https://raw18.moe",
}

# Keyed by bare host (before BASE_URL_OVERRIDES rewrites it). Values are merged
# into the generated site config; the defaults in WpcomicsSiteConfig describe
# upstream's base WPComics class. Only real per-site differences live here.
#
# XOXO fixes the 404 that its image CDN returns (Kotatsu interceptor), sets
# MM/dd/yyyy dates with no offset, and pages its chapter list with `/all`.
XOXO = {
    "popularPath": "hot-comic",
    "searchPath": "search-comic",
    "latestPath": "comic-update",
    "latestSelector": "li.row",
    "latestThumbSelector": "img",
    "genresPath": "comic-list",
    "genresSelector": "ul.dropdown-menu.megamenu ul.nav li a",
    "genreUsesSearchPath": False,
    "chapterDateSelector": "div.col-xs-3",
    "chapterPagination": True,
    "chapterNextPageSelector": "ul.pagination a[rel=next]",
    "chapterPageSuffix": "/all",
    "pageListSelector": "div.page-chapter > img",
    "pageImageAttrs": ["data-original", "src"],
    "dateStyle": "slash",
    "gmtOffsetMinutes": 0,
}

# Raw18 keeps upstream's `hot` popular path but labels cards as `<article>`,
# moves its search to `search/manga`, sends genres as a query parameter, and
# prints ISO timestamps. Its chapter rows are classic `div.col-xs-4` cells.
RAW18 = {
    "searchPath": "search/manga",
    "popularSelector": "div.items .item",
    "latestSelector": "div.items .item",
    "genresUrlDelimiter": "=",
    "searchGenreParam": "genre",
    "descriptionSelector": "div.detail-content",
    "dateStyle": "iso",
    "gmtOffsetMinutes": 0,
}

# DocTruyen3Q and TopTruyen use the theme's newer `item-manga`/`title-manga`
# detail markup, a styled-attribute-free chapter row, and the `.chapters + div`
# date cell. DocTruyen3Q serves reader images from `src` first.
DOC_TRUYEN = {
    "popularSelector": "div.item-manga div.item",
    "searchSelector": "div.item-manga div.item",
    "genresSelector": ".categories-detail ul.nav li:not(.active) a",
    "detailStyle": "manga",
    "chapterListSelector": "div.list-chapter li.row:not(.heading):not([style])",
    "chapterDateSelector": ".chapters + div",
    "pageListSelector": "div.page-chapter[id] img",
    "pageImageAttrs": ["src", "data-src", "data-original"],
    "dateStyle": "dash",
    "gmtOffsetMinutes": 420,
}

TOP_TRUYEN = {
    **DOC_TRUYEN,
    "pageListSelector": "div[id^=page_].page-chapter img",
    "pageImageAttrs": ["src"],
}

# The three NetTruyen-family sites all read their chapters from the site's
# `ComicService.asmx/ChapterList` JSON endpoint behind Cloudflare. NetTruyenCO
# additionally needs the numeric comic id and puts it in the chapter URL; its
# manga slug also has a trailing `-<id>` the API does not want.
NETTRUYEN_BASE = {
    "popularPath": "truyen-tranh-hot",
    "useNetTruyenSorts": True,
    "chapterApi": True,
    "chapterApiChapterPath": "/truyen-tranh/{slug}/{chapterSlug}",
    "pageListSelector": "div.page-chapter > img",
    "pageImageAttrs": ["data-src", "data-original", "src"],
}

NETTRUYEN_CO = {
    **NETTRUYEN_BASE,
    "chapterApiComicId": True,
    "chapterApiSlugStripId": True,
    "chapterApiChapterPath": "/truyen-tranh/{slug}/{chapterSlug}/{chapterId}",
}

OVERRIDES = {
    "xoxocomic.com": XOXO,
    "raw18.pink": RAW18,
    "doctruyen3qhub.fit": DOC_TRUYEN,
    "nettruyenar.com": NETTRUYEN_CO,
    "nettruyenx.net": NETTRUYEN_BASE,
    "nhattruyenqq.com": NETTRUYEN_BASE,
    "toptruyenzone13.com": TOP_TRUYEN,
}


def build_entries():
    engines = json.load(open(DATA / "engines.json", encoding="utf-8"))
    catalog = {
        row["host"]: row
        for row in json.load(open(DATA / "sources_catalog.json", encoding="utf-8"))
    }

    entries = []
    for engine in engines:
        if engine.get("theme") != "wpcomics":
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
        if not langs or source.get("language") == "all":
            language = "Manga, All"
            lang_code = "all"
        else:
            language = language_label(langs)
            lang_code = source.get("language") or "en"
        home_url = BASE_URL_OVERRIDES.get(host, url)
        entry = {
            "id": source["id"],
            "name": name,
            "baseUrl": home_url,
            "langCode": lang_code,
            "language": language,
            "iconUrl": site.get("icon") or "",
            "nsfw": bool(site.get("nsfw", False)),
            **OVERRIDES.get(host, {}),
        }
        entries.append(entry)

    entries.sort(key=lambda entry: entry["name"].lower())
    return entries


def render(entries):
    payload = json.dumps(entries, ensure_ascii=False, separators=(",", ":"))
    return f"""// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: wpcomics) and
// .data/sources_catalog.json (icons + nsfw flags). Every WPComics engine
// shares one WordPress-theme driver, so all of these sites are served by the
// generic [WpcomicsSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/wpcomics_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw plus only the per-site fields that differ from the config defaults.
const String kCatalogWpcomicsJson = r'''{payload}''';

List<WpcomicsSiteConfig>? _configs;

/// Every bundled WPComics site, parsed once.
List<WpcomicsSiteConfig> get catalogWpcomicsConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogWpcomicsJson) as List)
        WpcomicsSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, WpcomicsSiteConfig> catalogWpcomicsByName = {{
  for (final config in catalogWpcomicsConfigs) config.name: config,
}};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, WpcomicsSiteConfig> catalogWpcomicsById = {{
  for (final config in catalogWpcomicsConfigs) config.id: config,
}};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogWpcomicsSourceRows => [
  for (final config in catalogWpcomicsConfigs)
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
            print(f'{OUT} is out of date. Run: python3 tool/catalog/gen_wpcomics_catalog.py')
            sys.exit(1)
        print(f'{OUT} is up to date ({len(entries)} entries)')
        return

    OUT.write_text(content, encoding='utf-8')
    print(f'Wrote {OUT} ({len(entries)} entries)')


if __name__ == '__main__':
    main()
