import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import '../models/uzaymanga_site_config.dart';
import 'source_network.dart';
import 'webview_fetcher.dart';

/// One generic source for every UzayManga-themed Turkish site.
///
/// UzayManga sites share a SvelteKit structure:
/// - catalog: `/manga` (paged with `?page=N`), series links `/manga/<slug>`
/// - search: `/search?search=<q>` (paged)
/// - series: `/manga/<slug>` with chapter links `/<slug>/<n>-bolum-oku`
/// - reader: chapter page with absolute image URLs (CDN `/_manga/...` or
///   `/upload/...`)
///
/// Per-site differences are only origin/name/icon (config); no host checks.
class UzayMangaSource extends DioSource implements MangaSource {
  UzayMangaSource(this.config);

  final UzayMangaSiteConfig config;

  static final RegExp _chapterNum = RegExp(r'(\d+(?:[.,]\d+)?)');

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
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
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
    } catch (_) {}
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
    final body = await _fetchPage(config.listingUrl(page: page), expected: '/manga/');
    return parseListing(body);
  }

  Future<List<Manga>> getLatestUpdates({int page = 1}) async {
    if (page < 1) return <Manga>[];
    final body = await _fetchPage(config.listingUrl(page: page), expected: '/manga/');
    return parseListing(body);
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    final q = query.trim();
    if (q.isEmpty) return getLatestUpdates(page: page);
    if (page < 1) return <Manga>[];
    final body = await _fetchPage(config.searchUrl(q, page: page), expected: 'series-card');
    final results = parseListing(body);
    if (results.isNotEmpty) return results;
    // Some UzayManga deployments render search client-side; fall back to
    // filtering the catalog listing pages locally.
    final needle = q.toLowerCase();
    final seen = <String>{};
    final out = <Manga>[];
    for (var p = 1; p <= 3 && out.length < 30; p++) {
      final items = await getLatestUpdates(page: p);
      if (items.isEmpty) break;
      for (final m in items) {
        final hay = '${m.title} ${m.id}'.toLowerCase();
        if (!hay.contains(needle)) continue;
        if (seen.add(m.id)) out.add(m);
      }
      if (items.length < 10) break;
    }
    return out;
  }

  List<Manga> parseListing(String body) {
    if (body.isEmpty) return <Manga>[];
    final document = parser.parse(body);
    final seen = <String>{};
    final out = <Manga>[];

    for (final a in document.querySelectorAll('a[href*="/manga/"]')) {
      final href = (a.attributes['href'] ?? '').trim();
      final abs = config.absoluteUrl(href);
      final uri = Uri.tryParse(abs);
      if (uri == null) continue;
      final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      final mi = segs.indexOf('manga');
      // only series links (/manga/<slug>), not chapter links (...-bolum-oku)
      if (mi < 0 || mi + 1 >= segs.length) continue;
      if (mi + 2 < segs.length) continue;
      final slug = segs[mi + 1];
      if (slug.isEmpty || slug == 'search') continue;
      if (!seen.add(slug)) continue;

      final title = _clean(a.querySelector('h3, h2, .title')?.text ?? a.text);
      final img = a.querySelector('img') ?? a.parent?.querySelector('img');
      final cover = _imgSrc(img);
      // Skip nav/logo links that happen to point at /manga
      if (title.isEmpty && cover.isEmpty) {
        seen.remove(slug);
        continue;
      }
      out.add(Manga(
        id: slug,
        title: title.isEmpty ? _titleFromSlug(slug) : title,
        coverUrl: config.absoluteUrl(cover),
        sourceId: id,
      ));
    }
    return out;
  }

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    final body = await _fetchPage(config.seriesUrl(mangaId), expected: '/manga/');
    if (body.isEmpty) return null;
    return parseDetails(body, mangaId);
  }

  MangaDetails? parseDetails(String body, String mangaId) {
    final document = parser.parse(body);
    final slug = UzayMangaSiteConfig.normalizeMangaId(mangaId);
    final title = _clean(document.querySelector('h1')?.text ?? '');
    final desc = _clean(document.querySelector('meta[name="description"]')?.attributes['content'] ?? 
        document.querySelector('.description, .summary, [class*="description"]')?.text ?? '');
    final cover = _imgSrc(document.querySelector('img[src*="/upload/thumbnail/"], img[src*="/upload/images/"]'));

    // genres/tags
    final tags = <String>[];
    final seen = <String>{};
    for (final a in document.querySelectorAll('a[href*="/tur/"], a[href*="/genre/"], a[href*="/kategori/"]')) {
      final t = _clean(a.text);
      if (t.isEmpty) continue;
      final k = t.toLowerCase();
      if (seen.add(k)) tags.add(t);
    }

    return MangaDetails(
      id: slug,
      title: title.isEmpty ? _titleFromSlug(slug) : title,
      coverUrl: config.absoluteUrl(cover),
      description: desc,
      tags: tags,
      sourceId: id,
      language: config.langCode,
      publicUrl: config.seriesUrl(slug),
    );
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    final body = await _fetchPage(config.seriesUrl(mangaId), expected: '/manga/');
    return parseChapters(body, mangaId);
  }

  List<Chapter> parseChapters(String body, String mangaId) {
    if (body.isEmpty) return <Chapter>[];
    final document = parser.parse(body);
    final slug = UzayMangaSiteConfig.normalizeMangaId(mangaId);
    final seen = <String>{};
    final out = <Chapter>[];

    for (final a in document.querySelectorAll('a[href*="/manga/"]')) {
      final href = (a.attributes['href'] ?? '').trim();
      final abs = config.absoluteUrl(href);
      final uri = Uri.tryParse(abs);
      if (uri == null) continue;
      final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      final mi = segs.indexOf('manga');
      if (mi < 0 || mi + 2 >= segs.length) continue;
      if (segs[mi + 1] != slug) continue;
      final chapterSlug = segs[mi + 2];
      if (!chapterSlug.contains('bolum')) continue;
      final id = '$slug/$chapterSlug';
      if (!seen.add(id)) continue;

      final rawTitle = _clean(a.text);
      final numMatch = _chapterNum.firstMatch(chapterSlug) ?? _chapterNum.firstMatch(rawTitle);
      final num = numMatch == null ? 0.0 : double.tryParse(numMatch.group(1)!.replaceAll(',', '.')) ?? 0.0;
      final title = rawTitle.isEmpty ? _titleFromSlug(chapterSlug) : rawTitle;
      out.add(Chapter(
        id: id,
        title: title,
        chapterNumber: num == 0.0 ? (out.length + 1).toString() : (num == num.roundToDouble() ? num.toInt().toString() : num.toString()),
        url: abs,
      ));
    }
    return out;
  }

  @override
  Future<int> getTotalChapters(String mangaId) async => (await getChapters(mangaId)).length;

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
    return getLatestUpdates(page: page);
  }

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    final url = config.chapterUrl(chapterId);
    final body = await _fetchPage(url, expected: '/_manga/');
    final pages = parsePageUrls(body);
    if (pages.isNotEmpty) return pages;
    // Some deployments render chapter images client-side; retry with browser.
    try {
      final rendered = await WebViewFetcher.instance.render(
        url,
        sourceId: id,
        expected: '/_manga/',
        timeout: const Duration(seconds: 30),
        priority: true,
      );
      final renderedPages = parsePageUrls(rendered);
      if (renderedPages.isNotEmpty) return renderedPages;
    } catch (_) {}
    // Last resort: accept any /upload/ images from the static body.
    return _parseLoosePageUrls(body);
  }

  List<String> _parseLoosePageUrls(String body) {
    if (body.isEmpty) return <String>[];
    final re = RegExp(r'''https?://[^\s"'<>]+/upload/[^\s"'<>]+\.(?:avif|webp|jpe?g|png)''');
    final out = <String>[];
    final seen = <String>{};
    for (final m in re.allMatches(body)) {
      final url = (m.group(0) ?? '').replaceAll('\\/', '/').trim();
      if (url.isEmpty) continue;
      final u = url.toLowerCase();
      if (u.contains('logo') || u.contains('favicon') || u.contains('icon') || u.contains('avatar')) continue;
      if (seen.add(url)) out.add(url);
    }
    return out;
  }

  List<String> parsePageUrls(String body) {
    if (body.isEmpty) return <String>[];
    final document = parser.parse(body);
    final out = <String>[];
    final seen = <String>{};

    bool accept(String url) {
      final u = url.toLowerCase();
      if (u.isEmpty) return false;
      // Reader pages use CDN `/_manga/` or site `/upload/series|manga/` images.
      // Some deployments expose chapter images only as generic `/upload/...` paths.
      final isReaderPath = u.contains('/_manga/') || u.contains('/upload/series/') || u.contains('/upload/manga/');
      final isUploadImage = u.contains('/upload/') && (u.contains('.avif') || u.contains('.webp') || u.contains('.jpg') || u.contains('.jpeg') || u.contains('.png'));
      if (!isReaderPath && !isUploadImage) return false;
      // Exclude obvious non-page assets.
      if (u.contains('logo') || u.contains('favicon') || u.contains('icon') || u.contains('avatar') || u.contains('thumbnail')) return false;
      return u.contains('.avif') || u.contains('.webp') || u.contains('.jpg') || u.contains('.jpeg') || u.contains('.png');
    }

    for (final img in document.querySelectorAll('img[src], img[data-src], img[data-lazy-src]')) {
      final src = (img.attributes['data-src'] ?? img.attributes['data-lazy-src'] ?? img.attributes['src'] ?? '').trim();
      if (src.isEmpty) continue;
      final abs = config.absoluteUrl(src);
      if (!accept(abs)) continue;
      if (seen.add(abs)) out.add(abs);
    }

    // Fallback: scan raw html for image urls (some pages render via JS/hydration payloads).
    if (out.isEmpty) {
      final re = RegExp(r'''https?://[^\s"'<>]+(?:/_manga/|/upload/)[^\s"'<>]+\.(?:avif|webp|jpe?g|png)''');
      for (final m in re.allMatches(body)) {
        final url = (m.group(0) ?? '').replaceAll('\\/', '/');
        if (url.isEmpty || !accept(url)) continue;
        if (seen.add(url)) out.add(url);
      }
    }
    return out;
  }

  static String _titleFromSlug(String slug) {
    final s = slug.replaceAll(RegExp(r'-bolum-oku$'), '').replaceAll('-', ' ').trim();
    if (s.isEmpty) return 'Manga';
    return s.split(' ').where((p) => p.isNotEmpty).map((p) => p[0].toUpperCase() + p.substring(1)).join(' ');
  }

  static String _clean(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _imgSrc(dynamic img) {
    if (img == null) return '';
    final attrs = img.attributes;
    final direct = (attrs['data-src'] ?? attrs['data-lazy-src'] ?? attrs['src'] ?? '').trim();
    if (direct.isNotEmpty && !direct.startsWith('data:')) return direct;
    final srcset = (attrs['srcset'] ?? '').trim();
    if (srcset.isEmpty) return '';
    // take last/largest
    String best = '';
    for (final part in srcset.split(',')) {
      final p = part.trim();
      if (p.isEmpty) continue;
      final url = p.split(RegExp(r'\s+')).first.trim();
      if (url.isNotEmpty && !url.startsWith('data:')) best = url;
    }
    return best;
  }
}
