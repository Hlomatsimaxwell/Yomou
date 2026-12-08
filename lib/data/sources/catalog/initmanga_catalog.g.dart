// GENERATED FILE - do not edit by hand.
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
const String kCatalogInitmangaJson = r'''[{"id":"1381583102051609700","name":"Koreli Manga","baseUrl":"https://korelimanga.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/korelimanga/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"3174596843279946873","name":"Manga Drama","baseUrl":"https://mangadrama.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/mangadrama/res/mipmap-xhdpi/ic_launcher.png","nsfw":true},{"id":"8370882282338930409","name":"Manga Ruhu","baseUrl":"https://mangaruhu.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/mangaruhu/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"4883620005315879682","name":"Merlin Scans","baseUrl":"https://merlintoon.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/merlinscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"4629101508845138320","name":"Ori Manga","baseUrl":"https://orimanga.net","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/orimanga/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"3730980240510982131","name":"Paradox Scans","baseUrl":"https://paradoxscans.com","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/paradoxscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"1571842183434448758","name":"Ragnar Scans","baseUrl":"https://ragnarscans.net","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/ragnarscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"3737240362254347902","name":"Siyah Melek","baseUrl":"https://siyahmelek.my","langCode":"tr","language":"Manga, Turkish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/tr/siyahmelek/res/mipmap-xhdpi/ic_launcher.png","nsfw":true}]''';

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
final Map<String, InitmangaSiteConfig> catalogInitmangaByName = {
  for (final config in catalogInitmangaConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, InitmangaSiteConfig> catalogInitmangaById = {
  for (final config in catalogInitmangaConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogInitmangaSourceRows => [
  for (final config in catalogInitmangaConfigs)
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
