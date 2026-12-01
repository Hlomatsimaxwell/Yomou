import 'dart:convert';

import '../models/chapter.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import '../models/pizzareader_site_config.dart';
import 'captcha_gate.dart';
import 'source_network.dart';
import 'webview_fetcher.dart';

/// One generic JSON API source for every PizzaReader-themed site.
///
/// Upstream PizzaReader subclasses only vary base URL, id and display name. The
/// API shape is the same across the bundled sites: `/api/comics` lists titles,
/// `/api/search/{query}` searches, `/api/comics/{slug}` returns details and
/// chapters, and `/api/read/...` returns page image URLs.
class PizzareaderSource extends DioSource implements MangaSource {
  PizzareaderSource(this.config);

  final PizzareaderSiteConfig config;

  @override
  String get id => config.id;

  @override
  String get name => config.name;

  @override
  String get baseUrl => config.baseUrl;

  @override
  String get readerBaseUrl => config.baseUrl;

  @override
  String get languageCode => config.langCode;

  @override
  String get iconUrl => config.iconUrl;

  @override
  String get networkSourceId => config.id;

  @override
  String websiteMangaUrl(String mangaId) => config.pageUrl(mangaId);

  @override
  Map<String, String>? get headers => {
    'User-Agent':
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) '
        'Chrome/126.0.0.0 Safari/537.36',
    'Referer': '${config.baseUrl}/',
    'Accept': 'application/json, text/plain, */*',
  };

  /// Browser fallback for Cloudflare-fingerprinted sites. Kept as a method so
  /// tests can exercise the challenge path without a WebView.
  Future<String> renderWithBrowser(
    String url, {
    String? expected,
    Duration? timeout,
  }) => WebViewFetcher.instance.render(
    url,
    sourceId: id,
    expected: expected,
    timeout: timeout ?? const Duration(seconds: 30),
    priority: true,
  );

  Future<String> _fetchApi(String url, {String? expected}) async {
    String plain = '';
    CaptchaRequiredException? plainCaptcha;
    try {
      plain = await grabText(url);
      if (plain.isNotEmpty) return plain;
    } on CaptchaRequiredException catch (e) {
      plainCaptcha = e;
    }
    try {
      var rendered = await renderWithBrowser(url, expected: expected);
      if (rendered.contains(
        '<title>Attention Required! | Cloudflare</title>',
      )) {
        throw CaptchaRequiredException(sourceId: id, challengeUrl: url);
      }
      if (expected != null && !rendered.contains(expected)) {
        rendered = await renderWithBrowser(
          url,
          expected: expected,
          timeout: const Duration(seconds: 45),
        );
      }
      if (rendered.contains(
        '<title>Attention Required! | Cloudflare</title>',
      )) {
        throw CaptchaRequiredException(sourceId: id, challengeUrl: url);
      }
      if (expected == null || rendered.contains(expected)) return rendered;
      final retry = await grabText(url);
      if (retry.isNotEmpty) return retry;
      if (plainCaptcha != null) throw plainCaptcha;
      return plain;
    } on CaptchaRequiredException {
      rethrow;
    } catch (_) {
      if (plainCaptcha != null) throw plainCaptcha;
      return plain;
    }
  }

  dynamic _decodeJson(String body) {
    var text = body.trim();
    if (text.isEmpty) return null;
    // The hidden WebView may wrap JSON in <pre> or a full HTML document.
    if (text.startsWith('<')) {
      final pre = RegExp(
        r'<pre[^>]*>([\s\S]*?)</pre>',
        caseSensitive: false,
      ).firstMatch(text);
      if (pre != null) {
        text = pre
            .group(1)!
            .replaceAll('&quot;', '"')
            .replaceAll('&amp;', '&')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .trim();
      } else {
        final startObj = text.indexOf('{');
        final startArr = text.indexOf('[');
        int start = -1;
        if (startObj >= 0 && startArr >= 0) {
          start = startObj < startArr ? startObj : startArr;
        } else {
          start = startObj >= 0 ? startObj : startArr;
        }
        final endObj = text.lastIndexOf('}');
        final endArr = text.lastIndexOf(']');
        final end = endObj > endArr ? endObj : endArr;
        if (start >= 0 && end > start) text = text.substring(start, end + 1);
      }
    }
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.cast<String, dynamic>();
    return null;
  }

  List<dynamic> _asList(dynamic value) => value is List ? value : const [];

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    if (page > 1) return const <Manga>[];
    try {
      final body = await _fetchApi(
        '${config.apiUrl}/comics',
        expected: '"comics"',
      );
      return parseComicList(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  Future<List<Manga>> getLatestUpdates({int page = 1}) async {
    if (page > 1) return const <Manga>[];
    try {
      final body = await _fetchApi(
        '${config.apiUrl}/comics',
        expected: '"comics"',
      );
      return parseLatestList(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    if (query.trim().isEmpty) return getPopularManga(page: page);
    if (page > 1) return const <Manga>[];
    try {
      final encoded = Uri.encodeComponent(query.trim());
      final body = await _fetchApi(
        '${config.apiUrl}/search/$encoded',
        expected: '"comics"',
      );
      return parseComicList(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  @override
  Future<List<Manga>> searchMangaByTags(
    List<String> tags, {
    int page = 1,
  }) async {
    return const <Manga>[];
  }

  @override
  Future<List<String>> getAvailableTags() async => const <String>[];

  @override
  Future<List<Manga>> searchWithFilter(MangaFilter filter, {int page = 1}) {
    if (filter.sort == 'latest' || filter.sort == 'recently_updated') {
      return getLatestUpdates(page: page);
    }
    return getPopularManga(page: page);
  }

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    try {
      final url = config.apiFor(mangaId);
      final body = await _fetchApi(url, expected: '"comic"');
      if (body.isEmpty) return null;
      return parseDetails(body, mangaId);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return null;
    }
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    try {
      final url = config.apiFor(mangaId);
      final body = await _fetchApi(url, expected: '"chapters"');
      if (body.isEmpty) return <Chapter>[];
      return parseChapters(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Chapter>[];
    }
  }

  @override
  Future<int> getTotalChapters(String mangaId) async =>
      (await getChapters(mangaId)).length;

  @override
  Future<(String, DateTime)?> getLatestChapter(String mangaId) async {
    try {
      for (final chapter in await getChapters(mangaId)) {
        final date = chapter.releaseDate == null
            ? null
            : DateTime.tryParse(chapter.releaseDate!);
        if (date != null) return (chapter.title, date);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    try {
      final url = config.apiFor(chapterId);
      final body = await _fetchApi(url, expected: '"pages"');
      if (body.isEmpty) return <String>[];
      return parsePageImages(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <String>[];
    }
  }

  List<Manga> parseComicList(String body) {
    final decoded = _decodeJson(body);
    final map = _asMap(decoded);
    final comics = _asList(map?['comics']);
    final result = <Manga>[];
    final seen = <String>{};
    for (final raw in comics) {
      final comic = _asMap(raw);
      if (comic == null) continue;
      final manga = _mangaFromComic(comic);
      if (manga == null || !seen.add(manga.id)) continue;
      result.add(manga);
    }
    return result;
  }

  List<Manga> parseLatestList(String body) {
    final decoded = _decodeJson(body);
    final map = _asMap(decoded);
    final comics = _asList(map?['comics']);
    final rows = <({Manga manga, DateTime? date})>[];
    final seen = <String>{};
    for (final raw in comics) {
      final comic = _asMap(raw);
      if (comic == null) continue;
      final manga = _mangaFromComic(comic);
      if (manga == null || !seen.add(manga.id)) continue;
      final last = _asMap(comic['last_chapter']);
      final published = last == null
          ? null
          : DateTime.tryParse((last['published_on'] as String?) ?? '');
      if (last != null) rows.add((manga: manga, date: published));
    }
    rows.sort((a, b) {
      final ad = a.date?.millisecondsSinceEpoch ?? 0;
      final bd = b.date?.millisecondsSinceEpoch ?? 0;
      return bd.compareTo(ad);
    });
    return rows.take(10).map((r) => r.manga).toList(growable: false);
  }

  Manga? _mangaFromComic(Map<String, dynamic> comic) {
    final url = (comic['url'] as String? ?? '').trim();
    final title = (comic['title'] as String? ?? '').trim();
    if (url.isEmpty || title.isEmpty) return null;
    final slug = (comic['slug'] as String? ?? '').trim();
    final id = config.apiFor(url);
    return Manga(
      id: id,
      title: title,
      coverUrl: _absolute(comic['thumbnail'] as String? ?? ''),
      sourceId: config.id,
    );
  }

  MangaDetails? parseDetails(String body, String mangaId) {
    final decoded = _decodeJson(body);
    final root = _asMap(decoded);
    final comic = _asMap(root?['comic']);
    if (comic == null) return null;
    final title = (comic['title'] as String? ?? '').trim();
    final resolvedTitle = title.isEmpty ? mangaId : title;
    final genres = _asList(comic['genres'])
        .map((g) => (_asMap(g)?['name'] as String? ?? '').trim())
        .where((g) => g.isNotEmpty)
        .toList(growable: false);
    final description = (comic['description'] as String? ?? '').trim();
    final alt = _asList(comic['alt_titles'])
        .map((v) => (v as String? ?? '').trim())
        .where((v) => v.isNotEmpty)
        .toList(growable: false);
    final synopsis = <String>[
      if (description.isNotEmpty) description,
      if (alt.isNotEmpty) 'Alternative titles: ${alt.join(', ')}',
    ].join('\n\n');
    return MangaDetails(
      id: config.apiFor(mangaId),
      title: resolvedTitle,
      coverUrl: _absolute(comic['thumbnail'] as String? ?? ''),
      sourceId: config.id,
      description: synopsis,
      author: (comic['author'] as String? ?? '').trim(),
      status: _normalizeStatus(comic['status'] as String? ?? ''),
      tags: genres,
      language: config.langCode,
      publicUrl: config.pageUrl((comic['url'] as String? ?? mangaId).trim()),
    );
  }

  List<Chapter> parseChapters(String body) {
    final decoded = _decodeJson(body);
    final root = _asMap(decoded);
    final comic = _asMap(root?['comic']);
    final chapters = _asList(comic?['chapters']);
    final result = <Chapter>[];
    final seen = <String>{};
    for (final raw in chapters) {
      final chapter = _asMap(raw);
      if (chapter == null) continue;
      final url = (chapter['url'] as String? ?? '').trim();
      final title = (chapter['full_title'] as String? ?? '').trim();
      if (url.isEmpty || title.isEmpty) continue;
      final id = config.apiFor(url);
      if (!seen.add(id)) continue;
      final chapterNum = chapter['chapter'];
      final sub = chapter['subchapter'];
      final number = chapterNum == null
          ? ''
          : sub == null
          ? '$chapterNum'
          : '$chapterNum.$sub';
      result.add(
        Chapter(
          id: id,
          title: title,
          chapterNumber: number,
          releaseDate: _dateOnly(chapter['published_on'] as String?),
          url: id,
        ),
      );
    }
    return result;
  }

  List<String> parsePageImages(String body) {
    final decoded = _decodeJson(body);
    final root = _asMap(decoded);
    final chapter = _asMap(root?['chapter']);
    final pages = _asList(chapter?['pages']);
    final result = <String>[];
    final seen = <String>{};
    for (final raw in pages) {
      final url = _absolute((raw as String? ?? '').trim());
      if (url.isNotEmpty && seen.add(url)) result.add(url);
    }
    return result;
  }

  String _absolute(String url) {
    if (url.isEmpty || url.startsWith('data:')) return '';
    if (url.startsWith('http')) return url;
    return Uri.parse(config.baseUrl).resolve(url).toString();
  }

  String _normalizeStatus(String raw) {
    final value = raw.toLowerCase().trim();
    if (value.isEmpty) return '';
    if (value.contains('ongoing') ||
        value.contains('in corso') ||
        value.contains('en cours') ||
        value.contains('en_cours'))
      return 'ongoing';
    if (value.contains('completed') ||
        value.contains('complet') ||
        value.contains('conclus') ||
        value.contains('termin'))
      return 'completed';
    if (value.contains('drop') || value.contains('cancel')) return 'cancelled';
    if (value.contains('hiatus') || value.contains('paus')) return 'hiatus';
    if (value.contains('licen')) return 'licensed';
    return '';
  }

  String? _dateOnly(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final date = DateTime.tryParse(raw.trim());
    if (date == null) return null;
    return date.toIso8601String().substring(0, 10);
  }
}
