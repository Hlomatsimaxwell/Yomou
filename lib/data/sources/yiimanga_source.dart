import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import '../models/yiimanga_site_config.dart';
import 'source_network.dart';

/// One generic source for every Yiimanga-themed site.
///
/// The upstream multisrc driver has one base class whose subclasses only
/// override paths, a search parameter, an optional popular category, one of
/// three detail-page markup generations, and the Spanish genre list/URL.
/// Those differences are all in [YiimangaSiteConfig]; this parser never checks
/// a host name.
class YiimangaSource extends DioSource implements MangaSource {
  YiimangaSource(this.config);

  final YiimangaSiteConfig config;

  static final RegExp _numberRegex = RegExp(r'(\d+(?:\.\d+)?)');
  static final RegExp _genreSlugRegex =
      RegExp(r'/(?:genre|genero)/([^/?#]+)/?', caseSensitive: false);

  /// Upstream's Spanish sites list no genres on their home pages, so the
  /// extension ships this fixed list for them.
  static const Map<String, String> spanishGenres = {
    'Todos': '',
    'Acción': 'accion',
    'Adulto': 'adulto',
    'Aventura': 'aventura',
    'Ciencia ficción': 'ciencia-ficcion',
    'Comedia': 'comedia',
    'Drama': 'drama',
    'Ecchi': 'ecchi',
    'Familia': 'familia',
    'Fantasía': 'fantasia',
    'Harem': 'harem',
    'Isekai': 'isekai',
    'Josei': 'josei',
    'Maduro': 'maduro',
    'Magia': 'magia',
    'Recuentos de la vida': 'recuentos-de-la-vida',
    'Reencarnación': 'reencarnacion',
    'Romance': 'romance',
    'Seinen': 'seinen',
    'Shonen': 'shonen',
    'Sin censura': 'sin-censura',
    'Smut': 'smut',
    'Sobrenatural': 'sobrenatural',
    'Supervivencia': 'supervivencia',
    'Vida escolar': 'vida-escolar',
  };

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
        // Several sites' image CDNs answer 500 to a bare page request.
        'Referer': '${config.baseUrl}/',
      };

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    try {
      if (!config.hasPopularPath && !config.isHomePopular) {
        return await getLatestUpdates(page: page);
      }
      final url = config.isHomePopular
          ? config.baseUrl
          : config.popularUrl(page);
      final body = await grabText(url);
      return parseList(body, popular: true);
    } catch (_) {
      return <Manga>[];
    }
  }

  /// Latest updates use the same `.latest-item` / `.list-item` rows as the
  /// popular category listing.
  Future<List<Manga>> getLatestUpdates({int page = 1}) async {
    try {
      return parseList(await grabText(config.latestUrl(page)));
    } catch (_) {
      return <Manga>[];
    }
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    if (query.trim().isEmpty) return getPopularManga(page: page);
    try {
      return parseList(
        await grabText(config.searchUrl(query, page: page)),
      );
    } catch (_) {
      return <Manga>[];
    }
  }

  @override
  Future<List<Manga>> searchMangaByTags(List<String> tags, {int page = 1}) async {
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
      return parseList(await grabText(config.genreUrl(slugs.first, page)));
    } catch (_) {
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

  /// Genre label -> slug pairs, mirroring upstream's `fetchFilterData`.
  Future<Map<String, String>> _genrePairs() async {
    if (config.genreMode == 'spanish') return Map.of(spanishGenres);
    final pairs = <String, String>{};
    try {
      final document = parser.parse(await grabText(config.baseUrl));
      for (final link in document.querySelectorAll('a[href]')) {
        final href = link.attributes['href'] ?? '';
        final match = _genreSlugRegex.firstMatch(href);
        if (match == null) continue;
        final label = link.text.replaceAll(RegExp(r'\s+'), ' ').trim();
        final slug = match.group(1)!.trim();
        if (label.isEmpty || slug.isEmpty) continue;
        pairs.putIfAbsent(label, () => slug);
      }
    } catch (_) {
      // No genre links (Manhwaddict and ManhwaGalaxy publish none).
    }
    return pairs;
  }

  /// Public for fixture-backed parser tests. `popular: true` selects the
  /// home-page carousel on sites that have no paginated popular category.
  List<Manga> parseList(String body, {bool popular = false}) {
    if (body.isEmpty) return <Manga>[];
    final document = parser.parse(body);
    final selector = (popular && config.isHomePopular)
        ? '.item-move'
        : '.latest-list .latest-item, .list .list-item';
    final result = <Manga>[];
    final seen = <String>{};
    for (final card in document.querySelectorAll(selector)) {
      final link = _firstElement(
        card,
        popular && config.isHomePopular
            ? const ['.name a[href]', 'a[href]']
            : const ['.latest-right a[href]', '.item-title a[href]', 'a[href]'],
      );
      if (link == null) continue;
      final href = _absolute(link.attributes['href'] ?? '');
      final title = _titleFrom(link);
      if (href.isEmpty || title.isEmpty || !seen.add(href)) continue;
      final image = _firstElement(
        card,
        popular && config.isHomePopular
            ? const ['img']
            : const ['.latest-left img', '.item-img img', 'img'],
      );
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

  String _titleFrom(dom.Element link) {
    final heading = link.querySelector('h1, h2, h3, h4');
    final raw = heading?.text ??
        link.attributes['title'] ??
        link.attributes['aria-label'] ??
        link.text;
    return raw.replaceAll(RegExp(r'\s+'), ' ').trim();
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

  @override
  Future<MangaDetails?> getMangaDetails(String mangaId) async {
    try {
      final body = await grabText(config.mangaUrl(mangaId));
      if (body.isEmpty) return null;
      return parseDetails(body, mangaId);
    } catch (_) {
      return null;
    }
  }

  /// Public for fixture-backed parser tests. All three detail generations
  /// share the same information; only the selectors differ, chosen by config.
  MangaDetails parseDetails(String body, String mangaId) {
    final document = parser.parse(body);
    final title = (document.querySelector(_titleSelector)?.text ?? '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
    final resolvedTitle = title.isEmpty ? mangaId : title;

    var cover = _imageUrl(document.querySelector(_coverSelector));
    if (cover.isEmpty) {
      cover = _absolute(
        document.querySelector('meta[property="og:image"]')?.attributes['content'] ??
            '',
      );
    }

    final summary = document.querySelector(_descriptionSelector);
    final description = summary == null
        ? ''
        : summary.querySelectorAll('p, li').isNotEmpty
            ? summary.querySelectorAll('p, li')
                .map((block) => block.text.replaceAll(RegExp(r'\s+'), ' ').trim())
                .where((text) => text.isNotEmpty)
                .join('\n\n')
            : summary.text.replaceAll(RegExp(r'\s+'), ' ').trim();

    var author = _infoText(document, const [
      'Author(s)', 'Author', 'Autores', 'Autor',
    ]) ?? '';
    if (author.isEmpty) {
      author = _infoText(document, const [
        'Artist(s)', 'Artist', 'Artistas',
      ]) ?? '';
    }
    final statusRaw = _infoText(document, const ['Status', 'Estado']) ??
        (config.detailStyle == 'manga-detail'
            ? document.querySelector('.manga-detail .info p.type')?.text.trim() ??
                ''
            : '');
    final genres = _infoText(document, const [
      'Genres', 'Genre(s)', 'Géneros', 'Generos',
    ]) ?? '';
    final tags = genres
        .split(',')
        .map((tag) => tag.replaceAll(RegExp(r'\s*,\s*$'), '').trim())
        .where((tag) => tag.isNotEmpty)
        .toList();

    final alt = _infoText(document, const [
      'Alternative', 'Alternative(s)', 'Alternativas',
    ]) ??
        (document.querySelector(
              '.main-info-list li > h4, .manga-detail .info h6',
            )
                ?.text
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim() ??
            '');
    final synopsis = <String>[
      if (description.isNotEmpty) description,
      if (alt.isNotEmpty) 'Alternative names: $alt',
    ].join('\n\n');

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

  String get _titleSelector => switch (config.detailStyle) {
        'post-title' => '.post-title h1',
        'manga-detail' => '.manga-detail .info h1',
        _ => 'h1.main-info-title',
      };

  String get _coverSelector => switch (config.detailStyle) {
        'post-title' => '.summary_image img',
        'manga-detail' => '.manga-detail .poster img',
        _ => 'img.img-cover',
      };

  String get _descriptionSelector => switch (config.detailStyle) {
        'post-title' => '.dsct',
        'manga-detail' => '.description-summary',
        _ => '.short-desc-content',
      };

  String get _chapterSelector => switch (config.detailStyle) {
        'post-title' => 'ul.row-content-chapter li',
        'manga-detail' => '.list-items li.item',
        _ => 'ul.chapter-list li',
      };

  String get _infoHeadingSelector => switch (config.detailStyle) {
        'post-title' => '.post-content_item .summary-heading > h5',
        'manga-detail' => '.info-item > span.sh',
        _ => '.main-info-list li > h5',
      };

  /// Reads the value of a labelled detail row. Upstream uses three different
  /// row shapes but the same labels; the value is either the heading's next
  /// sibling or the sibling of its wrapper.
  String? _infoText(dom.Document document, List<String> labels) {
    final wanted = labels.map((label) => label.toLowerCase()).toSet();
    for (final heading in document.querySelectorAll(_infoHeadingSelector)) {
      final label = heading.text
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim()
          .replaceAll(RegExp(r'[:-\s]+$'), '');
      if (!wanted.contains(label.toLowerCase())) continue;
      dom.Element? value;
      switch (config.detailStyle) {
        case 'post-title':
          value = heading.parent?.nextElementSibling;
        case 'manga-detail':
          value = heading.nextElementSibling;
        default:
          value = heading.nextElementSibling ?? heading.parent;
      }
      if (value == null) continue;
      final text = _names(value);
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  /// Upstream's `names()` keeps each linked name's own text, ignoring the
  /// comma spans the theme inserts between links.
  String _names(dom.Element value) {
    final links = value.querySelectorAll('a');
    if (links.isEmpty) {
      return value.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    return links
        .map(
          (link) => link.text
              .replaceAll(RegExp(r'\s*,\s*$'), '')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim(),
        )
        .where((name) => name.isNotEmpty)
        .join(', ');
  }

  String _normalizeStatus(String raw) {
    final value = raw.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();
    if (value.contains('ongoing') ||
        value.contains('en curso') ||
        value.contains('publicandose')) {
      return 'ongoing';
    }
    if (value.contains('completed') ||
        value.contains('complete') ||
        value.contains('finalizado')) {
      return 'completed';
    }
    if (value.contains('dropped') || value.contains('cancel')) return 'cancelled';
    if (value.contains('paused') || value.contains('hiatus')) return 'hiatus';
    return '';
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    try {
      final body = await grabText(config.mangaUrl(mangaId));
      if (body.isEmpty) return <Chapter>[];
      return parseChapters(body);
    } catch (_) {
      return <Chapter>[];
    }
  }

  /// Public for fixture-backed parser tests. The three detail generations
  /// differ only in their chapter-row selector and where the date lives.
  List<Chapter> parseChapters(String body) {
    final document = parser.parse(body);
    final chapters = <Chapter>[];
    final seen = <String>{};
    for (final row in document.querySelectorAll(_chapterSelector)) {
      final link = row.localName == 'a' ? row : row.querySelector('a[href]');
      if (link == null) continue;
      final href = _absolute(link.attributes['href'] ?? '');
      if (href.isEmpty || !seen.add(href)) continue;

      final named = row.querySelector('.chapter-name');
      final spans = row.querySelectorAll('span');
      final titleSource = named ??
          (config.detailStyle == 'manga-detail' && spans.isNotEmpty
              ? spans.first
              : link);
      final title = titleSource.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (title.isEmpty) continue;

      final dateElement = row.querySelector('.ct-update, .chapter-time');
      var dateRaw = dateElement?.text.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
      if (dateRaw.isEmpty && spans.length > 1) {
        dateRaw = spans.elementAt(1).text.replaceAll(RegExp(r'\s+'), ' ').trim();
      }
      chapters.add(
        Chapter(
          id: href,
          title: title,
          chapterNumber: _numberRegex.firstMatch(title)?.group(1) ?? '',
          releaseDate: config.parseDate(dateRaw),
          url: href,
        ),
      );
    }
    return chapters;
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
    } catch (_) {
      // The Updates feed treats an unknown date as "unknown".
    }
    return null;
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

  /// Public for fixture-backed parser tests. Both reader generations put one
  /// scan per `<img>` inside a `reading-content` / `read-content` container.
  List<String> parsePageImages(String body) {
    if (body.trim().isEmpty) return <String>[];
    final document = parser.parse(body);
    final pages = <String>[];
    final seen = <String>{};
    for (final image
        in document.querySelectorAll('.reading-content img, .read-content img')) {
      var raw = (image.attributes['src'] ?? '').trim();
      if (raw.isEmpty) raw = (image.attributes['data-src'] ?? '').trim();
      final url = _absolute(raw);
      if (url.isNotEmpty && seen.add(url)) pages.add(url);
    }
    return pages;
  }
}
