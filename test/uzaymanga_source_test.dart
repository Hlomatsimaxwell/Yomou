import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/uzaymanga_site_config.dart';
import 'package:yomou/data/sources/catalog/uzaymanga_catalog.g.dart';
import 'package:yomou/data/sources/uzaymanga_source.dart';

void main() {
  group('uzaymanga catalog', () {
    test('contains all 7 bundled sites', () {
      expect(catalogUzaymangaConfigs.length, 7);
      expect(catalogUzaymangaByName.containsKey('Uzay Manga'), isTrue);
      expect(catalogUzaymangaByName.containsKey('Afrodit Scans'), isTrue);
      expect(catalogUzaymangaByName.containsKey('Tenshi Manga'), isTrue);
    });

    test('config normalizes ids and builds URLs', () {
      const cfg = UzayMangaSiteConfig(
        id: '1',
        name: 'Uzay Manga',
        baseUrl: 'https://uzaymanga.com',
      );
      expect(cfg.listingUrl(page: 1), 'https://uzaymanga.com/manga');
      expect(cfg.listingUrl(page: 2), 'https://uzaymanga.com/manga?page=2');
      expect(cfg.searchUrl('solo leveling', page: 1), 'https://uzaymanga.com/search?search=solo+leveling');
      expect(cfg.seriesUrl('kaderin-zirve-noktasi'), 'https://uzaymanga.com/manga/kaderin-zirve-noktasi');
      expect(cfg.chapterUrl('kaderin-zirve-noktasi/255-bolum-oku'), 'https://uzaymanga.com/manga/kaderin-zirve-noktasi/255-bolum-oku');
      expect(UzayMangaSiteConfig.normalizeMangaId('https://uzaymanga.com/manga/kaderin-zirve-noktasi'), 'kaderin-zirve-noktasi');
      expect(UzayMangaSiteConfig.normalizeChapterId('/manga/kaderin-zirve-noktasi/255-bolum-oku'), 'kaderin-zirve-noktasi/255-bolum-oku');
    });
  });

  group('UzayMangaSource parsing', () {
    const cfg = UzayMangaSiteConfig(
      id: 'test-uzay',
      name: 'Uzay Manga',
      baseUrl: 'https://uzaymanga.com',
    );
    final source = UzayMangaSource(cfg);

    test('parses listing cards', () {
      const body = '''
<div class="grid">
  <div class="card">
    <a href="/manga/kaderin-zirve-noktasi">
      <img src="https://uzaymanga.com/upload/thumbnail/21/3221f2b4.avif?w=256" alt="Kaderin Zirve Noktası"/>
      <h3>Kaderin Zirve Noktası</h3>
    </a>
  </div>
  <div class="card">
    <a href="/manga/iskeletleri-canlandirabilirim">
      <img src="https://uzaymanga.com/upload/thumbnail/22/abc.avif?w=256" alt="İskeletleri Canlandırabilirim"/>
      <h3>İskeletleri Canlandırabilirim</h3>
    </a>
  </div>
  <a href="/manga/kaderin-zirve-noktasi/1-bolum-oku">Chapter link should be ignored</a>
</div>
''';
      final items = source.parseListing(body);
      expect(items.length, 2);
      expect(items[0].id, 'kaderin-zirve-noktasi');
      expect(items[0].title, 'Kaderin Zirve Noktası');
      expect(items[0].coverUrl, contains('/upload/thumbnail/21/3221f2b4.avif'));
      expect(items[1].id, 'iskeletleri-canlandirabilirim');
    });

    test('parses detail and chapters', () {
      const body = '''
<html><head><meta name="description" content="Bir kahramanın hikayesi."></head>
<body>
  <h1>Kaderin Zirve Noktası</h1>
  <img src="https://uzaymanga.com/upload/thumbnail/21/3221f2b4.avif?w=1024" />
  <a href="/tur/aksiyon">Aksiyon</a>
  <a href="/tur/fantastik">Fantastik</a>
  <div class="chapters">
    <a href="/manga/kaderin-zirve-noktasi/255-bolum-oku">255. Bölüm</a>
    <a href="/manga/kaderin-zirve-noktasi/254-bolum-oku">254. Bölüm</a>
    <a href="/manga/kaderin-zirve-noktasi/1-bolum-oku">1. Bölüm</a>
  </div>
</body></html>
''';
      final details = source.parseDetails(body, 'kaderin-zirve-noktasi');
      expect(details, isNotNull);
      expect(details!.title, 'Kaderin Zirve Noktası');
      expect(details.description, contains('kahramanın'));
      expect(details.tags, contains('Aksiyon'));
      expect(details.coverUrl, contains('3221f2b4.avif'));

      final chapters = source.parseChapters(body, 'kaderin-zirve-noktasi');
      expect(chapters.length, 3);
      expect(chapters[0].id, 'kaderin-zirve-noktasi/255-bolum-oku');
      expect(chapters[0].chapterNumber, '255');
      expect(chapters.last.chapterNumber, '1');
    });

    test('parses reader page image urls', () {
      const body = '''
<html><body>
  <img src="https://cdn-u.efsanelerden.men/_manga/21/255/1__iq7n0p.avif" />
  <img src="https://cdn-u.efsanelerden.men/_manga/21/255/2__t87vur.avif" />
  <img src="https://cdn-u.efsanelerden.men/_manga/21/255/3__qeu6oc.avif" />
  <img src="https://uzaymanga.com/upload/upload/_logo/logo_0hqaup.avif?w=256" />
</body></html>
''';
      final pages = source.parsePageUrls(body);
      expect(pages, [
        'https://cdn-u.efsanelerden.men/_manga/21/255/1__iq7n0p.avif',
        'https://cdn-u.efsanelerden.men/_manga/21/255/2__t87vur.avif',
        'https://cdn-u.efsanelerden.men/_manga/21/255/3__qeu6oc.avif',
      ]);
    });
  });
}
