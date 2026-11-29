import 'package:intl/intl.dart';

/// One site in the MangaCatalog network of single-franchise sites.
///
/// Upstream's multisrc driver keeps a fixed list of (title, URL) pairs per
/// site: the site is the "source", and each franchise/variant in its list is
/// what a reader would call a manga. Those lists and the few markup overrides
/// live in config so [MangaCatalogSource] never branches on a host name.
class MangaCatalogSiteConfig {
  const MangaCatalogSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, English',
    this.langCode = 'en',
    this.iconUrl = '',
    this.isNsfw = false,
    this.entries = const [],
    this.detailStyle = 'default',
    this.chapterStyle = 'default',
    this.chapterLinkSelector = '',
    this.pageStyle = 'default',
    this.titlePrefix = '',
  });

  /// Source id, also stored as `sourceId` on manga rows.
  final String id;

  /// Display name shown in the source list.
  final String name;

  /// Site origin, e.g. `https://ww13.readonepiece.com`.
  final String baseUrl;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  /// The site's fixed manga list: title plus a path relative to [baseUrl].
  final List<MangaCatalogEntry> entries;

  /// `default` (Tailwind card), `card` (older bootstrap card) or `tower`.
  final String detailStyle;

  /// `default` (card grid), `column`, `table` or `tower`.
  final String chapterStyle;

  /// Per-site link selector for table rows, e.g. `a.btn-primary`.
  final String chapterLinkSelector;

  /// `default` (`img.js-page`), `pages` (`img.pages__img`) or `lazy`.
  final String pageStyle;

  /// Prefix stripped from the detail-page title on a few older sites.
  final String titlePrefix;

  /// Absolute URL for a stored manga id, which is already absolute here.
  String mangaUrl(String mangaId) {
    if (mangaId.startsWith('http')) return mangaId;
    final path = mangaId.startsWith('/') ? mangaId.substring(1) : mangaId;
    return Uri.parse(baseUrl).resolve(path).toString();
  }

  /// The second path segment of a manga URL, as upstream's local search uses.
  String slugOf(String url) {
    final segments = Uri.parse(url).pathSegments;
    return segments.length > 1 ? segments[1] : '';
  }

  /// Local title search mirrors upstream: the display name or the romanized
  /// slug has to contain the query (spaces become hyphens in the slug).
  bool matchesQuery(MangaCatalogEntry entry, String query) {
    final value = query.trim();
    if (value.isEmpty) return true;
    final slug = value.replaceAll(RegExp(r'\s+'), '-').toLowerCase();
    return entry.title.toLowerCase().contains(value.toLowerCase()) ||
        slugOf(mangaUrl(entry.path)).toLowerCase().contains(slug);
  }

  /// `MMM d, yyyy` on the older table-layout sites.
  String? parseDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return DateFormat('MMM d, yyyy', 'en_US')
          .parse(raw.trim())
          .toIso8601String()
          .substring(0, 10);
    } catch (_) {
      return DateTime.tryParse(raw.trim())?.toIso8601String().substring(0, 10);
    }
  }

  factory MangaCatalogSiteConfig.fromJson(Map<String, dynamic> json) {
    return MangaCatalogSiteConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String,
      language: json['language'] as String? ?? 'Manga, English',
      langCode: json['langCode'] as String? ?? 'en',
      iconUrl: json['iconUrl'] as String? ?? '',
      isNsfw: json['nsfw'] as bool? ?? false,
      entries: (json['entries'] as List?)
              ?.map(
                (raw) => MangaCatalogEntry.fromJson(
                  (raw as Map).cast<String, dynamic>(),
                ),
              )
              .toList() ??
          const [],
      detailStyle: json['detailStyle'] as String? ?? 'default',
      chapterStyle: json['chapterStyle'] as String? ?? 'default',
      chapterLinkSelector: json['chapterLinkSelector'] as String? ?? '',
      pageStyle: json['pageStyle'] as String? ?? 'default',
      titlePrefix: json['titlePrefix'] as String? ?? '',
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
        'entries': [for (final entry in entries) entry.toJson()],
        'detailStyle': detailStyle,
        'chapterStyle': chapterStyle,
        'chapterLinkSelector': chapterLinkSelector,
        'pageStyle': pageStyle,
        'titlePrefix': titlePrefix,
      };
}

/// One title in a MangaCatalog site's fixed list.
class MangaCatalogEntry {
  const MangaCatalogEntry({
    required this.title,
    required this.path,
    this.coverUrl = '',
  });

  final String title;

  /// Path relative to the site root, e.g. `/manga/one-piece/`.
  final String path;

  /// Cover baked in from the detail page by the catalog generator, so the
  /// fixed-list grid needs no per-title network requests.
  final String coverUrl;

  factory MangaCatalogEntry.fromJson(Map<String, dynamic> json) =>
      MangaCatalogEntry(
        title: json['title'] as String,
        path: json['path'] as String,
        coverUrl: json['cover'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'path': path,
        if (coverUrl.isNotEmpty) 'cover': coverUrl,
      };
}
