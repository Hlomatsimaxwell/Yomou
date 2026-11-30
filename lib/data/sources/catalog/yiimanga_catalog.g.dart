// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: yiimanga) and
// .data/sources_catalog.json (icons + nsfw flags). Every Yiimanga engine
// shares one multisrc driver, so all of these sites are served by the generic
// [YiimangaSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/yiimanga_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw, mangaPath, searchParam, popularPath/Style, detailStyle, genrePath,
/// genrePageStyle and genreMode.
const String kCatalogYiimangaJson = r'''[{"id":"3992984777516935224","name":"4PornComic","baseUrl":"https://4porncomic.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/fourporncomic/res/mipmap-xhdpi/ic_launcher.png","nsfw":true,"mangaPath":"comic","searchParam":"q","popularPath":"porn-comics"},{"id":"3598862142817438721","name":"Hentai20 (Unoriginal)","baseUrl":"https://hentai20.lol","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/hentai20lol/res/mipmap-xhdpi/ic_launcher.png","nsfw":true,"popularPath":"manga-lists"},{"id":"8701445043633550960","name":"LeerManhwas","baseUrl":"https://leermanhwas.com","langCode":"es","language":"Manga, Spanish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/es/leermanhwas/res/mipmap-xhdpi/ic_launcher.png","nsfw":true,"mangaPath":"manhwa","genrePath":"genero","genreMode":"spanish"},{"id":"1509372624702907317","name":"Manhwa18TX","baseUrl":"https://manhwa18tx.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/manhwa18tx/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"mangaPath":"manhwa","searchParam":"q","detailStyle":"manga-detail"},{"id":"397029358682805931","name":"ManhwaBuddy","baseUrl":"https://manhwabuddy.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/manhwabuddy/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"mangaPath":"manhwa","popularStyle":"home"},{"id":"562792527363909585","name":"Manhwaddict","baseUrl":"https://manhwaddict.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/manhwaddict/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"searchParam":"q","detailStyle":"post-title"},{"id":"7576857265985588198","name":"ManhwaGalaxy","baseUrl":"https://manhwagalaxy.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/manhwagalaxy/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"mangaPath":"manhwa","searchParam":"q","detailStyle":"post-title"},{"id":"6460882153975501439","name":"ManhwaOnline","baseUrl":"https://manhwaonline.org","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/manhwaonline/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularPath":"webtoons"},{"id":"2242106898634732967","name":"MyReadingComic","baseUrl":"https://myreadingcomic.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/myreadingcomic/res/mipmap-xhdpi/ic_launcher.png","nsfw":true,"mangaPath":"comic","searchParam":"q","popularPath":"porn-comics"},{"id":"6910135245684799124","name":"TmoManhwa","baseUrl":"https://tmomanhwa.com","langCode":"es","language":"Manga, Spanish","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/es/tmomanhwa/res/mipmap-xhdpi/ic_launcher.png","nsfw":true,"mangaPath":"manhwa","genrePath":"genero","genreMode":"spanish"},{"id":"339438238793535753","name":"ToonGod (Unoriginal)","baseUrl":"https://toongod.cc","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/toongodcc/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"mangaPath":"webtoon","popularPath":"webtoons","genrePageStyle":"number"},{"id":"2975409305226490397","name":"YaoiScan (Unoriginal)","baseUrl":"https://yaoiscan.me","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/yaoiscanme/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"mangaPath":"read","searchParam":"q","detailStyle":"post-title"}]''';

List<YiimangaSiteConfig>? _configs;

/// Every bundled Yiimanga site, parsed once.
List<YiimangaSiteConfig> get catalogYiimangaConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogYiimangaJson) as List)
        YiimangaSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, YiimangaSiteConfig> catalogYiimangaByName = {
  for (final config in catalogYiimangaConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`. Yiimanga ids are the long decimal ids from the upstream engines.
final Map<String, YiimangaSiteConfig> catalogYiimangaById = {
  for (final config in catalogYiimangaConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogYiimangaSourceRows => [
  for (final config in catalogYiimangaConfigs)
    {
      'name': config.name,
      'language': config.language,
      'iconUrl': config.iconUrl,
      // The site itself, not the CDN its icon happens to live on.
      'siteUrl': config.baseUrl,
      'isPinned': false,
      'isEnabled': true,
      if (config.baseUrl.isNotEmpty && config.isNsfw) 'nsfw': true,
    },
];
