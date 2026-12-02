import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/galleryadults_site_config.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import 'captcha_gate.dart';
import 'source_network.dart';
import 'webview_fetcher.dart';

/// One generic source for every GalleryAdults-themed site.
///
/// Upstream GalleryAdults is a multisrc base with per-engine overrides. The
/// bundled engines share the same gallery shape but differ in selectors, search
/// URL shape, and page extraction. [GalleryAdultsSiteConfig.engine] selects the
/// behavior variant so this parser has no host checks.
class GalleryAdultsSource extends DioSource implements MangaSource {
  GalleryAdultsSource(this.config);

  final GalleryAdultsSiteConfig config;

  static final RegExp _spaceNotAfterComma = RegExp(r'(?<!,)\s+');
  static final RegExp _relativeDate = RegExp(r'\d*[^0-9]*(\d+)');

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

  Future<String> renderWithBrowser(
    String url, {
    String? expected,
    Duration? timeout,
  }) =>
      WebViewFetcher.instance.render(
        url,
        sourceId: id,
        expected: expected,
        timeout: timeout ?? const Duration(seconds: 30),
        priority: true,
      );

  Future<String> _fetch(String url, {String? expected}) async {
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
      if (_isCloudflare(rendered)) {
        throw CaptchaRequiredException(sourceId: id, challengeUrl: url);
      }
      if (expected != null && !rendered.contains(expected)) {
        rendered = await renderWithBrowser(
          url,
          expected: expected,
          timeout: const Duration(seconds: 45),
        );
      }
      if (_isCloudflare(rendered)) {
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

  bool _isCloudflare(String body) =>
      body.contains('<title>Attention Required! | Cloudflare</title>') ||
      body.contains('cf-browser-verification');

  String _addPage(String url, int page) {
    if (page <= 1) return url;
    final uri = Uri.parse(url);
    final params = Map<String, String>.from(uri.queryParameters);
    if (params.containsKey('page')) {
      params['page'] = '$page';
    } else {
      return uri.replace(queryParameters: {...params, 'page': '$page'}).toString();
    }
    return uri.replace(queryParameters: params).toString();
  }

  String _langSlug() {
    if (config.langCode == 'all') return '';
    return switch (config.langCode) {
      'en' => 'english',
      'ja' => 'japanese',
      'zh' => 'chinese',
      'ko' => 'korean',
      'es' => 'spanish',
      'fr' => 'french',
      'de' => 'german',
      'ru' => 'russian',
      _ => config.langCode,
    };
  }

  String get _popularUrl {
    final lang = _langSlug();
    if (config.engine == 'nhentaixxx') {
      if (config.langCode == 'all') {
        return '${config.baseUrl}/search/?key=&pp=1';
      }
      final base = '${config.baseUrl}/';
      return lang.isEmpty ? '${base}popular' : '${base}language/$lang/popular';
    }
    if (config.engine == 'hentaiera' && config.langCode == 'all') {
      return '${config.baseUrl}/search/?pp=1';
    }
    if (config.engine == 'hentairox' && config.langCode == 'all') {
      return '${config.baseUrl}/search/?sort=popular';
    }
    if (lang.isNotEmpty) return '${config.baseUrl}/language/$lang/popular';
    return '${config.baseUrl}/popular';
  }

  String get _latestUrl {
    final lang = _langSlug();
    if (config.engine == 'nhentaixxx') {
      if (config.langCode == 'all') {
        return '${config.baseUrl}/search/?key=&lt=1';
      }
      final base = '${config.baseUrl}/';
      return lang.isEmpty ? base : '${base}language/$lang';
    }
    if (config.engine == 'hentaiera' && config.langCode == 'all') {
      return '${config.baseUrl}/search/?lt=1';
    }
    if (config.engine == 'hentairox' && config.langCode == 'all') {
      return '${config.baseUrl}/search/';
    }
    if (lang.isNotEmpty) return '${config.baseUrl}/language/$lang';
    return '${config.baseUrl}/';
  }

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    try {
      final url = _addPage(_popularUrl, page);
      final body = await _fetch(url, expected: _listingMarker);
      return parseListing(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  Future<List<Manga>> getLatestUpdates({int page = 1}) async {
    try {
      final url = _addPage(_latestUrl, page);
      final body = await _fetch(url, expected: _listingMarker);
      return parseListing(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  String get _listingMarker => switch (config.engine) {
        'asmhentai' => 'preview_item',
        'hentaienvy' => 'hnv-gallery-card',
        'hentaiera' => 'gallery_title',
        'hentaifox' => 'galleries_box',
        'hentairox' => 'hr-gallery-card',
        'hentaizap' => 'hz-gallery-card',
        'imhentai' => 'thumb',
        'nhentaito' => 'gallery',
        'nhentaixxx' => 'gallery_item',
        _ => 'thumb',
      };

  List<Manga> parseListing(String body) {
    if (body.isEmpty) return <Manga>[];
    final doc = parser.parse(body);
    final elements = doc.querySelectorAll(_listingSelector);
    final out = <Manga>[];
    final seen = <String>{};
    for (final el in elements) {
      final manga = _mangaFromElement(el);
      if (manga == null || !seen.add(manga.id)) continue;
      if (config.filtersByLanguage) {
        final lang = _elementLang(el);
        if (lang != null &&
            lang != 'speechless' &&
            lang != config.langCode &&
            lang != _langSlug()) {
          continue;
        }
      }
      out.add(manga);
    }
    if (out.isEmpty && config.filtersByLanguage) {
      // fallback: include first item if page had mixed languages and filter removed all
      for (final el in elements) {
        final manga = _mangaFromElement(el);
        if (manga != null && seen.add('${manga.id}#fallback')) {
          out.add(manga);
          break;
        }
      }
    }
    return out;
  }

  String get _listingSelector => switch (config.engine) {
        'asmhentai' => '.preview_item',
        'hentaienvy' => '.hnv-gallery-card',
        'hentaiera' => '.galleries_box .item, .ov_item .item, .item',
        'hentaifox' => '.lc_galleries .thumb, .thumb, .galleries_overview .item',
        'hentairox' => 'article.hr-gallery-card',
        'hentaizap' => '.hz-gallery-card',
        'imhentai' => '.thumb, .gallery, .galleries_overview .gallery',
        'nhentaito' => '.gallery a.cover, .gallery .cover',
        'nhentaixxx' => '.galleries_box .gallery_item, .gallery_item, .fav_item',
        _ => '.thumb',
      };

  String? _elementLang(dom.Element el) {
    switch (config.engine) {
      case 'asmhentai':
        final flagLink = el.querySelectorAll('a').where((a) => a.querySelector('.flag') != null).firstOrNull;
        final href = flagLink?.attributes['href'] ?? '';
        final slug = href.split('/').where((s) => s.isNotEmpty).lastOrNull;
        return _normalizeLang(slug);
      case 'hentaienvy':
        final href = el.querySelector('.hnv-gallery-card__flag')?.attributes['href'] ?? '';
        return _normalizeLang(href.split('/').where((s) => s.isNotEmpty).lastOrNull);
      case 'hentaiera':
        final flagLink = el.querySelectorAll('a').where((a) => a.querySelector('.g_flag') != null).firstOrNull;
        final href = flagLink?.attributes['href'];
        if (href != null && href.isNotEmpty) {
          return _normalizeLang(href.split('/').where((s) => s.isNotEmpty).lastOrNull);
        }
        final flag = el.querySelector('.g_flag');
        if (flag != null) {
          for (final c in flag.classes) {
            if (c.startsWith('flag-')) {
              final code = c.substring(5);
              return _normalizeLang(switch (code) {
                'us' => 'english',
                'jp' => 'japanese',
                'es' => 'spanish',
                'fr' => 'french',
                'kr' => 'korean',
                'de' => 'german',
                'ru' => 'russian',
                _ => code,
              });
            }
          }
        }
        return null;
      case 'hentaifox':
        final langs = el.attributes['data-languages']?.split(' ') ?? const [];
        if (langs.length == 1 && langs.first.trim().isEmpty) return config.langCode;
        const map = {
          '1': 'en', '2': 'translated', '5': 'ja', '6': 'zh', '11': 'ko'
        };
        final target = switch (config.langCode) {
          'en' => '1', 'ja' => '5', 'zh' => '6', 'ko' => '11', _ => null
        };
        if (target != null && langs.contains(target)) return config.langCode;
        if (langs.isEmpty || (langs.length == 1 && langs.first.isEmpty)) return config.langCode;
        return langs.map((c) => map[c]).whereType<String>().firstOrNull;
      case 'hentairox':
        final href = el.querySelector('.hr-gallery-card__flag')?.attributes['href'] ?? '';
        return _normalizeLang(href.split('/').where((s) => s.isNotEmpty).lastOrNull);
      case 'hentaizap':
        final href = el.querySelector('.hz-gallery-card__flag')?.attributes['href'] ?? '';
        return _normalizeLang(href.split('/').where((s) => s.isNotEmpty).lastOrNull);
      case 'imhentai':
        final flagLink = el.querySelectorAll('a').where((a) => a.querySelector('.thumb_flag') != null).firstOrNull;
        final href = flagLink?.attributes['href'] ?? '';
        return _normalizeLang(href.split('/').where((s) => s.isNotEmpty).lastOrNull);
      case 'nhentaixxx':
        final code = el.attributes['data-languages'] ?? '';
        const map = {'1': 'en', '2': 'ja', '3': 'zh'};
        final lang = map[code];
        if (lang == null) return code.isEmpty ? config.langCode : 'other';
        return lang;
      default:
        return config.langCode;
    }
  }

  String? _normalizeLang(String? slug) {
    if (slug == null || slug.isEmpty) return null;
    return switch (slug.toLowerCase()) {
      'english' || 'en' => 'en',
      'japanese' || 'jp' || 'ja' => 'ja',
      'chinese' || 'zh' => 'zh',
      'korean' || 'kr' || 'ko' => 'ko',
      'spanish' || 'es' => 'es',
      'french' || 'fr' => 'fr',
      'german' || 'de' => 'de',
      'russian' || 'ru' => 'ru',
      'translated' => 'translated',
      'speechless' => 'speechless',
      _ => slug.toLowerCase(),
    };
  }

  Manga? _mangaFromElement(dom.Element el) {
    final title = _mangaTitle(el);
    final url = _mangaUrl(el);
    if (title == null || title.isEmpty || url == null || url.isEmpty) return null;
    final id = _idFromUrl(url);
    final cover = _absolute(_mangaThumbnail(el) ?? '');
    return Manga(
      id: id,
      title: _cleanTitle(title),
      coverUrl: cover,
      sourceId: config.id,
    );
  }

  String _cleanTitle(String title) {
    final t = title.replaceAll(RegExp(r'\s+'), ' ').trim();
    // GalleryAdults shortTitle pref not exposed; keep full title for clarity.
    return t;
  }

  String? _mangaTitle(dom.Element el) {
    switch (config.engine) {
      case 'asmhentai':
        return el.querySelector('.caption h2, .caption')?.text.trim();
      case 'hentaienvy':
        return el.querySelector('.hnv-gallery-card__title')?.text.trim();
      case 'hentaiera':
        return el.querySelector('.gallery_title, .caption, h2, a')?.text.trim();
      case 'hentaifox':
        return el.querySelector('.g_title, .caption, h2')?.text.trim() ??
            el.querySelector('img')?.attributes['alt']?.trim();
      case 'hentairox':
        return el.querySelector('.hr-gallery-card__title')?.text.trim();
      case 'hentaizap':
        return el.querySelector('.hz-gallery-card__title a, .hz-gallery-card__title')?.text.trim();
      case 'imhentai':
        return el.querySelector('.caption, h2, a')?.text.trim() ??
            el.querySelector('img')?.attributes['alt']?.trim();
      case 'nhentaito':
        return el.querySelector('.caption')?.text.trim() ??
            el.attributes['title']?.trim() ??
            el.querySelector('img')?.attributes['alt']?.trim();
      case 'nhentaixxx':
        return el.querySelector('.caption, .gallery_title, h2')?.text.trim() ??
            el.querySelector('img')?.attributes['alt']?.trim();
      default:
        return el.querySelector('.caption, h2, a')?.text.trim();
    }
  }

  String? _mangaUrl(dom.Element el) {
    switch (config.engine) {
      case 'asmhentai':
        return el.querySelector('.image a')?.attributes['href'] ??
            el.querySelector('a[href*="/g/"]')?.attributes['href'];
      case 'hentaienvy':
        return el.querySelector('a.hnv-gallery-card__cover')?.attributes['href'] ??
            el.querySelector('a[href*="/gallery/"]')?.attributes['href'];
      case 'hentaiera':
        return el.querySelector('a[href*="/gallery/"], a[href*="/g/"]')?.attributes['href'];
      case 'hentaifox':
        return el.querySelector('a[href*="/gallery/"], a[href*="/g/"]')?.attributes['href'];
      case 'hentairox':
        return el.querySelector('.hr-gallery-card__cover')?.attributes['href'] ??
            el.querySelector('a[href*="/gallery/"]')?.attributes['href'];
      case 'hentaizap':
        return el.querySelector('.hz-gallery-card__cover')?.attributes['href'] ??
            el.querySelector('a[href*="/gallery/"]')?.attributes['href'];
      case 'imhentai':
        return el.querySelector('a[href*="/gallery/"], a[href*="/g/"]')?.attributes['href'];
      case 'nhentaito':
        return el.attributes['href'] ?? el.querySelector('a')?.attributes['href'];
      case 'nhentaixxx':
        return el.querySelector('.gallery_item a, .fav_item a, a[href*="/g/"]')?.attributes['href'];
      default:
        return el.querySelector('a')?.attributes['href'];
    }
  }

  String? _mangaThumbnail(dom.Element el) {
    final img = switch (config.engine) {
      'asmhentai' => el.querySelector('.image img'),
      'hentaienvy' => el.querySelector('a.hnv-gallery-card__cover img, img'),
      'hentaiera' => el.querySelector('img'),
      'hentaifox' => el.querySelector('img'),
      'hentairox' => el.querySelector('.hr-gallery-card__media img, img'),
      'hentaizap' => el.querySelector('.hz-gallery-card__media.thumb img, img'),
      'imhentai' => el.querySelector('img'),
      'nhentaito' => el.querySelector('img'),
      'nhentaixxx' => el.querySelector('.gallery_item img, .fav_item img, img'),
      _ => el.querySelector('img'),
    };
    return _imgAttr(img);
  }

  String? _imgAttr(dom.Element? img) {
    if (img == null) return null;
    for (final attr in const ['data-cfsrc', 'data-src', 'data-lazy-src', 'src']) {
      final v = img.attributes[attr];
      if (v != null && v.trim().isNotEmpty) return v.trim();
    }
    final srcset = img.attributes['srcset'];
    if (srcset != null && srcset.trim().isNotEmpty) {
      return srcset.split(' ').first.trim();
    }
    return null;
  }

  String _absolute(String url) {
    if (url.isEmpty || url.startsWith('data:')) return '';
    if (url.startsWith('//')) return 'https:$url';
    if (url.startsWith('http')) return url;
    return Uri.parse(config.baseUrl).resolve(url).toString();
  }

  String _idFromUrl(String url) {
    final abs = _absolute(url);
    final uri = Uri.tryParse(abs);
    final segs = uri?.pathSegments.where((s) => s.isNotEmpty).toList() ?? const <String>[];
    if (segs.isEmpty) return abs;
    // common /g/123/ or /gallery/123/
    final gIdx = segs.indexOf(config.idPrefixUri);
    if (gIdx >= 0 && gIdx + 1 < segs.length) return segs[gIdx + 1];
    final g2 = segs.indexOf('gallery');
    if (g2 >= 0 && g2 + 1 < segs.length) return segs[g2 + 1];
    final g3 = segs.indexOf('g');
    if (g3 >= 0 && g3 + 1 < segs.length) return segs[g3 + 1];
    // fallback last numeric-ish
    for (var i = segs.length - 1; i >= 0; i--) {
      if (RegExp(r'^\d+$').hasMatch(segs[i])) return segs[i];
    }
    return segs.last;
  }

  String _mangaPath(String mangaId) => '/${config.idPrefixUri}/${_idFromUrl(mangaId)}/';

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    if (query.trim().isEmpty) return getPopularManga(page: page);
    try {
      final url = _searchUrl(query, page);
      final body = await _fetch(url, expected: _listingMarker);
      return parseListing(body);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Manga>[];
    }
  }

  String _searchUrl(String query, int page) {
    final q = query.trim();
    if (RegExp(r'^\d+$').hasMatch(q)) {
      return config.pageUrl(_mangaPath(q));
    }
    String base;
    if (config.engine == 'nhentaixxx') {
      final uri = Uri.parse('${config.baseUrl}/search').replace(queryParameters: {
        'key': q,
        if (config.langCode != 'all') 'lang': config.langCode,
      });
      base = uri.toString();
    } else if (config.engine == 'nhentaito') {
      final uri = Uri.parse('${config.baseUrl}/search').replace(queryParameters: {
        'q': q.isEmpty ? '*' : q,
        'lang': config.langCode,
      });
      base = uri.toString();
    } else if (config.useIntermediateSearch) {
      final params = <String, String>{'key': _buildQueryString(const [], q)};
      _addLanguageParams(params);
      base = Uri.parse('${config.baseUrl}/search/').replace(queryParameters: params).toString();
    } else {
      final params = <String, String>{'q': _buildQueryString(const [], q)};
      base = Uri.parse('${config.baseUrl}/search/').replace(queryParameters: params).toString();
    }
    // If language not in URL and engine uses language path in search, append where needed.
    if (config.engine == 'hentairox' && config.langCode != 'all') {
      // keep search endpoint but filter is client-side; site also supports /language/<lang> but search is global
    }
    return _addPage(base, page);
  }

  void _addLanguageParams(Map<String, String> params) {
    // intermediate search language params
    const uris = {
      'en': 'en',
      'ja': 'jp',
      'es': 'es',
      'fr': 'fr',
      'ko': 'kr',
      'de': 'de',
      'ru': 'ru',
    };
    for (final e in uris.entries) {
      final langCode = switch (e.key) { 'ja' => 'ja', _ => e.key };
      params[e.value] = (config.langCode == langCode || config.langCode == 'all') ? '1' : '0';
    }
  }

  String _buildQueryString(List<String> tags, String query) {
    final parts = <String>[...tags, query]
        .where((s) => s.trim().isNotEmpty)
        .map((s) => s.trim().replaceAll(_spaceNotAfterComma, '+').replaceAll(' ', ''))
        .toList();
    return parts.join(',');
  }

  @override
  Future<List<Manga>> searchWithFilter(MangaFilter filter, {int page = 1}) {
    if (filter.sort == 'latest' || filter.sort == 'recently_updated') {
      return getLatestUpdates(page: page);
    }
    if (filter.sort == 'popularity' || filter.sort == 'popular') {
      return getPopularManga(page: page);
    }
    return getPopularManga(page: page);
  }

  @override
  Future<List<Manga>> searchMangaByTags(List<String> tags, {int page = 1}) async =>
      const <Manga>[];

  @override
  Future<List<String>> getAvailableTags() async => const <String>[];

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    try {
      final url = config.pageUrl(_mangaPath(mangaId));
      final body = await _fetch(url, expected: _detailMarker);
      if (body.isEmpty) return null;
      return parseDetails(body, mangaId);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return null;
    }
  }

  String get _detailMarker => switch (config.engine) {
        'asmhentai' => 'book_page',
        'hentaienvy' => 'hnv-gallery-details',
        'hentaiera' => 'gallery_first',
        'hentaifox' => 'gallery_top',
        'hentairox' => 'hr-gallery-overview',
        'hentaizap' => 'hz-gallery-details',
        'imhentai' => 'gallery_first',
        'nhentaito' => 'bigcontainer',
        'nhentaixxx' => 'gallery_top',
        _ => 'gallery',
      };

  MangaDetails? parseDetails(String body, String mangaId) {
    final doc = parser.parse(body);
    final root = _detailRoot(doc);
    final title = _detailTitle(doc, root) ?? mangaId;
    final cover = _absolute(_detailCover(doc, root) ?? '');
    final tags = _detailInfo(root, 'Tags');
    final artists = _detailInfo(root, 'Artists');
    final groups = _detailInfo(root, 'Groups');
    final parodies = _detailInfo(root, 'Parodies');
    final characters = _detailInfo(root, 'Characters');
    final languages = _detailInfo(root, 'Languages');
    final categories = _detailInfo(root, 'Categories').isNotEmpty
        ? _detailInfo(root, 'Categories')
        : _detailInfo(root, 'Category');
    final pages = _detailPages(doc, root);
    final alt = _detailAltTitle(doc, root);
    final descParts = <String>[
      if (parodies.isNotEmpty) '**Parodies**: ${parodies.join(', ')}',
      if (characters.isNotEmpty) '**Characters**: ${characters.join(', ')}',
      if (groups.isNotEmpty) '**Groups**: ${groups.join(', ')}',
      if (languages.isNotEmpty) '**Languages**: ${languages.join(', ')}',
      if (categories.isNotEmpty) '**Categories**: ${categories.join(', ')}',
      if (pages.isNotEmpty) '**Pages**: $pages',
      if (alt.isNotEmpty) '**Alternative title**: $alt',
    ];
    return MangaDetails(
      id: _idFromUrl(mangaId),
      title: title,
      coverUrl: cover,
      sourceId: config.id,
      description: descParts.join('\n\n'),
      author: artists.isNotEmpty ? artists.join(', ') : groups.join(', '),
      status: 'completed',
      tags: tags,
      language: config.langCode,
      publicUrl: config.pageUrl(_mangaPath(mangaId)),
    );
  }

  dom.Element? _detailRoot(dom.Document doc) {
    final sel = switch (config.engine) {
      'asmhentai' => '.book_page',
      'hentaienvy' => '.hnv-gallery-details',
      'hentaiera' => '.gallery_first',
      'hentaifox' => '.gallery_top, .gallery_info',
      'hentairox' => '.hr-gallery-overview',
      'hentaizap' => '.hz-gallery-details',
      'imhentai' => '.gallery_first',
      'nhentaito' => '#bigcontainer',
      'nhentaixxx' => '.gallery_top, .gallery_info',
      _ => 'body',
    };
    return doc.querySelector(sel) ?? doc.body;
  }

  String? _detailTitle(dom.Document doc, dom.Element? root) {
    final sel = switch (config.engine) {
      'hentaienvy' => '.hnv-gallery-details__title, h1',
      'hentairox' => '.hr-gallery-overview__title, h1',
      'hentaizap' => '.hz-gallery-details__title, h1',
      'nhentaito' => '#info h1, h1',
      _ => 'h1',
    };
    return (root?.querySelector(sel) ?? doc.querySelector(sel))?.text.trim();
  }

  String? _detailCover(dom.Document doc, dom.Element? root) {
    final img = switch (config.engine) {
      'asmhentai' => root?.querySelector('.cover img') ?? doc.querySelector('.cover img'),
      'hentaienvy' => root?.querySelector('.hnv-gallery-cover img') ?? doc.querySelector('.hnv-gallery-cover img'),
      'hentaiera' => root?.querySelector('.left_cover img') ?? doc.querySelector('.left_cover img'),
      'hentairox' => root?.querySelector('.hr-gallery-cover img') ?? doc.querySelector('.hr-gallery-cover img'),
      'hentaizap' => root?.querySelector('.hz-gallery-cover img') ?? doc.querySelector('.hz-gallery-cover img'),
      'imhentai' => root?.querySelector('.left_cover img') ?? doc.querySelector('.left_cover img'),
      'nhentaito' => root?.querySelector('#cover img') ?? doc.querySelector('#cover img'),
      _ => root?.querySelector('.cover img, img.lazy') ?? doc.querySelector('.cover img'),
    };
    return _imgAttr(img);
  }

  List<String> _detailInfo(dom.Element? root, String tag) {
    if (root == null) return const <String>[];
    bool hasTag(dom.Element e, String needle) =>
        e.text.toLowerCase().contains(needle.toLowerCase());

    switch (config.engine) {
      case 'asmhentai':
        final groups = root.querySelectorAll('.tags').where((e) => hasTag(e, '$tag:'));
        return groups
            .expand((g) => g.querySelectorAll('.tag_list a'))
            .map((e) {
              final badge = e.querySelector('.tag');
              if (badge != null) {
                // remove count span
                badge.querySelectorAll('.gallery_count').forEach((n) => n.remove());
                return badge.text.trim();
              }
              return e.text.trim();
            })
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
      case 'hentaienvy':
        final groups = root
            .querySelectorAll('div.hnv-gallery-entity-group')
            .where((e) => hasTag(e, '$tag:'));
        return groups
            .expand((g) => g.querySelectorAll('a.hnv-gallery-tag'))
            .map((e) => e.querySelector('.hnv-gallery-tag__name')?.text.trim() ?? e.text.trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
      case 'hentaiera':
      case 'imhentai':
        final lis = root.querySelectorAll('li').where((li) {
          final label = li.querySelector('.tags_text')?.text ?? '';
          return label.toLowerCase().contains(tag.toLowerCase());
        });
        return lis
            .expand((li) => li.querySelectorAll('a.tag, .tag a'))
            .map((e) => e.querySelector('.item_name, .tag_name')?.text.trim() ?? e.text.trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
      case 'hentaifox':
      case 'nhentaixxx':
        final groups = root.querySelectorAll('.tags').where((e) => hasTag(e, tag));
        final fromGroups = groups.expand((g) => g.querySelectorAll('a.tag_btn'));
        final fromUl = root.querySelectorAll('ul.${tag.toLowerCase()} a');
        return [...fromGroups, ...fromUl]
            .map((e) => e.querySelector('.tag_name, .list_tag')?.text.trim() ?? e.text.trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
      case 'hentairox':
        final groups = root.querySelectorAll('.hr-gallery-entity-group').where((g) {
          final label = g.querySelector('.hr-gallery-entity-label')?.text ?? '';
          return label.toLowerCase().contains(tag.toLowerCase());
        });
        return groups
            .expand((g) => g.querySelectorAll('.hr-gallery-tag'))
            .map((e) => e.querySelector('.hr-gallery-tag__name')?.text.trim() ?? e.text.trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
      case 'hentaizap':
        final groups = root
            .querySelectorAll('div.hz-gallery-entity-group')
            .where((e) => hasTag(e, '$tag:'));
        return groups
            .expand((g) => g.querySelectorAll('a.hz-gallery-tag'))
            .map((e) => e.querySelector('.hz-gallery-tag__name')?.text.trim() ?? e.text.trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
      case 'nhentaito':
        final fields = root.querySelectorAll('#info-block .field-name').where((e) => hasTag(e, tag));
        return fields
            .expand((f) => f.querySelectorAll('.tags a'))
            .map((e) => e.querySelector('.name')?.text.trim() ?? e.text.trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
      default:
        return const <String>[];
    }
  }

  String _detailPages(dom.Document doc, dom.Element? root) {
    switch (config.engine) {
      case 'asmhentai':
        final txt = root?.querySelector('.book_page .pages h3, .pages h3')?.text ?? '';
        return txt.replaceAll('Pages:', '').trim();
      case 'nhentaito':
        return _detailInfo(root, 'Pages').join(', ');
      case 'hentaienvy':
      case 'hentaizap':
        return root?.querySelector('[data-total-pages]')?.attributes['data-total-pages'] ?? '';
      default:
        final input = doc.querySelector('input#load_pages, input#t_pages');
        if (input != null) return input.attributes['value']?.trim() ?? '';
        final txt = root?.querySelector('.pages h3, .pages')?.text ?? '';
        final m = RegExp(r'(\d+)').firstMatch(txt);
        return m?.group(1) ?? '';
    }
  }

  String _detailAltTitle(dom.Document doc, dom.Element? root) {
    return root?.querySelector('h1 + h2, .subtitle')?.text.trim() ?? '';
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    try {
      final url = config.pageUrl(_mangaPath(mangaId));
      final body = await _fetch(url, expected: _detailMarker);
      if (body.isEmpty) return <Chapter>[];
      return parseChapters(body, mangaId);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <Chapter>[];
    }
  }

  List<Chapter> parseChapters(String body, String mangaId) {
    final doc = parser.parse(body);
    final root = _detailRoot(doc);
    final id = _idFromUrl(mangaId);
    final date = _parseDate(doc, root);
    return [
      Chapter(
        id: _mangaPath(id),
        title: 'Chapter',
        chapterNumber: '1',
        releaseDate: date,
        url: config.pageUrl(_mangaPath(id)),
      ),
    ];
  }

  String? _parseDate(dom.Document doc, dom.Element? root) {
    final txt = root?.querySelector('.uploaded')?.text.trim() ??
        doc.querySelector('.uploaded')?.text.trim() ??
        root?.querySelector('time')?.attributes['datetime'];
    if (txt == null || txt.isEmpty) return null;
    final iso = DateTime.tryParse(txt);
    if (iso != null) return iso.toIso8601String().substring(0, 10);
    final rel = _relativeDate.firstMatch(txt);
    if (rel == null) return null;
    final n = int.tryParse(rel.group(1) ?? '') ?? 0;
    final lower = txt.toLowerCase();
    Duration d = Duration.zero;
    if (lower.contains('second')) {
      d = Duration(seconds: n);
    } else if (lower.contains('minute')) {
      d = Duration(minutes: n);
    } else if (lower.contains('hour')) {
      d = Duration(hours: n);
    } else if (lower.contains('day')) {
      d = Duration(days: n);
    } else if (lower.contains('week')) {
      d = Duration(days: n * 7);
    } else if (lower.contains('month')) {
      d = Duration(days: n * 30);
    } else if (lower.contains('year')) {
      d = Duration(days: n * 365);
    }
    if (d == Duration.zero) return null;
    return DateTime.now().subtract(d).toIso8601String().substring(0, 10);
  }

  @override
  Future<int> getTotalChapters(String mangaId) async => 1;

  @override
  Future<(String, DateTime)?> getLatestChapter(String mangaId) async {
    final chapters = await getChapters(mangaId);
    if (chapters.isEmpty) return null;
    final c = chapters.first;
    final d = c.releaseDate == null ? null : DateTime.tryParse(c.releaseDate!);
    if (d == null) return null;
    return (c.title, d);
  }

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    try {
      final id = _idFromUrl(chapterId);
      final url = config.pageUrl(_mangaPath(id));
      final body = await _fetch(url, expected: _detailMarker);
      if (body.isEmpty) return <String>[];
      return await parsePageUrls(body, id);
    } catch (e) {
      if (e is CaptchaRequiredException) rethrow;
      return <String>[];
    }
  }

  Future<List<String>> parsePageUrls(String body, String mangaId) async {
    final doc = parser.parse(body);
    // 1) parseJSON block (common)
    final jsonPages = _parseJsonPages(doc, mangaId);
    if (jsonPages.isNotEmpty) return jsonPages;

    // 2) thumbnails + loader
    final total = _totalPages(doc);
    final thumbs = _thumbUrls(doc);
    if (thumbs.isNotEmpty) {
      if (total > thumbs.length) {
        final more = await _loadMorePages(doc, total, thumbs.length);
        thumbs.addAll(more.where((u) => !thumbs.contains(u)));
      }
      final full = thumbs.map(_thumbToFull).where((u) => u.isNotEmpty).toList();
      if (full.isNotEmpty) return full;
    }

    // 3) reader pages JSON (hentairox)
    final readerJson = doc.querySelector('script#readerPagesJson')?.text;
    if (readerJson != null && readerJson.trim().isNotEmpty) {
      final baseImg = _imgAttr(doc.querySelector('img#readerImg'));
      final base = baseImg == null ? '' : baseImg.substring(0, baseImg.lastIndexOf('/') + 1);
      try {
        final arr = jsonDecode(readerJson) as List;
        return arr.map((e) {
          final m = e as Map;
          final page = m['page'];
          final ext = m['ext'];
          return _absolute('$base$page.$ext');
        }).where((u) => u.isNotEmpty).toList();
      } catch (_) {}
    }

    // 4) dummy sequential
    return _dummyPages(doc, mangaId);
  }

  List<String> _parseJsonPages(dom.Document doc, String mangaId) {
    final script = doc.querySelectorAll('script').map((e) => e.text).firstWhere(
          (t) => t.contains('parseJSON'),
          orElse: () => '',
        );
    if (script.isEmpty) return const <String>[];
    var jsonStr = '';
    final m1 = RegExp(r"\$\.parseJSON\('([\s\S]*?)'\)").firstMatch(script);
    if (m1 != null) {
      jsonStr = m1.group(1) ?? '';
    } else {
      final m2 = RegExp(r'''parseJSON\(\s*'([^']+)'\s*\)''').firstMatch(script);
      if (m2 != null) jsonStr = m2.group(2) ?? '';
    }
    if (jsonStr.isEmpty) return const <String>[];
    jsonStr = jsonStr.replaceAll(r'\"', '"').replaceAll("\\'", "'");
    // NHentai.xxx sometimes wraps with {"fl":...,"th":...}
    if (config.engine == 'nhentaixxx' && jsonStr.contains('"fl":')) {
      final fl = RegExp(r'"fl"\s*:\s*(\{[\s\S]*?\})\s*,\s*"th"').firstMatch(jsonStr);
      if (fl != null) jsonStr = fl.group(1)!;
    }
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is! Map) return const <String>[];
      final loadDir = _inputValue(doc, 'load_dir');
      final loadId = _inputValue(doc, 'load_id');
        final server = _server(doc);
      final base = server.isNotEmpty ? 'https://$server/$loadDir/$loadId' : '';
      final pages = <int, String>{};
      for (final entry in decoded.entries) {
        final idx = int.tryParse(entry.key.toString());
        if (idx == null) continue;
        final raw = entry.value.toString().replaceAll('"', '');
        final ext = raw.split(',').first;
        final imageExt = switch (ext) {
          'p' => 'png',
          'b' => 'bmp',
          'g' => 'gif',
          'w' => 'webp',
          _ => 'jpg',
        };
        final url = base.isNotEmpty ? '$base/$idx.$imageExt' : '';
        if (url.isNotEmpty) pages[idx] = url;
      }
      final keys = pages.keys.toList()..sort();
      return keys.map((k) => pages[k]!).toList();
    } catch (_) {
      return const <String>[];
    }
  }

  String _galleryId(dom.Document doc, String fallback) {
    final gid = _inputValue(doc, 'gallery_id');
    if (gid.isNotEmpty) return gid;
    final lid = _inputValue(doc, 'load_id');
    if (lid.isNotEmpty) return lid;
    return _idFromUrl(fallback);
  }

  String _server(dom.Document doc) {
    final serverNum = _inputValue(doc, 'load_server');
    if (serverNum.isNotEmpty) {
      return 'm$serverNum.${Uri.parse(config.baseUrl).host}';
    }
    final cover = _imgAttr(doc.querySelector('.cover img, img.lazy'));
    if (cover != null && cover.isNotEmpty) {
      final abs = _absolute(cover);
      return Uri.tryParse(abs)?.host ?? '';
    }
    return '';
  }

  String _inputValue(dom.Document doc, String id) =>
      doc.querySelector('input#$id')?.attributes['value']?.trim() ?? '';

  int _totalPages(dom.Document doc) {
    final lp = _inputValue(doc, 'load_pages');
    final v = lp.isNotEmpty ? lp : _inputValue(doc, 't_pages');
    return int.tryParse(v) ?? 0;
  }

  List<String> _thumbUrls(dom.Document doc) {
    final sel = switch (config.engine) {
      'asmhentai' => '.preview_thumb img, .thumb img',
      'hentaiera' || 'imhentai' => '.gthumb img, .gthumb a img, .gallery_thumb img',
      'nhentaito' => '#thumbnail-container .thumb-container img, .thumb-container img',
      _ => '.gallery_thumb img, .gallery_thumb a img, .thumb img, .preview_thumb img',
    };
    final out = <String>[];
    for (final img in doc.querySelectorAll(sel)) {
      final u = _imgAttr(img);
      if (u != null && u.isNotEmpty) out.add(_absolute(u));
    }
    return out;
  }

  String _thumbToFull(String thumb) {
    final abs = _absolute(thumb);
    final uri = Uri.tryParse(abs);
    if (uri == null) return abs;
    final segs = uri.pathSegments.toList();
    if (segs.isEmpty) return abs;
    final last = segs.last;
    final dot = last.lastIndexOf('.');
    if (dot > 0) {
      final name = last.substring(0, dot);
      final ext = last.substring(dot + 1);
      if (name.endsWith('t')) {
        segs[segs.length - 1] = '${name.substring(0, name.length - 1)}.$ext';
        return uri.replace(pathSegments: segs).toString();
      }
      if (name.endsWith('thumb')) {
        segs[segs.length - 1] = '${name.substring(0, name.length - 5)}.$ext';
        return uri.replace(pathSegments: segs).toString();
      }
    }
    return abs.replaceFirst(RegExp(r't(\.[a-zA-Z0-9]+)$'), r'$1');
  }

  Future<List<String>> _loadMorePages(dom.Document doc, int total, int loaded) async {
    try {
      final endpoint = switch (config.engine) {
        'asmhentai' => '${config.baseUrl}/inc/thumbs_loader.php',
        'nhentaito' => '${config.baseUrl}/inc/thumbs_loader.php',
        _ => '${config.baseUrl}/inc/thumbs_loader.php',
      };
      final token = doc.querySelector('[name=csrf-token]')?.attributes['content'] ?? '';
      final body = <String, String>{
        if (config.engine == 'asmhentai') ...{
          'id': _inputValue(doc, 'load_id'),
          'dir': _inputValue(doc, 'load_dir'),
          'visible_pages': '$loaded',
          't_pages': '$total',
          'type': '2',
        } else ...{
          'u_id': _galleryId(doc, ''),
          'g_id': _inputValue(doc, 'load_id'),
          'img_dir': _inputValue(doc, 'load_dir'),
          'visible_pages': '$loaded',
          'total_pages': '$total',
          'type': '2',
        },
        if (token.isNotEmpty) '_token': token,
      };
      final server = _inputValue(doc, 'load_server');
      if (server.isNotEmpty) body['server'] = server;
      final resp = await (await dio).post<String>(
        endpoint,
        data: body.entries
            .map(
              (e) =>
                  '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
            )
            .join('&'),
        options: Options(
          headers: {
            ...?headers,
            'X-Requested-With': 'XMLHttpRequest',
            'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
          },
          responseType: ResponseType.plain,
        ),
      );
      final text = resp.data ?? '';
      if (text.isEmpty) return const <String>[];
      final frag = parser.parseFragment(text);
      return frag.querySelectorAll('img').map(_imgAttr).whereType<String>().map(_absolute).where((u) => u.isNotEmpty).toList();
    } catch (_) {
      return const <String>[];
    }
  }

  List<String> _dummyPages(dom.Document doc, String mangaId) {
    final total = _totalPages(doc);
    if (total <= 0) return const <String>[];
    final loadDir = _inputValue(doc, 'load_dir');
    final loadId = _inputValue(doc, 'load_id');
    final server = _server(doc);
    final thumbs = _thumbUrls(doc);
    final ext = thumbs.isNotEmpty ? (thumbs.first.split('.').last.split('?').first) : 'jpg';
    final base = server.isNotEmpty ? 'https://$server/$loadDir/$loadId' : '';
    if (base.isEmpty) {
      // fallback to page URLs; reader can be extended later if needed
      return List.generate(total, (i) => config.pageUrl('/${config.pageUri}/${_idFromUrl(mangaId)}/${i + 1}/'));
    }
    return List.generate(total, (i) => '$base/${i + 1}.$ext');
  }
}
