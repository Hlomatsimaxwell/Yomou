// GENERATED FILE - do not edit by hand.
//
// Built from .data/engines.json (theme: keyoapp) and
// .data/sources_catalog.json (icons + nsfw flags). Every Keyoapp engine shares
// one of two markup generations, so all of these sites are served by the
// generic [KeyoappSource] instead of one hand-written class per site.
//
// ignore_for_file: lines_longer_than_80_chars

import 'dart:convert';

import 'package:yomou/data/models/keyoapp_site_config.dart';

/// Compact catalog payload: id, name, baseUrl, langCode, language, iconUrl,
/// nsfw, variant, layout, detailStyle, popularMode/Strategy/Heading/Selector
/// and latestSelector.
const String kCatalogKeyoappJson = r'''[{"id":"734404203508686053","name":"Art Lapsa","baseUrl":"https://artlapsa.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/artlapsa/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"layout":"modern","detailStyle":"modern","popularMode":"search"},{"id":"2076371496779298312","name":"Asmodeus Scans","baseUrl":"https://asmotoon.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/asmotoon/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"variant":"v2"},{"id":"8358420357808595754","name":"Eris Scans","baseUrl":"https://erisscans.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/erisscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"detailStyle":"eris"},{"id":"1061713767402958340","name":"Genz Toons","baseUrl":"https://genztoons.org","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/suryascans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularMode":"search"},{"id":"8588684547293952127","name":"Grim Scans","baseUrl":"https://grimscans.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/grimscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"1145415569668934781","name":"Kaizen Scan","baseUrl":"https://kaizenscan.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/kaizenscan/res/mipmap-xhdpi/ic_launcher.png","nsfw":true},{"id":"2816768640766208312","name":"Kewn Scans","baseUrl":"https://kewnscans.org","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/kewnscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false},{"id":"7739452864322240494","name":"Kitsune Dawn","baseUrl":"https://kitsunedawn.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/kitsunedawn/res/mipmap-xhdpi/ic_launcher.png","nsfw":true,"layout":"modern","detailStyle":"modern","popularMode":"search"},{"id":"4513668905743562887","name":"Luna Toons","baseUrl":"https://lunatoons.net","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/lunatoons/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"variant":"v2"},{"id":"3314074618469377356","name":"MeiToon","baseUrl":"https://meitoon.org","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/meitoon/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularStrategy":"selector","popularSelector":".series-splide .splide__slide:not(.splide__slide--clone)"},{"id":"80073424419623517","name":"Mist Scans","baseUrl":"https://mistscans.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/mistscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"variant":"v2"},{"id":"3025454996745441538","name":"Nyanu Kafe","baseUrl":"https://nyanukafe.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/nyanukafe/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"detailStyle":"nyanukafe","popularStrategy":"selector","popularSelector":".series-splide .splide__slide:not(.splide__slide--clone)"},{"id":"8220771912098311271","name":"RitharScans","baseUrl":"https://ritharscans.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/ritharscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"layout":"modern","detailStyle":"modern","popularMode":"search"},{"id":"5804710058654490234","name":"Siren Scans","baseUrl":"https://sirenscans.org","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/sirenscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"variant":"v2"},{"id":"9063123408669132087","name":"TimelessToons","baseUrl":"https://timelesstoons.org","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/timelesstoons/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularStrategy":"headingNext","popularHeading":"Trending","popularHeadingTag":"h2","popularSelector":".group","latestSelector":"div.grid > div.group.latest-poster"},{"id":"561830040001881975","name":"Writer Scans","baseUrl":"https://writerscans.com","langCode":"en","language":"Manga, English","iconUrl":"https://cdn.jsdelivr.net/gh/keiyoushi/extensions-source@main/src/en/writerscans/res/mipmap-xhdpi/ic_launcher.png","nsfw":false,"popularStrategy":"headingNext","popularHeading":"Trending","popularSelector":".group.overflow-hidden"}]''';

List<KeyoappSiteConfig>? _configs;

/// Every bundled Keyoapp site, parsed once.
List<KeyoappSiteConfig> get catalogKeyoappConfigs =>
    _configs ??= [
      for (final raw in jsonDecode(kCatalogKeyoappJson) as List)
        KeyoappSiteConfig.fromJson(
          (raw as Map).cast<String, dynamic>(),
        ),
    ];

/// The catalog's sites keyed by display name, which is what the registry rows
/// and `getSourceByName` use.
final Map<String, KeyoappSiteConfig> catalogKeyoappByName = {
  for (final config in catalogKeyoappConfigs) config.name: config,
};

/// The same sites keyed by id, which is what a stored manga row carries as its
/// `sourceId`. Keyoapp ids are the long decimal ids from the upstream engines.
final Map<String, KeyoappSiteConfig> catalogKeyoappById = {
  for (final config in catalogKeyoappConfigs) config.id: config,
};

/// Source-list rows for the catalog.
List<Map<String, dynamic>> get catalogKeyoappSourceRows => [
  for (final config in catalogKeyoappConfigs)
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
