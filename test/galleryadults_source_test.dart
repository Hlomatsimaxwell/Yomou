import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/galleryadults_site_config.dart';
import 'package:yomou/data/sources/galleryadults_source.dart';

void main() {
  const config = GalleryAdultsSiteConfig(
    id: '6135783261825346877',
    name: 'AsmHentai',
    baseUrl: 'https://asmhentai.com',
    engine: 'asmhentai',
    langCode: 'en',
    language: 'Manga, English',
  );
  final source = GalleryAdultsSource(config);

  test('parses AsmHentai listing', () {
    const html = '''
<div class="preview_item" data-languages="1 4">
  <div class="image"><a href="/g/701978/"><img data-src="//images.asmhentai.com/019/701978/thumb.jpg" alt="t" /></a></div>
  <div class="cpt"><a href="/g/701978/"><h2 class="caption">Title One</h2></a></div>
</div>
''';
    final items = source.parseListing(html);
    expect(items, hasLength(1));
    expect(items.first.id, '701978');
    expect(items.first.title, 'Title One');
    expect(
      items.first.coverUrl,
      'https://images.asmhentai.com/019/701978/thumb.jpg',
    );
  });

  test('parses AsmHentai details and pages JSON', () async {
    const detail = '''
<div class="book_page">
  <div class="cover"><img data-src="//images.asmhentai.com/019/701978/cover.jpg" /></div>
  <div class="info"><h1>My Gallery</h1>
  <div class="tags"><h3>Tags:</h3><div class="tag_list"><a href="/tag/a/"><span class="badge tag">tag a <span class="gallery_count">(1)</span></span></a></div></div>
  <div class="tags"><h3>Artists:</h3><div class="tag_list"><a href="/artist/a/"><span class="badge tag">artist a <span class="gallery_count">(1)</span></span></a></div></div>
  <div class="pages"><h3>Pages: 2</h3></div>
  </div>
</div>
<input type="hidden" id="load_id" value="701978" />
<input type="hidden" id="load_dir" value="019" />
<input type="hidden" id="t_pages" value="2" />
<script>var g_th = \$.parseJSON('{"1":"j,100,100","2":"p,100,100"}');</script>
''';
    final details = source.parseDetails(detail, '701978');
    expect(details, isNotNull);
    expect(details!.title, 'My Gallery');
    expect(details.tags, contains('tag a'));
    expect(details.author, contains('artist a'));

    final pages = await source.parsePageUrls(detail, '701978');
    expect(pages, [
      'https://images.asmhentai.com/019/701978/1.jpg',
      'https://images.asmhentai.com/019/701978/2.png',
    ]);
  });

  test('NHentai.xxx config computes id prefix', () {
    const nh = GalleryAdultsSiteConfig(
      id: '1759845183972082995',
      name: 'NHentai.xxx',
      baseUrl: 'https://nhentai.xxx',
      engine: 'nhentaixxx',
      langCode: 'en',
      language: 'Manga, English',
    );
    expect(nh.idPrefixUri, 'g');
    expect(nh.pageUri, 'g');
  });
}
