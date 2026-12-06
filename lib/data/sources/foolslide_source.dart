import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/foolslide_site_config.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import 'source_network.dart';

/// One generic source for every FoolSlide-themed site.
///
/// The upstream multisrc driver scrapes the same handful of pages everywhere:
/// `/directory/{page}/` (catalogue), `/latest/{page}/` (recent chapters),
/// `/search/` (POST), a `/series/{slug}/` detail page and a `/read/...`
/// chapter page that embeds its page list as `var pages = [...]`. Sites differ
/// in path prefix, selectors and whether the reader sits behind an adult gate;
/// those differences live in [FoolslideSiteConfig], never in host checks here.
class FoolslideSource extends DioSource implements MangaSource {
  FoolslideSource(this.config);

  final FoolslideSiteConfig config;

  static final RegExp _pagesRegex = RegExp(
    r'var\s+pages\s*=\s*(\[[\s\S]*?\])\s*;',
  );
  static final RegExp _whitespace = RegExp(r'\s+');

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
  };

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    if (page < 1) return <Manga>[];
    try {
      final body = await grabText(config.popularUrl(page));
      return parseListing(body, selector: config.popularSelector);
    } catch (_) {
      return <Manga>[];
    }
  }

  Future<List<Manga>> getLatestUpdates({int page = 1}) async {
    if (page < 1) return <Manga>[];
    try {
      final body = await grabText(config.latestUrl(page));
      return parseListing(body, selector: config.latestSelector);
    } catch (_) {
      return <Manga>[];
    }
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return getPopularManga(page: page);
    // FoolSlide's search endpoint has no page parameter; a second page would
    // only repeat the first.
    if (page > 1) return <Manga>[];
    try {
      final body = await postText(config.searchUrl, form: {'search': trimmed});
      return parseListing(body, selector: config.searchSelector);
    } catch (_) {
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
    return searchMangaByTags(filter.genres, page: page);
  }

  /// Public for fixture-backed parser tests: a directory/latest/search page.
  List<Manga> parseListing(String body, {String? selector}) {
    if (body.isEmpty) return <Manga>[];
    final document = parser.parse(body);
    final rows = document.querySelectorAll(selector ?? config.popularSelector);
    final mangas = <Manga>[];
    final seen = <String>{};
    for (final row in rows) {
      final link = _seriesLink(row);
      if (link == null) continue;
      final href = config.absoluteUrl(link.attributes['href'] ?? '');
      if (href.isEmpty || !seen.add(href)) continue;
      final title = _cleanText(
        link.text.isNotEmpty ? link.text : (link.attributes['title'] ?? ''),
      );
      if (title.isEmpty) continue;
      final image = row.querySelector('img');
      mangas.add(
        Manga(
          id: href,
          title: title,
          coverUrl: image == null
              ? ''
              : config.coverUrl(image.attributes['src'] ?? ''),
          sourceId: id,
        ),
      );
    }
    return mangas;
  }

  /// The series link inside a card. Chapter links are `a[title]` too, so the
  /// `/series/` segment is what separates the title from the latest release.
  dom.Element? _seriesLink(dom.Element row) {
    final links = row.querySelectorAll('a[title]');
    for (final link in links) {
      if ((link.attributes['href'] ?? '').contains('/series/')) return link;
    }
    for (final link in links) {
      final href = link.attributes['href'] ?? '';
      if (!href.contains('/read/') && !href.contains('/download/')) {
        return link;
      }
    }
    return links.isEmpty ? null : links.first;
  }

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    try {
      final body = await _fetchReaderHtml(config.mangaUrl(mangaId));
      if (body.isEmpty) return null;
      return parseDetails(body, mangaId);
    } catch (_) {
      return null;
    }
  }

  /// Public for fixture-backed parser tests.
  MangaDetails? parseDetails(String body, String mangaId) {
    final document = parser.parse(body);
    final titleElement = document.querySelector(config.detailTitleSelector);
    var title = _cleanText(titleElement?.text ?? '');
    if (title.isEmpty) {
      final pageTitle = _cleanText(document.querySelector('title')?.text ?? '');
      title = pageTitle.split(' :: ').first.trim();
    }
    if (title.isEmpty) return null;

    final chapters = _chaptersFrom(document);

    var cover = '';
    final thumbnail = document.querySelector(config.detailThumbnailSelector);
    if (thumbnail != null) {
      cover = config.coverUrl(thumbnail.attributes['src'] ?? '');
    }
    if (cover.isEmpty) {
      final ogImage = document.querySelector(
        'meta[property="og:image"], meta[name="og:image"]',
      );
      cover = config.coverUrl(ogImage?.attributes['content'] ?? '');
    }

    var author = '';
    var artist = '';
    var description = '';
    var status = '';
    var year = '';
    var followers = 0;

    final info = document.querySelector(config.detailInfoSelector);
    if (info != null) {
      final labels = info.querySelectorAll('b, strong');
      for (final label in labels) {
        final key = _cleanText(label.text).toLowerCase();
        var value = _labelValue(label);
        value = value.replaceFirst(RegExp(r'^[:\s]+'), '').trim();
        if (value.isEmpty) continue;

        if (key.contains('author') ||
            key.contains('autore') ||
            key == 'autor') {
          if (author.isEmpty) author = value;
        } else if (key.contains('artist') || key.contains('artista')) {
          if (artist.isEmpty) artist = value;
        } else if (key.contains('synopsis') ||
            key.contains('description') ||
            key.contains('descripci') ||
            key.contains('trama') ||
            key.contains('sinossi') ||
            key.contains('resumen') ||
            key.contains('summary')) {
          if (description.isEmpty) description = value;
        } else if (key.contains('status') ||
            key.contains('stato') ||
            key.contains('estado') ||
            key.contains('statut')) {
          if (status.isEmpty) status = value;
        } else if (key.contains('year') ||
            key.contains('anno') ||
            key.contains('año')) {
          if (year.isEmpty) year = value;
        } else if (key.contains('lecturas') ||
            key.contains('views') ||
            key.contains('visite') ||
            key.contains('lecture')) {
          final parsed = int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), ''));
          if (parsed != null) followers = parsed;
        }
      }
      // Sites that print an unlabelled blurb (NIFTeam) have no <b> rows.
      if (description.isEmpty && labels.isEmpty) {
        description = _cleanText(info.text);
      }
    }
    if (author.isEmpty) author = artist;

    final absolute = config.mangaUrl(mangaId);
    return MangaDetails(
      id: absolute,
      title: title,
      coverUrl: cover,
      sourceId: id,
      description: description,
      author: author,
      status: _normalizeStatus(status),
      year: year,
      followers: followers,
      totalChapters: chapters.length,
      language: config.langCode,
      publicUrl: absolute,
    );
  }

  String _labelValue(dom.Element label) {
    final parent = label.parent;
    if (parent == null) return '';
    final nodes = parent.nodes;
    final index = nodes.indexOf(label);
    if (index >= 0 && index + 1 < nodes.length) {
      final next = nodes[index + 1];
      if (next is dom.Text) {
        final text = _cleanText(next.text);
        if (text.isNotEmpty) return text;
      } else if (next is dom.Element && next.localName != 'br') {
        final text = _cleanText(next.text);
        if (text.isNotEmpty) return text;
      }
    }
    final whole = _cleanText(parent.text);
    return whole.replaceFirst(_cleanText(label.text), '').trim();
  }

  String _normalizeStatus(String value) {
    final lower = value.toLowerCase();
    if (lower.isEmpty) return '';
    if (lower.contains('ongoing') ||
        lower.contains('in corso') ||
        lower.contains('en curso') ||
        lower.contains('en cours')) {
      return 'ongoing';
    }
    if (lower.contains('completed') ||
        lower.contains('complete') ||
        lower.contains('finito') ||
        lower.contains('completato') ||
        lower.contains('terminado') ||
        lower.contains('terminé')) {
      return 'completed';
    }
    if (lower.contains('hiatus') ||
        lower.contains('pausa') ||
        lower.contains('paused')) {
      return 'hiatus';
    }
    if (lower.contains('cancelled') ||
        lower.contains('canceled') ||
        lower.contains('dropped') ||
        lower.contains('abbandonato') ||
        lower.contains('cancelado')) {
      return 'cancelled';
    }
    return value;
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    try {
      final body = await _fetchReaderHtml(config.mangaUrl(mangaId));
      if (body.isEmpty) return <Chapter>[];
      return parseChapters(body);
    } catch (_) {
      return <Chapter>[];
    }
  }

  /// Public for fixture-backed parser tests.
  List<Chapter> parseChapters(String body) => _chaptersFrom(parser.parse(body));

  List<Chapter> _chaptersFrom(dom.Document document) {
    final chapters = <Chapter>[];
    final seen = <String>{};
    for (final row in document.querySelectorAll(config.chapterListSelector)) {
      final link =
          row.querySelector('a[title]') ??
          row.querySelector('a[href*="/read/"]');
      if (link == null) continue;
      final href = config.absoluteUrl(link.attributes['href'] ?? '');
      if (href.isEmpty || !seen.add(href)) continue;
      final title = _cleanText(
        link.text.isNotEmpty ? link.text : (link.attributes['title'] ?? ''),
      );
      if (title.isEmpty) continue;
      if (config.stripNumericChapterTitles &&
          RegExp(r'^\d+$').hasMatch(title)) {
        continue;
      }
      final meta = row.querySelector('div.meta_r');
      chapters.add(
        Chapter(
          id: href,
          title: title,
          chapterNumber: _chapterNumber(title, href),
          releaseDate: meta == null ? null : _dateFromMeta(meta.text),
          url: href,
        ),
      );
    }
    return chapters;
  }

  String? _dateFromMeta(String raw) {
    final text = _cleanText(raw);
    if (text.isEmpty) return null;
    final comma = text.lastIndexOf(', ');
    if (comma >= 0) {
      final parsed = config.parseDate(text.substring(comma + 2));
      if (parsed != null) return parsed;
    }
    final parsed = config.parseDate(text);
    if (parsed != null) return parsed;
    final dotted = RegExp(r'\d{4}[.\-/]\d{1,2}[.\-/]\d{1,2}').firstMatch(text);
    if (dotted != null) return config.parseDate(dotted.group(0));
    final relative = RegExp(
      r'\d+\s+\w+\s+ago',
      caseSensitive: false,
    ).firstMatch(text);
    return relative == null ? null : config.parseDate(relative.group(0));
  }

  String _chapterNumber(String title, String url) {
    final labelled = RegExp(
      r'\b(?:chapter|capitolo|cap[ií]tulo|ch\.?)\s*(\d+(?:\.\d+)?)',
      caseSensitive: false,
    ).firstMatch(title);
    if (labelled != null) return labelled.group(1)!;

    final segments = Uri.tryParse(url)?.pathSegments ?? const <String>[];
    for (final segment in segments.reversed) {
      if (RegExp(r'^\d+(?:\.\d+)?$').hasMatch(segment)) return segment;
    }
    final first = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(title);
    return first?.group(1) ?? '';
  }

  @override
  Future<List<String>> getPageUrls(String chapterId) async {
    try {
      final body = await _fetchReaderHtml(config.mangaUrl(chapterId));
      if (body.isEmpty) return <String>[];
      return parsePageUrls(body);
    } catch (_) {
      return <String>[];
    }
  }

  /// Public for fixture-backed parser tests: the reader page's `var pages`.
  List<String> parsePageUrls(String body) {
    final match = _pagesRegex.firstMatch(body);
    if (match == null) return <String>[];
    try {
      final decoded = jsonDecode(match.group(1)!) as List;
      final urls = <String>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final url = item['url'];
        if (url == null) continue;
        final resolved = config.absoluteUrl('$url');
        if (resolved.isNotEmpty) urls.add(resolved);
      }
      return urls;
    } catch (_) {
      return <String>[];
    }
  }

  /// Fetches a series or reader page, clearing FoolSlide's adult notice.
  ///
  /// The gate is a POST of `adult=true` to the same URL; sites flagged in the
  /// config go straight to that request, while the rest are probed once so a
  /// newly gated site keeps working without a code change.
  Future<String> _fetchReaderHtml(String url) async {
    if (config.adultGate) {
      final posted = await postText(url, form: const {'adult': 'true'});
      if (posted.isNotEmpty && !_isAdultGate(posted)) return posted;
    }
    final body = await grabText(url);
    if (body.isEmpty || !_isAdultGate(body)) return body;
    final posted = await postText(url, form: const {'adult': 'true'});
    return posted.isEmpty ? body : posted;
  }

  static bool _isAdultGate(String body) {
    final lower = body.toLowerCase();
    return lower.contains('adult content notice') ||
        lower.contains('name="adult"');
  }

  String _cleanText(String value) => value.replaceAll(_whitespace, ' ').trim();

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
