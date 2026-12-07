import 'dart:convert';

import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/iken_site_config.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import 'captcha_gate.dart';
import 'source_network.dart';
import 'webview_fetcher.dart';

/// One generic source for every Iken-themed site.
///
/// Iken is a Next.js app with a small JSON API: `/api/posts` lists/searches
/// series, `/api/chapters?postId=` lists chapters, and each reader page embeds
/// its images as `<img>` tags inside the rendered HTML (there is no JSON page
/// endpoint). The 8 bundled sites differ only by origin and language, which is
/// carried in [IkenSiteConfig]; there are no host checks here.
class IkenSource extends DioSource implements MangaSource {
  IkenSource(this.config);

  final IkenSiteConfig config;

  static const int _perPage = 18;
  static final RegExp _chapterNumber = RegExp(r'(\d+(?:\.\d+)?)');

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
  String websiteMangaUrl(String mangaId) => config.seriesUrl(mangaId);

  @override
  Map<String, String>? get headers => {
    'User-Agent':
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) '
        'Chrome/126.0.0.0 Safari/537.36',
    'Referer': '${config.baseUrl}/',
    'Accept': 'application/json, text/plain, */*',
  };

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

  /// Fetches an API endpoint. Ken Scans / Renascans sit behind Cloudflare and
  /// return a 403 challenge to plain HTTP; when that happens (or the body is
  /// empty) we fall back to the hidden WebView, which reuses the browser UA and
  /// any solved clearance cookie.
  Future<String> _fetchApi(String url, {String? expected}) async {
    String plain = '';
    CaptchaRequiredException? plainCaptcha;
    try {
      plain = await grabText(url);
      if (plain.isNotEmpty && (expected == null || plain.contains(expected))) {
        return plain;
      }
      if (plain.isNotEmpty && expected == null) return plain;
    } on CaptchaRequiredException catch (e) {
      plainCaptcha = e;
    } catch (_) {
      // fall through to browser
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
      if (plainCaptcha != null) throw plainCaptcha;
      return plain.isNotEmpty ? plain : rendered;
    } on CaptchaRequiredException {
      rethrow;
    } catch (_) {
      if (plainCaptcha != null) throw plainCaptcha;
      return plain;
    }
  }

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    if (page < 1) return <Manga>[];
    try {
      final body = await _fetchApi(
        config.postsUrl(page: page, perPage: _perPage),
        expected: '"posts"',
      );
      return parsePostList(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return getPopularManga(page: page);
    if (page < 1) return <Manga>[];
    try {
      final body = await _fetchApi(
        config.searchUrl(query: trimmed, page: page, perPage: _perPage),
        expected: '"posts"',
      );
      return parsePostList(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  @override
  Future<List<Manga>> searchMangaByTags(List<String> tags, {int page = 1}) {
    if (tags.isEmpty) return Future.value(<Manga>[]);
    return searchByTitle(tags.join(' '), page: page);
  }

  @override
  Future<List<String>> getAvailableTags() async => <String>[];

  @override
  Future<List<Manga>> searchWithFilter(MangaFilter filter, {int page = 1}) {
    if (filter.genres.isNotEmpty) {
      return searchMangaByTags(filter.genres, page: page);
    }
    return getPopularManga(page: page);
  }

  dynamic _decode(String body) {
    final text = body.trim();
    if (text.isEmpty) return null;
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

  /// Public for fixture-backed parser tests: a `/api/posts` response body.
  List<Manga> parsePostList(String body) {
    final decoded = _decode(body);
    final map = _asMap(decoded);
    if (map == null) return <Manga>[];
    final posts = _asList(map['posts']);
    final mangas = <Manga>[];
    final seen = <String>{};
    for (final raw in posts) {
      final post = _asMap(raw);
      if (post == null) continue;
      if (post['isNovel'] == true) continue;
      final slug = (post['slug'] ?? '').toString().trim();
      final idNum = _asInt(post['id']);
      final title = (post['postTitle'] ?? '').toString().trim();
      if (slug.isEmpty || title.isEmpty) continue;
      final mangaId = idNum == null
          ? slug
          : IkenSiteConfig.encodeMangaId(slug, idNum);
      if (!seen.add(mangaId)) continue;
      final cover = config.absoluteUrl(
        (post['featuredImage'] ?? '').toString(),
      );
      mangas.add(
        Manga(id: mangaId, title: title, coverUrl: cover, sourceId: id),
      );
    }
    return mangas;
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    try {
      final decodedId = IkenSiteConfig.decodeMangaId(mangaId);
      Map<String, dynamic>? post;
      if (decodedId.postId != null) {
        final body = await _fetchApi(
          config.postUrl(decodedId.postId!),
          expected: '"posts"',
        );
        post = _postFromResponse(body, decodedId.slug);
      }
      // Fall back to the series page for the description (the posts API does
      // not carry postContent) and, if needed, the basic fields.
      final pageBody = await _fetchApi(config.seriesUrl(mangaId));
      final page = parseSeriesPage(pageBody, mangaId);
      if (post == null && page == null) return null;
      if (post == null) return page;
      final merged = _detailsFromPost(post, mangaId);
      if (merged == null) return page;
      if (page == null) return merged;
      return MangaDetails(
        id: merged.id,
        title: merged.title.isNotEmpty ? merged.title : page.title,
        coverUrl: merged.coverUrl.isNotEmpty ? merged.coverUrl : page.coverUrl,
        sourceId: id,
        description: page.description.isNotEmpty
            ? page.description
            : merged.description,
        author: merged.author.isNotEmpty ? merged.author : page.author,
        status: merged.status.isNotEmpty ? merged.status : page.status,
        tags: merged.tags.isNotEmpty ? merged.tags : page.tags,
        year: page.year,
        totalChapters: merged.totalChapters > 0
            ? merged.totalChapters
            : page.totalChapters,
        language: config.langCode,
        publicUrl: config.seriesUrl(mangaId),
      );
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return null;
    }
  }

  Map<String, dynamic>? _postFromResponse(String body, String slug) {
    final decoded = _decode(body);
    final map = _asMap(decoded);
    if (map == null) return null;
    final posts = _asList(map['posts']);
    for (final raw in posts) {
      final post = _asMap(raw);
      if (post == null) continue;
      if ((post['slug'] ?? '').toString() == slug) return post;
    }
    if (posts.isNotEmpty) return _asMap(posts.first);
    // Some deployments may return the post object directly.
    if (map.containsKey('postTitle') || map.containsKey('slug')) return map;
    return null;
  }

  MangaDetails? _detailsFromPost(Map<String, dynamic> post, String mangaId) {
    final title = (post['postTitle'] ?? '').toString().trim();
    if (title.isEmpty) return null;
    final cover = config.absoluteUrl((post['featuredImage'] ?? '').toString());
    final genres = <String>[];
    for (final raw in _asList(post['genres'])) {
      final g = _asMap(raw);
      final name = (g?['name'] ?? '').toString().trim();
      if (name.isNotEmpty) genres.add(name);
    }
    final alt = (post['alternativeTitles'] ?? '').toString().trim();
    final descParts = <String>[];
    if (alt.isNotEmpty) descParts.add('Alternative: $alt');
    final status = _normalizeStatus((post['seriesStatus'] ?? '').toString());
    final count = _asMap(post['_count']);
    final total = _asInt(count?['chapters']) ?? 0;
    final slug = (post['slug'] ?? '').toString().trim();
    final idNum = _asInt(post['id']);
    final resolvedId = (slug.isNotEmpty && idNum != null)
        ? IkenSiteConfig.encodeMangaId(slug, idNum)
        : mangaId;
    return MangaDetails(
      id: resolvedId,
      title: title,
      coverUrl: cover,
      sourceId: id,
      description: descParts.join('\n'),
      author: '',
      status: status,
      tags: genres,
      year: '',
      totalChapters: total,
      language: config.langCode,
      publicUrl: config.seriesUrl(resolvedId),
    );
  }

  /// Public for fixture-backed parser tests: a `/series/{slug}` page.
  MangaDetails? parseSeriesPage(String body, String mangaId) {
    if (body.isEmpty) return null;
    final document = parser.parse(body);
    var title =
        (document
                    .querySelector('meta[property="og:title"]')
                    ?.attributes['content'] ??
                document.querySelector('h1')?.text ??
                '')
            .trim();
    // og:title is often "Title | Site" or "Title - Site".
    title = title.split(RegExp(r'\s+[|\-–]\s+')).first.trim();
    if (title.isEmpty) {
      final t = (document.querySelector('title')?.text ?? '').trim();
      title = t.split(RegExp(r'\s+[|\-–]\s+')).first.trim();
    }
    if (title.isEmpty) return null;

    final cover = config.absoluteUrl(
      document
              .querySelector('meta[property="og:image"]')
              ?.attributes['content'] ??
          '',
    );
    var description =
        (document
                    .querySelector('meta[name="description"]')
                    ?.attributes['content'] ??
                '')
            .trim();
    // Prefer the richer RSC-embedded postContent when present.
    final contentMatch = RegExp(
      r'postContent\\?"?\s*:\s*\\?"((?:[^"\\]|\\.)*)\\?"',
    ).firstMatch(body);
    if (contentMatch != null) {
      final raw = _unescapeJsString(contentMatch.group(1)!);
      final cleaned = _stripHtml(raw);
      if (cleaned.isNotEmpty) description = cleaned;
    }

    final authorMatch = RegExp(
      r'"author"\s*:\s*\{[^}]*"name"\s*:\s*"([^"]+)"',
    ).firstMatch(body);
    final author = authorMatch?.group(1)?.trim() ?? '';

    return MangaDetails(
      id: mangaId,
      title: title,
      coverUrl: cover,
      sourceId: id,
      description: description,
      author: author,
      status: '',
      tags: const <String>[],
      year: '',
      totalChapters: 0,
      language: config.langCode,
      publicUrl: config.seriesUrl(mangaId),
    );
  }

  String _unescapeJsString(String value) {
    return value
        .replaceAll(r'\x3C', '<')
        .replaceAll(r'\x3E', '>')
        .replaceAll(r'\x26', '&')
        .replaceAll(r'\"', '"')
        .replaceAll(r'\n', '\n')
        .replaceAll(r'\/', '/');
  }

  String _stripHtml(String value) {
    final text = parser.parseFragment(value).text ?? '';
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String _normalizeStatus(String value) {
    final lower = value.toLowerCase();
    if (lower.isEmpty) return '';
    if (lower.contains('ongoing')) return 'ongoing';
    if (lower.contains('completed') || lower.contains('complete')) {
      return 'completed';
    }
    if (lower.contains('hiatus')) return 'hiatus';
    if (lower.contains('cancel') || lower.contains('dropped')) {
      return 'cancelled';
    }
    return value;
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    try {
      final decoded = IkenSiteConfig.decodeMangaId(mangaId);
      var postId = decoded.postId;
      if (postId == null) {
        // Resolve the slug to a numeric id via the search/list endpoint.
        final body = await _fetchApi(
          config.searchUrl(query: decoded.slug, page: 1, perPage: 10),
          expected: '"posts"',
        );
        postId = _findPostId(body, decoded.slug);
      }
      if (postId == null) {
        // Last resort: scrape the series page for a post id.
        final page = await _fetchApi(config.seriesUrl(mangaId));
        postId = _postIdFromSeriesPage(page);
      }
      if (postId == null) return <Chapter>[];
      final body = await _fetchApi(
        config.chaptersUrl(postId: postId),
        expected: '"chapters"',
      );
      return parseChapters(body, seriesSlug: decoded.slug);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Chapter>[];
    }
  }

  int? _postIdFromSeriesPage(String body) {
    // RSC payloads sometimes embed postId / "id": <n> near the slug; prefer an
    // explicit postId key.
    final m = RegExp(r'postId["\s:=]+(\d{2,})').firstMatch(body);
    if (m != null) return int.tryParse(m.group(1)!);
    return null;
  }

  int? _findPostId(String body, String slug) {
    final decoded = _decode(body);
    final map = _asMap(decoded);
    if (map == null) return null;
    for (final raw in _asList(map['posts'])) {
      final post = _asMap(raw);
      if (post == null) continue;
      if ((post['slug'] ?? '').toString() == slug) {
        return _asInt(post['id']);
      }
    }
    return null;
  }

  /// Public for fixture-backed parser tests: an `/api/chapters` response.
  List<Chapter> parseChapters(String body, {required String seriesSlug}) {
    final decoded = _decode(body);
    final map = _asMap(decoded);
    if (map == null) return <Chapter>[];
    final post = _asMap(map['post']);
    final items = _asList(post?['chapters'] ?? map['chapters']);
    final chapters = <Chapter>[];
    final seen = <String>{};
    for (final raw in items) {
      final ch = _asMap(raw);
      if (ch == null) continue;
      // Locked paywalled chapters have no public pages.
      if (ch['isAccessible'] == false) continue;
      if (ch['isLocked'] == true && ch['isAccessible'] != true) continue;
      final chapterSlug = (ch['slug'] ?? '').toString().trim();
      final numVal = ch['number'];
      final number = numVal == null ? '' : numVal.toString();
      if (chapterSlug.isEmpty && number.isEmpty) continue;
      final url = config.chapterUrl(
        seriesSlug,
        chapterSlug.isNotEmpty ? chapterSlug : 'chapter-$number',
      );
      if (!seen.add(url)) continue;
      final titleRaw = (ch['title'] ?? '').toString().trim();
      final title = titleRaw.isNotEmpty
          ? (number.isNotEmpty ? 'Chapter $number: $titleRaw' : titleRaw)
          : (number.isNotEmpty ? 'Chapter $number' : chapterSlug);
      chapters.add(
        Chapter(
          id: url,
          title: title,
          chapterNumber: _resolveNumber(number, chapterSlug, title),
          releaseDate: config.parseDate((ch['createdAt'] ?? '').toString()),
          url: url,
        ),
      );
    }
    return chapters;
  }

  String _resolveNumber(String number, String slug, String title) {
    final direct = _chapterNumber.firstMatch(number)?.group(1);
    if (direct != null) return direct;
    final fromSlug = _chapterNumber.firstMatch(slug)?.group(1);
    if (fromSlug != null) return fromSlug;
    final fromTitle = _chapterNumber.firstMatch(title)?.group(1);
    return fromTitle ?? '';
  }

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    try {
      final url = config.absoluteUrl(chapterId);
      final body = await _fetchApi(url);
      if (body.isEmpty) return <String>[];
      return parsePageUrls(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <String>[];
    }
  }

  /// Public for fixture-backed parser tests: a chapter reader HTML page.
  List<String> parsePageUrls(String body) {
    if (body.isEmpty) return <String>[];
    final document = parser.parse(body);
    final urls = <String>[];
    final seen = <String>{};

    void add(String? raw) {
      final value = (raw ?? '').trim();
      if (value.isEmpty) return;
      if (!value.startsWith('http')) return;
      // Only real chapter page images (media CDN .../page-0001_....webp).
      // Featured/chapter thumbnails live under /chapter/featured/ and must not
      // be treated as reader pages.
      final isPage = RegExp(r'/page[-_]', caseSensitive: false).hasMatch(value);
      final isFeatured = RegExp(
        r'/featured/',
        caseSensitive: false,
      ).hasMatch(value);
      if (!isPage || isFeatured) return;
      final abs = config.absoluteUrl(value);
      if (seen.add(abs)) urls.add(abs);
    }

    for (final img in document.querySelectorAll('img')) {
      add(img.attributes['src']);
      add(img.attributes['data-src']);
      // srcset: take the last (largest) candidate
      final srcset = img.attributes['srcset'];
      if (srcset != null && srcset.isNotEmpty) {
        final parts = srcset.split(',');
        for (final part in parts.reversed) {
          final p = part.trim().split(RegExp(r'\s+')).first;
          if (p.startsWith('http')) {
            add(p);
            break;
          }
        }
      }
    }

    // Fallback: preload links (some Iken builds preload the first pages).
    if (urls.isEmpty) {
      for (final link in document.querySelectorAll(
        'link[rel="preload"][as="image"]',
      )) {
        add(link.attributes['href']);
      }
    }

    return urls;
  }

  @override
  Future<int> getTotalChapters(String mangaId) async =>
      (await getChapters(mangaId)).length;

  @override
  Future<(String, DateTime)?> getLatestChapter(String mangaId) async {
    final chapters = await getChapters(mangaId);
    for (final chapter in chapters) {
      final date = DateTime.tryParse(chapter.releaseDate ?? '');
      if (date != null) return (chapter.title, date);
    }
    return null;
  }
}
