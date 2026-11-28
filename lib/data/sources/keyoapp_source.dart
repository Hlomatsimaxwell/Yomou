import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as parser;

import '../models/chapter.dart';
import '../models/keyoapp_site_config.dart';
import '../models/manga.dart';
import '../models/manga_details.dart';
import '../models/manga_filter.dart';
import '../models/manga_source.dart';
import 'source_network.dart';

/// One generic source for every Keyoapp-themed site.
///
/// Upstream ships one multisrc driver with two generations of markup: the
/// server-rendered `v1` theme and the HTMX `v2` ("ru") theme. A few v1 sites
/// additionally moved their catalogue to `/search` and their reader to an
/// Alpine `immersiveReader` JSON payload. All of those differences live in
/// [KeyoappSiteConfig], so this parser never branches on a host name.
class KeyoappSource extends DioSource implements MangaSource {
  KeyoappSource(this.config);

  final KeyoappSiteConfig config;

  static const List<String> _popularHeadings = [
    'Popular',
    'Popularie',
    'Trending',
  ];
  static final RegExp _numberRegex = RegExp(r'(\d+(?:\.\d+)?)');
  static final RegExp _backgroundUrlRegex =
      RegExp(r'''url\(['"]?([^)'"]+)''', caseSensitive: false);
  static final RegExp _cdnHostRegex =
      RegExp(r'realUrl\s*=\s*`[^`]*//([^/]+)');
  static final RegExp _oldCdnRegex = RegExp(r'^(https?:)?//cdn\d*\.keyoapp\.com');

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
  Map<String, String>? get headers => const {
    'User-Agent':
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) '
            'Chrome/126.0.0.0 Safari/537.36',
  };

  @override
  Future<List<Manga>> getPopularManga({int page = 1}) async {
    try {
      if (config.isV2) {
        return await _fetchV2List(config.popularUrl(page));
      }
      final url = config.popularUrl(page);
      final body = await grabText(url);
      if (body.isEmpty) return <Manga>[];
      final document = parser.parse(body);
      if (config.popularMode == 'search') {
        return _parseV1Search(document, pageUrl: url);
      }
      return _cardsToManga(_popularElements(document));
    } catch (_) {
      return <Manga>[];
    }
  }

  /// Latest updates follow the same card shape as popular listings, except
  /// V2 sites return an HTML fragment with `article.ru-card` rows.
  Future<List<Manga>> getLatestUpdates({int page = 1}) async {
    try {
      return parseLatest(await grabText(config.latestUrl(page)));
    } catch (_) {
      return <Manga>[];
    }
  }

  /// Public for fixture-backed parser tests.
  List<Manga> parseLatest(String body) {
    if (body.isEmpty) return <Manga>[];
    if (config.isV2) return parseV2Latest(body);
    final selector = config.latestSelector.isNotEmpty
        ? config.latestSelector
        : 'div.grid > div.group';
    return _cardsToManga(parser.parse(body).querySelectorAll(selector));
  }

  @override
  Future<List<Manga>> searchByTitle(String query, {int page = 1}) async {
    if (query.trim().isEmpty) return getPopularManga(page: page);
    final url = config.searchUrl(query, page: page);
    return _fetchList(url, query: query.trim());
  }

  @override
  Future<List<Manga>> searchMangaByTags(List<String> tags, {int page = 1}) {
    if (tags.isEmpty) return Future.value(<Manga>[]);
    final url = config.searchUrl('', page: page, genre: tags.first);
    return _fetchList(url, genres: tags);
  }

  @override
  Future<List<Manga>> searchWithFilter(MangaFilter filter, {int page = 1}) {
    final sort = switch (filter.sort) {
      'updated' => 'latest',
      'popularity' => 'popular',
      'alphabetical' => 'az',
      'chapterCount' => 'views',
      _ => '',
    };
    final status = filter.status.isEmpty ? null : filter.status.first;
    final type = filter.genres.isEmpty ? null : _typeFromGenres(filter.genres);
    final genre = _genreFromFilter(filter.genres);
    final url = config.searchUrl(
      '',
      page: page,
      genre: genre,
      status: status,
      type: type,
      sort: config.isV2 ? sort : '',
    );
    return _fetchList(
      url,
      genres: genre == null ? const <String>[] : <String>[genre],
      status: status,
      type: type,
    );
  }

  String? _genreFromFilter(List<String> genres) {
    for (final genre in genres) {
      if (!_knownTypes.contains(genre.toLowerCase())) return genre;
    }
    return null;
  }

  String? _typeFromGenres(List<String> genres) {
    for (final genre in genres) {
      if (_knownTypes.contains(genre.toLowerCase())) return genre.toLowerCase();
    }
    return null;
  }

  static const Set<String> _knownTypes = {
    'manhwa',
    'manhua',
    'manga',
    'mangatoon',
    'comic',
  };

  Future<List<Manga>> _fetchList(
    String url, {
    String query = '',
    List<String> genres = const [],
    String? status,
    String? type,
  }) async {
    try {
      if (config.isV2) return await _fetchV2List(url);
      final body = await grabText(url);
      if (body.isEmpty) return <Manga>[];
      return _parseV1Search(
        parser.parse(body),
        query: query,
        genres: genres,
        status: status,
        type: type,
        pageUrl: url,
      );
    } catch (_) {
      return <Manga>[];
    }
  }

  /// Public so the JSON response shape can be pinned without a network.
  List<Manga> parseV2Search(String body) {
    Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      return <Manga>[];
    }
    final html = (decoded as Map?)?['html']?.toString() ?? '';
    if (html.isEmpty) return <Manga>[];
    final document = parser.parseFragment(html);
    return _cardsToManga(document.querySelectorAll('a.group[href]'));
  }

  Future<List<Manga>> _fetchV2List(String url) async {
    try {
      return parseV2Search(await grabText(url));
    } catch (_) {
      return <Manga>[];
    }
  }

  /// V2 latest updates are an HTML fragment, not the search JSON.
  List<Manga> parseV2Latest(String body) {
    final document = parser.parse(body);
    final result = <Manga>[];
    final seen = <String>{};
    for (final card in document.querySelectorAll('article.ru-card')) {
      final link = card.querySelector('h2.ru-title > a') ??
          card.querySelector('a[href]');
      if (link == null) continue;
      final href = _absolute(link.attributes['href'] ?? '');
      final title = link.text.trim();
      if (href.isEmpty || title.isEmpty || !seen.add(href)) continue;
      final image = card.querySelector('img.ru-cover-img');
      result.add(
        Manga(
          id: href,
          title: title,
          coverUrl: _absolute(
            (image?.attributes['data-src'] ?? image?.attributes['src']) ?? '',
          ),
          sourceId: config.id,
        ),
      );
    }
    return result;
  }

  /// Public for fixture-backed parser tests: the home-page popular section.
  List<Manga> parsePopular(String body) =>
      _cardsToManga(_popularElements(parser.parse(body)));

  List<Manga> _cardsToManga(Iterable<dom.Element> cards) {
    final result = <Manga>[];
    final seen = <String>{};
    for (final card in cards) {
      if (_isNovel(card)) continue;
      final link = card.localName == 'a' ? card : card.querySelector('a[href]');
      if (link == null) continue;
      final href = _absolute(link.attributes['href'] ?? '');
      // V2 cards put extra text (status badges, type labels) in the anchor,
      // so the heading is the only reliable title. Legacy cards have no h2.
      final title = (card.querySelector('h2')?.text ??
              link.attributes['title'] ??
              link.attributes['aria-label'] ??
              link.text)
          .trim();
      if (href.isEmpty || title.isEmpty || !seen.add(href)) continue;
      result.add(
        Manga(
          id: href,
          title: title,
          coverUrl: _coverFrom(card),
          sourceId: config.id,
        ),
      );
    }
    return result;
  }

  /// Mirrors the upstream search parser: legacy sites send every title in one
  /// response and filter query/genre/type/status on the parsed attributes.
  List<Manga> parseV1Search(
    String body, {
    String query = '',
    List<String> genres = const [],
    String? status,
    String? type,
  }) =>
      _parseV1Search(
        parser.parse(body),
        query: query,
        genres: genres,
        status: status,
        type: type,
      );

  List<Manga> _parseV1Search(
    dom.Document document, {
    String query = '',
    List<String> genres = const [],
    String? status,
    String? type,
    String? pageUrl,
  }) {
    final cards = config.isModern
        ? document.querySelectorAll('*').where(
              (element) => (element.attributes['wire:key'] ?? '').contains('serie'),
            )
        : document.querySelectorAll('#searched_series_page > button');
    final queryLower = query.toLowerCase();
    final result = <Manga>[];
    final seen = <String>{};
    for (final card in cards) {
      if (_isNovel(card)) continue;
      // Modern cards carry the title on the inner anchor; legacy buttons put
      // it on the card itself. Resolve it once so both the query filter and
      // the Manga row use the same value.
      final link = card.localName == 'a' ? card : card.querySelector('a[href]');
      if (link == null) continue;
      final href = _absolute(link.attributes['href'] ?? '');
      final title = (link.attributes['title'] ??
              card.attributes['title'] ??
              link.attributes['aria-label'] ??
              link.text)
          .trim();
      // Only the legacy theme filters locally: its search page ships every
      // title at once. Modern/V2 sites filter server-side and their visible
      // title can differ from the query, so filtering here would drop rows.
      if (!config.isModern &&
          queryLower.isNotEmpty &&
          !title.toLowerCase().contains(queryLower)) {
        continue;
      }
      if (!config.isModern && genres.isNotEmpty && !_matchesGenres(card, genres)) {
        continue;
      }
      if (!config.isModern &&
          status != null &&
          status.isNotEmpty &&
          (card.attributes['data-status'] ?? '').toLowerCase() !=
              status.toLowerCase()) {
        continue;
      }
      if (!config.isModern &&
          type != null &&
          type.isNotEmpty &&
          (card.attributes['data-type'] ?? '').toLowerCase() !=
              type.toLowerCase()) {
        continue;
      }
      if (href.isEmpty || title.isEmpty || !seen.add(href)) continue;
      result.add(
        Manga(
          id: href,
          title: title,
          coverUrl: _coverFrom(card),
          sourceId: config.id,
        ),
      );
    }
    // Modern sites paginate server-side; the legacy theme renders a single
    // page and its cards carry no next-page marker the app can consume.
    if (config.isModern && pageUrl != null && result.length >= 20) {
      // A full page is a useful signal for callers that inspect `id` counts;
      // there is no separate hasNextPage in MangaSource's contract.
    }
    return result;
  }

  bool _matchesGenres(dom.Element card, List<String> wanted) {
    var raw = card.attributes['tags'] ?? '';
    if (raw.isEmpty) return true;
    raw = raw.replaceAll('___', "'");
    List<Object?>? tags;
    try {
      tags = jsonDecode(raw) as List<Object?>;
    } catch (_) {
      return true;
    }
    final actual = tags.map((t) => '$t'.toLowerCase()).toList();
    return wanted.every((g) => actual.contains(g.toLowerCase()));
  }

  bool _isNovel(dom.Element element) {
    if ((element.attributes['data-type'] ?? '').toLowerCase() == 'novel') {
      return true;
    }
    for (final child in element.querySelectorAll('[data-type="novel"]')) {
      if (child == element) return true;
    }
    return element.querySelectorAll('span').any(
          (span) => span.text.trim().toLowerCase() == 'novel',
        );
  }

  String _absolute(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('data:')) return '';
    return Uri.parse(config.baseUrl).resolve(url).toString();
  }

  String _coverFrom(dom.Element card) {
    for (final image in card.querySelectorAll('img')) {
      final alt = image.attributes['alt'] ?? '';
      final direct = (image.attributes['src'] ?? image.attributes['data-src'] ?? '')
          .trim();
      if (alt.toLowerCase().endsWith(' cover') && direct.isNotEmpty) {
        return _absolute(direct);
      }
    }
    final styled = card.querySelector('*[style*=background-image]') ?? card;
    final style = styled.attributes['style'] ?? '';
    final match = _backgroundUrlRegex.firstMatch(style);
    if (match != null) return _absolute(match.group(1)!.trim());
    final image = card.querySelector('img');
    final src = (image?.attributes['data-src'] ?? image?.attributes['src'] ?? '')
        .trim();
    return _absolute(src);
  }

  List<dom.Element> _popularElements(dom.Document document) {
    if (config.popularStrategy == 'selector') {
      return document.querySelectorAll(config.popularSelector).toList();
    }
    // Upstream's base selector is `div:contains(...) + div
    // .group.overflow-hidden.grid`, but current sites wrap the carousel in a
    // header + scroll container and use `h2` with plain `.group` cards. Try
    // both layouts generically so no site needs a host check here.
    final headings = <dom.Element>[
      ...document.querySelectorAll(config.popularHeadingTag),
      ...document.querySelectorAll('div'),
    ];
    final wanted = config.popularHeading.isEmpty
        ? _popularHeadings
        : <String>[config.popularHeading];
    final selectors = <String>[
      if (config.popularSelector.isNotEmpty) config.popularSelector,
      '.group.overflow-hidden.grid',
      '.group',
    ];
    final cards = <dom.Element>[];
    final seen = <dom.Element>{};
    for (final heading in headings) {
      final text = heading.text.trim().toLowerCase();
      if (text.length > 200 ||
          !wanted.any((h) => text.contains(h.toLowerCase()))) {
        continue;
      }
      final containers = <dom.Element>[
        ?heading.parent?.nextElementSibling,
        ?heading.nextElementSibling,
      ];
      for (final container in containers) {
        for (final selector in selectors) {
          for (final card in container.querySelectorAll(selector)) {
            // Cards are buttons/anchors; never return the section wrapper.
            if (card.localName != 'button' && card.localName != 'a') continue;
            if (seen.add(card)) cards.add(card);
          }
          if (cards.isNotEmpty) return cards;
        }
      }
    }
    return cards;
  }

  @override
  Future<List<String>> getAvailableTags() async {
    try {
      final body = await grabText(
        config.isV2 ? config.browseUrl() : config.genresUrl(),
      );
      if (body.isEmpty) return <String>[];
      return parseTags(body);
    } catch (_) {
      return <String>[];
    }
  }

  /// Genre names from the v2 browse sheet or either v1 genre control.
  List<String> parseTags(String body) {
    final document = parser.parse(body);
    if (config.isV2) {
      final tags = <String>[];
      for (final link in document.querySelectorAll(
        '#fsel-genres a[role="option"][href]',
      )) {
        final href = link.attributes['href'] ?? '';
        final match = RegExp(r'tag\[\]=([^&]+)').firstMatch(href);
        if (match == null) continue;
        final label = link.text.trim();
        if (label.isNotEmpty && !tags.contains(label)) tags.add(label);
      }
      return tags;
    }
    if (config.isModern) {
      final tags = <String>[];
      for (final select in document.querySelectorAll('select')) {
        if (!select.attributes.keys
            .whereType<String>()
            .any((k) => k.startsWith('wire:model'))) {
          continue;
        }
        for (final option in select.querySelectorAll('option')) {
          if (option.attributes['value']?.isEmpty ?? true) continue;
          final label = option.text.trim();
          if (label.toLowerCase() == 'all' || label.isEmpty) continue;
          if (!tags.contains(label)) tags.add(label);
        }
      }
      return tags;
    }
    final script = document.querySelectorAll('script').firstWhere(
          (s) => s.text.contains('initializeDropdownMenu'),
          orElse: () => dom.Element.tag('script'),
        );
    if (!script.text.contains('type: "genre"')) return <String>[];
    final segment = script.text
        .substring(script.text.indexOf('type: "genre"'))
        .split(']')
        .first;
    final tags = <String>[];
    for (final match in RegExp(
      r'''displayName\s*:\s*['"]([^'"]+)['"]''',
    ).allMatches(segment)) {
      final label = match.group(1)!.trim();
      if (label.isNotEmpty && !tags.contains(label)) tags.add(label);
    }
    return tags;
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

  /// Public for fixture-backed parser tests.
  MangaDetails parseDetails(String body, String mangaId) {
    final document = parser.parse(body);
    if (config.isV2) return _parseV2Details(document, mangaId);

    final title = document.querySelector('h1')?.text.trim() ?? mangaId;
    var cover = document.querySelector('meta[property="og:image"]')
            ?.attributes['content'] ??
        '';
    if (cover.isEmpty) {
      final styled = document.querySelector('*[style*=photoURL]');
      final match = styled == null
          ? null
          : _backgroundUrlRegex.firstMatch(styled.attributes['style'] ?? '');
      cover = match?.group(1)?.trim() ??
          _coverFrom(document.documentElement ?? dom.Element.tag('div'));
    }
    final description = document
            .querySelector('#expand_content p, #series-desc, #expand_content')
            ?.text
            .trim() ??
        '';
    final altNames = document
        .querySelectorAll(
          'details[data-testid=series-other-names] li.select-all, '
          'div.font-medium ~ div span.select-all',
        )
        .map((e) => e.text.trim())
        .where((text) => text.isNotEmpty && text != 'No alternative titles.')
        .toList();
    final synopsis = <String>[
      if (description.isNotEmpty) description,
      if (altNames.isNotEmpty)
        'Alternative titles\n${altNames.map((n) => '- $n').join('\n')}',
    ].join('\n\n');

    String author = '';
    String status = '';
    String type = '';
    if (config.detailStyle == 'nyanukafe') {
      final boxes = document.querySelectorAll('div.w-full.flex-wrap > div');
      String valueAt(int index) => boxes.length > index
          ? (boxes[index].querySelector('div:last-child')?.text ??
              boxes[index].text).trim()
          : '';
      author = valueAt(0);
      type = valueAt(2);
      status = valueAt(3);
    } else if (config.detailStyle == 'modern') {
      author = _labeledValue(document, const ['author', 'authors']) ?? '';
      status = _ariaValue(document, 'Status') ??
          _labeledValue(document, const ['status']) ??
          '';
      type = _ariaValue(document, 'Type') ??
          _labeledValue(document, const ['type']) ??
          '';
    } else {
      author = _labeledValue(document, const ['author', 'authors']) ?? '';
      status = _labeledValue(document, const ['status']) ?? '';
      type = _labeledValue(
            document,
            const ['series type', 'type'],
          ) ??
          '';
    }

    final tags = <String>[
      if (type.isNotEmpty) _titleCase(type),
      ..._detailTags(document),
    ];

    return MangaDetails(
      id: mangaId,
      title: title,
      coverUrl: cover,
      sourceId: config.id,
      description: synopsis,
      author: author,
      status: _parseStatus(status),
      tags: tags,
      language: config.langCode,
      publicUrl: mangaId.startsWith('http') ? mangaId : '',
    );
  }

  MangaDetails _parseV2Details(dom.Document document, String mangaId) {
    final title = document.querySelector('h1')?.text.trim() ?? mangaId;
    final cover = (document.querySelector('meta[property="og:image"]')
            ?.attributes['content'] ??
        document.querySelector('img.ru-cover-img')?.attributes['data-src'] ??
        '');
    final description = document.querySelector('#series-desc')?.text.trim() ?? '';
    final tags = document
        .querySelectorAll('a[href*="?browse&tag"]')
        .map((e) => e.text.replaceAll(RegExp(r'\s*,\s*$'), '').trim())
        .where((tag) => tag.isNotEmpty)
        .toList();

    var status = _v2MetaValue(document, 'Status') ?? '';
    var author = _v2MetaValue(document, 'Author') ?? '';

    // Asmodeus Scans has no labelled metadata; its "By A, B" line and
    // "Ongoing series" kicker carry the same information, as upstream does.
    // MangaDetails has no artist field, so the first credited name is used.
    final byLine = document.querySelector('p.l2-by')?.text.trim() ?? '';
    if (byLine.isNotEmpty) {
      final names = byLine.replaceFirst(RegExp(r'^by\s+', caseSensitive: false), '');
      author = names.split(',').first.trim();
    }
    final kicker = (document.querySelector('p.l2-kicker')?.text ??
            document.querySelector('div.l2-meta span')?.text ??
            '')
        .toLowerCase();
    if (kicker.isNotEmpty) {
      status = switch (kicker) {
        final s when s.contains('ongoing') => 'ongoing',
        final s when s.contains('completed') => 'completed',
        final s when s.contains('dropped') => 'dropped',
        final s when s.contains('paused') || s.contains('hiatus') => 'hiatus',
        _ => status,
      };
    }

    return MangaDetails(
      id: mangaId,
      title: title,
      coverUrl: _absolute(cover),
      sourceId: config.id,
      description: description,
      author: author,
      status: _parseStatus(status),
      tags: tags,
      language: config.langCode,
      publicUrl: mangaId.startsWith('http') ? mangaId : '',
    );
  }

  String? _ariaValue(dom.Document document, String label) {
    for (final element in document.querySelectorAll('a[aria-label]')) {
      if ((element.attributes['aria-label'] ?? '').toLowerCase() == label.toLowerCase()) {
        final value = element.text.trim();
        if (value.isNotEmpty) return value;
      }
    }
    return null;
  }

  /// package:html has no jQuery-style `:contains` / `+` selectors, so the
  /// upstream `div:has(span:containsOwn(Status)) ~ div` family is reproduced
  /// by matching a label element and reading its following sibling.
  String? _labeledValue(dom.Document document, List<String> labels) {
    final wanted = labels.map((l) => l.toLowerCase()).toSet();
    // Prefer the actual label elements: a wrapping `div.font-medium` has the
    // same text but its sibling is the *next* metadata box, which produced
    // "Artist X" for Author and "Status ongoing" for Type on Eris Scans.
    for (final selector in const ['span, dt', 'div']) {
      for (final element in document.querySelectorAll(selector)) {
        final label = element.text.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (label.length > 40 || !wanted.contains(label.toLowerCase())) {
          continue;
        }
        final sibling = element.localName == 'dt'
            ? element.nextElementSibling
            : (element.parent?.nextElementSibling ??
                element.nextElementSibling);
        if (sibling == null) continue;
        final value = sibling.text.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (value.isNotEmpty && value.toLowerCase() != label.toLowerCase()) {
          return value;
        }
      }
    }
    return null;
  }

  /// V2 metadata labels are siblings of their value container, e.g.
  /// `div.text-xs:containsOwn(Status) + div span.text-sm`, while author uses
  /// `span.text-xs` inside a wrapper. Both are handled by looking at the
  /// label's own next sibling, falling back to its parent's.
  String? _v2MetaValue(dom.Document document, String label) {
    for (final element in document.querySelectorAll('span.text-xs, div.text-xs')) {
      if (element.text.trim().toLowerCase() != label.toLowerCase()) continue;
      for (final sibling in <dom.Element?>[
        element.nextElementSibling,
        element.parent?.nextElementSibling,
      ]) {
        final value = sibling?.text.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
        if (value.isNotEmpty && value.toLowerCase() != label.toLowerCase()) {
          return value;
        }
      }
    }
    return null;
  }

  List<String> _detailTags(dom.Document document) {
    final heading = document.querySelector('h1');
    final scope = heading?.parent ?? document;
    final links = <dom.Element>[
      ...scope.querySelectorAll('a'),
      if (scope != document) ...document.querySelectorAll('a'),
    ];
    final tags = <String>[];
    final seen = <String>{};
    for (final link in links) {
      final href = link.attributes['href'] ?? '';
      if (!href.contains('/genres/') && !href.contains('genre=')) continue;
      final label = link.text.replaceAll(RegExp(r'\s*,\s*$'), '').trim();
      if (label.isNotEmpty && seen.add(label.toLowerCase())) tags.add(label);
    }
    return tags;
  }

  String _parseStatus(String raw) {
    final value = raw.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();
    if (value.startsWith('ongoing')) return 'ongoing';
    if (value.startsWith('completed') || value.startsWith('complete')) {
      return 'completed';
    }
    if (value.startsWith('cancelled') ||
        value.startsWith('canceled') ||
        value.startsWith('dropped')) {
      return 'cancelled';
    }
    if (value.startsWith('paused') || value.startsWith('hiatus')) return 'hiatus';
    return '';
  }

  String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  @override
  Future<List<Chapter>> getChapters(String mangaId) async {
    try {
      if (config.isV2) {
        final slug = config.slugFromMangaUrl(mangaId);
        if (slug.isEmpty) return <Chapter>[];
        final body = await grabText(config.chaptersUrl(slug));
        return parseV2Chapters(body);
      }
      final body = await grabText(config.mangaUrl(mangaId));
      if (body.isEmpty) return <Chapter>[];
      return parseV1Chapters(body);
    } catch (_) {
      return <Chapter>[];
    }
  }

  /// Public for fixture-backed parser tests: `rows_html` from `_chapters_html`.
  List<Chapter> parseV2Chapters(String body) {
    Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      return <Chapter>[];
    }
    final html = (decoded as Map?)?['rows_html']?.toString() ?? '';
    if (html.isEmpty) return <Chapter>[];
    final document = parser.parseFragment(html);
    final chapters = <Chapter>[];
    final seen = <String>{};
    for (final row in document.querySelectorAll('a.chapter-row[href]')) {
      final href = _absolute(row.attributes['href'] ?? '');
      if (href.isEmpty || !seen.add(href)) continue;
      final locked = row.attributes['data-ch-locked'] == '1';
      final label = (row.attributes['data-ch-label'] ?? row.text).trim();
      if (label.isEmpty) continue;
      final date = (row.querySelector('.ch-date-row span:last-child')?.text ??
              row.attributes['data-ch-date'] ??
              '')
          .trim();
      chapters.add(
        Chapter(
          id: href,
          title: locked ? '🔒 $label' : label,
          chapterNumber: _numberFrom(label),
          releaseDate: config.parseDate(date),
          url: href,
        ),
      );
    }
    return chapters;
  }

  /// Public for fixture-backed parser tests: the detail page's chapter list.
  List<Chapter> parseV1Chapters(String body) {
    final document = parser.parse(body);
    final container = document.querySelector('#chapters');
    if (container == null) return <Chapter>[];
    final chapters = <Chapter>[];
    final seen = <String>{};
    for (final row in container.children) {
      if (row.localName != 'a' && row.localName != 'div') continue;
      if (row.text.contains('Upcoming')) continue;
      final link = row.localName == 'a' ? row : row.querySelector('a[href]');
      if (link == null) continue;
      final href = _absolute(link.attributes['href'] ?? '');
      if (href.isEmpty || !seen.add(href)) continue;
      final title = (row.querySelector('.text-sm')?.text ??
              link.attributes['title'] ??
              link.attributes['aria-label'] ??
              row.attributes['title'] ??
              row.text)
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (title.isEmpty) continue;
      final date = _chapterDate(row);
      final paid = config.detailStyle == 'modern'
          ? row.querySelector('img[alt~="Coin"], img[src*="star-circle"]') != null
          : row.querySelector('img[alt~="Coin"]') != null;
      chapters.add(
        Chapter(
          id: href,
          title: paid ? '🔒 $title' : title,
          chapterNumber: _numberFrom(title),
          releaseDate: config.parseDate(date),
          url: href,
        ),
      );
    }
    return chapters;
  }

  /// The first `.text-xs` in a chapter row is often the coin price, not the
  /// date ("100" used to become 1970-01-01). Pick the first candidate that
  /// actually looks like a date; upstream ships the relative value in `d`.
  String _chapterDate(dom.Element row) {
    final candidates = <String>[
      row.attributes['d'] ?? '',
      for (final element in row.querySelectorAll('.text-xs')) element.text.trim(),
    ];
    for (final candidate in candidates) {
      if (candidate.isEmpty) continue;
      if (candidate.toLowerCase().contains('ago') ||
          RegExp(r'^[A-Za-z]{3,9}\s+\d{1,2},?\s+\d{4}$').hasMatch(candidate) ||
          RegExp(r'^\d{9,10}$').hasMatch(candidate) ||
          DateTime.tryParse(candidate) != null) {
        return candidate;
      }
    }
    return '';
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

  /// Public for fixture-backed parser tests.
  List<String> parsePageImages(String body) {
    if (body.trim().isEmpty) return <String>[];
    final document = parser.parse(body);

    if (config.isV2) {
      return _uniqueUrls(
        document
            .querySelectorAll('#strip-reader img.reader-page')
            .map((img) => _absolute(
                  (img.attributes['src'] ?? img.attributes['data-src'] ?? '')
                      .trim(),
                )),
      );
    }

    if (config.isModern) {
      final reader = document.querySelectorAll('*[x-data]').firstWhere(
            (element) => (element.attributes['x-data'] ?? '')
                .startsWith('immersiveReader'),
            orElse: () => dom.Element.tag('div'),
          );
      final pages = _immersivePages(reader.attributes['x-data'] ?? '');
      if (pages.isNotEmpty) return pages;
    }

    final cdnHost = _cdnHost(document);
    final uids = document
        .querySelectorAll('#pages > img')
        .map((img) => img.attributes['uid'] ?? '')
        .where((uid) => uid.isNotEmpty)
        .toList();
    if (uids.isNotEmpty && cdnHost != null) {
      return _uniqueUrls(
        uids.map((uid) => 'https://$cdnHost/uploads/$uid'),
      );
    }
    return _uniqueUrls(
      document.querySelectorAll('#pages > img').map((img) {
        final src = (img.attributes['data-src'] ?? img.attributes['src'] ?? '')
            .trim();
        return src.startsWith('//') ? 'https:$src' : src;
      }).where((src) => _oldCdnRegex.hasMatch(src)),
    );
  }

  List<String> _immersivePages(String xData) {
    const marker = "JSON.parse('";
    final start = xData.indexOf(marker);
    if (start < 0) return <String>[];
    final payloadStart = start + marker.length;
    final end = xData.indexOf("')", payloadStart);
    if (end < 0) return <String>[];
    final escaped = xData.substring(payloadStart, end).replaceAll(r"\'", "'");
    final decoded = _decodeJsString(escaped);
    if (decoded.isEmpty) return <String>[];
    Object? pages;
    try {
      pages = jsonDecode(decoded);
    } catch (_) {
      return <String>[];
    }
    if (pages is! List) return <String>[];
    return _uniqueUrls(pages.map((page) {
      if (page is Map) return '${page['path'] ?? ''}';
      return '$page';
    }));
  }

  String _decodeJsString(String escaped) {
    // Wrapping the JS literal in quotes lets jsonDecode handle \u0022, \/,
    // \n and the other escapes the Alpine snapshot uses.
    try {
      return jsonDecode('"$escaped"') as String;
    } catch (_) {
      return escaped
          .replaceAll(r'\"', '"')
          .replaceAll(r'\/', '/')
          .replaceAll(r'\u0026', '&');
    }
  }

  String? _cdnHost(dom.Document document) {
    for (final script in document.querySelectorAll('script')) {
      final match = _cdnHostRegex.firstMatch(script.text);
      if (match == null) continue;
      final host = match.group(1)!.replaceAll(RegExp(r'\$\{[^}]*\}'), '');
      if (host.isNotEmpty) return host;
    }
    return null;
  }

  List<String> _uniqueUrls(Iterable<String> urls) {
    final result = <String>[];
    final seen = <String>{};
    for (final url in urls) {
      final clean = _absolute(url);
      if (clean.isNotEmpty && seen.add(clean)) result.add(clean);
    }
    return result;
  }
}
