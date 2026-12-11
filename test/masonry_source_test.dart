import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/masonry_site_config.dart';
import 'package:yomou/data/sources/catalog/masonry_catalog.g.dart';
import 'package:yomou/data/sources/masonry_source.dart';

void main() {
  group('masonry catalog', () {
    test('contains all 7 bundled sites', () {
      expect(catalogMasonryConfigs.length, 7);
      expect(catalogMasonryByName.containsKey('Elite Babes'), isTrue);
      expect(catalogMasonryByName.containsKey('Metart Hunter'), isTrue);
      expect(catalogMasonryByName.containsKey('Playmate Hunter'), isTrue);
    });

    test('config normalizes ids and builds URLs', () {
      const cfg = MasonrySiteConfig(
        id: '1',
        name: 'Elite Babes',
        baseUrl: 'https://www.elitebabes.com',
      );
      expect(cfg.listingUrl(sort: 'newest', page: 1), 'https://www.elitebabes.com/sort/newest/');
      expect(cfg.listingUrl(sort: 'popular', page: 2), 'https://www.elitebabes.com/sort/popular/page/2/');
      expect(cfg.searchUrl('blonde model', page: 1), 'https://www.elitebabes.com/search/photos/blonde-model/');
      expect(cfg.pageUrl('https://www.elitebabes.com/foo-bar-1/'), 'https://www.elitebabes.com/foo-bar-1/');
      expect(MasonrySiteConfig.normalizeMangaId('https://www.elitebabes.com/foo-bar-1/'), 'https://www.elitebabes.com/foo-bar-1/');
    });
  });

  group('MasonrySource parsing', () {
    const cfg = MasonrySiteConfig(
      id: 'test-masonry',
      name: 'Elite Babes',
      baseUrl: 'https://www.elitebabes.com',
    );
    final source = MasonrySource(cfg);

    test('parses listing cards', () {
      const body = '''
<ul class="list-gallery has-mobile-menu">
  <li style="--ratio: 0.6667">
    <figure>
      <a href="https://www.elitebabes.com/femjoy-sonya-elf-in-the-elf-125381/" title="Sonya Elf in The Elf from Femjoy">
        <img alt="Sonya Elf in The Elf from Femjoy"
          srcset="https://cdn.elitebabes.com/content/261221/3600494_masonry_1200.jpg 1200w, https://cdn.elitebabes.com/content/261221/3600494_masonry_400.jpg 400w"
          src="https://cdn.elitebabes.com/content/261221/3600494_masonry_400.jpg">
      </a>
    </figure>
  </li>
  <li style="--ratio: 1.4981">
    <figure>
      <a href="https://www.elitebabes.com/femjoy-eva-foreva-in-femjoy-debut-125382/" title="Eva Foreva in Femjoy Debut from Femjoy">
        <img alt="Eva Foreva in Femjoy Debut from Femjoy"
          src="https://cdn.elitebabes.com/content/261221/3600496_masonry_400.jpg">
      </a>
    </figure>
  </li>
</ul>
''';
      final items = source.parseListing(body);
      expect(items.length, 2);
      expect(items[0].id, 'https://www.elitebabes.com/femjoy-sonya-elf-in-the-elf-125381/');
      expect(items[0].title, 'Sonya Elf in The Elf from Femjoy');
      expect(items[0].coverUrl, contains('3600494_masonry_1200.jpg'));
      expect(items[1].id, 'https://www.elitebabes.com/femjoy-eva-foreva-in-femjoy-debut-125382/');
    });

    test('parses detail/gallery page', () {
      const body = '''
<main id="content">
  <p>Sonya Elf pulls her red lace panties down and spreads her bare ass cheeks wide to show her tight shaved pussy</p>
  <p class="link-btn scroll">
    <a class="overlay-b" href="https://www.elitebabes.com/femjoy/">Femjoy</a>
    <a href="https://www.elitebabes.com/tag/blonde/" class="visible-tag" title="">Blonde</a>
    <a href="https://www.elitebabes.com/tag/pussy/" class="visible-tag" title="">Pussy</a>
  </p>
  <ul class="list-gallery static css">
    <li style="--w: 400; --h: 581;"><a data-fancybox="images" data-srcset="https://cdn.elitebabes.com/content/261221/0001-01_1200.jpg 1200w, https://cdn.elitebabes.com/content/261221/0001-01_800.jpg 800w" href="https://cdn.elitebabes.com/content/261221/0001-01_1200.jpg" data-width="1200" data-height="1799"><img src="https://cdn.elitebabes.com/content/261221/0001-01_w400.jpg" alt="Sonya Elf in The Elf from Femjoy" width="400" height="581" /></a></li>
    <li style="--w: 400; --h: 581;"><a data-fancybox="images" href="https://cdn.elitebabes.com/content/261221/0001-02_1200.jpg" data-width="1200" data-height="1799"><img src="https://cdn.elitebabes.com/content/261221/0001-02_w400.jpg" alt="Sonya Elf in The Elf from Femjoy" width="400" height="581" loading="lazy" /></a></li>
  </ul>
</main>
''';
      final details = source.parseDetails(body, 'https://www.elitebabes.com/femjoy-sonya-elf-in-the-elf-125381/');
      expect(details, isNotNull);
      expect(details!.description, contains('Sonya Elf pulls'));
      expect(details.tags, contains('Blonde'));
      expect(details.tags, contains('Pussy'));


      final pages = source.parsePageUrls(body);
      expect(pages, ['https://cdn.elitebabes.com/content/261221/0001-01_1200.jpg', 'https://cdn.elitebabes.com/content/261221/0001-02_1200.jpg']);
    });

    test('getChapters returns one gallery chapter', () async {
      // getChapters does not fetch; it builds from id.
      final chapters = await source.getChapters('https://www.elitebabes.com/femjoy-sonya-elf-in-the-elf-125381/');
      expect(chapters.length, 1);
      expect(chapters.first.title, 'Gallery');
      expect(chapters.first.url, 'https://www.elitebabes.com/femjoy-sonya-elf-in-the-elf-125381/');
    });
  });
}
