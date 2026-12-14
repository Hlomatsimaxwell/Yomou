import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/providers/sources_provider.dart';
import 'package:yomou/data/sources/catalog/madara_catalog.g.dart' as madara;
import 'package:yomou/data/sources/catalog/manga_themesia_catalog.g.dart'
    as themesia;
import 'package:yomou/data/sources/catalog/zeistmanga_catalog.g.dart' as zeist;
import 'package:yomou/data/sources/catalog/gigaviewer_catalog.g.dart' as giga;
import 'package:yomou/data/sources/catalog/keyoapp_catalog.g.dart' as keyo;
import 'package:yomou/data/sources/catalog/mangacatalog_catalog.g.dart'
    as mangacatalog;
import 'package:yomou/data/sources/catalog/yiimanga_catalog.g.dart' as yiimanga;
import 'package:yomou/data/sources/catalog/mangahub_catalog.g.dart' as mangahub;
import 'package:yomou/data/sources/catalog/pizzareader_catalog.g.dart'
    as pizzareader;
import 'package:yomou/data/sources/catalog/galleryadults_catalog.g.dart'
    as galleryadults;
import 'package:yomou/data/sources/catalog/foolslide_catalog.g.dart'
    as foolslide;
import 'package:yomou/data/sources/catalog/iken_catalog.g.dart' as iken;
import 'package:yomou/data/sources/catalog/initmanga_catalog.g.dart' as initmanga;
import 'package:yomou/data/sources/catalog/wpcomics_catalog.g.dart' as wpcomics;

/// Guards the hand-off between the generated catalogs and the runtime registry.
///
/// The .data/ JSON files are gitignored, so a future addition is only visible
/// through a regenerated .g.dart. If a regeneration emits a duplicate id/name,
/// drops the enabled flag, or produces a name the registry cannot resolve, the
/// source silently disappears (or, worse, `getSourceByName` falls back to
/// MangaDex). These checks make that failure loud.
void main() {
  final catalogs = <String, List<dynamic>>{
    'madara': madara.catalogMadaraConfigs,
    'mangathemesia': themesia.catalogMangaThemesiaConfigs,
    'zeistmanga': zeist.catalogZeistMangaConfigs,
    'gigaviewer': giga.catalogGigaViewerConfigs,
    'keyoapp': keyo.catalogKeyoappConfigs,
    'mangacatalog': mangacatalog.catalogMangaCatalogConfigs,
    'yiimanga': yiimanga.catalogYiimangaConfigs,
    'mangahub': mangahub.catalogMangahubConfigs,
    'pizzareader': pizzareader.catalogPizzareaderConfigs,
    'galleryadults': galleryadults.catalogGalleryAdultsConfigs,
    'foolslide': foolslide.catalogFoolslideConfigs,
    'iken': iken.catalogIkenConfigs,
    'initmanga': initmanga.catalogInitmangaConfigs,
    'wpcomics': wpcomics.catalogWpcomicsConfigs,
  };

  test('generated catalogs are non-empty with unique ids and names', () {
    catalogs.forEach((label, configs) {
      expect(configs, isNotEmpty, reason: '$label catalog is empty');
      expect(
        configs.map((c) => c.id as String).toSet().length,
        configs.length,
        reason: '$label catalog has duplicate ids',
      );
      // GalleryAdults ships language variants under the same display name.
      if (label != 'galleryadults') {
        expect(
          configs.map((c) => c.name as String).toSet().length,
          configs.length,
          reason: '$label catalog has duplicate names',
        );
      }
      for (final config in configs) {
        expect((config.id as String).isNotEmpty, isTrue, reason: label);
        expect((config.name as String).isNotEmpty, isTrue, reason: label);
        expect(config.baseUrl as String, startsWith('http'), reason: label);
      }
    });
  });

  test('every generated site resolves by name and by stored source id', () {
    catalogs.forEach((label, configs) {
      for (final config in configs) {
        final id = config.id as String;
        final name = config.name as String;

        final byId = getSourceBySourceId(id);
        expect(byId, isNotNull, reason: '$label id "$id" does not resolve');
        expect(byId!.id, id, reason: label);

        // GalleryAdults has language variants sharing display name; name lookup
        // resolves to a preferred variant, but id lookup must resolve every one.
        if (label == 'galleryadults') continue;

        final byName = getSourceByName(name);
        expect(byName.id, id, reason: '$label name "$name" resolved elsewhere');
        expect(byName.name, name, reason: label);
      }
    });
  });

  test('catalog source rows stay enabled and point at the site itself', () {
    for (final row in madara.catalogSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in themesia.catalogMangaThemesiaSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in zeist.catalogZeistMangaSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in giga.catalogGigaViewerSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in keyo.catalogKeyoappSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in mangacatalog.catalogMangaCatalogSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in yiimanga.catalogYiimangaSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in mangahub.catalogMangahubSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in pizzareader.catalogPizzareaderSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in galleryadults.catalogGalleryAdultsSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in foolslide.catalogFoolslideSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in iken.catalogIkenSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in initmanga.catalogInitmangaSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
    for (final row in wpcomics.catalogWpcomicsSourceRows) {
      expect(row['isEnabled'], true, reason: row['name'] as String);
      expect(row['siteUrl'], isNotEmpty, reason: row['name'] as String);
    }
  });

  test('keyoapp catalog keeps both markup generations and their overrides', () {
    expect(keyo.catalogKeyoappConfigs.length, 16);
    final modern = keyo.catalogKeyoappByName['Art Lapsa']!;
    expect(modern.layout, 'modern');
    expect(modern.popularMode, 'search');
    expect(modern.detailStyle, 'modern');
    expect(modern.id, '734404203508686053');

    final v2 = keyo.catalogKeyoappByName['Asmodeus Scans']!;
    expect(v2.isV2, isTrue);
    expect(v2.id, '2076371496779298312');

    final timeless = keyo.catalogKeyoappByName['TimelessToons']!;
    expect(timeless.popularHeading, 'Trending');
    expect(timeless.popularHeadingTag, 'h2');
    expect(timeless.latestSelector, contains('latest-poster'));
  });

  test('mangacatalog keeps its fixed lists and markup overrides', () {
    expect(mangacatalog.catalogMangaCatalogConfigs.length, 13);
    for (final config in mangacatalog.catalogMangaCatalogConfigs) {
      expect(config.entries, isNotEmpty, reason: config.name);
      for (final entry in config.entries) {
        expect(entry.title, isNotEmpty, reason: config.name);
        expect(entry.path, startsWith('/'), reason: config.name);
      }
    }
    final onePiece =
        mangacatalog.catalogMangaCatalogByName['Read One Piece Manga Online']!;
    expect(onePiece.entries.length, 18);
    expect(onePiece.entries.first.path, '/manga/one-piece/');
    expect(onePiece.id, '1061544757733451419');

    final berserk =
        mangacatalog.catalogMangaCatalogByName['Read Berserk Manga']!;
    expect(berserk.detailStyle, 'card');
    expect(berserk.chapterStyle, 'table');
    expect(berserk.chapterLinkSelector, 'a.btn-primary');
    expect(berserk.pageStyle, 'pages');

    final opm = mangacatalog
        .catalogMangaCatalogByName['Read One-Punch Man Manga Online']!;
    expect(opm.titlePrefix, 'Manga: ');

    final tower =
        mangacatalog.catalogMangaCatalogByName['Tower Of God Manga Online']!;
    expect(tower.detailStyle, 'tower');
    expect(tower.chapterStyle, 'tower');
  });

  test('mangacatalog bakes detail-page covers into the fixed list', () {
    final entries = mangacatalog.catalogMangaCatalogConfigs
        .expand((c) => c.entries)
        .toList();
    final withCovers = entries.where((e) => e.coverUrl.isNotEmpty).toList();
    // The dead Black Clover host and one removed Tokyo Ghoul entry have no
    // live detail page; every other title should carry a baked cover.
    expect(withCovers.length, greaterThanOrEqualTo(100));
    for (final entry in withCovers) {
      expect(entry.coverUrl, startsWith('https://'), reason: entry.title);
    }
    expect(
      mangacatalog
          .catalogMangaCatalogByName['Read One Piece Manga Online']!
          .entries
          .first
          .coverUrl,
      'https://i.imgur.com/NKmkkq1.png',
    );
  });

  test('yiimanga catalog keeps its paths and markup overrides', () {
    expect(yiimanga.catalogYiimangaConfigs.length, 12);

    final porn = yiimanga.catalogYiimangaByName['4PornComic']!;
    expect(porn.id, '3992984777516935224');
    expect(porn.mangaPath, 'comic');
    expect(porn.searchParam, 'q');
    expect(porn.popularPath, 'porn-comics');

    final buddy = yiimanga.catalogYiimangaByName['ManhwaBuddy']!;
    expect(buddy.popularStyle, 'home');
    expect(buddy.popularPath, isEmpty);

    final toonGod = yiimanga.catalogYiimangaByName['ToonGod (Unoriginal)']!;
    expect(toonGod.genrePageStyle, 'number');
    expect(toonGod.popularPath, 'webtoons');

    final leer = yiimanga.catalogYiimangaByName['LeerManhwas']!;
    expect(leer.langCode, 'es');
    expect(leer.genrePath, 'genero');
    expect(leer.genreMode, 'spanish');

    final yaoi = yiimanga.catalogYiimangaByName['YaoiScan (Unoriginal)']!;
    expect(yaoi.mangaPath, 'read');
    expect(yaoi.detailStyle, 'post-title');
  });

  test('mangahub catalog keeps all eleven English sites on one driver', () {
    expect(mangahub.catalogMangahubConfigs.length, 11);
    for (final config in mangahub.catalogMangahubConfigs) {
      expect(config.langCode, 'en', reason: config.name);
      expect(config.mangaPath, 'manga', reason: config.name);
      expect(config.chapterPath, 'chapter', reason: config.name);
    }
    final hub = mangahub.catalogMangahubByName['MangaHub.io']!;
    expect(hub.baseUrl, 'https://mangahub.io');
    expect(hub.id, '4758858684982406533');
    expect(
      hub.pageUrl('/manga/martial-peak'),
      'https://mangahub.io/manga/martial-peak',
    );
    // Home pages link to sibling white-label hosts; keep those ids absolute.
    expect(
      mangahub.catalogMangahubByName['MangaFox.fun']!.pageUrl(
        'https://mangahub.us/manga/radiant',
      ),
      'https://mangahub.us/manga/radiant',
    );
  });

  test('pizzareader catalog keeps its 10 sites on one JSON API driver', () {
    expect(pizzareader.catalogPizzareaderConfigs.length, 10);
    final byName = pizzareader.catalogPizzareaderByName;
    expect(byName['Blue Solo']!.langCode, 'fr');
    expect(byName['HNI-Scantrad']!.langCode, 'all');
    expect(byName['Phoenix Scans']!.langCode, 'it');
    expect(byName['LupiTeam']!.baseUrl, 'https://lupiteam.net');
    expect(byName['DDT Team']!.id, '4975929166626394514');
    expect(
      byName['Blue Solo']!.apiFor('/comics/slug'),
      'https://bluesolo.org/api/comics/slug',
    );
  });

  test('gigaviewer catalog keeps its 19 sites and their collection ids', () {
    expect(giga.catalogGigaViewerConfigs.length, 19);
    for (final config in giga.catalogGigaViewerConfigs) {
      // Comic Border's front page is HTML, so it needs no GraphQL group ids.
      if (config.catalogMode == 'graphql') {
        expect(
          config.seriesListIds +
              config.filterOptions.expand((o) => o.ids).toList(),
          isNotEmpty,
          reason: config.name,
        );
      }
      for (final option in config.filterOptions) {
        expect(option.label, isNotEmpty, reason: config.name);
      }
    }
    final action = giga.catalogGigaViewerByName['Comic Action']!;
    expect(action.seriesListIds, contains('14079602755641808866'));
    expect(action.filterOptions.first.label, '連載作品');
    expect(
      giga.catalogGigaViewerByName['Zenon']!.unavailableWhenStatusNull,
      isTrue,
    );
  });

  test('foolslide catalog keeps its seven live sites and overrides', () {
    expect(foolslide.catalogFoolslideConfigs.length, 7);
    final byName = foolslide.catalogFoolslideByName;

    final deathToll = byName['Death Toll Scans']!;
    expect(deathToll.id, '4722346859737894698');
    expect(deathToll.adultGate, isTrue);
    expect(
      deathToll.directoryUrl(1),
      'https://reader.deathtollscans.net/directory/1/',
    );

    final menudo = byName['Menudo-Fansub']!;
    expect(menudo.urlModifier, '/slide');
    expect(
      menudo.directoryUrl(2),
      'https://www.menudo-fansub.com/slide/directory/2/',
    );
    expect(menudo.searchUrl, 'https://www.menudo-fansub.com/slide/search/');

    final juin = byName['Juin Jutsu Team Reader']!;
    expect(juin.popularSelector, 'div.series_element');
    expect(juin.searchSelector, 'div.series_element');
    expect(juin.chapterListSelector, 'div.group_comic div.element');
    expect(juin.detailTitleSelector, 'div.title_high');
    expect(juin.stripNumericChapterTitles, isTrue);
    expect(juin.langCode, 'it');

    // The user-entered-URL source (127.0.0.1) must not be bundled.
    expect(byName.keys, isNot(contains('FoolSlide Customizable')));
    expect(byName['Lolivault']!.adultGate, isTrue);
    expect(byName['Pzykosis666HFansub']!.adultGate, isTrue);
  });

  test('iken catalog keeps its eight sites and stable ids', () {
    expect(iken.catalogIkenConfigs.length, 8);
    final byName = iken.catalogIkenByName;
    expect(byName['Magus Manga']!.id, '1589747287364201069');
    expect(byName['Magus Manga']!.baseUrl, 'https://magustoon.org');
    expect(byName['Azora']!.langCode, 'ar');
    expect(byName['Renascans']!.baseUrl, 'https://renascans.net');
    expect(byName['Ken Scans']!.baseUrl, 'https://kencomics.com');
  });

  test('initmanga catalog keeps its eight sites and stable ids', () {
    expect(initmanga.catalogInitmangaConfigs.length, 8);
    final byName = initmanga.catalogInitmangaByName;
    expect(byName.keys.toSet(), {
      'Koreli Manga',
      'Manga Drama',
      'Manga Ruhu',
      'Merlin Scans',
      'Ori Manga',
      'Paradox Scans',
      'Ragnar Scans',
      'Siyah Melek',
    });
    expect(byName['Manga Drama']!.baseUrl, 'https://mangadrama.com');
    expect(byName['Manga Drama']!.langCode, 'en');
    expect(byName['Koreli Manga']!.langCode, 'tr');
    expect(initmanga.catalogInitmangaById['3174596843279946873']!.name, 'Manga Drama');
  });

  test('wpcomics catalog keeps its seven sites and per-site overrides', () {
    expect(wpcomics.catalogWpcomicsConfigs.length, 7);
    final byName = wpcomics.catalogWpcomicsByName;

    // The engine still names raw18.pink; the generated row points at the live
    // host so the source does not open a migration banner.
    final raw = byName['Raw18']!;
    expect(raw.baseUrl, 'https://raw18.moe');
    expect(raw.id, '2238636513447052332');
    expect(raw.isNsfw, isTrue);
    expect(raw.searchPath, 'search/manga');
    expect(raw.searchGenreParam, 'genre');

    final xoxo = byName['XOXO Comics']!;
    expect(xoxo.popularPath, 'hot-comic');
    expect(xoxo.latestPath, 'comic-update');
    expect(xoxo.chapterPageSuffix, '/all');
    expect(xoxo.genreUsesSearchPath, isFalse);
    expect(
      xoxo.searchUrl('', page: 2, genre: 'action-comic'),
      'https://xoxocomic.com/action-comic?page=2',
    );

    final co = byName['NetTruyenCO (unoriginal)']!;
    expect(co.chapterApi, isTrue);
    expect(co.chapterApiComicId, isTrue);
    expect(co.chapterApiSlugStripId, isTrue);
    expect(
      co.chapterApiPath('truyen-tranh/foo-12155', 'chapter-4', '9'),
      'truyen-tranh/foo/chapter-4/9',
    );

    final x = byName['NetTruyenX (unoriginal)']!;
    expect(x.chapterApi, isTrue);
    expect(x.chapterApiComicId, isFalse);
    expect(
      x.chapterApiPath('truyen-tranh/foo', 'chapter-4', '9'),
      'truyen-tranh/foo/chapter-4',
    );

    expect(byName['DocTruyen3Q']!.detailStyle, 'manga');
    expect(
      byName['DocTruyen3Q']!.chapterDateSelector,
      '.chapters + div',
    );
    expect(
      byName['Top Truyen']!.pageListSelector,
      'div[id^=page_].page-chapter img',
    );
    expect(byName['NhatTruyen']!.langCode, 'vi');
  });
}
