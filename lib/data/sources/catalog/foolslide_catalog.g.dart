// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: foolslide) and
// .data/sources_catalog.json (icons + nsfw flags). Every FoolSlide engine
// shares one driver, so all of these sites are served by the generic
// [FoolslideSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/foolslide_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw and any per-site overrides from the upstream subclasses.
const String kCatalogFoolslideJson = r'''[{"id":"4722346859737894698","name":"Death Toll Scans","baseUrl":"https://reader.deathtollscans.net","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/deathtollscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"adultGate":true},{"id":"1779918793601923139","name":"Juin Jutsu Team Reader","baseUrl":"https://www.juinjutsureader.ovh","langCode":"it","language":"Manga, Italian","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/it/juinjutsuteamreader/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularSelector":"div.series_element","searchSelector":"div.series_element","chapterListSelector":"div.group_comic div.element","detailTitleSelector":"div.title_high","detailInfoSelector":"div.info_comic","detailThumbnailSelector":"div.thumbnail_comic img","stripNumericChapterTitles":true},{"id":"1420213267345607410","name":"Lolivault","baseUrl":"https://lector.lolivault.net","langCode":"es","language":"Manga, Spanish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/es/lolivault/res/mipmap-xhdpi/ic_launcher.png","nsfw":true,"adultGate":true},{"id":"3478835885302345699","name":"Mangatellers","baseUrl":"https://reader.mangatellers.gr","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/mangatellers/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"3505996597464989970","name":"Menudo-Fansub","baseUrl":"https://www.menudo-fansub.com","langCode":"es","language":"Manga, Spanish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/es/menudofansub/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"urlModifier":"/slide"},{"id":"7816508865953731299","name":"NIFTeam","baseUrl":"https://read-nifteam.info","langCode":"it","language":"Manga, Italian","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/it/nifteam/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"urlModifier":"/slide"},{"id":"6241339222563280170","name":"Pzykosis666HFansub","baseUrl":"https://lector.pzykosis666hfansub.com","langCode":"es","language":"Manga, Spanish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/lib-multisrc/foolslide/res/mipmap-xhdpi/ic_launcher.png","nsfw":true,"adultGate":true}]''';

List<FoolslideSiteConfig>? _configs;

/// Every bundled FoolSlide site, parsed once.
List<FoolslideSiteConfig> get catalogFoolslideConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogFoolslideJson) as List)
        FoolslideSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, FoolslideSiteConfig> catalogFoolslideByName = {
  for (final config in catalogFoolslideConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`.
final Map<String, FoolslideSiteConfig> catalogFoolslideById = {
  for (final config in catalogFoolslideConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogFoolslideSourceRows => [
  for (final config in catalogFoolslideConfigs)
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
