// GENERATED FILE - do not edit by hand.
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
const String kCatalogWpcomicsJson = r'''[{"id":"6168143505244976507","name":"DocTruyen3Q","baseUrl":"https://doctruyen3qhub.fit","langCode":"vi","language":"Manga, Vietnamese","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/vi/doctruyen3q/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularSelector":"div.item-manga div.item","searchSelector":"div.item-manga div.item","genresSelector":".categories-detail ul.nav li:not(.active) a","detailStyle":"manga","chapterListSelector":"div.list-chapter li.row:not(.heading):not([style])","chapterDateSelector":".chapters + div","pageListSelector":"div.page-chapter[id] img","pageImageAttrs":["src","data-src","data-original"],"dateStyle":"dash","gmtOffsetMinutes":420},{"id":"3563992092786616290","name":"NetTruyenCO (unoriginal)","baseUrl":"https://nettruyenar.com","langCode":"vi","language":"Manga, Vietnamese","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/vi/nettruyenco/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularPath":"truyen-tranh-hot","useNetTruyenSorts":true,"chapterApi":true,"chapterApiChapterPath":"/truyen-tranh/{slug}/{chapterSlug}/{chapterId}","pageListSelector":"div.page-chapter > img","pageImageAttrs":["data-src","data-original","src"],"chapterApiComicId":true,"chapterApiSlugStripId":true},{"id":"3129953610837449394","name":"NetTruyenX (unoriginal)","baseUrl":"https://nettruyenx.net","langCode":"vi","language":"Manga, Vietnamese","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/vi/nettruyenx/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularPath":"truyen-tranh-hot","useNetTruyenSorts":true,"chapterApi":true,"chapterApiChapterPath":"/truyen-tranh/{slug}/{chapterSlug}","pageListSelector":"div.page-chapter > img","pageImageAttrs":["data-src","data-original","src"]},{"id":"6861496002170366525","name":"NhatTruyen","baseUrl":"https://nhattruyenqq.com","langCode":"vi","language":"Manga, Vietnamese","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/vi/nhattruyen/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularPath":"truyen-tranh-hot","useNetTruyenSorts":true,"chapterApi":true,"chapterApiChapterPath":"/truyen-tranh/{slug}/{chapterSlug}","pageListSelector":"div.page-chapter > img","pageImageAttrs":["data-src","data-original","src"]},{"id":"2238636513447052332","name":"Raw18","baseUrl":"https://raw18.moe","langCode":"ja","language":"Manga, Japanese","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/ja/raw18/res/mipmap-xhdpi/ic_launcher.png","nsfw":true,"searchPath":"search/manga","popularSelector":"div.items .item","latestSelector":"div.items .item","genresUrlDelimiter":"=","searchGenreParam":"genre","descriptionSelector":"div.detail-content","dateStyle":"iso","gmtOffsetMinutes":0},{"id":"1166901607721102706","name":"Top Truyen","baseUrl":"https://www.toptruyenzone13.com","langCode":"vi","language":"Manga, Vietnamese","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/vi/toptruyen/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularSelector":"div.item-manga div.item","searchSelector":"div.item-manga div.item","genresSelector":".categories-detail ul.nav li:not(.active) a","detailStyle":"manga","chapterListSelector":"div.list-chapter li.row:not(.heading):not([style])","chapterDateSelector":".chapters + div","pageListSelector":"div[id^=page_].page-chapter img","pageImageAttrs":["src"],"dateStyle":"dash","gmtOffsetMinutes":420},{"id":"2385956107618754468","name":"XOXO Comics","baseUrl":"https://xoxocomic.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/xoxocomics/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularPath":"hot-comic","searchPath":"search-comic","latestPath":"comic-update","latestSelector":"li.row","latestThumbSelector":"img","genresPath":"comic-list","genresSelector":"ul.dropdown-menu.megamenu ul.nav li a","genreUsesSearchPath":false,"chapterDateSelector":"div.col-xs-3","chapterPagination":true,"chapterNextPageSelector":"ul.pagination a[rel=next]","chapterPageSuffix":"/all","pageListSelector":"div.page-chapter > img","pageImageAttrs":["data-original","src"],"dateStyle":"slash","gmtOffsetMinutes":0}]''';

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
final Map<String, WpcomicsSiteConfig> catalogWpcomicsByName = {
  for (final config in catalogWpcomicsConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, WpcomicsSiteConfig> catalogWpcomicsById = {
  for (final config in catalogWpcomicsConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogWpcomicsSourceRows => [
  for (final config in catalogWpcomicsConfigs)
    {
      'name': config.name,
      'language': config.language,
      'iconUrl': config.iconUrl,
      'siteUrl': config.baseUrl,
      'isPinned': false,
      'isEnabled': true,
      if (config.baseUrl.isNotEmpty && config.isNsfw) 'nsfw': true,
    },
];
