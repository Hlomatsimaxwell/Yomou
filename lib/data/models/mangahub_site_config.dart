/// Configuration for one Mangahub-themed site.
///
/// Upstream ships a single multisrc driver for all of these white-label
/// domains. Its subclasses only vary the numeric source id and base URL, so
/// every path and selector lives in this config rather than in host checks in
/// [MangahubSource].
class MangahubSiteConfig {
  const MangahubSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, English',
    this.langCode = 'en',
    this.iconUrl = '',
    this.isNsfw = false,
    this.mangaPath = 'manga',
    this.chapterPath = 'chapter',
    this.popularPath = 'popular',
    this.latestPath = 'updates',
    this.searchPath = 'search',
    this.genrePath = 'genre',
    this.searchParam = 'q',
  });

  /// Source id, also stored as `sourceId` on manga rows.
  final String id;

  /// Display name shown in the source list.
  final String name;

  /// Site origin, e.g. `https://mangahub.io`.
  final String baseUrl;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  /// First path segment of a manga detail URL.
  final String mangaPath;

  /// First path segment of a chapter/reader URL.
  final String chapterPath;

  /// Paginated popular catalogue path.
  final String popularPath;

  /// Paginated latest-updates path.
  final String latestPath;

  /// Title/directory search path.
  final String searchPath;

  /// Genre listing path.
  final String genrePath;

  /// Query parameter carrying a free-text title query.
  final String searchParam;

  /// Absolute manga/chapter URL, whether the caller passed a path or a full
  /// URL. Some Mangahub home pages link to sibling white-label domains; those
  /// absolute ids are kept because the manga really lives on that host.
  String pageUrl(String id) {
    if (id.startsWith('http')) return id;
    final path = id.startsWith('/') ? id.substring(1) : id;
    return Uri.parse(baseUrl).resolve(path).toString();
  }

  /// Alias used by callers that deal in manga detail ids specifically.
  String mangaUrl(String id) => pageUrl(id);

  /// Upstream paginates with `/<path>/page/N`, not with `?page=N`.
  String listingUrl(String path, int page) {
    final suffix = page > 1 ? '/page/$page' : '';
    return '$baseUrl/${path.replaceAll(RegExp(r'^/|/$'), '')}$suffix';
  }

  String popularUrl(int page) => listingUrl(popularPath, page);

  String latestUrl(int page) => listingUrl(latestPath, page);

  /// Search keeps the directory's `order` and `genre` parameters even when the
  /// page number moves into the path.
  String searchUrl(String query, {int page = 1}) =>
      Uri.parse(listingUrl(searchPath, page))
          .replace(
            queryParameters: {
              searchParam: query.trim(),
              'order': 'POPULAR',
              'genre': 'all',
            },
          )
          .toString();

  /// Genre slugs are listed by the directory's `/genre/<slug>` links.
  String genreUrl(String slug, int page) =>
      listingUrl('$genrePath/${slug.replaceAll(RegExp(r'^/|/$'), '')}', page);

  factory MangahubSiteConfig.fromJson(Map<String, dynamic> json) {
    return MangahubSiteConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String,
      language: json['language'] as String? ?? 'Manga, English',
      langCode: json['langCode'] as String? ?? 'en',
      iconUrl: json['iconUrl'] as String? ?? '',
      isNsfw: json['nsfw'] as bool? ?? false,
      mangaPath: json['mangaPath'] as String? ?? 'manga',
      chapterPath: json['chapterPath'] as String? ?? 'chapter',
      popularPath: json['popularPath'] as String? ?? 'popular',
      latestPath: json['latestPath'] as String? ?? 'updates',
      searchPath: json['searchPath'] as String? ?? 'search',
      genrePath: json['genrePath'] as String? ?? 'genre',
      searchParam: json['searchParam'] as String? ?? 'q',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'baseUrl': baseUrl,
    'language': language,
    'langCode': langCode,
    'iconUrl': iconUrl,
    'nsfw': isNsfw,
    'mangaPath': mangaPath,
    'chapterPath': chapterPath,
    'popularPath': popularPath,
    'latestPath': latestPath,
    'searchPath': searchPath,
    'genrePath': genrePath,
    'searchParam': searchParam,
  };
}
