import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/pizzareader_site_config.dart';
import 'package:yomou/data/sources/captcha_gate.dart';
import 'package:yomou/data/sources/pizzareader_source.dart';

PizzareaderSiteConfig configFor({
  String id = '2095949455655924623',
  String name = 'Blue Solo',
  String baseUrl = 'https://bluesolo.org',
  String langCode = 'fr',
  String language = 'Manga, French',
}) {
  return PizzareaderSiteConfig(
    id: id,
    name: name,
    baseUrl: baseUrl,
    langCode: langCode,
    language: language,
  );
}

const String listJson = r'''
{
  "comics": [
    {
      "title": "Aishiteru Game wo Owarasetai",
      "slug": "aishiteru-game-wo-owarasetai",
      "url": "/comics/aishiteru-game-wo-owarasetai",
      "thumbnail": "https://bluesolo.org/storage/comics/aishiteru.jpg",
      "alt_titles": ["Love Game"],
      "author": "Domoto Yuki",
      "artist": "Domoto Yuki",
      "genres": [{"name": "Romance"}, {"name": "Comedy"}],
      "status": "En Cours",
      "last_chapter": {
        "full_title": "Vol.10 Ch.71",
        "url": "/read/aishiteru-game-wo-owarasetai/fr/vol/10/ch/71",
        "published_on": "2026-06-22T22:21:34.000000Z"
      }
    },
    {
      "title": "Older Comic",
      "slug": "older-comic",
      "url": "/comics/older-comic",
      "thumbnail": "https://bluesolo.org/storage/comics/older.jpg",
      "status": "Terminé",
      "last_chapter": {
        "full_title": "Ch.10",
        "url": "/read/older-comic/fr/ch/10",
        "published_on": "2025-01-01T00:00:00.000000Z"
      }
    },
    {
      "title": "No Chapter",
      "slug": "no-chapter",
      "url": "/comics/no-chapter",
      "thumbnail": "https://bluesolo.org/storage/comics/no.jpg",
      "status": "En cours"
    }
  ]
}
''';

const String detailJson = r'''
{
  "comic": {
    "title": "Aishiteru Game wo Owarasetai",
    "slug": "aishiteru-game-wo-owarasetai",
    "url": "/comics/aishiteru-game-wo-owarasetai",
    "thumbnail": "https://bluesolo.org/storage/comics/aishiteru.jpg",
    "description": "A love game.",
    "alt_titles": ["Love Game", "愛してるゲーム"],
    "author": "Domoto Yuki",
    "artist": "Domoto Yuki",
    "genres": [{"name": "Romance"}, {"name": "Comedy"}],
    "status": "En cours",
    "chapters": [
      {
        "full_title": "Vol.10 Ch.71 - Title",
        "chapter": 71,
        "subchapter": null,
        "published_on": "2026-06-22T22:21:34.000000Z",
        "url": "/read/aishiteru-game-wo-owarasetai/fr/vol/10/ch/71",
        "teams": [{"name": "Blue Solo"}]
      },
      {
        "full_title": "Vol.10 Ch.70.5 - Extra",
        "chapter": 70,
        "subchapter": 5,
        "published_on": "2026-06-01T10:00:00.000000Z",
        "url": "/read/aishiteru-game-wo-owarasetai/fr/vol/10/ch/70.5",
        "teams": [{"name": "Team A"}, {"name": "Team B"}]
      }
    ]
  }
}
''';

const String pagesJson = r'''
{
  "chapter": {
    "pages": [
      "https://bluesolo.org/storage/comics/a/01.png",
      "/storage/comics/a/02.png"
    ]
  }
}
''';

void main() {
  group('Pizzareader endpoints and parsing', () {
    test('builds API endpoints and absolute ids', () {
      final config = configFor();
      expect(config.apiUrl, 'https://bluesolo.org/api');
      final api = config.apiFor('/comics/aishiteru-game-wo-owarasetai');
      expect(
        api,
        'https://bluesolo.org/api/comics/aishiteru-game-wo-owarasetai',
      );
      expect(config.apiFor(api), api, reason: 'idempotent for stored API ids');
      expect(
        config.pageUrl('/comics/aishiteru-game-wo-owarasetai'),
        'https://bluesolo.org/comics/aishiteru-game-wo-owarasetai',
      );
    });

    test('parses list, latest ordering, details, chapters and pages', () {
      final source = PizzareaderSource(configFor());
      final list = source.parseComicList(listJson);
      expect(list, hasLength(3));
      expect(
        list.first.id,
        'https://bluesolo.org/api/comics/aishiteru-game-wo-owarasetai',
      );
      expect(list.first.title, 'Aishiteru Game wo Owarasetai');

      final latest = source.parseLatestList(listJson);
      expect(latest.map((m) => m.title), [
        'Aishiteru Game wo Owarasetai',
        'Older Comic',
      ]);

      final details = source.parseDetails(
        detailJson,
        '/comics/aishiteru-game-wo-owarasetai',
      );
      expect(details, isNotNull);
      expect(details!.author, 'Domoto Yuki');
      expect(details.status, 'ongoing');
      expect(details.tags, ['Romance', 'Comedy']);
      expect(details.description, contains('Alternative titles: Love Game'));

      final chapters = source.parseChapters(detailJson);
      expect(chapters, hasLength(2));
      expect(chapters.first.chapterNumber, '71');
      expect(chapters.first.releaseDate, '2026-06-22');
      expect(chapters.last.chapterNumber, '70.5');

      final pages = source.parsePageImages(pagesJson);
      expect(pages, [
        'https://bluesolo.org/storage/comics/a/01.png',
        'https://bluesolo.org/storage/comics/a/02.png',
      ]);
    });

    test('catalogue endpoints are page-1 only', () async {
      final source = _FakePizzareaderSource(configFor(), listJson, listJson);
      expect(await source.getPopularManga(page: 2), isEmpty);
      expect(await source.getLatestUpdates(page: 2), isEmpty);
      expect(await source.searchByTitle('x', page: 2), isEmpty);
    });
  });

  group('Pizzareader Cloudflare fallback', () {
    test('plain 403 falls back to browser JSON', () async {
      final source = _FakePizzareaderSource(configFor(), null, listJson);
      final rows = await source.getPopularManga();
      expect(source.browserWasUsed, isTrue);
      expect(rows, isNotEmpty);
    });

    test('browser challenge is surfaced as captcha', () async {
      final source = _FakePizzareaderSource(configFor(), null, null);
      await expectLater(
        source.getPopularManga(),
        throwsA(isA<CaptchaRequiredException>()),
      );
      expect(source.browserWasUsed, isTrue);
    });
  });
}

class _FakePizzareaderSource extends PizzareaderSource {
  _FakePizzareaderSource(super.config, this.plain, this.rendered);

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
        sourceId: 'pizzareader-test',
        challengeUrl: 'https://bluesolo.org/api/comics',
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
        sourceId: 'pizzareader-test',
        challengeUrl: 'https://bluesolo.org/api/comics',
      );
    }
    return rendered!;
  }
}
