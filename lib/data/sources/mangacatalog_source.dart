import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import '../models/mangacatalog_site_config.dart';
import 'source_network.dart';

/// One generic source for the MangaCatalog network of single-franchise sites.
///
/// Upstream ships a tiny multisrc driver: a fixed list of (title, URL) pairs
/// is the catalogue, there is no latest feed, and details plus chapters come
/// from the same page. The handful of sites with older markup carry their
/// selectors in [MangaCatalogSiteConfig], so this parser never checks a host.
class MangaCatalogSource extends DioSource implements MangaSource {
  MangaCatalogSource(this.config);

  final MangaCatalogSiteConfig config;

  static final RegExp _numberRegex = RegExp(r'(\d+(?:\.\d+)?)');
  static final RegExp _towerNumberRegex = RegExp(r'chapter-(\d+)');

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

  // Several sites in this network serve scans from a `cdn.*` sibling that
  // answers 403 to a bare image GET and only serves the site itself as
  // Referer. The site root is safe for every bundled host, so no per-host
  // branch is needed here.
  @override
  Map<String, String> get headers => {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) '
                'Chrome/126.0.0.0 Safari/537.36',
        'Referer': '${config.baseUrl}/',
      };

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async =>
      page == 1 ? _entriesToManga(config.entries) : <Manga>[];

  List<Manga> _entriesToManga(Iterable<MangaCatalogEntry> entries) {
    final result = <Manga>[];
    final seen = <String>{};
    for (final entry in entries) {
      final url = config.mangaUrl(entry.path);
      if (entry.title.isEmpty || !seen.add(url)) continue;
      result.add(
        Manga(
          id: url,
          title: entry.title,
          coverUrl: entry.coverUrl,
          sourceId: config.id,
        ),
      );
    }
    return result;
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    if (query.trim().isEmpty) return getPopularManga(page: page);
    // Upstream filters the fixed list locally and ignores pagination.
    return _entriesToManga(
      config.entries.where((entry) => config.matchesQuery(entry, query)),
    );
  }

  @override
  Future<List<String>> getAvailableTags() async => const <String>[];

  @override
  Future<List<Manga>> searchMangaByTags(
    List<String> tags, {
    int page = 1,
  }) async =>
      const <Manga>[];

  @override
  Future<List<Manga>> searchWithFilter(
    MangaFilter filter, {
    int page = 1,
  }) async =>
      const <Manga>[];

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    try {
      final url = config.mangaUrl(mangaId);
      final body = await grabText(url);
      if (body.isEmpty) return null;
      return parseDetails(body, url);
    } catch (_) {
      return null;
    }
  }

  /// Public for fixture-backed parser tests.
  MangaDetails parseDetails(String body, String mangaId) {
    final document = parser.parse(body);
    final title = _detailTitle(document, mangaId);
    return MangaDetails(
      id: mangaId,
      title: title,
      coverUrl: _detailCover(document),
      sourceId: config.id,
      description: _detailDescription(document),
      language: config.langCode,
      publicUrl: mangaId.startsWith('http') ? mangaId : '',
    );
  }

  String _detailTitle(dom.Document document, String mangaId) {
    if (config.detailStyle == 'tower') {
      return config.entries.isEmpty ? 'Tower of God' : config.entries.first.title;
    }
    final raw = config.detailStyle == 'card'
        ? document.querySelector('h2 > span')?.text ?? ''
        : document.querySelector('div.container > h1')?.text ?? '';
    var title = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (config.titlePrefix.isNotEmpty &&
        title.toLowerCase().startsWith(config.titlePrefix.toLowerCase())) {
      title = title.substring(config.titlePrefix.length).trim();
    }
    return title.isEmpty ? mangaId : title;
  }

  String _detailCover(dom.Document document) {
    final image = config.detailStyle == 'card'
        ? document.querySelector('.card-img-right')
        : config.detailStyle == 'tower'
            ? document.querySelector('meta[property="og:image"]')
            : document.querySelector('div.flex > img');
    var url = image?.attributes['content'] ?? image?.attributes['src'] ?? '';
    // A few sites keep the older theme: the cover sits outside `div.flex`,
    // but every one of them still publishes the same image as og:image.
    if (url.trim().isEmpty) {
      url = document
              .querySelector('meta[property="og:image"]')
              ?.attributes['content'] ??
          '';
    }
    return _absolute(url.trim());
  }

  String _detailDescription(dom.Document document) {
    if (config.detailStyle == 'tower') {
      return (document
              .querySelector('meta[property="og:description"]')
              ?.attributes['content'] ??
              '')
          .trim();
    }
    if (config.detailStyle == 'card') {
      return document.querySelector('div.card-body > p')?.text.trim() ?? '';
    }
    final info = document
        .querySelector('div.bg-bg-secondary > div.px-6 > div.flex-col');
    if (info == null) return '';
    final text = info.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final marker = text.indexOf('Description');
    return marker < 0 ? '' : text.substring(marker + 'Description'.length).trim();
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    try {
      final url = config.mangaUrl(mangaId);
      final body = await grabText(url);
      if (body.isEmpty) return <Chapter>[];
      return parseChapters(body);
    } catch (_) {
      return <Chapter>[];
    }
  }

  /// Public for fixture-backed parser tests: details and chapters share a page.
  List<Chapter> parseChapters(String body) {
    final document = parser.parse(body);
    final result = <Chapter>[];
    final seen = <String>{};
    for (final row in _chapterRows(document)) {
      final link = _chapterLink(row);
      if (link == null) continue;
      final href = _absolute(link.attributes['href'] ?? '');
      if (href.isEmpty || !seen.add(href)) continue;
      final title = _chapterTitle(row, link, href);
      if (title.isEmpty) continue;
      result.add(
        Chapter(
          id: href,
          title: title,
          chapterNumber: _numberFrom(title),
          releaseDate: config.parseDate(_chapterDate(row)),
          url: href,
        ),
      );
    }
    return result;
  }

  Iterable<dom.Element> _chapterRows(dom.Document document) {
    switch (config.chapterStyle) {
      case 'column':
        return document.querySelectorAll('div.w-full div.grid div.col-span-4');
      case 'table':
        return document.querySelectorAll('tbody > tr');
      case 'tower':
        return document.querySelectorAll(
          "a[href*='/manga/tower-of-god-chapter-']",
        );
      default:
        return document
            .querySelectorAll('div.w-full > div.bg-bg-secondary > div.grid');
    }
  }

  dom.Element? _chapterLink(dom.Element row) {
    switch (config.chapterStyle) {
      case 'column':
        return row.querySelector('a');
      case 'table':
        return config.chapterLinkSelector.isEmpty
            ? row.querySelector('a')
            : row.querySelector(config.chapterLinkSelector) ??
                row.querySelector('a');
      case 'tower':
        return row.localName == 'a' ? row : row.querySelector('a[href]');
      default:
        return row.querySelector('.col-span-4 > a') ?? row.querySelector('a');
    }
  }

  String _chapterTitle(dom.Element row, dom.Element link, String href) {
    if (config.chapterStyle == 'tower') {
      final number = _towerNumberRegex.firstMatch(href)?.group(1) ?? '0';
      return 'Chapter $number';
    }
    if (config.chapterStyle == 'table') {
      return (row.querySelector('td')?.text ?? link.text)
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }
    final base = link.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final subtitle = row.querySelectorAll('.text-xs').firstWhere(
          (element) => element.localName != 'a',
          orElse: () => dom.Element.tag('span'),
        );
    final extra = subtitle.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return extra.isEmpty ? base : '$base - $extra';
  }

  String _chapterDate(dom.Element row) {
    if (config.chapterStyle != 'table') return '';
    final cells = row.querySelectorAll('td');
    return cells.length > 1 ? cells[1].text.trim() : '';
  }

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    try {
      final body = await grabText(config.mangaUrl(chapterId));
      if (body.isEmpty) return <String>[];
      return parsePageImages(body);
    } catch (_) {
      return <String>[];
    }
  }

  /// Public for fixture-backed parser tests.
  List<String> parsePageImages(String body) {
    if (body.trim().isEmpty) return <String>[];
    final document = parser.parse(body);
    final images = <dom.Element>[
      ...document.querySelectorAll('img.js-page'),
      ...document.querySelectorAll('img.pages__img'),
      if (config.pageStyle == 'lazy') ...document.querySelectorAll('img[data-src]'),
    ];
    final result = <String>[];
    final seen = <String>{};
    for (final image in images) {
      if (_insideNoscript(image)) continue;
      final src = (image.attributes['src'] ?? '').trim();
      final lazy = (image.attributes['data-src'] ?? '').trim();
      if (config.pageStyle == 'pages' && src.isNotEmpty) {
        final url = _absolute(src);
        if (url.isNotEmpty && seen.add(url)) result.add(url);
        continue;
      }
      if (config.pageStyle == 'lazy') {
        if (src.contains('lazy_placeholder') && lazy.isEmpty) continue;
      }
      final url = _absolute(lazy.isNotEmpty ? lazy : src);
      if (url.isNotEmpty && seen.add(url)) result.add(url);
    }
    return result;
  }

  bool _insideNoscript(dom.Element element) {
    var node = element.parent;
    while (node != null) {
      if (node.localName == 'noscript') return true;
      node = node.parent;
    }
    return false;
  }

  String _absolute(String url) {
    if (url.isEmpty || url.startsWith('data:')) return '';
    return Uri.parse(config.baseUrl).resolve(url).toString();
  }

  String _numberFrom(String title) =>
      _numberRegex.firstMatch(title)?.group(1) ?? '';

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
      // An unknown date is treated as unknown by the Updates feed.
    }
    return null;
  }
}
