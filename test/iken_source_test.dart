import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/iken_site_config.dart';
import 'package:yomou/data/sources/iken_source.dart';

IkenSiteConfig configFor({
  String id = '1589747287364201069',
  String name = 'Magus Manga',
  String baseUrl = 'https://magustoon.org',
  String langCode = 'en',
}) {
  return IkenSiteConfig(
    id: id,
    name: name,
    baseUrl: baseUrl,
    langCode: langCode,
    language: langCode == 'ar' ? 'Manga, Arabic' : 'Manga, English',
  );
}

const String postsJson = r'''
{"posts":[
  {"id":1044,"slug":"save-the-sunfish-princess","postTitle":"Save the Sunfish Princess!","alternativeTitles":"개복치 공주를 살려라!","featuredImage":"https://media.magustoon.org/upload/series/featured/rNGr8/f9032f40.png","postStatus":"PUBLIC","seriesStatus":"ONGOING","isNovel":false,"genres":[{"id":2,"name":"Romance"},{"id":4,"name":"Fantasy"}],"_count":{"chapters":11}},
  {"id":200,"slug":"a-novel","postTitle":"Some Novel","featuredImage":"https://media.magustoon.org/novel.png","postStatus":"PUBLIC","seriesStatus":"ONGOING","isNovel":true,"genres":[],"_count":{"chapters":5}},
  {"id":1045,"slug":"second-series","postTitle":"Second Series","featuredImage":"https://media.magustoon.org/second.png","postStatus":"PUBLIC","seriesStatus":"COMPLETED","isNovel":false,"genres":[{"id":1,"name":"Action"}],"_count":{"chapters":3}}
],"totalCount":2}
''';

const String chaptersJson = r'''
{"post":{"chapters":[
  {"id":51880,"slug":"chapter-11","number":11,"title":"","isPermanentlyLocked":true,"isShortLinkLocked":false,"isLocked":true,"isAccessible":false,"price":100,"mangaPostId":1044,"createdAt":"2026-12-06T17:53:24.821Z"},
  {"id":51879,"slug":"chapter-10","number":10,"title":"","isPermanentlyLocked":false,"isShortLinkLocked":false,"isLocked":false,"isAccessible":true,"price":0,"mangaPostId":1044,"createdAt":"2026-12-06T17:23:20.981Z"},
  {"id":50141,"slug":"chapter-1","number":1,"title":"The Beginning","isPermanentlyLocked":false,"isShortLinkLocked":false,"isLocked":false,"isAccessible":true,"price":0,"mangaPostId":1044,"createdAt":"2026-10-29T16:04:37.540Z"}
]}}
''';

const String seriesPageHtml = r'''
<!DOCTYPE html>
<html><head>
<title>Save the Sunfish Princess! | Magus Manga</title>
<meta property="og:title" content="Save the Sunfish Princess! | Magus Manga" />
<meta property="og:image" content="https://media.magustoon.org/upload/series/featured/rNGr8/f9032f40.png" />
<meta name="description" content="Short meta description." />
<script>self.__next_f.push([1,"postContent:\"\\x3Cp\\x3EBambietta, a chancellor.\\x3C/p\\x3E\\x3Cp\\x3EStanding at death's door.\\x3C/p\\x3E\",postTitle:\"Save the Sunfish Princess!\""])</script>
</head><body><h1>Save the Sunfish Princess!</h1></body></html>
''';

const String readerHtml = r'''
<!DOCTYPE html><html><head><title>Chapter 1</title></head>
<body>
<main>
  <img src="https://media.magustoon.org/upload/series/save-the-sunfish-princess/abc/page-0001_01.webp" />
  <img src="https://media.magustoon.org/upload/series/save-the-sunfish-princess/abc/page-0002_02.webp" />
  <img src="https://media.magustoon.org/upload/series/save-the-sunfish-princess/abc/page-0003_03.webp" />
  <img src="https://media.magustoon.org/logo.png" />
</main>
</body></html>
''';

void main() {
  group('Iken endpoints and parsing', () {
    test('builds API and page URLs', () {
      final config = configFor();
      expect(
        config.postsUrl(page: 2, perPage: 18),
        'https://magustoon.org/api/posts?order=desc&page=2&perPage=18',
      );
      expect(
        config.searchUrl(query: 'sun fish', page: 1, perPage: 18),
        'https://magustoon.org/api/posts?search=sun+fish&page=1&perPage=18',
      );
      expect(
        config.chaptersUrl(postId: 1044),
        'https://magustoon.org/api/chapters?postId=1044&skip=0&take=1000&order=desc&userid=',
      );
      expect(
        config.chapterUrl('save-the-sunfish-princess', 'chapter-1'),
        'https://magustoon.org/series/save-the-sunfish-princess/chapter-1',
      );
      expect(
        config.seriesUrl('save-the-sunfish-princess|1044'),
        'https://magustoon.org/series/save-the-sunfish-princess',
      );
    });

    test('parses post list, skipping novels and encoding ids', () {
      final source = IkenSource(configFor());
      final rows = source.parsePostList(postsJson);
      expect(rows, hasLength(2));
      expect(rows.first.title, 'Save the Sunfish Princess!');
      expect(rows.first.id, 'save-the-sunfish-princess|1044');
      expect(
        rows.first.coverUrl,
        'https://media.magustoon.org/upload/series/featured/rNGr8/f9032f40.png',
      );
      expect(rows.first.sourceId, '1589747287364201069');
      expect(rows.last.id, 'second-series|1045');
    });

    test('parses chapters, dropping locked ones and resolving numbers', () {
      final source = IkenSource(configFor());
      final chapters = source.parseChapters(
        chaptersJson,
        seriesSlug: 'save-the-sunfish-princess',
      );
      expect(chapters, hasLength(2)); // locked chapter 11 dropped
      expect(chapters.first.title, 'Chapter 10');
      expect(chapters.first.chapterNumber, '10');
      expect(
        chapters.first.id,
        'https://magustoon.org/series/save-the-sunfish-princess/chapter-10',
      );
      expect(chapters.first.releaseDate, '2026-12-06');
      expect(chapters.last.title, 'Chapter 1: The Beginning');
      expect(chapters.last.chapterNumber, '1');
    });

    test('parses series page description and metadata', () {
      final source = IkenSource(configFor());
      final details = source.parseSeriesPage(
        seriesPageHtml,
        'save-the-sunfish-princess|1044',
      );
      expect(details, isNotNull);
      expect(details!.title, 'Save the Sunfish Princess!');
      expect(
        details.coverUrl,
        'https://media.magustoon.org/upload/series/featured/rNGr8/f9032f40.png',
      );
      expect(details.description, contains('Bambietta, a chancellor.'));
      expect(details.description, contains("Standing at death's door."));
    });

    test('parses reader page images in order and filters non-pages', () {
      final source = IkenSource(configFor());
      final pages = source.parsePageUrls(readerHtml);
      expect(pages, [
        'https://media.magustoon.org/upload/series/save-the-sunfish-princess/abc/page-0001_01.webp',
        'https://media.magustoon.org/upload/series/save-the-sunfish-princess/abc/page-0002_02.webp',
        'https://media.magustoon.org/upload/series/save-the-sunfish-princess/abc/page-0003_03.webp',
      ]);
    });

    test('decodes manga ids from slug|id and series urls', () {
      final a = IkenSiteConfig.decodeMangaId('save-the-sunfish-princess|1044');
      expect(a.slug, 'save-the-sunfish-princess');
      expect(a.postId, 1044);
      final b = IkenSiteConfig.decodeMangaId(
        'https://magustoon.org/series/save-the-sunfish-princess',
      );
      expect(b.slug, 'save-the-sunfish-princess');
      expect(b.postId, isNull);
    });
  });
}
