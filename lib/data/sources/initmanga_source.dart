import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/initmanga_site_config.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import 'captcha_gate.dart';
import 'date_parse.dart';
import 'initmanga_crypto.dart';
import 'source_network.dart';
import 'webview_fetcher.dart';

/// One generic source for every InitManga-themed WordPress site.
///
/// InitManga sites expose a standard WP manga structure:
/// - listing/search: `/?s=<q>&post_type=wp-manga` (HTML cards)
/// - series: `/manga/<slug>/` with JSON-LD + chapter links
/// - chapter reader: `/manga/<slug>/<chapter>/` with an encrypted image payload
///   (`InitMangaEncryptedChapter`) decrypted client-side from
///   `InitMangaData.decryption_key`.
///
/// Per-site differences are only origin/language/branding, carried by
/// [InitmangaSiteConfig]; there are no host checks here.
class InitmangaSource extends DioSource implements MangaSource {
  InitmangaSource(this.config);

  final InitmangaSiteConfig config;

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
  String websiteMangaUrl(String mangaId) => config.seriesUrl(mangaId);

  @override
  Map<String, String>? get headers => {
    'User-Agent':
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) '
        'Chrome/126.0.0.0 Safari/537.36',
    'Referer': '${config.baseUrl}/',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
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

  /// Fetches HTML. Several InitManga sites sit behind Cloudflare and return a
  /// 403 challenge to plain HTTP; on challenge/empty/missing-expected we fall
  /// back to the hidden WebView (which reuses browser UA + clearance cookie).
  Future<String> _fetchPage(String url, {String? expected}) async {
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
      if (_looksLikeChallenge(rendered)) {
        throw CaptchaRequiredException(sourceId: id, challengeUrl: url);
      }
      if (expected != null && !rendered.contains(expected)) {
        rendered = await renderWithBrowser(
          url,
          expected: expected,
          timeout: const Duration(seconds: 45),
        );
      }
      if (_looksLikeChallenge(rendered)) {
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

  static bool _looksLikeChallenge(String body) {
    return body.contains('<title>Attention Required! | Cloudflare</title>') ||
        body.contains('cf-browser-verification') ||
        body.contains('_cf_chl_opt');
  }

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    if (page < 1) return <Manga>[];
    try {
      final url = config.listingUrl(page: page);
      final body = await _fetchPage(url, expected: '/manga/');
      return parseListing(body);
    } catch (_) {
      return <Manga>[];
    }
  }

  Future<List<Manga>> getLatestUpdates({int page = 1}) => getPopularManga(
    page: page,
  );

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return getPopularManga(page: page);
    if (page < 1) return <Manga>[];
    try {
      final url = config.listingUrl(query: trimmed, page: page);
      final body = await _fetchPage(url, expected: '/manga/');
      return parseListing(body);
    } catch (_) {
      return <Manga>[];
    }
  }

  List<Manga> parseListing(String body) {
    final document = parser.parse(body);
    final seen = <String>{};
    final out = <Manga>[];

    // Primary: article cards (search/listing pages).
    for (final article in document.querySelectorAll('article')) {
      final anchor = article.querySelector('h2 a[href*="/manga/"], h3 a[href*="/manga/"]') ??
          article.querySelector('a.uk-link-heading[href*="/manga/"]') ??
          article.querySelector('a[href*="/manga/"]');
      if (anchor == null) continue;
      final manga = _mangaFromAnchor(
        anchor,
        cover: article.querySelector('img[src], img[data-src]'),
      );
      if (manga == null || !seen.add(manga.id)) continue;
      out.add(manga);
    }

    // Fallback: any manga link with a nearby image/text (some templates differ).
    if (out.isEmpty) {
      for (final a in document.querySelectorAll('a[href*="/manga/"]')) {
        final manga = _mangaFromAnchor(a);
        if (manga == null || !seen.add(manga.id)) continue;
        out.add(manga);
      }
    }
    return out;
  }

  Manga? _mangaFromAnchor(dynamic anchor, {dynamic cover}) {
    final href = (anchor.attributes['href'] ?? '').trim();
    final slug = InitmangaSiteConfig.normalizeMangaId(href);
    if (slug.isEmpty || slug == 'manga') return null;
    // Skip chapter links (have an extra segment after the series slug).
    final uri = Uri.tryParse(href);
    if (uri != null) {
      final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      final mi = segs.indexOf('manga');
      if (mi >= 0 && mi + 2 < segs.length) {
        // /manga/<series>/<chapter> => chapter link, not a series card.
        return null;
      }
    }
    final title = _clean(anchor.text);
    if (title.isEmpty) return null;
    final img = cover ?? anchor.querySelector('img[src], img[data-src]');
    final coverUrl = _imgSrc(img) ?? '';
    return Manga(
      id: slug,
      title: title,
      coverUrl: coverUrl,
      sourceId: id,
    );
  }

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    final url = config.seriesUrl(mangaId);
    final body = await _fetchPage(url, expected: '/manga/');
    return parseDetails(body, mangaId);
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    final url = config.seriesUrl(mangaId);
    final body = await _fetchPage(url, expected: '/manga/');
    return parseChapters(body, mangaId);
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

  MangaDetails parseDetails(String body, String mangaId) {
    final document = parser.parse(body);
    final slug = InitmangaSiteConfig.normalizeMangaId(mangaId);

    final ogTitle = _meta(document, 'property', 'og:title');
    final h1 = _clean(document.querySelector('h1')?.text);
    final title = (ogTitle != null && ogTitle.isNotEmpty)
        ? ogTitle
        : (h1.isNotEmpty ? h1 : slug);
    final cover =
        _meta(document, 'property', 'og:image') ??
        _imgSrc(document.querySelector('.wp-post-image, .summary_image img, img[itemprop="image"]')) ??
        '';

    final description = _clean(
      document.querySelector('.description, .entry-content, .summary__content, [itemprop="description"]')?.text ??
          _meta(document, 'property', 'og:description') ??
          '',
    );

    final genres = <String>{};
    for (final a in document.querySelectorAll('a[rel="tag"], .genres a, .genre a, a[href*="/genre/"]')) {
      final t = _clean(a.text);
      if (t.isNotEmpty) genres.add(t);
    }
    // JSON-LD genres fallback.
    final ldGenres = _jsonLdStringList(body, 'genre');
    genres.addAll(ldGenres);

    final status = _parseStatus(_pageTextStatus(document));

    final chapters = parseChapters(body, mangaId);

    return MangaDetails(
      id: slug,
      title: title,
      coverUrl: config.absoluteUrl(cover),
      sourceId: id,
      description: description,
      status: status,
      tags: genres.toList(),
      totalChapters: chapters.length,
      language: config.langCode,
      publicUrl: config.seriesUrl(slug),
    );
  }

  List<Chapter> parseChapters(String body, String mangaId) {
    final document = parser.parse(body);
    final slug = InitmangaSiteConfig.normalizeMangaId(mangaId);
    final seen = <String>{};
    final out = <Chapter>[];

    // Collect chapter links from the series page.
    final anchors = document.querySelectorAll('a[href*="/manga/"]');
    for (final a in anchors) {
      final href = (a.attributes['href'] ?? '').trim();
      final abs = config.absoluteUrl(href);
      final uri = Uri.tryParse(abs);
      if (uri == null) continue;
      final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      final mi = segs.indexOf('manga');
      if (mi < 0 || mi + 2 >= segs.length) continue;
      final series = segs[mi + 1];
      if (series != slug) continue;
      final chapterSlug = segs[mi + 2];
      // Skip obvious non-chapter subpaths.
      if (chapterSlug == 'ajax') continue;
      final id = '$series/$chapterSlug';
      if (!seen.add(id)) continue;

      final rawTitle = _clean(a.text);
      final title = rawTitle.isEmpty ? _titleFromSlug(chapterSlug) : rawTitle;
      final number = _parseChapterNumber(chapterSlug, rawTitle);

      // date: look near the anchor
      String dateStr = '';
      final parent = a.parent;
      final container = a.parent?.parent;
      final dateNode = parent?.querySelector('time, .chapter-release-date, .date, span') ??
          container?.querySelector('time, .chapter-release-date, .date');
      if (dateNode != null) {
        final dt = (dateNode.attributes['datetime'] ?? '').trim();
        dateStr = dt.isNotEmpty ? dt : _clean(dateNode.text);
      }
      // also try sibling text
      if (dateStr.isEmpty) dateStr = _clean(parent?.text);
      DateTime? date;
      final dt = DateTime.tryParse(dateStr);
      if (dt != null) {
        date = dt;
      } else if (dateStr.isNotEmpty) {
        date = parseHumanChapterDate(dateStr);
      }

      out.add(Chapter(
        id: id,
        title: title,
        chapterNumber: _formatChapterNumber(number) ?? _chapterNumberFromSlug(chapterSlug),
        releaseDate: date?.toIso8601String(),
        url: abs,
      ));
    }

    // JSON-LD hasPart fallback (some pages). 
    if (out.isEmpty) {
      final re = RegExp(
        r'"url"\s*:\s*"(https?://[^"]+/manga/[^"]+/[^"]+/)"[^}]*?"name"\s*:\s*"([^"]+)"',
      );
      for (final m in re.allMatches(body)) {
        final abs = m.group(1)!;
        final name = m.group(2) ?? '';
        final id = InitmangaSiteConfig.chapterIdFromUrl(abs);
        if (!seen.add(id)) continue;
        final chapterSlug = id.split('/').last;
        final number = _parseChapterNumber(chapterSlug, name);
        out.add(Chapter(
          id: id,
          title: name.isNotEmpty ? name : _titleFromSlug(chapterSlug),
          chapterNumber: _formatChapterNumber(number) ?? _chapterNumberFromSlug(chapterSlug),
          url: abs,
        ));
      }
    }

    // Sort descending by number, stable-ish.
    out.sort((a, b) {
      final an = double.tryParse(a.chapterNumber) ?? -1;
      final bn = double.tryParse(b.chapterNumber) ?? -1;
      final cmp = bn.compareTo(an);
      if (cmp != 0) return cmp;
      return b.id.compareTo(a.id);
    });
    return out;
  }

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    final url = _chapterUrl(chapterId);
    final body = await _fetchPage(url, expected: 'chapter-content');
    return parsePageUrls(body);
  }

  Future<List<String>> parsePageUrls(String body) async {
    // Encrypted payload path (InitManga reader).
    final decrypted = InitmangaCrypto.decryptChapterHtml(body);
    final html = decrypted ?? body;
    final document = parser.parse(html);
    final urls = <String>[];
    final seen = <String>{};

    void add(String? raw) {
      if (raw == null) return;
      final v = raw.trim();
      if (v.isEmpty) return;
      if (v.startsWith('data:')) return;
      final abs = config.absoluteUrl(v);
      if (abs.isEmpty) return;
      if (seen.add(abs)) urls.add(abs);
    }

    final containers = [
      ...document.querySelectorAll('#chapter-content img'),
      ...document.querySelectorAll('.reading-content img, .chapter-content img, .entry-content img'),
    ];
    for (final img in containers) {
      add(img.attributes['data-src'] ??
          img.attributes['data-lazy-src'] ??
          img.attributes['data-original'] ??
          img.attributes['src']);
    }

    // Fallback: any img that looks like an uploaded chapter image.
    if (urls.isEmpty) {
      for (final img in document.querySelectorAll('img')) {
        final src = (img.attributes['data-src'] ??
                img.attributes['data-lazy-src'] ??
                img.attributes['src'] ??
                '')
            .trim();
        if (src.contains('/wp-content/uploads/') && !src.contains('logo')) {
          add(src);
        }
      }
    }

    // If we got nothing and the page was locked, surface empty (caller shows
    // no pages) rather than throwing a misleading parse error.
    if (urls.isEmpty && body.contains('lock-card')) {
      return <String>[];
    }

    // If the page looked like a CF challenge, signal via exception so the
    // WebView fallback can kick in at a higher level.
    if (urls.isEmpty && _looksLikeChallenge(body)) {
      throw CaptchaRequiredException(sourceId: id, challengeUrl: baseUrl);
    }

    return urls;
  }

  @override
  Future<List<Manga>> searchWithFilter(
    MangaFilter filter, {
    int page = 1,
  }) async {
    // InitManga WP search doesn't expose the Kotatsu filter set; fall back to
    // listing. This keeps behavior honest.
    return getPopularManga(page: page);
  }

  @override
  Future<List<Manga>> searchMangaByTags(List<String> tags, {int page = 1}) async {
    // No tag endpoint exposed; return empty so callers can fall back.
    return <Manga>[];
  }

  @override
  Future<List<String>> getAvailableTags() async => <String>[];

  String _chapterUrl(String chapterId) {
    final v = chapterId.trim();
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    final clean = v.replaceAll(RegExp(r'^/+|/+$'), '');
    // stored as "series/chapter"
    return '${config.baseUrl.replaceAll(RegExp(r'/+$'), '')}/manga/$clean/';
  }

  static String? _meta(dynamic document, String attr, String value) {
    final el = document.querySelector('meta[$attr="$value"]');
    final content = (el?.attributes['content'] ?? '').trim();
    return content.isEmpty ? null : content;
  }

  static String? _imgSrc(dynamic img) {
    if (img == null) return null;
    final attrs = img.attributes;
    final v = (attrs['data-src'] ??
            attrs['data-lazy-src'] ??
            attrs['data-original'] ??
            attrs['src'] ??
            '')
        .trim();
    return v.isEmpty ? null : v;
  }

  static String _clean(String? s) {
    if (s == null) return '';
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _titleFromSlug(String slug) {
    final s = slug.replaceAll('-', ' ').trim();
    if (s.isEmpty) return slug;
    return s.split(' ').map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
  }

  static String _chapterNumberFromSlug(String slug) {
    final n = _parseChapterNumber(slug, slug);
    return _formatChapterNumber(n) ?? '';
  }

  static String? _formatChapterNumber(double? n) {
    if (n == null) return null;
    if (n == n.truncateToDouble()) return n.toInt().toString();
    var s = n.toString();
    s = s.replaceAll(RegExp(r'0+$'), '');
    s = s.replaceAll(RegExp(r'\.$'), '');
    return s;
  }

  static double? _parseChapterNumber(String chapterSlug, String title) {
    for (final source in [chapterSlug, title]) {
      final m = _chapterNumber.firstMatch(source.replaceAll('_', '.'));
      if (m != null) {
        final v = double.tryParse(m.group(1)!.replaceAll(',', '.'));
        if (v != null) return v;
      }
    }
    return null;
  }

  static String _pageTextStatus(dynamic document) {
    // look for "Status" label value
    final items = document.querySelectorAll('.imptdt i, .imptdt, .fmed, .tsinfo .imptdt, .post-content_item');
    for (final el in items) {
      final t = _clean(el.text).toLowerCase();
      if (t.contains('status')) return t;
    }
    // fallback: whole page text is noisy but cheap
    return _clean(document.body?.text).toLowerCase();
  }

  static String _parseStatus(String text) {
    final t = text.toLowerCase();
    if (t.contains('ongoing') || t.contains('devam') || t.contains('güncel') || t.contains('updating')) {
      return 'ongoing';
    }
    if (t.contains('completed') || t.contains('tamamland') || t.contains('bitti') || t.contains('complete')) {
      return 'completed';
    }
    if (t.contains('hiatus') || t.contains('ara')) return 'hiatus';
    if (t.contains('cancel') || t.contains('bırak') || t.contains('drop')) return 'cancelled';
    return 'unknown';
  }

  static List<String> _jsonLdStringList(String body, String key) {
    final out = <String>[];
    final re = RegExp('"$key"\\s*:\\s*\\[(.*?)\\]', dotAll: true);
    final m = re.firstMatch(body);
    if (m == null) {
      // maybe single string
      final single = RegExp('"$key"\\s*:\\s*"([^"]+)"').firstMatch(body);
      if (single != null) out.add(single.group(1)!);
      return out;
    }
    final inner = m.group(1)!;
    for (final sm in RegExp(r'"([^"]+)"').allMatches(inner)) {
      final v = sm.group(1)!.trim();
      if (v.isNotEmpty) out.add(v);
    }
    return out;
  }
}
