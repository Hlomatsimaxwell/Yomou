import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import '../models/mangahub_site_config.dart';
import 'captcha_gate.dart';
import 'source_network.dart';
import 'webview_fetcher.dart';

/// One generic source for every Mangahub-themed site.
///
/// All eleven bundled domains are white-label copies of the same multisrc
/// driver. Manga/chapter links may point at a sibling domain; those absolute
/// ids are preserved because that is where the manga actually lives. Every
/// path that Yomou builds itself comes from [MangahubSiteConfig].
class MangahubSource extends DioSource implements MangaSource {
  MangahubSource(this.config);

  final MangahubSiteConfig config;

  static final RegExp _numberRegex = RegExp(r'(\d+(?:\.\d+)?)');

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
  };

  /// Browser fallback used when the plain client is fingerprinted. Kept as a
  /// method so tests can exercise the Cloudflare path without a WebView.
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

  /// Fetches a page, falling back to the hidden WebView when plain HTTP is
  /// blocked. Cloudflare fingerprints the TLS client as well as the UA: these
  /// sites answer 200 to a browser and a 403 "Attention Required!" page to
  /// Dart's HttpClient, and a clearance cookie alone does not fix the latter.
  Future<String> _fetch(String url, {String? expected}) async {
    // A Cloudflare 403 arrives here as an exception, not an empty body. It is
    // still only the *plain* client's verdict: hold it until the browser has
    // had its turn, then use it if the browser cannot get through either.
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
      // The shared WebView can still be showing the previous site when a
      // queued request times out. A second render usually lands on this URL;
      // nothing here may be parsed as this source until its marker shows up.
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

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    try {
      return parseList(
        await _fetch(config.popularUrl(page), expected: 'media-manga'),
      );
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  Future<List<Manga>> getLatestUpdates({int page = 1}) async {
    try {
      return parseList(
        await _fetch(config.latestUrl(page), expected: 'media-manga'),
      );
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    if (query.trim().isEmpty) return getPopularManga(page: page);
    try {
      return parseList(
        await _fetch(
          config.searchUrl(query, page: page),
          expected: 'media-manga',
        ),
      );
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
    if (tags.isEmpty) return Future.value(<Manga>[]);
    try {
      final pairs = await _genrePairs();
      final lower = {
        for (final entry in pairs.entries) entry.key.toLowerCase(): entry.value,
      };
      final slugs = <String>[];
      for (final tag in tags) {
        final slug = pairs[tag] ?? lower[tag.toLowerCase()] ?? tag;
        if (slug.isNotEmpty) slugs.add(slug);
      }
      if (slugs.isEmpty) return <Manga>[];
      return parseList(
        await _fetch(
          config.genreUrl(slugs.first, page),
          expected: 'media-manga',
        ),
      );
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  @override
  Future<List<Manga>> searchWithFilter(MangaFilter filter, {int page = 1}) {
    if (filter.genres.isNotEmpty) {
      return searchMangaByTags(filter.genres, page: page);
    }
    if (filter.sort == 'popularity') return getPopularManga(page: page);
    return getLatestUpdates(page: page);
  }

  @override
  Future<List<String>> getAvailableTags() async {
    final pairs = await _genrePairs();
    final labels = pairs.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return labels;
  }

  /// Genre label -> slug pairs, read from the directory page.
  Future<Map<String, String>> _genrePairs() async {
    final pairs = <String, String>{};
    try {
      final document = parser.parse(
        await _fetch(config.listingUrl(config.searchPath, 1)),
      );
      for (final link in document.querySelectorAll('a[href]')) {
        final slug = _genreSlug(link.attributes['href'] ?? '');
        final label = _clean(link.text);
        if (slug.isEmpty || label.isEmpty) continue;
        pairs.putIfAbsent(label, () => slug);
      }
    } catch (_) {
      // The source remains usable without its filter list.
    }
    return pairs;
  }

  String _genreSlug(String href) {
    final segments = Uri.parse(href).pathSegments;
    final index = segments.indexOf(config.genrePath);
    if (index < 0 || index + 1 >= segments.length) return '';
    return segments[index + 1];
  }

  /// Public for fixture-backed parser tests. Directory rows use
  /// `.media-manga`; the home page's latest feed uses `.list-group-item`.
  List<Manga> parseList(String body) {
    if (body.isEmpty) return <Manga>[];
    final document = parser.parse(body);
    final result = <Manga>[];
    final seen = <String>{};
    final cards = <dom.Element>[
      ...document.querySelectorAll('.media-manga.media'),
      ...document.querySelectorAll('#latestchapters .list-group-item'),
    ];
    for (final card in cards) {
      // The thumbnail link comes first in the DOM and has no text; take the
      // first anchor that actually carries the row's title.
      final link = _firstLink(card, [
        'h4.media-heading a[href*="/${config.mangaPath}/"]',
        'a[href*="/${config.mangaPath}/"]',
        'a[href]',
      ]);
      if (link == null) continue;
      final href = _absolute(link.attributes['href'] ?? '');
      final title = _clean(link.text);
      if (href.isEmpty || title.isEmpty || !seen.add(href)) continue;
      final image = _firstElement(card, ['img.manga-thumb', 'img[alt]', 'img']);
      result.add(
        Manga(
          id: href,
          title: title,
          coverUrl: _imageUrl(image),
          sourceId: config.id,
        ),
      );
    }
    return result;
  }

  dom.Element? _firstElement(dom.Element scope, List<String> selectors) {
    for (final selector in selectors) {
      final element = scope.querySelector(selector);
      if (element != null) return element;
    }
    return null;
  }

  dom.Element? _firstLink(dom.Element scope, List<String> selectors) {
    for (final selector in selectors) {
      for (final candidate in scope.querySelectorAll(selector)) {
        if (_clean(candidate.text).isNotEmpty) return candidate;
      }
    }
    return null;
  }

  dom.Element? _firstDocumentElement(
    dom.Document document,
    List<String> selectors,
  ) {
    for (final selector in selectors) {
      final element = document.querySelector(selector);
      if (element != null) return element;
    }
    return null;
  }

  String _imageUrl(dom.Element? image) {
    if (image == null) return '';
    var raw = (image.attributes['src'] ?? '').trim();
    if (raw.isEmpty) raw = (image.attributes['data-src'] ?? '').trim();
    return _absolute(raw);
  }

  String _absolute(String url) {
    if (url.isEmpty || url.startsWith('data:')) return '';
    return Uri.parse(config.baseUrl).resolve(url).toString();
  }

  static String _clean(String raw) =>
      raw.replaceAll(RegExp(r'\s+'), ' ').trim();

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    try {
      final body = await _fetch(
        config.pageUrl(mangaId),
        expected: 'mangadetail',
      );
      if (body.isEmpty) return null;
      return parseDetails(body, mangaId);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return null;
    }
  }

  /// Public for fixture-backed parser tests. The detail page keeps all of its
  /// metadata in one header; hashed class names are avoided in favour of the
  /// stable `#mangadetail` id, heading, labels and `genre-label` links.
  MangaDetails parseDetails(String body, String mangaId) {
    final document = parser.parse(body);
    final heading = _firstDocumentElement(document, [
      '#mangadetail h1',
      '.breadcrumb .active span',
      'h1',
    ]);
    final title = heading == null ? '' : _directText(heading);
    final resolvedTitle = title.isEmpty ? mangaId : title;

    var cover = _imageUrl(
      document.querySelector('#mangadetail img.manga-thumb'),
    );
    if (cover.isEmpty) {
      cover = _absolute(
        document
                .querySelector('meta[property="og:image"]')
                ?.attributes['content'] ??
            '',
      );
    }

    final descriptionNode = _firstDocumentElement(document, [
      '#chapters-tab-pane-999 p',
      'p.ZyMp7',
    ]);
    var description = descriptionNode == null
        ? ''
        : _clean(descriptionNode.text);
    if (description.isEmpty) {
      description = _clean(
        document
                .querySelector('meta[name="description"]')
                ?.attributes['content'] ??
            '',
      );
    }
    final alternative = heading?.querySelector('small')?.text ?? '';
    final synopsis = <String>[
      if (description.isNotEmpty) description,
      if (_clean(alternative).isNotEmpty)
        'Alternative names: ${_clean(alternative)}',
    ].join('\n\n');

    var author = _infoText(document, const ['Author', 'Author(s)']) ?? '';
    if (author.isEmpty) {
      author = _infoText(document, const ['Artist', 'Artist(s)']) ?? '';
    }
    final statusRaw = _infoText(document, const ['Status']) ?? '';
    final tags = <String>[];
    final seenTags = <String>{};
    for (final link in document.querySelectorAll('#mangadetail a[href]')) {
      if (_genreSlug(link.attributes['href'] ?? '').isEmpty) continue;
      final tag = _clean(link.text);
      if (tag.isNotEmpty && seenTags.add(tag)) tags.add(tag);
    }

    return MangaDetails(
      id: mangaId,
      title: resolvedTitle,
      coverUrl: cover,
      sourceId: config.id,
      description: synopsis,
      author: author,
      status: _normalizeStatus(statusRaw),
      tags: tags,
      language: config.langCode,
      publicUrl: mangaId.startsWith('http') ? mangaId : '',
    );
  }

  /// Reads a labelled `Author` / `Artist` / `Status` row in the detail header.
  String? _infoText(dom.Document document, List<String> labels) {
    final wanted = labels.map((label) => label.toLowerCase()).toSet();
    for (final label in document.querySelectorAll('#mangadetail span')) {
      final text = _clean(label.text).replaceAll(RegExp(r'[:-\s]+$'), '');
      if (!wanted.contains(text.toLowerCase())) continue;
      final value = label.nextElementSibling;
      if (value == null) continue;
      final result = _clean(value.text);
      if (result.isNotEmpty) return result;
    }
    return null;
  }

  static String _directText(dom.Element element) => _clean(
    element.nodes.whereType<dom.Text>().map((node) => node.text).join(' '),
  );

  String _normalizeStatus(String raw) {
    final value = raw.toLowerCase();
    if (value.contains('ongoing')) return 'ongoing';
    if (value.contains('completed') || value.contains('complete')) {
      return 'completed';
    }
    if (value.contains('dropped') || value.contains('cancel')) {
      return 'cancelled';
    }
    if (value.contains('paused') || value.contains('hiatus')) return 'hiatus';
    return '';
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    try {
      final body = await _fetch(
        config.pageUrl(mangaId),
        expected: 'list-group-item',
      );
      if (body.isEmpty) return <Chapter>[];
      return parseChapters(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Chapter>[];
    }
  }

  /// Public for fixture-backed parser tests. Each chapter row carries one
  /// visible link with a `<small>` date and a hidden duplicate without it; the
  /// dated link is preferred so the hidden id is never stored.
  List<Chapter> parseChapters(String body) {
    final document = parser.parse(body);
    // Chapter rows are split across numbered tabs (588 - 501, 500 - 401, ...);
    // reading only the active pane would hide every older chapter.
    final scope =
        _firstDocumentElement(document, ['#chapters-tab', '.tab-content']) ??
        document;
    final chapters = <Chapter>[];
    final seen = <String>{};
    for (final row in scope.querySelectorAll('li.list-group-item')) {
      final links = row.querySelectorAll('a[href*="/${config.chapterPath}/"]');
      if (links.isEmpty) continue;
      dom.Element? link;
      for (final candidate in links) {
        if (candidate.querySelector('small') != null) {
          link = candidate;
          break;
        }
      }
      link ??= links.first;

      final href = _absolute(link.attributes['href'] ?? '');
      if (href.isEmpty || !seen.add(href)) continue;
      final parts = link.children
          .where((child) => child.localName != 'small')
          .map((child) => _clean(child.text))
          .where((text) => text.isNotEmpty)
          .toList();
      var title = parts.join(' ');
      if (title.isEmpty) title = _clean(link.text);
      title = title.replaceFirst(RegExp(r'^#'), '').trim();
      if (title.isEmpty) continue;
      final dateRaw = _clean(link.querySelector('small')?.text ?? '');
      chapters.add(
        Chapter(
          id: href,
          title: title,
          chapterNumber: _numberRegex.firstMatch(title)?.group(1) ?? '',
          releaseDate: parseDate(dateRaw),
          url: href,
        ),
      );
    }
    return chapters;
  }

  /// Parses the relative labels used by the newest chapters, the `Yesterday`
  /// label, and the `MM-DD-YYYY` stamps used by older ones.
  String? parseDate(String raw) {
    final value = _clean(raw);
    if (value.isEmpty) return null;
    final now = DateTime.now();
    final lower = value.toLowerCase();

    if (lower == 'just now' || lower.contains('less than an hour')) {
      return _dateOnly(now);
    }
    if (lower == 'yesterday' || lower == '1 day ago') {
      return _dateOnly(now.subtract(const Duration(days: 1)));
    }

    final relative = RegExp(
      r'(\d+)\s*(second|sec|minute|min|hour|hr|day|week|month|year)s?\s*ago',
      caseSensitive: false,
    ).firstMatch(value);
    if (relative != null) {
      final amount = int.tryParse(relative.group(1)!) ?? 1;
      final unit = relative.group(2)!.toLowerCase();
      final duration = switch (unit) {
        'second' || 'sec' => Duration(seconds: amount),
        'minute' || 'min' => Duration(minutes: amount),
        'hour' || 'hr' => Duration(hours: amount),
        'day' => Duration(days: amount),
        'week' => Duration(days: amount * 7),
        'month' => Duration(days: amount * 30),
        'year' => Duration(days: amount * 365),
        _ => Duration.zero,
      };
      return _dateOnly(now.subtract(duration));
    }

    final slashOrDash = RegExp(
      r'^(\d{1,4})[-/](\d{1,2})[-/](\d{1,4})$',
    ).firstMatch(value);
    if (slashOrDash != null) {
      final first = int.parse(slashOrDash.group(1)!);
      final second = int.parse(slashOrDash.group(2)!);
      final third = int.parse(slashOrDash.group(3)!);
      final int year;
      final int month;
      final int day;
      if (first > 31) {
        year = first;
        month = second;
        day = third;
      } else {
        month = first;
        day = second;
        year = third;
      }
      final normalizedYear = year < 100
          ? (year >= 50 ? 1900 + year : 2000 + year)
          : year;
      if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
        return _dateOnly(DateTime(normalizedYear, month, day));
      }
    }

    final parsed = DateTime.tryParse(value);
    return parsed == null ? null : _dateOnly(parsed);
  }

  static String _dateOnly(DateTime date) =>
      date.toIso8601String().substring(0, 10);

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
    } catch (_) {
      // The Updates feed treats an unknown date as "unknown".
    }
    return null;
  }

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    try {
      final body = await _fetch(
        config.pageUrl(chapterId),
        expected: 'mangareader',
      );
      if (body.isEmpty) return <String>[];
      return parsePageImages(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <String>[];
    }
  }

  /// Public for fixture-backed parser tests. The reader puts one scan per
  /// `<img>` inside `#mangareader`; site logos live outside that container.
  List<String> parsePageImages(String body) {
    if (body.trim().isEmpty) return <String>[];
    final document = parser.parse(body);
    final pages = <String>[];
    final seen = <String>{};
    for (final image in document.querySelectorAll('#mangareader img')) {
      final url = _imageUrl(image);
      if (url.isNotEmpty && seen.add(url)) pages.add(url);
    }
    return pages;
  }
}
