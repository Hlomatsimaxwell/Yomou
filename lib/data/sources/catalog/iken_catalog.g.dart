// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: iken) and
// .data/sources_catalog.json (icons + nsfw flags). Every Iken engine shares
// one Next.js JSON API driver, so all of these sites are served by the generic
// [IkenSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/iken_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl, nsfw.
const String kCatalogIkenJson = r'''[{"id":"2482399499047903203","name":"Azora","baseUrl":"https://azorafly.com","langCode":"ar","language":"Manga, Arabic","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/ar/azora/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"454381816904772144","name":"Hijala Scans","baseUrl":"https://en-hijala.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/hijalascans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"7831933086917318633","name":"Ken Scans","baseUrl":"https://kencomics.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/kenscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"1589747287364201069","name":"Magus Manga","baseUrl":"https://magustoon.org","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/magusmanga/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"419822582289753882","name":"Nyx Scans","baseUrl":"https://nyxscans.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/nyxscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"7776050777496310004","name":"Orion Scans","baseUrl":"https://orion-scans.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/orionscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"3447464472094373275","name":"Renascans","baseUrl":"https://renascans.net","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/renascans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"1931508394363321246","name":"Sana Scans","baseUrl":"https://sanascans.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/sanascans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false}]''';

List<IkenSiteConfig>? _configs;

/// Every bundled Iken site, parsed once.
List<IkenSiteConfig> get catalogIkenConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogIkenJson) as List)
        IkenSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, IkenSiteConfig> catalogIkenByName = {
  for (final config in catalogIkenConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, IkenSiteConfig> catalogIkenById = {
  for (final config in catalogIkenConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogIkenSourceRows => [
  for (final config in catalogIkenConfigs)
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
