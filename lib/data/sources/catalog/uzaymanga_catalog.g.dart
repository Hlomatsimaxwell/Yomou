// GENERATED FILE - do not edit by hand.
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
const String kCatalogUzaymangaJson = r'''[{"id":"4839000923958753250","name":"Afrodit Scans","baseUrl":"https://afroditscans.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/afroditscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"5412929724953013469","name":"Elder Manga","baseUrl":"https://eldermanga.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/eldermanga/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"455290087526139932","name":"Eski Mangalar","baseUrl":"https://eskimangalar.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/eskimangalar/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"7878720572813992644","name":"Limon Manga","baseUrl":"https://limonmanga.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/limonmanga/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"6081935924304798514","name":"Manga Kulesi","baseUrl":"https://mangakulesi.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/mangakulesi/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"5906663076478194825","name":"Tenshi Manga","baseUrl":"https://tenshimanga.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/tenshimanga/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"9155782272853059412","name":"Uzay Manga","baseUrl":"https://uzaymanga.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/uzaymanga/res/mipmap-xhdpi/ic_launcher.png","nsfw":false}]''';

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
final Map<String, UzayMangaSiteConfig> catalogUzaymangaByName = {
  for (final config in catalogUzaymangaConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, UzayMangaSiteConfig> catalogUzaymangaById = {
  for (final config in catalogUzaymangaConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogUzaymangaSourceRows => [
  for (final config in catalogUzaymangaConfigs)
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
