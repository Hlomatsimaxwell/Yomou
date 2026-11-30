import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/core/image_referer.dart';
import 'package:yomou/data/models/yiimanga_site_config.dart';
import 'package:yomou/data/sources/yiimanga_source.dart';

YiimangaSiteConfig configFor({
  String mangaPath = 'manga',
  String searchParam = 's',
  String popularPath = '',
  String popularStyle = 'list',
  String detailStyle = 'main-info',
  String genrePath = 'genre',
  String genrePageStyle = 'page',
  String genreMode = 'dom',
}) =>
    YiimangaSiteConfig(
      id: 'yiimanga-test',
      name: 'Test Yiimanga',
      baseUrl: 'https://example.com',
      mangaPath: mangaPath,
      searchParam: searchParam,
      popularPath: popularPath,
      popularStyle: popularStyle,
      detailStyle: detailStyle,
      genrePath: genrePath,
      genrePageStyle: genrePageStyle,
      genreMode: genreMode,
    );

void main() {
  group('Yiimanga listing parsers', () {
    const latestHtml = '''
      <div class="latest-list">
        <div class="latest-item">
          <div class="latest-left"><a href="/manga/one/"><img src="/one.jpg"></a></div>
          <div class="latest-right"><div class="mm-name">
            <a href="/manga/one/"><h3>One</h3></a>
          </div><a class="hide-text" href="/manga/one/chapter-2/">Chapter 2</a></div>
        </div>
        <div class="latest-item">
          <div class="latest-left"><a href="/manhwa/two/"><img data-src="/two.jpg"></a></div>
          <div class="latest-right"><div class="mm-name">
            <a href="/manhwa/two/"><h4>Two</h4></a>
          </div></div>
        </div>
        <div class="latest-item">
          <div class="latest-left"><a href="/manga/one/"><img src="/one.jpg"></a></div>
          <div class="latest-right"><a href="/manga/one/"><h3>One</h3></a></div>
        </div>
      </div>''';

    const listHtml = '''
      <div class="list flex">
        <div class="list-item flex">
          <div class="item-img"><a href="/manhwa/three/"><img src="/three.jpg"></a></div>
          <div class="item-title"><h3><a href="/manhwa/three/">Three</a></h3></div>
        </div>
      </div>''';

    test('reads both listing generations and de-duplicates by href', () {
      final source = YiimangaSource(configFor());
      final latest = source.parseList(latestHtml);
      expect(latest, hasLength(2));
      expect(latest.first.id, 'https://example.com/manga/one/');
      expect(latest.first.title, 'One');
      expect(latest.first.coverUrl, 'https://example.com/one.jpg');
      expect(latest.last.title, 'Two');
      expect(latest.last.coverUrl, 'https://example.com/two.jpg');

      final list = source.parseList(listHtml);
      expect(list, hasLength(1));
      expect(list.single.id, 'https://example.com/manhwa/three/');
      expect(list.single.title, 'Three');
    });

    const homeHtml = '''
      <div class="move owl-carousel">
        <div class="item-move myfut">
          <a href="/manhwa/popular/"><img src="/popular.jpg"></a>
          <div class="entry"><div class="name">
            <a href="/manhwa/popular/" title="Popular"><h3>Popular</h3></a>
          </div></div>
        </div>
      </div>''';

    test('reads the ManhwaBuddy home carousel as popular', () {
      final source = YiimangaSource(configFor(popularStyle: 'home'));
      final rows = source.parseList(homeHtml, popular: true);
      expect(rows, hasLength(1));
      expect(rows.single.id, 'https://example.com/manhwa/popular/');
      expect(rows.single.title, 'Popular');
      expect(rows.single.coverUrl, 'https://example.com/popular.jpg');
    });

    test('builds every configured endpoint', () {
      final source = YiimangaSource(
        configFor(
          mangaPath: 'comic',
          searchParam: 'q',
          popularPath: 'porn-comics',
        ),
      );
      expect(
        source.config.searchUrl('Slave Code', page: 2),
        'https://example.com/search/?q=Slave+Code&page=2',
      );
      expect(
        source.config.popularUrl(3),
        'https://example.com/porn-comics/page/3/?order=views',
      );
      expect(source.config.latestUrl(2), 'https://example.com/page/2/');
      expect(
        source.config.genreUrl('action', 2),
        'https://example.com/genre/action/page/2/',
      );
      expect(
        source.config.mangaUrl('/comic/slave-code/'),
        'https://example.com/comic/slave-code/',
      );

      expect(
        configFor(genrePageStyle: 'number').genreUrl('action', 2),
        'https://example.com/genre/action/2/',
      );
      expect(
        configFor(genrePath: 'genero', genreMode: 'spanish')
            .genreUrl('accion', 2),
        'https://example.com/genero/accion/page/2/',
      );
    });

    test('keeps upstream’s fixed Spanish genre slugs', () {
      expect(YiimangaSource.spanishGenres['Acción'], 'accion');
      expect(YiimangaSource.spanishGenres['Recuentos de la vida'],
          'recuentos-de-la-vida');
    });
  });

  group('Yiimanga detail and chapter parsers', () {
    const mainInfoHtml = '''
      <h1 class="main-info-title">Main Title</h1>
      <img class="img-cover" src="/main.jpg">
      <ul class="main-info-list">
        <li><h5>Author(s)</h5><div><a href="/author/a/">Author A</a></div></li>
        <li><h5>Genres</h5><div><a href="/genre/action/">Action</a>,
          <a href="/genre/drama/">Drama</a></div></li>
        <li><h5>Status</h5><div><p><span>Ongoing</span></p></div></li>
      </ul>
      <div class="short-desc-content"><p>First.</p><p>Second.</p></div>
      <ul class="chapter-list">
        <li><a href="/manga/main/chapter-2/"><span class="chapter-name">Chapter 2</span>
          <span class="ct-update">Nov 26</span></a></li>
      </ul>''';

    test('reads the main-info generation', () {
      final source = YiimangaSource(configFor());
      final details = source.parseDetails(mainInfoHtml, '/manga/main/');
      expect(details.title, 'Main Title');
      expect(details.coverUrl, 'https://example.com/main.jpg');
      expect(details.author, 'Author A');
      expect(details.status, 'ongoing');
      expect(details.tags, ['Action', 'Drama']);
      expect(details.description, 'First.\n\nSecond.');

      final chapters = source.parseChapters(mainInfoHtml);
      expect(chapters, hasLength(1));
      expect(chapters.single.id, 'https://example.com/manga/main/chapter-2/');
      expect(chapters.single.title, 'Chapter 2');
      expect(chapters.single.chapterNumber, '2');
      expect(chapters.single.releaseDate, '2026-11-01');
    });

    const postTitleHtml = '''
      <div class="post-title"><h1>Post Title</h1></div>
      <div class="summary_image"><img data-src="/post.jpg"></div>
      <div class="post-content_item"><div class="summary-heading"><h5>Author(s)</h5></div>
        <div class="summary-content"><a href="/author/b/">Post Author</a></div></div>
      <div class="post-content_item"><div class="summary-heading"><h5>Genre(s)</h5></div>
        <div class="summary-content"><a href="/genre/romance/">Romance</a></div></div>
      <div class="post-content_item"><div class="summary-heading"><h5>Status</h5></div>
        <div class="summary-content">Completed</div></div>
      <div class="dsct"><p>Post summary.</p></div>
      <ul class="row-content-chapter wleft">
        <li><a class="chapter-name" href="/read/post/chapter-4/">Chapter 4</a>
          <span class="chapter-time">27 Nov 26</span></li>
      </ul>''';

    test('reads the post-title generation', () {
      final source = YiimangaSource(
        configFor(mangaPath: 'read', detailStyle: 'post-title'),
      );
      final details = source.parseDetails(postTitleHtml, '/read/post/');
      expect(details.title, 'Post Title');
      expect(details.coverUrl, 'https://example.com/post.jpg');
      expect(details.author, 'Post Author');
      expect(details.status, 'completed');
      expect(details.tags, ['Romance']);
      expect(details.description, 'Post summary.');

      final chapters = source.parseChapters(postTitleHtml);
      expect(chapters, hasLength(1));
      expect(chapters.single.id, 'https://example.com/read/post/chapter-4/');
      expect(chapters.single.title, 'Chapter 4');
      expect(chapters.single.releaseDate, '2026-11-27');
    });

    const mangaDetailHtml = '''
      <div class="manga-detail">
        <div class="poster"><img src="/detail.jpg"></div>
        <div class="info">
          <p class="type">Ongoing</p>
          <h1>Manga Detail</h1>
          <h6>Alternative Detail</h6>
          <div class="info-item"><span class="sh">Author - </span>
            <span><a href="/author/c/">Detail Author</a></span></div>
          <div class="info-item"><span class="sh">Genres - </span>
            <span><a href="/genre/action/">Action<span>,</span></a>
              <a href="/genre/mature/">Mature</a></span></div>
        </div>
      </div>
      <div class="description-summary"><p>Detail summary.</p></div>
      <div class="list-items"><ul>
        <li class="item"><a href="/manhwa/detail/chapter-3/">
          <span>Chapter 3</span><span>09 Nov 26</span></a></li>
      </ul></div>''';

    test('reads the manga-detail generation', () {
      final source = YiimangaSource(
        configFor(detailStyle: 'manga-detail'),
      );
      final details = source.parseDetails(mangaDetailHtml, '/manhwa/detail/');
      expect(details.title, 'Manga Detail');
      expect(details.coverUrl, 'https://example.com/detail.jpg');
      expect(details.author, 'Detail Author');
      expect(details.status, 'ongoing');
      expect(details.tags, ['Action', 'Mature']);
      expect(details.description, contains('Detail summary.'));
      expect(details.description, contains('Alternative names: Alternative Detail'));

      final chapters = source.parseChapters(mangaDetailHtml);
      expect(chapters, hasLength(1));
      expect(chapters.single.id, 'https://example.com/manhwa/detail/chapter-3/');
      expect(chapters.single.title, 'Chapter 3');
      expect(chapters.single.releaseDate, '2026-11-09');
    });

    test('parses both reader generations', () {
      const readerHtml = '''
        <div class="reading-content">
          <img src="/pages/1.jpg">
          <img data-src="/pages/2.jpg">
          <img src="/pages/1.jpg">
        </div>
        <div class="read-content"><img src="/pages/3.jpg"></div>''';
      final source = YiimangaSource(configFor());
      expect(
        source.parsePageImages(readerHtml),
        [
          'https://example.com/pages/1.jpg',
          'https://example.com/pages/2.jpg',
          'https://example.com/pages/3.jpg',
        ],
      );
    });

    test('parses month/year-only chapter dates', () {
      final config = configFor();
      expect(config.parseDate('Nov 26'), '2026-11-01');
      expect(config.parseDate('09 Nov 26'), '2026-11-09');
      expect(config.parseDate('20 Nov 2026'), '2026-11-20');
      expect(config.parseDate(''), isNull);
    });
  });

  test('sends its site root as referer and maps ManhwaBuddy CDN hosts', () {
    final source = YiimangaSource(
      configFor(),
    );
    expect(source.headers!['Referer'], 'https://example.com/');
    expect(
      ImageReferer.refererFor(
        Uri.parse('https://img03.manhwabuddy.com/chapters/1/50/1.jpg'),
      ),
      'https://manhwabuddy.com/',
    );
  });
}
