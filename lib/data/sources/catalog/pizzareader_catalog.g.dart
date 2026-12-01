// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: pizzareader) and
// .data/sources_catalog.json (icons + nsfw flags). Every PizzaReader engine
// shares one JSON API driver, so all of these sites are served by the generic
// [PizzareaderSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/pizzareader_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw and any path overrides from the upstream subclasses.
const String kCatalogPizzareaderJson = r'''[{"id":"2095949455655924623","name":"Blue Solo","baseUrl":"https://bluesolo.org","langCode":"fr","language":"Manga, French","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/fr/bluesolo/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"4975929166626394514","name":"DDT Team","baseUrl":"https://ddt.hastateam.com","langCode":"it","language":"Manga, Italian","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/it/ddtteam/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"7699632518084274667","name":"FMTEAM","baseUrl":"https://fmteam.fr","langCode":"fr","language":"Manga, French","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/fr/fmteam/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"2773063800266255222","name":"GTO The Great Site","baseUrl":"https://reader.gtothegreatsite.net","langCode":"it","language":"Manga, Italian","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/it/gto/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"3278618591126542009","name":"Hasta Team","baseUrl":"https://reader.hastateam.com","langCode":"it","language":"Manga, Italian","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/it/hastateam/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"4972198006998831006","name":"HNI-Scantrad","baseUrl":"https://hni-scantrad.net","langCode":"all","language":"Manga, Multi-language","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/all/hniscantrad/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"148102640598931038","name":"LupiTeam","baseUrl":"https://lupiteam.net","langCode":"it","language":"Manga, Italian","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/it/lupiteam/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"1528177119657303302","name":"Manga-Corporation","baseUrl":"https://manga-corporation.com","langCode":"fr","language":"Manga, French","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/fr/mangacorporation/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"6272882172599295519","name":"Phoenix Scans","baseUrl":"https://www.phoenixscans.com","langCode":"it","language":"Manga, Italian","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/it/phoenixscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"2102507871480604746","name":"TuttoAnimeManga","baseUrl":"https://tuttoanimemanga.net","langCode":"it","language":"Manga, Italian","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/it/tuttoanimemanga/res/mipmap-xhdpi/ic_launcher.png","nsfw":false}]''';

List<PizzareaderSiteConfig>? _configs;

/// Every bundled PizzaReader site, parsed once.
List<PizzareaderSiteConfig> get catalogPizzareaderConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogPizzareaderJson) as List)
        PizzareaderSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, PizzareaderSiteConfig> catalogPizzareaderByName = {
  for (final config in catalogPizzareaderConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, PizzareaderSiteConfig> catalogPizzareaderById = {
  for (final config in catalogPizzareaderConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogPizzareaderSourceRows => [
  for (final config in catalogPizzareaderConfigs)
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
