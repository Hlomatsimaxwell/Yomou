import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/foolslide_site_config.dart';
import 'package:yomou/data/sources/foolslide_source.dart';

FoolslideSiteConfig configFor({
  String id = '4722346859737894698',
  String name = 'Death Toll Scans',
  String baseUrl = 'https://reader.deathtollscans.net',
  String langCode = 'en',
  String language = 'Manga, English',
  String urlModifier = '',
  bool adultGate = false,
  String popularSelector = 'div.group',
  String searchSelector = 'div.group',
  String chapterListSelector = 'div.group div.element, div.list div.element',
  String detailTitleSelector = 'h1',
  String detailInfoSelector = 'div.info',
  String detailThumbnailSelector =
      'div.thumbnail img, table.thumb img, div.thumb img',
  bool stripNumericChapterTitles = false,
}) {
  return FoolslideSiteConfig(
    id: id,
    name: name,
    baseUrl: baseUrl,
    langCode: langCode,
    language: language,
    urlModifier: urlModifier,
    adultGate: adultGate,
    popularSelector: popularSelector,
    searchSelector: searchSelector,
    chapterListSelector: chapterListSelector,
    detailTitleSelector: detailTitleSelector,
    detailInfoSelector: detailInfoSelector,
    detailThumbnailSelector: detailThumbnailSelector,
    stripNumericChapterTitles: stripNumericChapterTitles,
  );
}

const String listingHtml = r'''
<div class="list series">
  <div class="group">
    <div class="title"><a href="https://reader.deathtollscans.net/series/a_diary/" title="A Diary of Embellished Patches">A Diary of Embellished Patches</a></div>
    <a href="https://reader.deathtollscans.net/read/a_diary/en/0/3/" title="3rd Story: DIY instructions">3rd Story</a>
    <img class="preview" src="https://reader.deathtollscans.net/content/comics/a_diary/thumb_Cover.png" />
  </div>
  <div class="group">
    <div class="title"><a href="https://reader.deathtollscans.net/series/second/" title="Second Series">Second Series</a></div>
    <img class="preview" src="/content/comics/second/thumb_Cover.jpg" />
  </div>
  <div class="group">
    <div class="title"><a href="https://reader.deathtollscans.net/series/a_diary/" title="Duplicate">Duplicate</a></div>
  </div>
</div>
''';

const String detailHtml = r'''
<!DOCTYPE html>
<html>
<head><title>A Diary of Embellished Patches :: Death Toll Reader</title></head>
<body>
<h1> A Diary of Embellished Patches </h1>
<div class="thumbnail">
  <img src="https://reader.deathtollscans.net/content/comics/a_diary/thumb_Cover.png" />
</div>
<div class="info">
  <b>Author</b>: Itou Junji<br>
  <b>Artist</b>: Itou Junji<br>
  <b>Synopsis</b>: A short anthology of horror stories.
</div>
<div class="group">
  <div class="element">
    <div class="title"><a href="https://reader.deathtollscans.net/read/a_diary/en/0/3/" title="3rd Story: DIY instructions">3rd Story: DIY instructions</a></div>
    <div class="meta_r">by <a href="https://reader.deathtollscans.net/team/death_toll_scans/">Death Toll Scans</a>, 2020.01.11 </div>
  </div>
  <div class="element">
    <div class="title"><a href="https://reader.deathtollscans.net/read/a_diary/en/0/2/" title="2nd Story">2nd Story</a></div>
    <div class="meta_r">by Death Toll Scans, 11 days ago</div>
  </div>
</div>
</body>
</html>
''';

const String juinJutsuDetailHtml = r'''
<!DOCTYPE html>
<html>
<head><title>MAD :: Juin Jutsu Team Reader</title></head>
<body>
<div class="title_high"> MAD </div>
<div class="comic_element">
  <div class="thumbnail_comic"><img class="thumb" src="https://www.juinjutsureader.ovh/content/comics/mad_669fda9a55707/thumb_Mad_200x200.jpg" /></div>
  <div class="info_comic">
    <div class="autore"><b>Autore</b>: Yusuke Otori<br></div>
    <div class="trama"><b>Trama</b>: Gli alieni hanno invaso la Terra.<br></div>
  </div>
</div>
<div class="list_chapter">
  <div class="group_comic">
    <div class="volume_comic">CAPITOLI NON IN FORMATO TANKOBON</div>
    <div class="element">
      <div class="title_chapter"><a href="https://www.juinjutsureader.ovh/read/mad/it/0/53/" title="Capitolo 53: La tribù dei Dov">Capitolo 53: La tribù dei Dov</a></div>
      <div class="meta_r">2026.12.03</div>
    </div>
    <div class="element">
      <div class="title_chapter"><a href="https://www.juinjutsureader.ovh/read/mad/it/0/1/" title="1">1</a></div>
      <div class="meta_r">2026.12.01</div>
    </div>
  </div>
</div>
</body>
</html>
''';

const String juinJutsuSearchHtml = r'''
<div class="series_content">
  <div class="series_element">
    <div class="preview_series"><a href="https://www.juinjutsureader.ovh/series/mad/"><img class="thumb" src="https://www.juinjutsureader.ovh/content/comics/mad/thumb_Mad_200x200.jpg" /></a></div>
    <div class="info"><div class="title"><a href="https://www.juinjutsureader.ovh/series/mad/" title="MAD">MAD</a></div></div>
  </div>
</div>
''';

const String pagesHtml = r'''
<script>
var pages = [{"id": 45116, "url": "https://reader.deathtollscans.net/content/comics/a_diary/1.png"}, {"id": 45117, "url": "/content/comics/a_diary/2.png"}];
</script>
''';

void main() {
  group('Foolslide endpoints and parsing', () {
    test('builds directory, latest and search URLs per site', () {
      final base = configFor();
      expect(
        base.directoryUrl(2),
        'https://reader.deathtollscans.net/directory/2/',
      );
      expect(base.latestUrl(1), 'https://reader.deathtollscans.net/latest/1/');
      expect(base.searchUrl, 'https://reader.deathtollscans.net/search/');

      final slid = configFor(
        name: 'Menudo-Fansub',
        baseUrl: 'https://www.menudo-fansub.com',
        urlModifier: '/slide',
        langCode: 'es',
      );
      expect(
        slid.directoryUrl(1),
        'https://www.menudo-fansub.com/slide/directory/1/',
      );
      expect(slid.searchUrl, 'https://www.menudo-fansub.com/slide/search/');
    });

    test('parses listing cards, preferring the series link over chapters', () {
      final source = FoolslideSource(configFor());
      final rows = source.parseListing(listingHtml);
      expect(rows, hasLength(2));
      expect(rows.first.title, 'A Diary of Embellished Patches');
      expect(
        rows.first.id,
        'https://reader.deathtollscans.net/series/a_diary/',
      );
      expect(
        rows.first.coverUrl,
        'https://reader.deathtollscans.net/content/comics/a_diary/Cover.png',
      );
      expect(
        rows.last.coverUrl,
        'https://reader.deathtollscans.net/content/comics/second/Cover.jpg',
      );
      expect(rows.first.sourceId, '4722346859737894698');
    });

    test('parses details, chapters, dates and page images', () {
      final source = FoolslideSource(configFor());
      final details = source.parseDetails(detailHtml, '/series/a_diary/');
      expect(details, isNotNull);
      expect(details!.id, 'https://reader.deathtollscans.net/series/a_diary/');
      expect(details.title, 'A Diary of Embellished Patches');
      expect(details.author, 'Itou Junji');
      expect(details.description, 'A short anthology of horror stories.');
      expect(
        details.coverUrl,
        'https://reader.deathtollscans.net/content/comics/a_diary/Cover.png',
      );
      expect(details.totalChapters, 2);
      expect(details.language, 'en');

      final chapters = source.parseChapters(detailHtml);
      expect(chapters, hasLength(2));
      expect(chapters.first.title, '3rd Story: DIY instructions');
      expect(chapters.first.chapterNumber, '3');
      expect(chapters.first.releaseDate, '2020-01-11');
      expect(chapters.last.chapterNumber, '2');
      expect(chapters.last.releaseDate, isNotNull);

      expect(source.parsePageUrls(pagesHtml), [
        'https://reader.deathtollscans.net/content/comics/a_diary/1.png',
        'https://reader.deathtollscans.net/content/comics/a_diary/2.png',
      ]);
    });

    test('parses the Juin Jutsu detail, search and numeric-row overrides', () {
      final source = FoolslideSource(
        configFor(
          id: '1779918793601923139',
          name: 'Juin Jutsu Team Reader',
          baseUrl: 'https://www.juinjutsureader.ovh',
          langCode: 'it',
          popularSelector: 'div.series_element',
          searchSelector: 'div.series_element',
          chapterListSelector: 'div.group_comic div.element',
          detailTitleSelector: 'div.title_high',
          detailInfoSelector: 'div.info_comic',
          detailThumbnailSelector: 'div.thumbnail_comic img',
          stripNumericChapterTitles: true,
        ),
      );

      final details = source.parseDetails(juinJutsuDetailHtml, '/series/mad/');
      expect(details, isNotNull);
      expect(details!.title, 'MAD');
      expect(details.author, 'Yusuke Otori');
      expect(details.description, 'Gli alieni hanno invaso la Terra.');
      expect(
        details.coverUrl,
        'https://www.juinjutsureader.ovh/content/comics/mad_669fda9a55707/Mad_200x200.jpg',
      );
      expect(details.totalChapters, 1);

      final chapters = source.parseChapters(juinJutsuDetailHtml);
      expect(chapters, hasLength(1), reason: 'numeric-only rows are dropped');
      expect(chapters.single.chapterNumber, '53');
      expect(chapters.single.releaseDate, '2026-12-03');

      final searchRows = source.parseListing(
        juinJutsuSearchHtml,
        selector: 'div.series_element',
      );
      expect(searchRows, hasLength(1));
      expect(searchRows.single.title, 'MAD');
      expect(
        searchRows.single.coverUrl,
        'https://www.juinjutsureader.ovh/content/comics/mad/Mad_200x200.jpg',
      );
    });

    test('parses every date form FoolSlide prints', () {
      final config = configFor();
      expect(config.parseDate('2020.01.11'), '2020-01-11');
      expect(config.parseDate('11th January, 2020'), '2020-01-11');
      expect(config.parseDate('31 December 2019'), '2019-12-31');
      expect(config.parseDate('yesterday'), isNotNull);
      expect(config.parseDate('not a date'), isNull);

      final elevenDaysAgo = config.parseDate('11 days ago');
      expect(elevenDaysAgo, isNotNull);
      final days = DateTime.now()
          .difference(DateTime.parse(elevenDaysAgo!))
          .inDays;
      expect(days, inInclusiveRange(10, 11));
    });
  });

  group('Foolslide adult gate', () {
    test('flagged sites post adult=true instead of a plain GET', () async {
      final source = _FakeFoolslideSource(
        configFor(adultGate: true),
        getBody: detailHtml,
        postBody: detailHtml,
      );
      final details = await source.getMangaDetails('/series/a_diary/');
      expect(details, isNotNull);
      expect(source.postCalls, 1);
      expect(source.getCalls, 0);
      expect(source.lastForm, {'adult': 'true'});
    });

    test('detects the notice on sites not flagged in the config', () async {
      final source = _FakeFoolslideSource(
        configFor(),
        getBody:
            '<html><title>Adult content notice</title>'
            '<form><input name="adult" value="true"></form></html>',
        postBody: detailHtml,
      );
      final details = await source.getMangaDetails('/series/a_diary/');
      expect(details, isNotNull);
      expect(source.getCalls, 1);
      expect(source.postCalls, 1);
    });

    test('does not post when the page already renders', () async {
      final source = _FakeFoolslideSource(
        configFor(),
        getBody: detailHtml,
        postBody: detailHtml,
      );
      final details = await source.getMangaDetails('/series/a_diary/');
      expect(details, isNotNull);
      expect(source.getCalls, 1);
      expect(source.postCalls, 0);
    });
  });
}

class _FakeFoolslideSource extends FoolslideSource {
  _FakeFoolslideSource(
    super.config, {
    required this.getBody,
    required this.postBody,
  });

  final String getBody;
  final String postBody;
  int getCalls = 0;
  int postCalls = 0;
  Map<String, String>? lastForm;

  @override
  Future<String> grabText(
    String url, {
    Map<String, String>? extraHeaders,
    bool useBaseUrl = true,
    bool saveCookies = false,
  }) async {
    getCalls++;
    return getBody;
  }

  @override
  Future<String> postText(
    String url, {
    Map<String, String> form = const {},
    String? rawBody,
    Map<String, String>? extraHeaders,
  }) async {
    postCalls++;
    lastForm = form;
    return postBody;
  }
}
