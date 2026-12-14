import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/wpcomics_site_config.dart';
import 'package:yomou/data/sources/catalog/wpcomics_catalog.g.dart';
import 'package:yomou/data/sources/wpcomics_source.dart';

void main() {
  group('wpcomics catalog', () {
    test('contains all seven bundled sites', () {
      expect(catalogWpcomicsConfigs.length, 7);
      expect(catalogWpcomicsByName.containsKey('XOXO Comics'), isTrue);
      expect(catalogWpcomicsByName.containsKey('Raw18'), isTrue);
      expect(catalogWpcomicsByName.containsKey('DocTruyen3Q'), isTrue);
      expect(catalogWpcomicsByName.containsKey('NhatTruyen'), isTrue);
      expect(catalogWpcomicsByName.containsKey('Top Truyen'), isTrue);
    });

    test('moved Raw18 domain points at the live host', () {
      final raw = catalogWpcomicsByName['Raw18']!;
      expect(raw.baseUrl, 'https://raw18.moe');
      expect(raw.searchPath, 'search/manga');
      expect(raw.searchGenreParam, 'genre');
    });

    test('per-site differences live in the catalog', () {
      final xoxo = catalogWpcomicsByName['XOXO Comics']!;
      expect(xoxo.popularPath, 'hot-comic');
      expect(xoxo.latestPath, 'comic-update');
      expect(xoxo.chapterPagination, isTrue);
      expect(xoxo.chapterPageSuffix, '/all');
      expect(xoxo.genreUsesSearchPath, isFalse);
      expect(xoxo.dateStyle, 'slash');

      final doc = catalogWpcomicsByName['DocTruyen3Q']!;
      expect(doc.detailStyle, 'manga');
      expect(doc.chapterDateSelector, '.chapters + div');

      final netCo = catalogWpcomicsByName['NetTruyenCO (unoriginal)']!;
      expect(netCo.chapterApi, isTrue);
      expect(netCo.chapterApiComicId, isTrue);
      expect(netCo.chapterApiSlugStripId, isTrue);

      final netX = catalogWpcomicsByName['NetTruyenX (unoriginal)']!;
      expect(netX.chapterApi, isTrue);
      expect(netX.chapterApiComicId, isFalse);
    });
  });

  group('WpcomicsSiteConfig', () {
    test('builds listing, search and genre URLs', () {
      final xoxo = catalogWpcomicsByName['XOXO Comics']!;
      expect(xoxo.popularUrl(1), 'https://xoxocomic.com/hot-comic');
      expect(xoxo.popularUrl(2), 'https://xoxocomic.com/hot-comic?page=2');
      expect(
        xoxo.latestUrl(2),
        'https://xoxocomic.com/comic-update?page=2',
      );
      expect(xoxo.latestUrl(1), 'https://xoxocomic.com/comic-update');
      expect(
        xoxo.searchUrl('batman', page: 1),
        'https://xoxocomic.com/search-comic?keyword=batman&page=1',
      );
      expect(
        xoxo.searchUrl('', page: 2, genre: 'action-comic'),
        'https://xoxocomic.com/action-comic?page=2',
      );

      final nhat = catalogWpcomicsByName['NhatTruyen']!;
      expect(
        nhat.searchUrl('', page: 2, genre: 'action-95'),
        'https://nhattruyenqq.com/tim-truyen/action-95?page=2',
      );

      final raw = catalogWpcomicsByName['Raw18']!;
      expect(
        raw.searchUrl('', page: 1, genre: 'ecchi'),
        'https://raw18.moe/search/manga?page=1&genre=ecchi',
      );
    });

    test('derives API slugs and chapter paths', () {
      final netCo = catalogWpcomicsByName['NetTruyenCO (unoriginal)']!;
      const manga = 'truyen-tranh/ba-xa-nha-toi-den-tu-ngan-nam-truoc-12155';
      expect(netCo.mangaSlug(manga), 'ba-xa-nha-toi-den-tu-ngan-nam-truoc');
      expect(netCo.mangaComicId(manga), '12155');
      expect(
        netCo.chapterApiPath(manga, 'chapter-456', '746644'),
        'truyen-tranh/ba-xa-nha-toi-den-tu-ngan-nam-truoc/chapter-456/746644',
      );

      final netX = catalogWpcomicsByName['NetTruyenX (unoriginal)']!;
      const xManga = 'truyen-tranh/do-de-cua-ta-deu-la-dai-phan-phai';
      expect(netX.mangaSlug(xManga), 'do-de-cua-ta-deu-la-dai-phan-phai');
      expect(
        netX.chapterApiPath(xManga, 'chuong-594', '1'),
        'truyen-tranh/do-de-cua-ta-deu-la-dai-phan-phai/chuong-594',
      );
    });

    test('normalizes absolute and relative ids', () {
      expect(
        WpcomicsSiteConfig.normalizeMangaId(
          'https://xoxocomic.com/comic/emperor-aquaman',
        ),
        'comic/emperor-aquaman',
      );
      expect(
        WpcomicsSiteConfig.normalizeMangaId('/truyen-tranh/foo-12/'),
        'truyen-tranh/foo-12',
      );
    });
  });

  group('XOXO parsing', () {
    final cfg = catalogWpcomicsByName['XOXO Comics']!;
    final source = WpcomicsSource(cfg);

    test('parses popular cards', () {
      const body = '''
<div class="items">
  <div class="item">
    <div class="image">
      <a href="https://xoxocomic.com/comic/emperor-aquaman">
        <img data-original="https://xoxocomic.com/images/series/emperor-aquaman.jpg"/>
      </a>
    </div>
    <h3><a href="https://xoxocomic.com/comic/emperor-aquaman">Emperor Aquaman</a></h3>
  </div>
</div>
''';
      final items = source.parseListing(body);
      expect(items, hasLength(1));
      expect(items.first.id, 'comic/emperor-aquaman');
      expect(items.first.title, 'Emperor Aquaman');
      expect(
        items.first.coverUrl,
        'https://xoxocomic.com/images/series/emperor-aquaman.jpg',
      );
      expect(items.first.sourceId, cfg.id);
    });

    test('parses the comic-update latest feed', () {
      const body = '''
<ul>
  <li class="row">
    <div class="col-xs-9">
      <h3><a href="https://xoxocomic.com/comic/superman-the-stranger-2026">Superman: The Stranger (2026-)</a></h3>
      <ul class="hlb-list">
        <li><a href="https://xoxocomic.com/comic/superman-the-stranger-2026/issue-4">Issue #4</a></li>
      </ul>
    </div>
    <div class="col-xs-3 text-center">12/09/2026</div>
    <div class="box_tootip" style="display:none;">
      <img data-original="https://xoxocomic.com/images/series/superman.jpg"/>
    </div>
  </li>
</ul>
''';
      final items = source.parseListing(
        body,
        selector: cfg.latestSelector,
        thumbSelector: cfg.latestThumbSelector,
      );
      expect(items, hasLength(1));
      expect(items.first.id, 'comic/superman-the-stranger-2026');
      expect(
        items.first.coverUrl,
        'https://xoxocomic.com/images/series/superman.jpg',
      );
    });

    test('parses details and the paginated chapter list', () {
      const details = '''
<article id="item-detail">
  <h1 class="title-detail">Emperor Aquaman Comic</h1>
  <div class="detail-info">
    <div class="row">
      <div class="col-xs-4 col-image">
        <img src="https://xoxocomic.com/images/series/emperor-aquaman.jpg"/>
      </div>
      <div class="col-xs-8 col-info">
        <ul class="list-info">
          <li class="author row"><p class="name col-xs-4">Author(s)</p><p class="col-xs-8">Jeremy Adams</p></li>
          <li class="status row"><p class="name col-xs-4">Status</p><p class="col-xs-8">Ongoing</p></li>
          <li class="kind row"><p class="name col-xs-4">Genres</p><p class="col-xs-8"><a href="https://xoxocomic.com/action-comic">Action</a></p></li>
        </ul>
      </div>
    </div>
  </div>
  <div class="detail-content">
    <p>Aquaman returns.</p>
    <p>A new kingdom rises.</p>
  </div>
</article>
''';
      final parsed = source.parseDetails(details, 'comic/emperor-aquaman')!;
      expect(parsed.title, 'Emperor Aquaman Comic');
      expect(parsed.author, 'Jeremy Adams');
      expect(parsed.status, 'Ongoing');
      expect(parsed.tags, ['Action']);
      expect(parsed.description, contains('Aquaman returns.'));
      expect(
        parsed.coverUrl,
        'https://xoxocomic.com/images/series/emperor-aquaman.jpg',
      );
      expect(
        parsed.publicUrl,
        'https://xoxocomic.com/comic/emperor-aquaman',
      );

      const chapters = '''
<div class="list-chapter">
  <ul>
    <li class="row">
      <div class="col-xs-9"><a href="https://xoxocomic.com/comic/emperor-aquaman/issue-24">Emperor Aquaman Issue #24</a></div>
      <div class="col-xs-3">12/09/2026</div>
    </li>
    <li class="row">
      <div class="col-xs-9"><a href="https://xoxocomic.com/comic/emperor-aquaman/issue-23">Emperor Aquaman Issue #23</a></div>
      <div class="col-xs-3">11/18/2026</div>
    </li>
    <li class="row">
      <div class="col-xs-9"><a href="https://xoxocomic.com/comic/batman-2016/issue-163">Batman (2016) Issue #163</a></div>
      <div class="col-xs-3">10/19/2026</div>
    </li>
  </ul>
</div>
''';
      final list = source.parseChapters(chapters);
      expect(list, hasLength(3));
      expect(list.first.id, 'comic/emperor-aquaman/issue-24');
      expect(list.first.chapterNumber, '24');
      expect(list.first.releaseDate, '12/09/2026');
      expect(
        list.first.url,
        'https://xoxocomic.com/comic/emperor-aquaman/issue-24',
      );
      // The year in the series title is not the issue number.
      expect(list.last.chapterNumber, '163');
    });

    test('resolves the chapter pager against the page that carried it', () {
      const body = '''
<ul class="pagination">
  <li><a href="batman-2016?page=2" rel="next">&raquo;</a></li>
</ul>
''';
      expect(
        source.nextChapterPage(
          body,
          'https://xoxocomic.com/comic/batman-2016',
        ),
        'https://xoxocomic.com/comic/batman-2016?page=2',
      );
      const nextBody = '''
<ul class="pagination">
  <li><a href="batman-2016?page=3" rel="next">&raquo;</a></li>
</ul>
''';
      expect(
        source.nextChapterPage(
          nextBody,
          'https://xoxocomic.com/comic/batman-2016?page=2',
        ),
        'https://xoxocomic.com/comic/batman-2016?page=3',
      );
    });

    test('parses reader pages and date families', () {
      const reader = '''
<div class="page-chapter"><img data-original="https://xoxocomic.com/issue-24/0.jpg" src="data:image/gif;base64,R0lGOD"/></div>
<div class="page-chapter"><img data-original="https://xoxocomic.com/issue-24/1.jpg" src="data:image/gif;base64,R0lGOD"/></div>
''';
      expect(source.parsePageUrls(reader), [
        'https://xoxocomic.com/issue-24/0.jpg',
        'https://xoxocomic.com/issue-24/1.jpg',
      ]);

      expect(
        source.parseChapterDate('12/09/2026'),
        DateTime(2026, 12, 9),
      );

      final raw = WpcomicsSource(catalogWpcomicsByName['Raw18']!);
      expect(
        raw.parseChapterDate('2026-08-19T08:11:24.123456Z'),
        DateTime.utc(2026, 8, 19, 8, 11, 24, 123, 456),
      );
    });
  });

  group('classic Vietnamese parsing', () {
    final cfg = catalogWpcomicsByName['NhatTruyen']!;
    final source = WpcomicsSource(cfg);

    test('parses classic details and relative chapter dates', () {
      const details = '''
<article id="item-detail">
  <h1 class="title-detail">Bách Luyện Thành Thần</h1>
  <div class="detail-info">
    <div class="row">
      <div class="col-xs-4 col-image"><img data-src="https://v1.beercloudy.com/nettruyen/thumb/bach-luyen-thanh-than.jpg"/></div>
      <div class="col-xs-8 col-info">
        <ul class="list-info">
          <li class="author row"><p class="name col-xs-4">Tác giả</p><p class="col-xs-8">Đang cập nhật</p></li>
          <li class="status row"><p class="name col-xs-4">Tình trạng</p><p class="col-xs-8">Đang tiến hành</p></li>
          <li class="kind row"><p class="name col-xs-4">Thể loại</p><p class="col-xs-8"><a href="https://nhattruyenqq.com/tim-truyen/action-95">Action</a></p></li>
        </ul>
      </div>
    </div>
  </div>
  <div class="detail-content"><p>Nội dung truyện.</p></div>
</article>
''';
      final parsed = source.parseDetails(
        details,
        'truyen-tranh/bach-luyen-thanh-than',
      )!;
      expect(parsed.title, 'Bách Luyện Thành Thần');
      expect(parsed.status, 'Ongoing');
      expect(parsed.tags, ['Action']);
      expect(parsed.description, contains('Nội dung truyện.'));

      const chapters = '''
<div class="list-chapter">
  <ul>
    <li class="row">
      <div class="chapter"><a href="/truyen-tranh/bach-luyen-thanh-than/chuong-1295">Chapter 1295</a></div>
      <div class="col-xs-4">1 năm trước</div>
    </li>
    <li class="row">
      <div class="chapter"><a href="/truyen-tranh/bach-luyen-thanh-than/chuong-1294">Chapter 1294</a></div>
      <div class="col-xs-4">8 giờ trước</div>
    </li>
  </ul>
</div>
''';
      final list = source.parseChapters(chapters);
      expect(list, hasLength(2));
      expect(list.first.id, 'truyen-tranh/bach-luyen-thanh-than/chuong-1295');
      expect(list.first.chapterNumber, '1295');
      expect(list.first.releaseDate, '1 năm trước');

      final yearAgo = source.parseChapterDate('1 năm trước')!;
      expect(
        DateTime.now().difference(yearAgo).inDays,
        closeTo(365, 3),
      );
      final hoursAgo = source.parseChapterDate('8 giờ trước')!;
      expect(
        DateTime.now().difference(hoursAgo).inHours,
        closeTo(8, 1),
      );
    });

    test('parses genre links into filter values', () {
      const body = '''
<ul class="nav">
  <li><a href="https://nhattruyenqq.com/tim-truyen">Tất cả</a></li>
  <li><a href="https://nhattruyenqq.com/tim-truyen/action-95">Action</a></li>
  <li><a href="https://nhattruyenqq.com/tim-truyen/adventure">Adventure</a></li>
</ul>
''';
      expect(source.parseTags(body), ['Action', 'Adventure']);
    });
  });

  group('genre discovery', () {
    test('XOXO reads the root-level megamenu', () {
      final cfg = catalogWpcomicsByName['XOXO Comics']!;
      final source = WpcomicsSource(cfg);
      const body = '''
<ul class="dropdown-menu megamenu" aria-label="Genre List">
  <li><div class="clearfix">
    <div class="col-sm-3"><ul class="nav">
      <li><a href="https://xoxocomic.com/marvel-comic"><strong>Marvel</strong></a></li>
      <li><a href="https://xoxocomic.com/dc-comics-comic"><strong>DC Comics</strong></a></li>
    </ul></div>
    <div class="col-sm-3"><ul class="nav">
      <li><a href="https://xoxocomic.com/action-comic"><strong>Action</strong></a></li>
    </ul></div>
  </div></li>
</ul>
''';
      expect(source.parseTags(body), ['Marvel', 'DC Comics', 'Action']);
      expect(
        cfg.searchUrl('', page: 1, genre: 'marvel-comic'),
        'https://xoxocomic.com/marvel-comic?page=1',
      );
    });

    test('Raw18 reads query-parameter genres', () {
      final cfg = catalogWpcomicsByName['Raw18']!;
      final source = WpcomicsSource(cfg);
      const body = '''
<ul class="nav">
  <li><a href="https://raw18.moe/search/manga?genre=%E3%83%90%E3%83%88%E3%83%AB">バトル</a></li>
  <li><a href="https://raw18.moe/search/manga?genre=ecchi">ecchi</a></li>
</ul>
''';
      expect(source.parseTags(body), ['バトル', 'ecchi']);
      expect(
        cfg.searchUrl('', page: 1, genre: 'バトル'),
        contains('genre=%E3%83%90%E3%83%88%E3%83%AB'),
      );
    });
  });

  group('manga-markup sites', () {
    final cfg = catalogWpcomicsByName['DocTruyen3Q']!;
    final source = WpcomicsSource(cfg);

    test('parses item-manga cards and title-manga details', () {
      const listing = '''
<div class="item-manga">
  <div class="item">
    <div class="image"><a href="/truyen-tranh/vo-luyen-dinh-phong-123"><img src="https://cdn.example/cover.jpg"/></a></div>
    <h3><a href="/truyen-tranh/vo-luyen-dinh-phong-123">Võ Luyện Đỉnh Phong</a></h3>
  </div>
</div>
''';
      final items = source.parseListing(listing);
      expect(items, hasLength(1));
      expect(items.first.id, 'truyen-tranh/vo-luyen-dinh-phong-123');
      expect(items.first.title, 'Võ Luyện Đỉnh Phong');

      const details = '''
<h1 class="title-manga">Võ Luyện Đỉnh Phong</h1>
<article id="item-detail">
  <ul class="list-info">
    <li class="author row"><p class="name col-xs-4">Tác giả</p><p class="col-sm-8">Tác Giả A</p></li>
    <li class="status row"><p class="name col-xs-4">Tình trạng</p><p class="detail-info"><span>Đang tiến hành</span></p></li>
    <li class="category row"><p class="name col-xs-4">Thể loại</p><p class="detail-info"><a href="/tim-truyen/action-95">Action</a></p></li>
  </ul>
  <p class="detail-summary">Một câu chuyện tu luyện.</p>
  <img class="image-comic" src="https://cdn.example/cover.jpg"/>
</article>
''';
      final parsed = source.parseDetails(
        details,
        'truyen-tranh/vo-luyen-dinh-phong-123',
      )!;
      expect(parsed.title, 'Võ Luyện Đỉnh Phong');
      expect(parsed.author, 'Tác Giả A');
      expect(parsed.status, 'Ongoing');
      expect(parsed.tags, ['Action']);
      expect(parsed.description, 'Một câu chuyện tu luyện.');
      expect(parsed.coverUrl, 'https://cdn.example/cover.jpg');

      const chapters = '''
<div class="list-chapter">
  <ul>
    <li class="row">
      <div class="chapter"><a href="/truyen-tranh/vo-luyen-dinh-phong-123/chuong-10">Chương 10</a></div>
      <div class="chapters"></div>
      <div>10-06-2025</div>
    </li>
  </ul>
</div>
''';
      final list = source.parseChapters(chapters);
      expect(list, hasLength(1));
      expect(list.first.releaseDate, '10-06-2025');
      expect(
        source.parseChapterDate('10-06-2025'),
        DateTime(2025, 6, 10),
      );
    });

    test('parses reader pages on the newer markup', () {
      const reader = '''
<div id="page_0" class="page-chapter"><img src="https://cdn.example/10/0.jpg" data-src="https://cdn.example/10/0.jpg"/></div>
<div id="page_1" class="page-chapter"><img src="https://cdn.example/10/1.jpg" data-src="https://cdn.example/10/1.jpg"/></div>
''';
      expect(source.parsePageUrls(reader), [
        'https://cdn.example/10/0.jpg',
        'https://cdn.example/10/1.jpg',
      ]);
    });
  });

  group('chapter API sites', () {
    const body = '''
{"data":[
  {"chapter_id":746644,"chapter_name":"Chapter 456","chapter_slug":"chapter-456","updated_at":"2026-02-02 10:55:38","chapter_num":456},
  {"chapter_id":746643,"chapter_name":"Chapter 455","chapter_slug":"chapter-455","updated_at":"2026-01-28 09:12:00","chapter_num":455}
]}
''';

    test('NetTruyenCO builds chapter paths with the numeric id', () {
      final cfg = catalogWpcomicsByName['NetTruyenCO (unoriginal)']!;
      final source = WpcomicsSource(cfg);
      final list = source.parseChapterApi(
        body,
        'truyen-tranh/ba-xa-nha-toi-den-tu-ngan-nam-truoc-12155',
      );
      expect(list, hasLength(2));
      expect(
        list.first.id,
        'truyen-tranh/ba-xa-nha-toi-den-tu-ngan-nam-truoc/chapter-456/746644',
      );
      expect(list.first.title, 'Chapter 456');
      expect(list.first.chapterNumber, '456');
      expect(list.first.releaseDate, '2026-02-02 10:55:38');
      expect(
        list.first.url,
        'https://nettruyenar.com/truyen-tranh/'
        'ba-xa-nha-toi-den-tu-ngan-nam-truoc/chapter-456/746644',
      );
      expect(
        source.parseChapterDate(list.first.releaseDate!),
        DateTime(2026, 2, 2, 10, 55, 38),
      );
    });

    test('NetTruyenX builds slug-only chapter paths', () {
      final cfg = catalogWpcomicsByName['NetTruyenX (unoriginal)']!;
      final source = WpcomicsSource(cfg);
      final list = source.parseChapterApi(
        body,
        'truyen-tranh/do-de-cua-ta-deu-la-dai-phan-phai',
      );
      expect(
        list.first.id,
        'truyen-tranh/do-de-cua-ta-deu-la-dai-phan-phai/chapter-456',
      );
      expect(
        list.first.url,
        'https://nettruyenx.net/truyen-tranh/'
        'do-de-cua-ta-deu-la-dai-phan-phai/chapter-456',
      );
    });

    test('falls back to an empty list on a non-JSON answer', () {
      final cfg = catalogWpcomicsByName['NetTruyenX (unoriginal)']!;
      final source = WpcomicsSource(cfg);
      expect(source.parseChapterApi('<html>Just a moment...</html>', 'x'), isEmpty);
    });
  });
}
