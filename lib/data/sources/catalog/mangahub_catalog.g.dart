// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: mangahub) and
// .data/sources_catalog.json (icons + nsfw flags). Every Mangahub engine
// shares one multisrc driver, so all of these sites are served by the generic
// [MangahubSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/mangahub_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw and the path/query overrides from the upstream subclasses.
const String kCatalogMangahubJson = r'''[{"id":"6314378952940608115","name":"1Manga.co","baseUrl":"https://1manga.co","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/lib-multisrc/mangahub/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"8144054169452081697","name":"MangaFox.fun","baseUrl":"https://mangafox.fun","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/lib-multisrc/mangahub/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"3901872639081578162","name":"MangaHere.onl","baseUrl":"https://mangahere.onl","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/lib-multisrc/mangahub/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"4758858684982406533","name":"MangaHub.io","baseUrl":"https://mangahub.io","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/mangahubio/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"6491120161556233904","name":"Mangakakalot.fun","baseUrl":"https://mangakakalot.fun","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/lib-multisrc/mangahub/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"678343830630527432","name":"MangaNel","baseUrl":"https://manganel.me","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/lib-multisrc/mangahub/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"5320360676060919240","name":"MangaOnline.fun","baseUrl":"https://mangaonline.fun","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/lib-multisrc/mangahub/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"7661417715431651982","name":"MangaPanda.onl","baseUrl":"https://mangapanda.onl","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/mangapandaonl/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"2527199067559866087","name":"MangaReader.site","baseUrl":"https://mangareader.site","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/mangareadersite/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"868511056418443637","name":"MangaToday","baseUrl":"https://mangatoday.fun","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/lib-multisrc/mangahub/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"1622381620031536307","name":"OneManga.info","baseUrl":"https://onemanga.info","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/lib-multisrc/mangahub/res/mipmap-xhdpi/ic_launcher.png","nsfw":false}]''';

List<MangahubSiteConfig>? _configs;

/// Every bundled Mangahub site, parsed once.
List<MangahubSiteConfig> get catalogMangahubConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogMangahubJson) as List)
        MangahubSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, MangahubSiteConfig> catalogMangahubByName = {
  for (final config in catalogMangahubConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`. Mangahub ids are the long decimal ids from the upstream engines.
final Map<String, MangahubSiteConfig> catalogMangahubById = {
  for (final config in catalogMangahubConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogMangahubSourceRows => [
  for (final config in catalogMangahubConfigs)
    {
      'name': config.name,
      'language': config.language,
      'iconUrl': config.iconUrl,
      // The site itself, not the shared thumbnail CDN its icon lives on.
      'siteUrl': config.baseUrl,
      'isPinned': false,
      'isEnabled': true,
      if (config.baseUrl.isNotEmpty && config.isNsfw) 'nsfw': true,
    },
];
