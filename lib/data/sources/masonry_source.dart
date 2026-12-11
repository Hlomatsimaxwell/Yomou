import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import '../models/masonry_site_config.dart';
import 'source_network.dart';
import 'webview_fetcher.dart';

/// One generic source for every Masonry-themed gallery site.
///
/// Masonry sites (Elite Babes / FTV Hunter / Metart Hunter family) share the
/// same WordPress theme markup:
/// - listing cards: `ul.list-gallery > li > figure > a` with `img[src/srcset]`
/// - search: `/search/photos/<query>/` (and paged variants)
/// - detail/gallery page: `ul.list-gallery.static a[data-fancybox][href]` for
///   full-size images, plus tag links and a short description
///
/// Each gallery is modeled as a single-chapter manga whose pages are the
/// gallery images. Per-site differences are origin/name/icon only (config).
class MasonrySource extends DioSource implements MangaSource {
  MasonrySource(this.config);

  final MasonrySiteConfig config;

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
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      };

  Future<String> _fetchPage(String url, {String? expected}) async {
    try {
      final body = await grabText(url);
      if (body.isNotEmpty && (expected == null || body.contains(expected))) {
        return body;
      }
      if (body.isNotEmpty && expected == null) return body;
    } catch (_) {
      // fall through to browser
    }
    try {
      final rendered = await WebViewFetcher.instance.render(
        url,
        sourceId: id,
        expected: expected,
        timeout: const Duration(seconds: 30),
        priority: true,
      );
      if (expected == null || rendered.contains(expected) || rendered.isNotEmpty) {
        return rendered;
      }
    } catch (_) {}
    return '';
  }

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    if (page < 1) return <Manga>[];
    final url = config.listingUrl(sort: 'popular', page: page);
    final body = await _fetchPage(url, expected: 'list-gallery');
    return parseListing(body);
  }

  Future<List<Manga>> getLatestUpdates({int page = 1}) async {
    if (page < 1) return <Manga>[];
    final url = config.listingUrl(sort: 'newest', page: page);
    final body = await _fetchPage(url, expected: 'list-gallery');
    return parseListing(body);
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    final q = query.trim();
    if (q.isEmpty) return getLatestUpdates(page: page);
    if (page < 1) return <Manga>[];
    final url = config.searchUrl(q, page: page);
    final body = await _fetchPage(url, expected: 'list-gallery');
    return parseListing(body);
  }

  List<Manga> parseListing(String body) {
    if (body.isEmpty) return <Manga>[];
    final document = parser.parse(body);
    final seen = <String>{};
    final out = <Manga>[];

    for (final li in document.querySelectorAll('ul.list-gallery > li')) {
      final anchor = li.querySelector('figure > a[href], a[href]');
      if (anchor == null) continue;
      final href = (anchor.attributes['href'] ?? '').trim();
      final abs = config.absoluteUrl(href);
      if (abs.isEmpty) continue;
      // skip non-gallery links (random/sort/model links can appear elsewhere)
      final uri = Uri.tryParse(abs);
      if (uri == null) continue;
      final host = uri.host;
      final baseHost = Uri.tryParse(config.baseUrl)?.host ?? '';
      if (baseHost.isNotEmpty && host.isNotEmpty && host != baseHost && !host.endsWith('.$baseHost')) {
        continue;
      }
      final path = uri.path;
      if (path.isEmpty || path == '/' || path.startsWith('/sort/') || path.startsWith('/search/') || path.startsWith('/tag/') || path.startsWith('/model/') || path.startsWith('/page/')) {
        continue;
      }
      final title = _clean(anchor.attributes['title'] ?? anchor.text);
      final img = anchor.querySelector('img');
      final cover = _imgSrc(img);
      if (title.isEmpty && cover.isEmpty) continue;
      final mangaId = MasonrySiteConfig.normalizeMangaId(abs);
      if (!seen.add(mangaId)) continue;
      out.add(Manga(id: mangaId, title: title.isEmpty ? _titleFromPath(path) : title, coverUrl: cover, sourceId: id));
    }

    return out;
  }

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    final url = config.pageUrl(mangaId);
    final body = await _fetchPage(url, expected: 'list-gallery');
    if (body.isEmpty) return null;
    return parseDetails(body, mangaId);
  }

  MangaDetails? parseDetails(String body, String mangaId) {
    final document = parser.parse(body);
    final title = _clean(document.querySelector('h1')?.text ?? document.querySelector('title')?.text ?? '');
    final desc = _clean(document.querySelector('#content > p')?.text ?? '');
    final cover = _firstGalleryImage(document) ?? '';

    final tags = <String>[];
    final seenTags = <String>{};
    for (final a in document.querySelectorAll('#content a[href*="/tag/"], #content a.visible-tag, #content a.hidden-tag')) {
      final t = _clean(a.text);
      if (t.isEmpty) continue;
      final key = t.toLowerCase();
      if (seenTags.add(key)) tags.add(t);
    }

    final author = _clean(document.querySelector('#content a[href*="/model/"]')?.text ?? '');

    return MangaDetails(
      id: mangaId,
      title: title.isEmpty ? _titleFromPath(Uri.tryParse(config.pageUrl(mangaId))?.path ?? mangaId) : title,
      coverUrl: cover,
      description: desc,
      author: author,
      tags: tags,
      sourceId: id,
      language: config.langCode,
      publicUrl: config.pageUrl(mangaId),
    );
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    final url = config.pageUrl(mangaId);
    // One gallery = one chapter containing all images.
    return [
      Chapter(
        id: MasonrySiteConfig.normalizeMangaId(url),
        title: 'Gallery',
        chapterNumber: '1',
        url: url,
      ),
    ];
  }

  @override
  Future<int> getTotalChapters(String mangaId) async => 1;

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    final url = config.pageUrl(chapterId);
    final body = await _fetchPage(url, expected: 'list-gallery');
    return parsePageUrls(body);
  }

  @override
  Future<(String, DateTime)?> getLatestChapter(String mangaId) async => null;

  @override
  Future<List<String>> getAvailableTags() async => <String>[];

  @override
  Future<List<Manga>> searchMangaByTags(List<String> tags, {int page = 1}) async {
    final q = tags.where((t) => t.trim().isNotEmpty).join(' ').trim();
    if (q.isEmpty) return getLatestUpdates(page: page);
    return searchByTitle(q, page: page);
  }

  @override
  Future<List<Manga>> searchWithFilter(MangaFilter filter, {int page = 1}) async {
    if (filter.genres.isNotEmpty) return searchMangaByTags(filter.genres, page: page);
    if (filter.sort == 'popularity') return getPopularManga(page: page);
    return getLatestUpdates(page: page);
  }

  List<String> parsePageUrls(String body) {
    if (body.isEmpty) return <String>[];
    final document = parser.parse(body);
    final out = <String>[];
    final seen = <String>{};

    // Preferred: fancybox full-size links.
    for (final a in document.querySelectorAll('ul.list-gallery a[href]')) {
      final href = (a.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final abs = config.absoluteUrl(href);
      if (abs.isEmpty) continue;
      // only image-like URLs
      if (!_looksLikeImage(abs) && a.attributes['data-fancybox'] == null) continue;
      if (seen.add(abs)) out.add(abs);
    }

    // Fallback: images themselves.
    if (out.isEmpty) {
      for (final img in document.querySelectorAll('ul.list-gallery img[src], ul.list-gallery img[data-src]')) {
        final src = _imgSrc(img);
        if (src.isEmpty || !_looksLikeImage(src)) continue;
        final abs = config.absoluteUrl(src);
        if (seen.add(abs)) out.add(abs);
      }
    }
    return out;
  }

  String? _firstGalleryImage(dynamic document) {
    final a = document.querySelector('ul.list-gallery a[href]');
    if (a != null) {
      final href = (a.attributes['href'] ?? '').trim();
      if (href.isNotEmpty) return config.absoluteUrl(href);
    }
    final img = document.querySelector('ul.list-gallery img[src], ul.list-gallery img[data-src]');
    return _imgSrc(img);
  }

  static bool _looksLikeImage(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.jpg') || lower.contains('.jpeg') || lower.contains('.png') || lower.contains('.webp');
  }

  static String _titleFromPath(String path) {
    var slug = path.split('/').where((s) => s.isNotEmpty).last;
    slug = slug.replaceAll(RegExp(r'-\d+$'), '').replaceAll('-', ' ').trim();
    if (slug.isEmpty) return 'Gallery';
    return slug.split(' ').where((p) => p.isNotEmpty).map((p) => p[0].toUpperCase() + p.substring(1)).join(' ');
  }

  static String _clean(String text) {
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _imgSrc(dynamic img) {
    if (img == null) return '';
    final attrs = img.attributes;
    final srcset = (attrs['data-srcset'] ?? attrs['srcset'] ?? '').trim();
    if (srcset.isNotEmpty) {
      String bestUrl = '';
      int bestW = -1;
      for (final part in srcset.split(',')) {
        final p = part.trim();
        if (p.isEmpty) continue;
        final bits = p.split(RegExp(r'\s+'));
        final url = bits.first.trim();
        if (url.isEmpty || url.startsWith('data:')) continue;
        int w = 0;
        if (bits.length > 1) {
          w = int.tryParse(bits[1].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        }
        if (w >= bestW) {
          bestW = w;
          bestUrl = url;
        }
      }
      if (bestUrl.isNotEmpty) return bestUrl;
    }
    final direct = (attrs['data-src'] ?? attrs['data-lazy-src'] ?? attrs['src'] ?? '').trim();
    if (direct.isNotEmpty && !direct.startsWith('data:')) return direct;
    return '';
  }
}
