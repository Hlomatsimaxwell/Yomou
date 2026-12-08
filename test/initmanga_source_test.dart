import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/initmanga_site_config.dart';
import 'package:yomou/data/sources/initmanga_source.dart';

void main() {
  const config = InitmangaSiteConfig(
    id: 'initmanga_en_mangadrama',
    name: 'Manga Drama',
    baseUrl: 'https://mangadrama.com',
    language: 'Manga, English',
    langCode: 'en',
  );
  final source = InitmangaSource(config);

  test('parseListing extracts manga cards', () {
    const body = '''
<html><body>
<article>
  <div class="uk-width-auto">
    <a href="https://mangadrama.com/manga/otherworld-squad/">
      <img src="https://mangadrama.com/wp-content/uploads/2026/11/otherworld-squad-150x150.webp" class="latest-post-thumb" />
    </a>
  </div>
  <div class="uk-width-expand">
    <h2><a class="uk-link-heading" href="https://mangadrama.com/manga/otherworld-squad/">Otherworld Squad</a></h2>
  </div>
</article>
<article>
  <div class="uk-width-auto">
    <a href="https://mangadrama.com/manga/lee-bom-be-mine/">
      <img src="https://mangadrama.com/wp-content/uploads/2026/11/lee-bom-be-mine-150x150.webp" />
    </a>
  </div>
  <div class="uk-width-expand">
    <h2><a class="uk-link-heading" href="https://mangadrama.com/manga/lee-bom-be-mine/">Lee Bom, Be Mine</a></h2>
  </div>
</article>
</body></html>
''';
    final list = source.parseListing(body);
    expect(list.length, 2);
    expect(list[0].id, 'otherworld-squad');
    expect(list[0].title, 'Otherworld Squad');
    expect(list[0].coverUrl, contains('otherworld-squad-150x150.webp'));
    expect(list[0].sourceId, config.id);
    expect(list[1].id, 'lee-bom-be-mine');
  });

  test('parseDetails extracts metadata and chapters', () {
    const body = r'''
<html><head>
<meta property="og:title" content="Otherworld Squad" />
<meta property="og:image" content="https://mangadrama.com/wp-content/uploads/2026/11/otherworld-squad.webp" />
<meta property="og:description" content="Ordinary student Ma-seong discovers an elf." />
<script type="application/ld+json">{"@type":["CreativeWorkSeries","ComicSeries"],"name":"Otherworld Squad","genre":["Action","Comedy","Fantasy"],"url":"https://mangadrama.com/manga/otherworld-squad/","hasPart":[{"@type":["Chapter","ComicIssue"],"name":"Chapter 102","url":"https://mangadrama.com/manga/otherworld-squad/chapter-102/","datePublished":"2026-12-05T05:27:50+08:00"}]}</script>
</head><body>
<h1>Otherworld Squad</h1>
<div class="description">Ordinary student Ma-seong discovers an elf.</div>
<a rel="tag" href="https://mangadrama.com/genre/action/">Action</a>
<a rel="tag" href="https://mangadrama.com/genre/comedy/">Comedy</a>
<div class="chapter-list">
  <a href="https://mangadrama.com/manga/otherworld-squad/chapter-102/">Chapter 102</a>
  <span class="date">December 5, 2026</span>
  <a href="https://mangadrama.com/manga/otherworld-squad/chapter-101/">Chapter 101</a>
</div>
</body></html>
''';
    final details = source.parseDetails(body, 'otherworld-squad');
    expect(details.title, 'Otherworld Squad');
    expect(details.coverUrl, contains('otherworld-squad.webp'));
    expect(details.description, contains('Ma-seong'));
    expect(details.tags, contains('Action'));
    expect(details.tags, contains('Comedy'));
    final chapters = source.parseChapters(body, 'otherworld-squad');
    expect(chapters.length, 2);
    expect(chapters.first.id, 'otherworld-squad/chapter-102');
    expect(chapters.first.chapterNumber, '102');
    expect(chapters.first.url, 'https://mangadrama.com/manga/otherworld-squad/chapter-102/');
  });

  test('parsePageUrls reads decrypted/plain img tags', () async {
    const body = '''
<html><body>
<div id="chapter-content">
  <img src="https://cdn.mangadrama.com/chapters/62310/1/2026/11/23/a.webp" />
  <img data-src="https://cdn.mangadrama.com/chapters/62310/1/2026/11/23/b.webp" />
</div>
</body></html>
''';
    final pages = await source.parsePageUrls(body);
    expect(pages, [
      'https://cdn.mangadrama.com/chapters/62310/1/2026/11/23/a.webp',
      'https://cdn.mangadrama.com/chapters/62310/1/2026/11/23/b.webp',
    ]);
  });

  test('normalizeMangaId handles urls and slugs', () {
    expect(InitmangaSiteConfig.normalizeMangaId('https://mangadrama.com/manga/otherworld-squad/'), 'otherworld-squad');
    expect(InitmangaSiteConfig.normalizeMangaId('otherworld-squad'), 'otherworld-squad');
    expect(InitmangaSiteConfig.normalizeMangaId('/manga/otherworld-squad/'), 'otherworld-squad');
  });
}
