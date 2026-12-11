// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: masonry) and
// .data/sources_catalog.json (icons + nsfw flags). Every Masonry engine
// shares one WP/Masonry gallery driver, so all of these sites are served by
// the generic [MasonrySource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/masonry_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl, nsfw.
const String kCatalogMasonryJson = r'''[{"id":"6842598531101194683","name":"Elite Babes","baseUrl":"https://www.elitebabes.com","langCode":"all","language":"Manga, All","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/all/elitebabes/res/mipmap-xhdpi/ic_launcher.png","nsfw":true},{"id":"9185590742756804817","name":"Femjoy Hunter","baseUrl":"https://www.femjoyhunter.com","langCode":"all","language":"Manga, All","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/all/femjoyhunter/res/mipmap-xhdpi/ic_launcher.png","nsfw":true},{"id":"2424130356866336342","name":"FTV Hunter","baseUrl":"https://www.ftvhunter.com","langCode":"all","language":"Manga, All","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/all/ftvhunter/res/mipmap-xhdpi/ic_launcher.png","nsfw":true},{"id":"8421979328901634475","name":"Joymii Hub","baseUrl":"https://www.joymiihub.com","langCode":"all","language":"Manga, All","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/all/joymiihub/res/mipmap-xhdpi/ic_launcher.png","nsfw":true},{"id":"3567512546321944475","name":"Metart Hunter","baseUrl":"https://www.metarthunter.com","langCode":"all","language":"Manga, All","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/all/metarthunter/res/mipmap-xhdpi/ic_launcher.png","nsfw":true},{"id":"1082062847119890629","name":"Playmate Hunter","baseUrl":"https://pmatehunter.com","langCode":"all","language":"Manga, All","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/all/playmatehunter/res/mipmap-xhdpi/ic_launcher.png","nsfw":true},{"id":"7425515716363969566","name":"XArt Hunter","baseUrl":"https://www.xarthunter.com","langCode":"all","language":"Manga, All","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/all/xarthunter/res/mipmap-xhdpi/ic_launcher.png","nsfw":true}]''';

List<MasonrySiteConfig>? _configs;

/// Every bundled Masonry site, parsed once.
List<MasonrySiteConfig> get catalogMasonryConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogMasonryJson) as List)
        MasonrySiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, MasonrySiteConfig> catalogMasonryByName = {
  for (final config in catalogMasonryConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, MasonrySiteConfig> catalogMasonryById = {
  for (final config in catalogMasonryConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogMasonrySourceRows => [
  for (final config in catalogMasonryConfigs)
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
