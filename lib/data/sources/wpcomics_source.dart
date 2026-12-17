import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import '../models/wpcomics_site_config.dart';
import 'captcha_gate.dart';
import 'source_network.dart';
import 'webview_fetcher.dart';

/// One generic source for every WPComics-themed site.
///
/// The family shares a WordPress theme (listing cards, `item-detail` info
/// blocks, chapter rows) but each site overrides parts of it. Everything that
/// differs is a [WpcomicsSiteConfig] field: listing/search paths, selectors,
/// the detail markup family, the chapter JSON API, reader image attributes
/// and the date style. The parser itself never checks a host name.
class WpcomicsSource extends DioSource implements MangaSource {
  WpcomicsSource(this.config);

  final WpcomicsSiteConfig config;

  /// Genre label -> the value the site's filter request needs. Filled by
  /// [getAvailableTags] so a filtered browse can send slugs (`action-95`)
  /// instead of the localized label shown in the sheet.
  final Map<String, String> _genreValues = {};

  static final RegExp _chapterNumber = RegExp(r'(\d+(?:[.,]\d+)?)');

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
  String websiteMangaUrl(String mangaId) => config.mangaUrl(mangaId);

  @override
  Map<String, String>? get headers => {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) '
                'Chrome/126.0.0.0 Safari/537.36',
        'Referer': '${config.baseUrl}/',
        'Accept':
            'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      };

  /// Fetches a page directly, then through the hidden browser when the site
  /// challenges the plain HTTP client.
  ///
  /// A Cloudflare challenge thrown by [grabText] is not fatal here: these
  /// sites are behind the same interstitial the WebView clears for the rest of
  /// the app. Only when the browser also reports a challenge does it reach the
  /// caller, so the user gets the usual solve prompt instead of an empty list.
  Future<String> _fetchPage(String url, {String? expected}) async {
    var sawChallenge = false;
    try {
      final body = await grabText(url);
      if (body.isNotEmpty && (expected == null || body.contains(expected))) {
        return body;
      }
      if (body.isNotEmpty && expected == null) return body;
    } on CaptchaRequiredException {
      // The direct request hit a challenge; the WebView below may already have
      // a solved session (cookies are shared) and can render the real page.
      sawChallenge = true;
    } catch (_) {
      // Continue with the browser.
    }
    try {
      final rendered = await WebViewFetcher.instance.render(
        url,
        sourceId: id,
        expected: expected,
        timeout: const Duration(seconds: 30),
        priority: true,
      );
      if (rendered.isNotEmpty &&
          (expected == null || rendered.contains(expected))) {
        return rendered;
      }
      if (rendered.isNotEmpty && expected == null) return rendered;
      // A challenge page can slip past render()'s detector (different markup in
      // the WebView than the raw HTTP body). Surface it so the UI can prompt
      // for a solve instead of silently returning empty content.
      if (sawChallenge || isCloudflareChallenge(status: 0, body: rendered)) {
        throw CaptchaRequiredException(sourceId: id, challengeUrl: url);
      }
    } on CaptchaRequiredException {
      rethrow;
    } catch (_) {
      if (sawChallenge) {
        throw CaptchaRequiredException(sourceId: id, challengeUrl: url);
      }
    }
    if (sawChallenge) {
      throw CaptchaRequiredException(sourceId: id, challengeUrl: url);
    }
    return '';
  }

  // --- Listings -----------------------------------------------------------

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    if (page < 1) return <Manga>[];
    final body = await _fetchPage(config.popularUrl(page));
    return parseListing(
      body,
      selector: config.popularSelector,
      thumbSelector: config.popularThumbSelector,
    );
  }

  Future<List<Manga>> getLatestUpdates({int page = 1}) async {
    if (page < 1) return <Manga>[];
    final body = await _fetchPage(config.latestUrl(page));
    return parseListing(
      body,
      selector: config.latestSelector.isEmpty
          ? config.popularSelector
          : config.latestSelector,
      thumbSelector: config.latestThumbSelector.isEmpty
          ? config.popularThumbSelector
          : config.latestThumbSelector,
    );
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    final q = query.trim();
    if (q.isEmpty) return getLatestUpdates(page: page);
    if (page < 1) return <Manga>[];
    return _searchPage(page: page, query: q);
  }

  @override
  Future<List<Manga>> searchMangaByTags(
    List<String> tags, {
    int page = 1,
  }) async {
    final cleaned = tags
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();
    if (cleaned.isEmpty) return getLatestUpdates(page: page);
    await _ensureGenreValues();
    return _searchPage(page: page, genres: cleaned);
  }

  @override
  Future<List<Manga>> searchWithFilter(
    MangaFilter filter, {
    int page = 1,
  }) async {
    if (page < 1) return <Manga>[];
    if (filter.isDefault) return getLatestUpdates(page: page);
    if (filter.genres.isNotEmpty) await _ensureGenreValues();

    final genres = <String>[
      for (final tag in filter.genres) _genreValue(tag),
    ];
    final status = filter.status.contains('finished') ? '2' : null;
    final sort = config.useNetTruyenSorts
        ? switch (filter.sort) {
            'popularity' => '10',
            'chapterCount' => '30',
            _ => null,
          }
        : null;
    return _searchPage(
      page: page,
      genres: genres,
      status: status,
      sort: sort,
    );
  }

  /// Search with an optional query, at most one genre (the theme accepts one
  /// genre path segment) and the supported status/sort parameters.
  Future<List<Manga>> _searchPage({
    required int page,
    String query = '',
    List<String> genres = const [],
    String? status,
    String? sort,
  }) async {
    final genre = genres.isEmpty ? null : genres.first;
    final url = config.searchUrl(
      query,
      page: page,
      genre: genre,
      status: status,
      sort: sort,
    );
    final body = await _fetchPage(url);
    return parseListing(
      body,
      selector: config.searchSelector.isEmpty
          ? config.popularSelector
          : config.searchSelector,
      thumbSelector: config.searchThumbSelector,
    );
  }

  /// Parses manga cards from a listing/search/latest page.
  List<Manga> parseListing(
    String body, {
    String? selector,
    String? thumbSelector,
  }) {
    if (body.isEmpty) return <Manga>[];
    final document = parser.parse(body);
    final cards = document.querySelectorAll(selector ?? config.popularSelector);
    final seen = <String>{};
    final out = <Manga>[];

    for (final card in cards) {
      final anchor = card.querySelector(config.listTitleSelector) ??
          card.querySelector('h3 a, h4 a[href]');
      if (anchor == null) continue;
      final href = (anchor.attributes['href'] ?? '').trim();
      final mangaId = WpcomicsSiteConfig.normalizeMangaId(href);
      if (mangaId.isEmpty) continue;
      // Latest feeds sometimes wrap a chapter link in the row; the title
      // anchor above already points at the manga, and chapter paths are not
      // mappable back to a series on every site.
      final last = mangaId.split('/').last.toLowerCase();
      if (RegExp(r'^(chuong|chapter|issue)[-_]').hasMatch(last)) continue;
      if (!seen.add(mangaId)) continue;

      final title = _clean(
        anchor.text.isNotEmpty
            ? anchor.text
            : (anchor.attributes['title'] ?? ''),
      );
      final cover = _imgUrl(
        card.querySelector(thumbSelector ?? config.popularThumbSelector) ??
            card.querySelector('img'),
      );
      out.add(
        Manga(
          id: mangaId,
          title: title.isEmpty ? _titleFromPath(mangaId) : title,
          coverUrl: cover,
          sourceId: id,
        ),
      );
    }
    return out;
  }

  // --- Tags ---------------------------------------------------------------

  @override
  Future<List<String>> getAvailableTags() async {
    try {
      final body = await _fetchPage(config.genresUrl);
      return parseTags(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <String>[];
    }
  }

  /// Parses the genre links of the theme and remembers label -> request value.
  List<String> parseTags(String body) {
    if (body.isEmpty) return <String>[];
    final document = parser.parse(body);
    final links = <dom.Element>[];

    if (config.genresSelector.isNotEmpty) {
      links.addAll(document.querySelectorAll(config.genresSelector));
    }
    links.addAll(_discoveredGenreLinks(document));

    final tags = <String>[];
    final seenLabels = <String>{};
    for (final link in links) {
      final label = _clean(link.text);
      if (label.isEmpty) continue;
      final value = _genreValueFromHref(link.attributes['href'] ?? '');
      if (value.isEmpty) continue;
      if (label.toLowerCase() == 'tất cả' ||
          label.toLowerCase() == 'all' ||
          label.toLowerCase() == 'すべて') {
        continue;
      }
      _genreValues[label.toLowerCase()] = value;
      if (seenLabels.add(label.toLowerCase())) tags.add(label);
    }
    return tags;
  }

  List<dom.Element> _discoveredGenreLinks(dom.Document document) {
    if (config.genresUrlDelimiter == '=') {
      return [
        for (final a in document.querySelectorAll('a[href]'))
          if (Uri.tryParse(a.attributes['href'] ?? '')
                  ?.queryParameters
                  .containsKey('genre') ??
              false)
            a,
      ];
    }
    final root = Uri.tryParse(config.baseUrl);
    final basePath = Uri.tryParse(config.genresUrl)?.path ?? '';
    if (root == null || basePath.isEmpty) return const [];
    return [
      for (final a in document.querySelectorAll('a[href]'))
        if (_isUnderPath(
          Uri.tryParse(a.attributes['href'] ?? ''),
          basePath,
        ))
          a,
    ];
  }

  bool _isUnderPath(Uri? href, String basePath) {
    if (href == null) return false;
    final path = href.path.replaceAll(RegExp(r'/+$'), '');
    final base = basePath.replaceAll(RegExp(r'/+$'), '');
    return path.startsWith('$base/') && path.length > base.length + 1;
  }

  String _genreValueFromHref(String href) {
    final trimmed = href.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return '';
    if (config.genresUrlDelimiter == '=') {
      return (uri.queryParameters['genre'] ?? '').trim();
    }
    if (config.genresUrlDelimiter == '/') {
      return uri.path
          .replaceAll(RegExp(r'/+$'), '')
          .split('/')
          .where((segment) => segment.isNotEmpty)
          .lastOrNull ??
          '';
    }
    final marker = trimmed.lastIndexOf(config.genresUrlDelimiter);
    if (marker < 0 || marker == trimmed.length - 1) return '';
    return trimmed.substring(marker + config.genresUrlDelimiter.length);
  }

  Future<void> _ensureGenreValues() async {
    if (_genreValues.isNotEmpty) return;
    try {
      await getAvailableTags();
    } catch (_) {
      // A filtered browse can still try the label itself.
    }
  }

  String _genreValue(String tag) => _genreValues[tag.toLowerCase()] ?? tag;

  // --- Details ------------------------------------------------------------

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    final body = await _fetchPage(
      config.mangaUrl(mangaId),
      expected: config.detailStyle == 'manga' ? 'title-manga' : 'title-detail',
    );
    if (body.isEmpty) return null;
    return parseDetails(body, mangaId);
  }

  /// Parses a details page. Public so fixtures can exercise both markup
  /// families without network access.
  MangaDetails? parseDetails(String body, String mangaId) {
    if (body.isEmpty) return null;
    final document = parser.parse(body);
    final info = document.querySelector('article#item-detail') ?? document.body;

    final titleElement = config.detailStyle == 'manga'
        ? (document.querySelector('h1.title-manga') ??
            document.querySelector('h1.title-detail') ??
            document.querySelector('h1'))
        : (document.querySelector('h1.title-detail') ??
            document.querySelector('h1.title-manga') ??
            document.querySelector('h1'));
    final title = _clean(titleElement?.text ?? '');

    final author = _clean(
      (info?.querySelector(
                config.detailStyle == 'manga'
                    ? 'li.author p.col-sm-8, li.author p.col-xs-8, '
                        'li.author p:not(.name)'
                    : 'li.author p.col-xs-8, li.author p.col-sm-8, '
                        'li.author p:not(.name)',
              )?.text ??
              ''),
    );

    final statusRaw = _clean(
      (info?.querySelector(
                config.detailStyle == 'manga'
                    ? 'li.status p.detail-info span, li.status p.detail-info, '
                        'li.status p.col-sm-8, li.status p.col-xs-8, '
                        'li.status p:not(.name)'
                    : 'li.status p.col-xs-8, li.status p.col-sm-8, '
                        'li.status p.detail-info span, li.status p:not(.name)',
              )?.text ??
              ''),
    );

    final tags = <String>[];
    final seenTags = <String>{};
    final tagSelector = config.detailStyle == 'manga'
        ? 'li.category p.detail-info a, li.kind p.col-sm-8 a, li.kind p.col-xs-8 a, li.kind a'
        : 'li.kind p.col-xs-8 a, li.kind p.col-sm-8 a, li.kind a';
    for (final anchor in info?.querySelectorAll(tagSelector) ?? <dom.Element>[]) {
      final tag = _clean(anchor.text);
      if (tag.isNotEmpty && seenTags.add(tag.toLowerCase())) tags.add(tag);
    }

    final cover = _imgUrl(
      info?.querySelector(
            config.detailStyle == 'manga'
                ? 'img.image-comic, div.col-image img'
                : 'div.col-image img, img.image-comic',
          ) ??
          document.querySelector('meta[property="og:image"]'),
    );

    final description = _description(document, info);

    return MangaDetails(
      id: mangaId,
      title: title.isEmpty ? _titleFromPath(mangaId) : title,
      coverUrl: cover,
      sourceId: id,
      description: description,
      author: author,
      status: _mapStatus(statusRaw),
      tags: tags,
      language: config.langCode,
      publicUrl: config.mangaUrl(mangaId),
    );
  }

  String _description(dom.Document document, dom.Element? info) {
    if (config.descriptionSelector.isNotEmpty) {
      return _cleanMultiline(
        info?.querySelector(config.descriptionSelector)?.text ??
            document.querySelector(config.descriptionSelector)?.text ??
            '',
      );
    }
    if (config.detailStyle == 'manga') {
      final summaries = info?.querySelectorAll('p.detail-summary') ??
          document.querySelectorAll('p.detail-summary');
      final text = summaries
          .map((element) => _cleanMultiline(element.text))
          .where((value) => value.isNotEmpty)
          .join('\n');
      if (text.isNotEmpty) return text;
      return _cleanMultiline(
        info?.querySelector('div.detail-content')?.text ??
            document.querySelector('div.detail-content')?.text ??
            '',
      );
    }

    final root = info?.querySelector('div.detail-content') ??
        document.querySelector('div.detail-content');
    final shortened = root?.querySelector('div.shortened');
    if (shortened != null) {
      final parts = shortened.children
          .map((element) => _cleanMultiline(element.text))
          .where((value) => value.isNotEmpty)
          .toList();
      if (parts.isNotEmpty) return parts.join('\n');
    }
    final paragraphs = root?.querySelectorAll('p') ?? const <dom.Element>[];
    if (paragraphs.isNotEmpty) {
      final text = paragraphs
          .map((element) => _cleanMultiline(element.text))
          .where((value) => value.isNotEmpty)
          .join('\n');
      if (text.isNotEmpty) return text;
    }
    return _cleanMultiline(root?.text ?? '');
  }

  static String _mapStatus(String raw) {
    if (raw.isEmpty) return '';
    const ongoing = [
      'ongoing',
      'updating',
      'đang tiến hành',
      'đang cập nhật',
      'đang thực hiện',
      'đang ra',
      '連載中',
    ];
    const completed = [
      'complete',
      'completed',
      'hoàn thành',
      'đã hoàn thành',
      'full',
      'truyện full',
      '完結',
      '完結済み',
    ];
    const hiatus = ['tạm ngưng', 'tạm hoãn', 'hiatus'];
    final lower = raw.toLowerCase();
    if (ongoing.any(lower.contains)) return 'Ongoing';
    if (completed.any(lower.contains)) return 'Completed';
    if (hiatus.any(lower.contains)) return 'Hiatus';
    return raw;
  }

  // --- Chapters -----------------------------------------------------------

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    if (config.chapterApi) {
      final json = await _fetchChapterApi(mangaId);
      final chapters = parseChapterApi(json, mangaId);
      if (chapters.isNotEmpty) return chapters;
    }
    return _chaptersFromDetails(mangaId);
  }

  Future<List<Chapter>> _chaptersFromDetails(String mangaId) async {
    final detailUrl = config.mangaUrl(mangaId);
    var body = await _fetchPage(detailUrl, expected: 'list-chapter');
    if (body.isEmpty) return <Chapter>[];
    final chapters = parseChapters(body);
    if (!config.chapterPagination) return chapters;

    final seen = <String>{for (final chapter in chapters) chapter.id};
    var pageUrl = detailUrl;
    var next = nextChapterPage(body, pageUrl);
    var guard = 0;
    while (next.isNotEmpty && guard++ < 50) {
      final page = await _fetchPage(next, expected: 'list-chapter');
      if (page.isEmpty) break;
      for (final chapter in parseChapters(page)) {
        if (seen.add(chapter.id)) chapters.add(chapter);
      }
      pageUrl = next;
      next = nextChapterPage(page, pageUrl);
    }
    return chapters;
  }

  /// Resolves the "next" link relative to the page that carried it.
  ///
  /// XOXO prints the chapter-list pager as `batman-2016?page=2` without the
  /// `comic/` directory, so resolving against the site root would land on a
  /// 404. Every other site prints absolute or root-relative links, which
  /// [Uri.resolve] handles either way. Public so fixtures can assert the
  /// resolution without network access.
  String nextChapterPage(String body, String pageUrl) {
    if (config.chapterNextPageSelector.isEmpty) return '';
    final document = parser.parse(body);
    final anchor = document.querySelector(config.chapterNextPageSelector);
    final href = (anchor?.attributes['href'] ?? '').trim();
    if (href.isEmpty) return '';
    return Uri.parse(pageUrl).resolve(href).toString();
  }

  /// Parses chapter rows from a details page.
  List<Chapter> parseChapters(String body) {
    if (body.isEmpty) return <Chapter>[];
    final document = parser.parse(body);
    final rows = document.querySelectorAll(config.chapterListSelector);
    final seen = <String>{};
    final chapters = <Chapter>[];

    for (final row in rows) {
      final anchor = row.querySelector('a[href]');
      final href = (anchor?.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final chapterId = WpcomicsSiteConfig.normalizeMangaId(href);
      if (chapterId.isEmpty || !seen.add(chapterId)) continue;

      final title = _clean(anchor?.text ?? '');
      final dateText = _clean(
        (config.chapterDateSelector.isEmpty
                ? null
                : row.querySelector(config.chapterDateSelector))
            ?.text ??
            row.querySelector('div.col-xs-3, div.col-xs-4')?.text ??
            '',
      );
      chapters.add(
        Chapter(
          id: chapterId,
          title: title.isEmpty ? 'Chapter' : title,
          chapterNumber: _chapterNumberFrom(title, chapterId),
          releaseDate: dateText.isEmpty ? null : dateText,
          url: config.chapterUrl(chapterId),
        ),
      );
    }
    return chapters;
  }

  /// Parses a chapter JSON API answer (`{"data":[...]}`).
  List<Chapter> parseChapterApi(String body, String mangaId) {
    if (body.trim().isEmpty) return <Chapter>[];
    Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      return <Chapter>[];
    }
    if (decoded is! Map) return <Chapter>[];
    final data = decoded['data'];
    if (data is! List) return <Chapter>[];

    final chapters = <Chapter>[];
    final seen = <String>{};
    for (final raw in data) {
      if (raw is! Map) continue;
      final chapterSlug = (raw['chapter_slug'] ?? '').toString().trim();
      if (chapterSlug.isEmpty) continue;
      final idValue = raw['chapter_id'];
      final chapterId = idValue?.toString() ?? '';
      final path = config.chapterApiPath(mangaId, chapterSlug, chapterId);
      if (!seen.add(path)) continue;
      final chapterName = _clean((raw['chapter_name'] ?? '').toString());
      final numberValue = raw['chapter_num'];
      final number = numberValue is num
          ? (numberValue >= 0 ? _trimZero(numberValue) : '')
          : _chapterNumberFrom(chapterName, chapterSlug);
      final updatedAt = (raw['updated_at'] ?? '').toString().trim();
      chapters.add(
        Chapter(
          id: path,
          title: chapterName.isEmpty ? chapterSlug : chapterName,
          chapterNumber:
              number.isEmpty ? _chapterNumberFrom(chapterName, chapterSlug) : number,
          releaseDate: updatedAt.isEmpty ? null : updatedAt,
          url: config.chapterUrl(path),
        ),
      );
    }
    return chapters;
  }

  Future<String> _fetchChapterApi(String mangaId) async {
    final params = <String, String>{
      'slug': config.mangaSlug(mangaId),
    };
    if (config.chapterApiComicId) {
      final comicId = config.mangaComicId(mangaId);
      if (comicId.isNotEmpty) params['comicId'] = comicId;
    }
    final url = Uri.parse(
      '${config.baseUrl}/Comic/Services/ComicService.asmx/ChapterList',
    ).replace(queryParameters: params).toString();

    try {
      final body = await grabText(
        url,
        extraHeaders: {
          'X-Requested-With': 'XMLHttpRequest',
          'Referer': config.mangaUrl(mangaId),
          'Accept': 'application/json, text/plain, */*',
        },
      );
      if (_looksLikeJson(body)) return body;
    } on CaptchaRequiredException {
      // Continue with the browser.
    } catch (_) {
      // Continue with the browser.
    }

    try {
      final body = await WebViewFetcher.instance.callInPage(
        config.mangaUrl(mangaId),
        _getScript(url),
        sourceId: id,
        cap: const Duration(seconds: 25),
      );
      if (_looksLikeJson(body)) return body;
    } on CaptchaRequiredException {
      // API call hit a challenge but the chapter list can still be parsed from
      // the details page directly.
    } catch (_) {
      // Fall back to the details page chapter list.
    }
    return '';
  }

  static bool _looksLikeJson(String body) {
    final text = body.trimLeft();
    return text.startsWith('{') || text.startsWith('[');
  }

  static String _getScript(String url) {
    final target = jsonEncode(url);
    return '''
(function () {
  fetch($target, {
    method: 'GET',
    credentials: 'include',
    headers: {
      'Accept': 'application/json, text/plain, */*',
      'X-Requested-With': 'XMLHttpRequest'}
  }).then(function (r) {
    return r.text().then(function (t) {
      window.__mbStatus = r.status;
      window.__mbData = t;
      window.__mbDone = true;
    });
  }).catch(function (e) {
    window.__mbErr = '' + e;
    window.__mbDone = true;
  });
  return 'started';
})()
''';
  }

  @override
  Future<int> getTotalChapters(String mangaId) async => 0;

  @override
  Future<(String, DateTime)?> getLatestChapter(String mangaId) async {
    final chapters = await getChapters(mangaId);
    for (final chapter in chapters) {
      final parsed = parseChapterDate(chapter.releaseDate ?? '');
      if (parsed != null) return (chapter.title, parsed);
    }
    return null;
  }

  /// Parses the chapter date text the theme prints in each row.
  ///
  /// Chapter rows are kept as the site's own text for display; this is used
  /// only where a real timestamp is needed (the updates feed). It understands
  /// the four date families in the catalog and the relative labels the
  /// Vietnamese/Japanese/English sites use.
  DateTime? parseChapterDate(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    final normalized = text.replaceFirst(
      RegExp(r'(\+|-)(\d{2})(\d{2})$'),
      r'$1$2:$3',
    );
    final iso = DateTime.tryParse(normalized.replaceFirst(' ', 'T'));
    if (iso != null) return iso;

    final relative = _parseRelativeDate(text);
    if (relative != null) return relative;

    final match = RegExp(
      r'(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2,4}))?',
    ).firstMatch(text);
    if (match == null) return null;

    final first = int.tryParse(match.group(1)!);
    final second = int.tryParse(match.group(2)!);
    var year = int.tryParse(match.group(3) ?? '');
    if (first == null || second == null) return null;
    year ??= DateTime.now().year;
    if (year < 100) year += 2000;

    final int month;
    final int day;
    if (config.dateStyle == 'slash') {
      month = first;
      day = second;
    } else {
      day = first;
      month = second;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;

    final time = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(text);
    if (time == null && (config.dateStyle == 'slash' || config.dateStyle == 'dash')) {
      // These patterns carry a calendar date with no clock and no zone, so the
      // site means its own midnight. Returning a local date avoids shifting it
      // to the previous day for readers west of UTC.
      return DateTime(year, month, day);
    }
    final hour = int.tryParse(time?.group(1) ?? '') ?? 0;
    final minute = int.tryParse(time?.group(2) ?? '') ?? 0;
    final utc = DateTime.utc(year, month, day, hour, minute);
    return utc
        .subtract(Duration(minutes: config.gmtOffsetMinutes))
        .toLocal();
  }

  DateTime? _parseRelativeDate(String text) {
    final lower = text.toLowerCase();
    const agoWords = ['ago', 'trước', '前'];
    if (!agoWords.any(lower.contains)) return null;
    final amount =
        int.tryParse(RegExp(r'(\d+)').firstMatch(text)?.group(1) ?? '');
    if (amount == null) return null;
    final now = DateTime.now();

    // Longer units first: "month" contains "minute"'s prefix only at the
    // start, but matching in this order is what keeps "tháng" from being read
    // as "ngày" or a Japanese month label from being read as a minute.
    const units = <String, List<String>>{
      'year': ['year', 'năm', '年'],
      'month': ['month', 'tháng', 'か月', 'ヶ月', '月'],
      'week': ['week', 'tuần', '週間', '週'],
      'day': ['day', 'ngày', '日'],
      'hour': ['hour', 'giờ', '時間', '時'],
      'minute': ['minute', 'phút', '分'],
      'second': ['second', 'giây', '秒'],
    };
    for (final entry in units.entries) {
      if (!entry.value.any(lower.contains)) continue;
      return switch (entry.key) {
        'year' => now.subtract(Duration(days: 365 * amount)),
        'month' => now.subtract(Duration(days: 30 * amount)),
        'week' => now.subtract(Duration(days: 7 * amount)),
        'day' => now.subtract(Duration(days: amount)),
        'hour' => now.subtract(Duration(hours: amount)),
        'minute' => now.subtract(Duration(minutes: amount)),
        'second' => now.subtract(Duration(seconds: amount)),
        _ => null,
      };
    }
    return null;
  }

  // --- Reader -------------------------------------------------------------

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    final chapterUrl = config.chapterUrl(chapterId);
    final suffix = config.chapterPageSuffix.trim();
    final url = suffix.isEmpty ? chapterUrl : '$chapterUrl$suffix';
    // "page-chapter" can match an empty JS placeholder shell before images are
    // injected (e.g. NetTruyenX chapterloader). Wait for an image attribute too.
    final expected = _pageExpectedMarker();
    var body = await _fetchPage(url, expected: expected);
    var pages = parsePageUrls(body);
    if (pages.isEmpty && suffix.isNotEmpty) {
      body = await _fetchPage(chapterUrl, expected: expected);
      pages = parsePageUrls(body);
    }
    if (pages.isEmpty && body.contains('page-chapter')) {
      // The shell loaded but images were not injected yet; give the WebView one
      // more chance to settle with the image marker present.
      try {
        final rendered = await WebViewFetcher.instance.render(
          suffix.isEmpty ? chapterUrl : url,
          sourceId: id,
          expected: expected,
          timeout: const Duration(seconds: 30),
          priority: true,
        );
        final retry = parsePageUrls(rendered);
        if (retry.isNotEmpty) return retry;
      } catch (_) {}
    }
    return pages;
  }

  /// A string that appears only when reader images are present, so WebView
  /// settle doesn't return the empty page-chapter shell before JS injects them.
  String _pageExpectedMarker() {
    final attrs = config.pageImageAttrs;
    for (final attr in attrs) {
      if (attr != 'src') return '$attr=';
    }
    // src-only pages (e.g. TopTruyen): wait for an img tag inside a chapter
    // container marker that is unlikely to appear before images exist.
    return '<img';
  }

  /// Extracts reader image URLs from a chapter page.
  List<String> parsePageUrls(String body) {
    if (body.isEmpty) return <String>[];
    final document = parser.parse(body);
    final out = <String>[];
    final seen = <String>{};

    void addUrl(String raw) {
      final url = _normalizeImageUrl(raw.trim());
      if (url.isEmpty || url.startsWith('data:') || _isPlaceholderImage(url)) {
        return;
      }
      final absolute = config.absoluteUrl(url);
      if (absolute.isEmpty) return;
      if (seen.add(absolute)) out.add(absolute);
    }

    final images = document.querySelectorAll(config.pageListSelector);
    for (final image in images) {
      addUrl(_imgUrl(image, attrs: [...config.pageImageAttrs, 'data-sv1', 'data-sv2']));
    }
    if (out.isNotEmpty) return out;

    final fallbackImages = document.querySelectorAll(
      '.page-chapter img, .reading-detail img, #chapter-c img, .chapter-content img, img[data-sv1], img[data-sv2]',
    );
    for (final image in fallbackImages) {
      addUrl(_imgUrl(image, attrs: [
        ...config.pageImageAttrs,
        'data-sv1',
        'data-sv2',
        'data-cdn',
        'data-src',
        'data-original',
        'src',
      ]));
    }
    if (out.isNotEmpty) return out;

    final attrMatches = RegExp(
      "(?:data-src|data-original|data-sv1|data-sv2|data-cdn)=[\"']([^\"']+)[\"']",
      caseSensitive: false,
    ).allMatches(body);
    for (final m in attrMatches) {
      final value = m.group(1) ?? '';
      if (value.contains('logo') || value.contains('favicon')) continue;
      if (!RegExp(r'\.(?:jpe?g|png|webp|gif|avif)(?:[?#].*)?$', caseSensitive: false).hasMatch(value) &&
          !value.contains('/chapter') &&
          !value.contains('/truyen')) {
        continue;
      }
      addUrl(value);
    }
    return out;
  }

  // --- Helpers ------------------------------------------------------------

  /// First usable image URL from [element], trying [attrs] in order.
  String _imgUrl(dom.Element? element, {List<String>? attrs}) {
    if (element == null) return '';
    final order = attrs ??
        const ['data-original', 'data-src', 'data-lazy-src', 'src'];
    for (final attr in order) {
      final value = (element.attributes[attr] ?? '').trim();
      if (value.isEmpty) continue;
      if (value.startsWith('data:')) continue;
      if (_isPlaceholderImage(value)) continue;
      return _normalizeImageUrl(value);
    }
    return '';
  }

  /// Rewrites dead WPComics CDN hosts to a working cloud-zzz mirror.
  /// NetTruyenX markup still references static*.kptackpte.com / *.ccnnts.com,
  /// which no longer resolve; the same paths are served by cloud-zzz CDN.
  static String _normalizeImageUrl(String url) {
    final u = url.trim();
    if (u.isEmpty) return u;
    return u
        .replaceFirst(
          RegExp(r'^https?://(?:static\d+\.)?kptackpte\.com/', caseSensitive: false),
          'https://cdn4.cloud-zzz.com/',
        )
        .replaceFirst(
          RegExp(r'^https?://(?:static\d+\.)?ccnnts\.com/', caseSensitive: false),
          'https://cdn4.cloud-zzz.com/',
        );
  }

  static bool _isPlaceholderImage(String url) {
    final lower = url.toLowerCase();
    return lower.contains('thumb-default') ||
        lower.contains('image-error') ||
        lower.contains('logo-raw18') ||
        lower.endsWith('/logo.png') ||
        lower.endsWith('/logo.svg');
  }

  static String _clean(String text) {
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _cleanMultiline(String text) {
    return text
        .split(RegExp(r'\r?\n'))
        .map(_clean)
        .where((line) => line.isNotEmpty)
        .join('\n');
  }

  static String _titleFromPath(String path) {
    var slug = path.split('/').where((part) => part.isNotEmpty).lastOrNull ?? '';
    slug = slug
        .replaceAll(RegExp(r'-\d+$'), '')
        .replaceAll('-', ' ')
        .trim();
    if (slug.isEmpty) return 'Manga';
    return slug
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }

  static String _chapterNumberFrom(String title, String path) {
    // Prefer an explicit marker: XOXO titles read `Batman (2016) Issue #163`,
    // where the first number is the series year, not the issue.
    final marked = RegExp(
      r'(?:issue|chapter|chap|chuong|chương|episode|第)\s*#?\s*(\d+(?:[.,]\d+)?)',
      caseSensitive: false,
    ).firstMatch(title);
    if (marked != null) return marked.group(1)!.replaceAll(',', '.');
    final match = _chapterNumber.firstMatch(title);
    if (match != null) return match.group(1)!.replaceAll(',', '.');
    final pathMatch = RegExp(r'(?:chuong|chapter|issue)-(\d+(?:[.,]\d+)?)')
        .firstMatch(path);
    return pathMatch?.group(1)?.replaceAll(',', '.') ?? '';
  }

  static String _trimZero(num value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }
}
