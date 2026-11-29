import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/core/image_referer.dart';
import 'package:yomou/data/models/mangacatalog_site_config.dart';
import 'package:yomou/data/sources/mangacatalog_source.dart';

/// MangaCatalog is a network of single-franchise sites: the fixed pair list is
/// the catalogue, and details/chapters share one page. These fixtures pin each
/// markup shape without touching the network.
void main() {
  const defaultConfig = MangaCatalogSiteConfig(
    id: 'onepiece-test',
    name: 'Read One Piece Manga Online',
    baseUrl: 'https://ww13.readonepiece.com',
    entries: [
      MangaCatalogEntry(
        title: 'One Piece',
        path: '/manga/one-piece/',
        coverUrl: 'https://i.imgur.com/NKmkkq1.png',
      ),
      MangaCatalogEntry(
        title: 'Colored',
        path: '/manga/one-piece-digital-colored-comics/',
      ),
    ],
  );
  const columnConfig = MangaCatalogSiteConfig(
    id: 'snk-test',
    name: 'Read Attack on Titan Shingeki no Kyojin Manga',
    baseUrl: 'https://ww12.readsnk.com',
    chapterStyle: 'column',
  );
  const cardConfig = MangaCatalogSiteConfig(
    id: 'berserk-test',
    name: 'Read Berserk Manga',
    baseUrl: 'https://readberserk.com',
    detailStyle: 'card',
    chapterStyle: 'table',
    chapterLinkSelector: 'a.btn-primary',
    pageStyle: 'pages',
  );
  const opmConfig = MangaCatalogSiteConfig(
    id: 'opm-test',
    name: 'Read One-Punch Man Manga Online',
    baseUrl: 'https://ww7.readopm.com',
    detailStyle: 'card',
    titlePrefix: 'Manga: ',
    chapterStyle: 'table',
  );
  const towerConfig = MangaCatalogSiteConfig(
    id: 'tower-test',
    name: 'Tower Of God Manga Online',
    baseUrl: 'https://w82.thetowerofgod.com',
    entries: [MangaCatalogEntry(title: 'Tower of God', path: '/')],
    detailStyle: 'tower',
    chapterStyle: 'tower',
    pageStyle: 'lazy',
  );

  group('catalogue', () {
    test('popular is the fixed pair list, search filters it locally', () async {
      final source = MangaCatalogSource(defaultConfig);
      final popular = await source.getPopularManga();
      expect(popular, hasLength(2));
      expect(popular.first.id, 'https://ww13.readonepiece.com/manga/one-piece/');
      expect(popular.first.title, 'One Piece');
      expect(popular.first.coverUrl, 'https://i.imgur.com/NKmkkq1.png');
      expect(popular.first.sourceId, defaultConfig.id);

      expect((await source.searchByTitle('colored')).single.title, 'Colored');
      // Upstream also matches romanized slugs, so "one-piece" hits both the
      // main series and the colored edition's URL.
      expect(
        (await source.searchByTitle('one piece')).map((m) => m.title),
        ['One Piece', 'Colored'],
      );
      expect(await source.searchByTitle('naruto'), isEmpty);
      expect(await source.getPopularManga(page: 2), isEmpty);
    });
  });

  group('legacy markup', () {
    test('details fall back to og:image when the cover is outside div.flex', () {
      final source = MangaCatalogSource(columnConfig);
      final manga = source.parseDetails('''
        <div class="container"><h1>Tokyo Ghoul</h1></div>
        <img src="https://cdn.tokyoghoulre.com/file/mangapill/i/4524.jpg">
        <meta property="og:image" content="https://cdn.tokyoghoulre.com/file/mangapill/i/4524.jpg">
      ''', 'https://ww12.tokyoghoulre.com/manga/tokyo-ghoul/');
      expect(manga.coverUrl,
          'https://cdn.tokyoghoulre.com/file/mangapill/i/4524.jpg');
    });
  });

  group('default markup', () {
    final source = MangaCatalogSource(defaultConfig);
    const detail = '''
      <div class="container"><h1>One Piece</h1></div>
      <div class="bg-bg-secondary"><div class="py-4 px-6 mb-3">
        <div class="flex"><img src="https://i.imgur.com/cover.png"></div>
        <div class="flex flex-col">Gol D. Roger was executed. Description One Piece follows Luffy.</div>
      </div></div>
      <div class="w-full"><div class="bg-bg-secondary"><div class="grid">
        <div class="col-span-4"><a href="/chapter/one-piece-chapter-1200/">Chapter 1200</a><div class="text-xs">Today</div></div>
      </div></div></div>
    ''';

    test('details come from the Tailwind card', () {
      final manga = source.parseDetails(detail,
          'https://ww13.readonepiece.com/manga/one-piece/');
      expect(manga.title, 'One Piece');
      expect(manga.coverUrl, 'https://i.imgur.com/cover.png');
      expect(manga.description, 'One Piece follows Luffy.');
      expect(manga.sourceId, defaultConfig.id);
    });

    test('chapters come from the same page', () {
      final chapters = source.parseChapters(detail);
      expect(chapters, hasLength(1));
      expect(chapters.single.title, 'Chapter 1200 - Today');
      expect(chapters.single.chapterNumber, '1200');
      expect(chapters.single.url,
          'https://ww13.readonepiece.com/chapter/one-piece-chapter-1200/');
    });

    test('reader images prefer data-src and skip noscript copies', () {
      final pages = source.parsePageImages('''
        <div id="pages">
          <img class="js-page" src="/placeholder.svg" data-src="/1.jpg">
          <noscript><img class="js-page" src="/duplicate.jpg"></noscript>
          <img class="js-page" data-src="/2.jpg">
        </div>
      ''');
      expect(pages, [
        'https://ww13.readonepiece.com/1.jpg',
        'https://ww13.readonepiece.com/2.jpg',
      ]);
    });
  });

  group('referer-protected scans', () {
    test('the source sends its site root to the reader', () {
      expect(
        MangaCatalogSource(defaultConfig).headers['Referer'],
        'https://ww13.readonepiece.com/',
      );
      expect(
        MangaCatalogSource(cardConfig).headers['Referer'],
        'https://readberserk.com/',
      );
    });

    test('the shared image map knows each CDN sibling', () {
      expect(
        ImageReferer.refererFor(
          Uri.parse('https://cdn.readonepiece.com/file/op_1200.png'),
        ),
        'https://ww13.readonepiece.com/',
      );
      expect(
        ImageReferer.refererFor(
          Uri.parse('https://cdn.readberserk.com/file/1.jpeg'),
        ),
        'https://readberserk.com/',
      );
      expect(
        ImageReferer.refererFor(
          Uri.parse('https://cdn.readopm.com/file/1.png'),
        ),
        'https://ww7.readopm.com/',
      );
    });
  });

  group('per-site overrides', () {
    test('column chapters use the nested col-span-4 rows', () {
      final chapters = MangaCatalogSource(columnConfig).parseChapters('''
        <div class="w-full"><div class="bg-bg-secondary"><div class="grid">
          <div class="col-span-4"><a href="/chapter/snk-140/">Chapter 140</a><div class="text-xs">6 days ago</div></div>
        </div></div></div>
      ''');
      expect(chapters.single.title, 'Chapter 140 - 6 days ago');
    });

    test('card details strip the site title prefix', () {
      final manga = MangaCatalogSource(opmConfig).parseDetails('''
        <div class="card-body"><p>Saitama story</p></div>
        <h2><span>Manga: One Punch Man</span></h2>
        <img class="card-img-right" src="/cover.jpg">
      ''', 'https://ww7.readopm.com/manga/one-punch-man/');
      expect(manga.title, 'One Punch Man');
      expect(manga.description, 'Saitama story');
      expect(manga.coverUrl, 'https://ww7.readopm.com/cover.jpg');
    });

    test('table chapters read name, link and date from cells', () {
      final chapters = MangaCatalogSource(cardConfig).parseChapters('''
        <table><tbody><tr>
          <td>Chapter 386</td><td>Nov 23, 2026</td>
          <td><a class="btn-primary" href="/chapter/berserk-386/">Read</a></td>
        </tr></tbody></table>
      ''');
      expect(chapters.single.title, 'Chapter 386');
      expect(chapters.single.releaseDate, '2026-11-23');
      expect(chapters.single.url, 'https://readberserk.com/chapter/berserk-386/');
    });

    test('table pages and tower chapters/pages use their own shapes', () {
      final pages = MangaCatalogSource(cardConfig).parsePageImages('''
        <div class="pages"><img class="pages__img" src="/1.jpg"><img class="pages__img" src="/2.jpg"></div>
      ''');
      expect(pages, [
        'https://readberserk.com/1.jpg',
        'https://readberserk.com/2.jpg',
      ]);

      final tower = MangaCatalogSource(towerConfig);
      final manga = tower.parseDetails('''
        <meta property="og:image" content="/tower.jpg">
        <meta property="og:description" content="Bam climbs the tower.">
      ''', 'https://w82.thetowerofgod.com/');
      expect(manga.title, 'Tower of God');
      expect(manga.description, 'Bam climbs the tower.');

      final chapters = tower.parseChapters('''
        <a href="/manga/tower-of-god-chapter-653/">anything</a>
      ''');
      expect(chapters.single.title, 'Chapter 653');
      expect(chapters.single.chapterNumber, '653');

      final towerPages = tower.parsePageImages('''
        <img src="/lazy_placeholder.gif" data-src="/real.jpg">
      ''');
      expect(towerPages, ['https://w82.thetowerofgod.com/real.jpg']);
    });
  });
}
