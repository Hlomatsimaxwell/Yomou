/// Configuration for one WPComics-themed manga site.
///
/// The WPComics family is a WordPress theme used by English, Vietnamese and
/// Japanese sites. They share the same page skeleton:
/// - listing cards: `div.items div.item` (or a per-site variant) with a
///   `h3 a` title link and a lazy-loaded cover
/// - search: `/<searchPath>?keyword=<q>&page=N` (per-site path)
/// - details: `h1.title-detail` plus an `article#item-detail` info block, or
///   the `title-manga`/`detail-summary` variant
/// - chapters: `div.list-chapter li.row` rows, or the site's chapter JSON API
/// - reader: `div.page-chapter > img` lazy images
///
/// Per-site differences live in the generated catalog (path names, selectors,
/// detail/chapter markup style, the chapter API and date style), so the parser
/// has no host checks and adding a site is a catalog row, not a new class.
class WpcomicsSiteConfig {
  const WpcomicsSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, Vietnamese',
    this.langCode = 'vi',
    this.iconUrl = '',
    this.isNsfw = false,
    this.popularPath = 'hot',
    this.searchPath = 'tim-truyen',
    this.searchQueryParam = 'keyword',
    this.latestPath = '',
    this.popularSelector = 'div.items div.item',
    this.latestSelector = '',
    this.popularThumbSelector = 'div.image img',
    this.latestThumbSelector = '',
    this.searchSelector = '',
    this.searchThumbSelector = 'div.image a img',
    this.listTitleSelector = 'h3 a',
    this.genresPath = '',
    this.genresSelector = '',
    this.genresUrlDelimiter = '/',
    this.useNetTruyenSorts = false,
    this.sortParam = 'sort',
    this.searchGenreParam = '',
    this.genreUsesSearchPath = true,
    this.detailStyle = 'classic',
    this.descriptionSelector = '',
    this.chapterListSelector = 'div.list-chapter li.row:not(.heading)',
    this.chapterDateSelector = 'div.col-xs-4',
    this.chapterPagination = false,
    this.chapterNextPageSelector = 'ul.pagination a[rel=next]',
    this.chapterApi = false,
    this.chapterApiComicId = false,
    this.chapterApiSlugStripId = false,
    this.chapterApiChapterPath = '/truyen-tranh/{slug}/{chapterSlug}',
    this.pageListSelector =
        'div.page-chapter > img, li.blocks-gallery-item img',
    this.pageImageAttrs = const ['data-original', 'data-src', 'src'],
    this.chapterPageSuffix = '',
    this.dateStyle = 'wpcomics',
    this.gmtOffsetMinutes = 300,
  });

  /// Source id, also stored as `sourceId` on manga rows.
  final String id;

  /// Display name shown in the source list.
  final String name;

  /// Site origin, e.g. `https://xoxocomic.com`.
  final String baseUrl;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  /// Path of the "popular" listing, e.g. `hot` or `truyen-tranh-hot`.
  final String popularPath;

  /// Path of the search/genre page, e.g. `tim-truyen` or `search-comic`.
  final String searchPath;

  /// Query parameter carrying the search text.
  final String searchQueryParam;

  /// Optional path for the "latest updates" listing. When empty the site root
  /// is the latest feed (`/?page=N`); XOXO overrides it with `comic-update`.
  final String latestPath;

  /// Selector for one card on the popular listing.
  final String popularSelector;

  /// Selector for one card on the latest feed; defaults to [popularSelector].
  final String latestSelector;

  /// Cover selector inside a popular card.
  final String popularThumbSelector;

  /// Cover selector inside a latest card; defaults to [popularThumbSelector].
  final String latestThumbSelector;

  /// Selector for one card on search results; defaults to [popularSelector].
  final String searchSelector;

  /// Cover selector inside a search card.
  final String searchThumbSelector;

  /// Anchor selector carrying a card's title and href.
  final String listTitleSelector;

  /// Path of the genre list page. Empty means [searchPath].
  final String genresPath;

  /// Optional selector for the genre links. Empty means the parser discovers
  /// links under the genre page's path.
  final String genresSelector;

  /// Delimiter used to pull a genre value out of its link. `/` takes the last
  /// path segment; Raw18 uses `=` because its genres are query parameters.
  final String genresUrlDelimiter;

  /// Whether filter browsing should send NetTruyen's numeric `sort` values.
  final bool useNetTruyenSorts;

  /// Query parameter carrying the sort value.
  final String sortParam;

  /// When non-empty, genres are sent as this query parameter instead of an
  /// extra path segment (Raw18: `?genre=<name>`).
  final String searchGenreParam;

  /// Whether a genre browse is `<searchPath>/<genre>`. XOXO puts the genre at
  /// the site root (`/action-comic`) instead, next to its `search-comic` route.
  final bool genreUsesSearchPath;

  /// Detail markup family: `classic` (`title-detail` + `item-detail`) or
  /// `manga` (`title-manga` + `detail-summary`).
  final String detailStyle;

  /// Overrides the description selector used by [detailStyle]. Raw18 puts a
  /// plain `div.detail-content` in place of the classic shortened block.
  final String descriptionSelector;

  /// Selector for one chapter row on the details page.
  final String chapterListSelector;

  /// Selector for the chapter date cell inside a row.
  final String chapterDateSelector;

  /// Whether the details page paginates its chapter list (XOXO).
  final bool chapterPagination;

  /// Selector for the next chapter-list page link.
  final String chapterNextPageSelector;

  /// Whether chapters come from the site's JSON chapter API.
  final bool chapterApi;

  /// Whether the chapter API needs the trailing numeric comic id.
  final bool chapterApiComicId;

  /// Whether the API's `slug` is the manga slug with its trailing `-<id>`
  /// removed (NetTruyenCO manga ids look like `slug-12155`).
  final bool chapterApiSlugStripId;

  /// Path template for an API chapter URL. Placeholders: `{slug}`,
  /// `{chapterSlug}` and `{chapterId}`.
  final String chapterApiChapterPath;

  /// Selector for reader page images.
  final String pageListSelector;

  /// Image attributes to try, in order, when reading a reader image.
  final List<String> pageImageAttrs;

  /// Suffix appended to the chapter URL for the reader (XOXO: `/all`).
  final String chapterPageSuffix;

  /// Chapter date family: `wpcomics` (`HH:mm - dd/MM/yyyy Z`), `slash`
  /// (`MM/dd/yyyy`), `iso` (`yyyy-MM-ddTHH:mm:ss`) or `dash` (`dd-MM-yyyy`).
  final String dateStyle;

  /// GMT offset in minutes used when a classic date has no explicit zone.
  final int gmtOffsetMinutes;

  factory WpcomicsSiteConfig.fromJson(Map<String, dynamic> json) {
    return WpcomicsSiteConfig(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      baseUrl: (json['baseUrl'] ?? '').toString(),
      language: (json['language'] ?? 'Manga, Vietnamese').toString(),
      langCode: (json['langCode'] ?? 'vi').toString(),
      iconUrl: (json['iconUrl'] ?? '').toString(),
      isNsfw: json['nsfw'] == true || json['isNsfw'] == true,
      popularPath: (json['popularPath'] ?? 'hot').toString(),
      searchPath: (json['searchPath'] ?? 'tim-truyen').toString(),
      searchQueryParam:
          (json['searchQueryParam'] ?? 'keyword').toString(),
      latestPath: (json['latestPath'] ?? '').toString(),
      popularSelector:
          (json['popularSelector'] ?? 'div.items div.item').toString(),
      latestSelector: (json['latestSelector'] ?? '').toString(),
      popularThumbSelector:
          (json['popularThumbSelector'] ?? 'div.image img').toString(),
      latestThumbSelector:
          (json['latestThumbSelector'] ?? '').toString(),
      searchSelector: (json['searchSelector'] ?? '').toString(),
      searchThumbSelector:
          (json['searchThumbSelector'] ?? 'div.image a img').toString(),
      listTitleSelector: (json['listTitleSelector'] ?? 'h3 a').toString(),
      genresPath: (json['genresPath'] ?? '').toString(),
      genresSelector: (json['genresSelector'] ?? '').toString(),
      genresUrlDelimiter:
          (json['genresUrlDelimiter'] ?? '/').toString(),
      useNetTruyenSorts: json['useNetTruyenSorts'] == true,
      sortParam: (json['sortParam'] ?? 'sort').toString(),
      searchGenreParam: (json['searchGenreParam'] ?? '').toString(),
      genreUsesSearchPath: json['genreUsesSearchPath'] != false,
      detailStyle: (json['detailStyle'] ?? 'classic').toString(),
      descriptionSelector: (json['descriptionSelector'] ?? '').toString(),
      chapterListSelector:
          (json['chapterListSelector'] ?? 'div.list-chapter li.row:not(.heading)')
              .toString(),
      chapterDateSelector:
          (json['chapterDateSelector'] ?? 'div.col-xs-4').toString(),
      chapterPagination: json['chapterPagination'] == true,
      chapterNextPageSelector:
          (json['chapterNextPageSelector'] ?? 'ul.pagination a[rel=next]')
              .toString(),
      chapterApi: json['chapterApi'] == true,
      chapterApiComicId: json['chapterApiComicId'] == true,
      chapterApiSlugStripId: json['chapterApiSlugStripId'] == true,
      chapterApiChapterPath: (json['chapterApiChapterPath'] ??
              '/truyen-tranh/{slug}/{chapterSlug}')
          .toString(),
      pageListSelector: (json['pageListSelector'] ??
              'div.page-chapter > img, li.blocks-gallery-item img')
          .toString(),
      pageImageAttrs: (json['pageImageAttrs'] as List?)
              ?.map((value) => '$value')
              .where((value) => value.isNotEmpty)
              .toList() ??
          const ['data-original', 'data-src', 'src'],
      chapterPageSuffix: (json['chapterPageSuffix'] ?? '').toString(),
      dateStyle: (json['dateStyle'] ?? 'wpcomics').toString(),
      gmtOffsetMinutes:
          (json['gmtOffsetMinutes'] as num?)?.toInt() ?? 300,
    );
  }

  String get _root => baseUrl.replaceAll(RegExp(r'/+$'), '');

  /// Stored manga id: the site path without a leading/trailing slash or query.
  static String normalizeMangaId(String mangaId) {
    var value = mangaId.trim();
    if (value.isEmpty) return value;
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      value = uri.path;
    } else {
      final query = value.indexOf('?');
      if (query >= 0) value = value.substring(0, query);
      final fragment = value.indexOf('#');
      if (fragment >= 0) value = value.substring(0, fragment);
    }
    return value.replaceAll(RegExp(r'^/+|/+$'), '');
  }

  String mangaUrl(String mangaId) {
    final normalized = normalizeMangaId(mangaId);
    if (mangaId.trim().startsWith('http://') ||
        mangaId.trim().startsWith('https://')) {
      return mangaId.trim();
    }
    return '$_root/$normalized';
  }

  /// Absolute URL of a chapter id (a site path or an absolute URL).
  String chapterUrl(String chapterId) {
    final value = chapterId.trim();
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    return '$_root/${value.replaceAll(RegExp(r'^/+'), '')}';
  }

  String popularUrl(int page) {
    final path = popularPath.trim();
    final url = path.isEmpty ? '$_root/' : '$_root/${_trimSlashes(path)}';
    if (page <= 1) return url;
    return '$url${url.contains('?') ? '&' : '?'}page=$page';
  }

  String latestUrl(int page) {
    final path = latestPath.trim();
    if (path.isEmpty) {
      return page <= 1 ? '$_root/' : '$_root/?page=$page';
    }
    final url = '$_root/${_trimSlashes(path)}';
    if (page <= 1) return url;
    return '$url${url.contains('?') ? '&' : '?'}page=$page';
  }

  String searchUrl(
    String query, {
    int page = 1,
    String? genre,
    String? status,
    String? sort,
  }) {
    var path = '$_root/${_trimSlashes(searchPath)}';
    final params = <String, String>{
      if (query.trim().isNotEmpty) searchQueryParam: query.trim(),
      'page': '$page',
    };
    if (genre != null && genre.trim().isNotEmpty) {
      if (searchGenreParam.trim().isEmpty) {
        path = genreUsesSearchPath
            ? '$path/${genre.trim()}'
            : '$_root/${genre.trim().replaceAll(RegExp(r'^/+'), '')}';
      } else {
        params[searchGenreParam.trim()] = genre.trim();
      }
    }
    if (status != null && status.trim().isNotEmpty) {
      params['status'] = status.trim();
    }
    if (sort != null && sort.trim().isNotEmpty) {
      params[sortParam.trim().isEmpty ? 'sort' : sortParam.trim()] =
          sort.trim();
    }
    return '$path?${Uri(queryParameters: params).query}';
  }

  String get genresUrl {
    final path = genresPath.trim().isEmpty ? searchPath : genresPath;
    return '$_root/${_trimSlashes(path)}';
  }

  /// The manga slug used by the chapter JSON API.
  String mangaSlug(String mangaId) {
    final normalized = normalizeMangaId(mangaId);
    var slug = normalized.split('/').where((s) => s.isNotEmpty).last;
    if (chapterApiSlugStripId) {
      slug = slug.replaceAll(RegExp(r'-\d+$'), '');
    }
    return slug;
  }

  /// The numeric comic id trailing a NetTruyen slug, or empty.
  String mangaComicId(String mangaId) {
    final normalized = normalizeMangaId(mangaId);
    final last = normalized.split('/').where((s) => s.isNotEmpty).last;
    final match = RegExp(r'-(\d+)$').firstMatch(last);
    return match?.group(1) ?? '';
  }

  /// Path (no leading slash) for an API chapter.
  String chapterApiPath(
    String mangaId,
    String chapterSlug,
    String chapterId,
  ) {
    final path = chapterApiChapterPath
        .replaceAll('{slug}', mangaSlug(mangaId))
        .replaceAll('{chapterSlug}', chapterSlug)
        .replaceAll('{chapterId}', chapterId);
    return path.replaceAll(RegExp(r'^/+'), '');
  }

  String absoluteUrl(String href) {
    final value = href.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    if (value.startsWith('//')) return 'https:$value';
    return Uri.parse('$_root/').resolve(value).toString();
  }

  static String _trimSlashes(String value) =>
      value.replaceAll(RegExp(r'^/+|/+$'), '');
}
