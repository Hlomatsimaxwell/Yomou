import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/mangahub_site_config.dart';
import 'package:yomou/data/sources/captcha_gate.dart';
import 'package:yomou/data/sources/mangahub_source.dart';

MangahubSiteConfig configFor({
  String name = 'Test Mangahub',
  String baseUrl = 'https://example.com',
  String mangaPath = 'manga',
  String chapterPath = 'chapter',
  String popularPath = 'popular',
  String latestPath = 'updates',
  String searchPath = 'search',
  String genrePath = 'genre',
  String searchParam = 'q',
}) => MangahubSiteConfig(
  id: 'mangahub-test',
  name: name,
  baseUrl: baseUrl,
  mangaPath: mangaPath,
  chapterPath: chapterPath,
  popularPath: popularPath,
  latestPath: latestPath,
  searchPath: searchPath,
  genrePath: genrePath,
  searchParam: searchParam,
);

void main() {
  group('Mangahub config endpoints', () {
    test('builds path-based pagination and preserves search parameters', () {
      final config = configFor();
      expect(config.popularUrl(1), 'https://example.com/popular');
      expect(config.popularUrl(3), 'https://example.com/popular/page/3');
      expect(config.latestUrl(2), 'https://example.com/updates/page/2');
      expect(
        config.searchUrl('Slave Code', page: 2),
        'https://example.com/search/page/2'
        '?q=Slave+Code&order=POPULAR&genre=all',
      );
      expect(
        config.genreUrl('action', 2),
        'https://example.com/genre/action/page/2',
      );
      expect(
        config.mangaUrl('/manga/martial-peak'),
        'https://example.com/manga/martial-peak',
      );
    });

    test('keeps absolute cross-domain ids from sibling white-label sites', () {
      final config = configFor(baseUrl: 'https://mangafox.fun');
      expect(
        config.pageUrl('https://mangahub.us/manga/radiant'),
        'https://mangahub.us/manga/radiant',
      );
    });

    test('supports every configurable upstream path', () {
      final config = configFor(
        mangaPath: 'comic',
        chapterPath: 'read',
        popularPath: 'trending',
        latestPath: 'new',
        searchPath: 'directory',
        genrePath: 'genero',
        searchParam: 'query',
      );
      expect(config.popularUrl(2), 'https://example.com/trending/page/2');
      expect(config.latestUrl(1), 'https://example.com/new');
      expect(
        config.searchUrl('x'),
        'https://example.com/directory?query=x&order=POPULAR&genre=all',
      );
      expect(
        config.genreUrl('/accion/', 1),
        'https://example.com/genero/accion',
      );
      expect(config.mangaUrl('/comic/one'), 'https://example.com/comic/one');
    });
  });

  group('Mangahub listing parser', () {
    const directoryHtml = '''
      <div class="row">
        <div class="col-sm-6"><div class="media-manga media">
          <div class="media-left"><a href="https://example.com/manga/one">
            <img src="https://thumb.mghcdn.com/one.jpg" class="manga-thumb"></a></div>
          <div class="media-body"><h4 class="media-heading">
            <a href="https://example.com/manga/one">One</a></h4></div>
        </div></div>
        <div class="col-sm-6"><div class="media-manga media">
          <div class="media-left"><a href="https://sibling.example/manga/two">
            <img data-src="/two.jpg" class="manga-thumb"></a></div>
          <div class="media-body"><h4 class="media-heading">
            <a href="https://sibling.example/manga/two">Two</a></h4></div>
        </div></div>
        <div class="media-manga media">
          <div class="media-body"><h4 class="media-heading">
            <a href="https://example.com/manga/one">One again</a></h4></div>
        </div>
      </div>''';

    test('reads directory rows, absolute ids and deduplicates', () {
      final rows = MangahubSource(configFor()).parseList(directoryHtml);
      expect(rows, hasLength(2));
      expect(rows.first.id, 'https://example.com/manga/one');
      expect(rows.first.title, 'One');
      expect(rows.first.coverUrl, 'https://thumb.mghcdn.com/one.jpg');
      expect(rows.first.sourceId, 'mangahub-test');
      expect(rows.last.id, 'https://sibling.example/manga/two');
      expect(rows.last.coverUrl, 'https://example.com/two.jpg');
    });

    const homeHtml = '''
      <div id="latestchapters">
        <div class="list-group-item">
          <a href="/manga/three"><img src="/three.jpg"></a>
          <a href="/manga/three">Three</a>
        </div>
      </div>''';

    test('reads the home latest-feed rows too', () {
      final rows = MangahubSource(configFor()).parseList(homeHtml);
      expect(rows, hasLength(1));
      expect(rows.single.id, 'https://example.com/manga/three');
      expect(rows.single.title, 'Three');
    });
  });

  group('Mangahub detail parser', () {
    const detailHtml = '''
      <div id="mangadetail">
        <img class="manga-thumb" src="https://thumb.mghcdn.com/one.png">
        <h1>One Title<small>Alternative One; Alias</small></h1>
        <div><div>
          <span>Author</span><span>Writer One</span>
          <span>Artist</span><span>Artist One</span>
          <span>Status</span><span>Ongoing</span>
        </div></div>
        <p>
          <a href="/genre/action" class="label genre-label">Action</a>
          <a href="/genre/drama" class="label genre-label">Drama</a>
        </p>
      </div>
      <div id="chapters-tab">
        <div class="tab-content">
          <div id="chapters-tab-pane-999"><p>One summary.</p></div>
        </div>
      </div>''';

    test('reads title, cover, metadata, genres and synopsis', () {
      final details = MangahubSource(
        configFor(),
      ).parseDetails(detailHtml, '/manga/one');
      expect(details.title, 'One Title');
      expect(details.coverUrl, 'https://thumb.mghcdn.com/one.png');
      expect(details.author, 'Writer One');
      expect(details.status, 'ongoing');
      expect(details.tags, ['Action', 'Drama']);
      expect(details.description, contains('One summary.'));
      expect(
        details.description,
        contains('Alternative names: Alternative One'),
      );
      expect(details.language, 'en');
    });

    test('falls back to meta description and og:image when markup changes', () {
      const html = '''
        <head>
          <meta name="description" content="Meta summary.">
          <meta property="og:image" content="https://thumb.mghcdn.com/old.jpg">
        </head><div><h1>Old Title</h1></div>''';
      final details = MangahubSource(
        configFor(),
      ).parseDetails(html, '/manga/old');
      expect(details.title, 'Old Title');
      expect(details.coverUrl, 'https://thumb.mghcdn.com/old.jpg');
      expect(details.description, 'Meta summary.');
    });

    test('uses an absolute manga id as the canonical public URL', () {
      final details = MangahubSource(
        configFor(),
      ).parseDetails(detailHtml, 'https://sibling.example/manga/one');
      expect(details.publicUrl, 'https://sibling.example/manga/one');
    });
  });

  group('Mangahub chapter parser', () {
    const chapterHtml = '''
      <div id="chapters-tab">
        <div class="tab-content">
          <div id="chapters-tab-pane-1">
            <ul class="list-group">
              <li class="list-group-item"><a href="/chapter/one/chapter-3">
                <span>#3 - Chapter Three</span><small>2 hours ago</small></a></li>
              <li class="list-group-item">
                <a href="/chapter/one/chapter-2813611" class="hidden-link">
                  <span>#2 - Hidden</span></a>
                <a href="/chapter/one/chapter-2">
                  <span>#2 - Chapter Two</span><small>06-24-2021</small></a>
              </li>
            </ul>
          </div>
          <div id="chapters-tab-pane-2">
            <ul class="list-group">
              <li class="list-group-item"><a href="/chapter/one/chapter-1">
                <span>#1 - Chapter One</span><small>Yesterday</small></a></li>
            </ul>
          </div>
        </div>
      </div>''';

    test('reads every chapter tab and prefers dated visible links', () {
      final chapters = MangahubSource(configFor()).parseChapters(chapterHtml);
      expect(chapters, hasLength(3));
      expect(chapters.first.id, 'https://example.com/chapter/one/chapter-3');
      expect(chapters.first.title, '3 - Chapter Three');
      expect(chapters.first.chapterNumber, '3');
      expect(chapters.first.releaseDate, isNotNull);
      expect(chapters[1].id, 'https://example.com/chapter/one/chapter-2');
      expect(chapters[1].releaseDate, '2021-06-24');
      expect(chapters.last.id, 'https://example.com/chapter/one/chapter-1');
    });

    test('parses upstream relative and absolute date labels', () {
      final source = MangahubSource(configFor());
      final today = DateTime.now();
      expect(source.parseDate('2 hours ago'), isNotNull);
      expect(source.parseDate('1 weeks ago'), isNotNull);
      expect(source.parseDate('just now'), _dateOnly(today));
      expect(source.parseDate('less than an hour ago'), _dateOnly(today));
      expect(
        source.parseDate('Yesterday'),
        _dateOnly(today.subtract(const Duration(days: 1))),
      );
      expect(source.parseDate('2021-06-24'), '2021-06-24');
      expect(source.parseDate('nonsense'), isNull);
      expect(source.parseDate(''), isNull);
    });
  });

  test('reads scans from the reader container', () {
    const readerHtml = '''
      <div id="mangareader">
        <img src="https://imgx.mghcdn.com/one/1/1.webp?x=qunts">
        <img src="https://imgx.mghcdn.com/one/1/2.webp?x=qunts">
        <img src="https://imgx.mghcdn.com/one/1/1.webp?x=qunts">
      </div>
      <img src="/logo.png">''';
    expect(MangahubSource(configFor()).parsePageImages(readerHtml), [
      'https://imgx.mghcdn.com/one/1/1.webp?x=qunts',
      'https://imgx.mghcdn.com/one/1/2.webp?x=qunts',
    ]);
  });

  test('sends the site root as referer', () {
    final source = MangahubSource(configFor());
    expect(source.headers!['Referer'], 'https://example.com/');
  });

  group('Mangahub Cloudflare fallback', () {
    const listingHtml = '''
      <div class="media-manga media">
        <a href="/manga/one"><img src="/one.jpg"></a>
        <h4 class="media-heading"><a href="/manga/one">One</a></h4>
      </div>''';

    test(
      'a plain client 403 still tries the browser and uses its HTML',
      () async {
        final source = _FakeMangahubSource(configFor(), null, listingHtml);
        final rows = await source.getPopularManga();
        expect(source.browserWasUsed, isTrue);
        expect(rows.single.title, 'One');
      },
    );

    test(
      'a browser challenge is reported as a captcha, not an empty grid',
      () async {
        final source = _FakeMangahubSource(configFor(), null, null);
        await expectLater(
          source.getPopularManga(),
          throwsA(isA<CaptchaRequiredException>()),
        );
        expect(source.browserWasUsed, isTrue);
      },
    );
  });
}

class _FakeMangahubSource extends MangahubSource {
  _FakeMangahubSource(super.config, this.plain, this.rendered);

  final String? plain;
  final String? rendered;
  bool browserWasUsed = false;

  @override
  Future<String> grabText(
    String url, {
    Map<String, String>? extraHeaders,
    bool useBaseUrl = true,
    bool saveCookies = false,
  }) async {
    if (plain == null) {
      throw const CaptchaRequiredException(
        sourceId: 'mangahub-test',
        challengeUrl: 'https://example.com/popular',
      );
    }
    return plain!;
  }

  @override
  Future<String> renderWithBrowser(
    String url, {
    String? expected,
    Duration? timeout,
  }) async {
    browserWasUsed = true;
    if (rendered == null) {
      throw const CaptchaRequiredException(
        sourceId: 'mangahub-test',
        challengeUrl: 'https://example.com/popular',
      );
    }
    return rendered!;
  }
}

String _dateOnly(DateTime date) => date.toIso8601String().substring(0, 10);
