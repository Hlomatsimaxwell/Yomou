/// Configuration for one Iken-themed site.
///
/// Iken sites share the same Next.js JSON API: `/api/posts` for the catalogue
/// and search, `/api/chapters` for a series chapter list, and a reader page at
/// `/series/{slug}/{chapterSlug}` whose HTML embeds the page images. The only
/// per-site differences are the origin, language and branding, so no host
/// checks are needed in the parser.
class IkenSiteConfig {
  const IkenSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, English',
    this.langCode = 'en',
    this.iconUrl = '',
    this.isNsfw = false,
  });

  /// Source id, also stored as `sourceId` on manga rows.
  final String id;

  /// Display name shown in the source list.
  final String name;

  /// Site origin, e.g. `https://magustoon.org`.
  final String baseUrl;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  String get _root => baseUrl.replaceAll(RegExp(r'/+$'), '');

  /// Encodes the pair a chapter list needs: the series slug and its numeric id.
  static String encodeMangaId(String slug, int postId) => '$slug|$postId';

  static ({String slug, int? postId}) decodeMangaId(String mangaId) {
    final value = mangaId.trim();
    // Full series URL: https://host/series/{slug}
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) {
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      final seriesIndex = segments.indexOf('series');
      if (seriesIndex >= 0 && seriesIndex + 1 < segments.length) {
        return (slug: segments[seriesIndex + 1], postId: null);
      }
      if (segments.isNotEmpty) return (slug: segments.last, postId: null);
    }
    final parts = value.split('|');
    if (parts.length == 2) {
      return (slug: parts[0], postId: int.tryParse(parts[1]));
    }
    return (slug: value, postId: int.tryParse(value));
  }

  String seriesUrl(String mangaId) {
    final decoded = decodeMangaId(mangaId);
    return '$_root/series/${decoded.slug}';
  }

  /// Resolves a scraped href against the site root.
  String absoluteUrl(String href) {
    final value = href.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http')) return value;
    return Uri.parse('$_root/').resolve(value).toString();
  }

  String postsUrl({required int page, required int perPage}) =>
      '$_root/api/posts?order=desc&page=$page&perPage=$perPage';

  String searchUrl({
    required String query,
    required int page,
    required int perPage,
  }) {
    final q = Uri.encodeQueryComponent(query);
    return '$_root/api/posts?search=$q&page=$page&perPage=$perPage';
  }

  String chaptersUrl({required int postId, int take = 1000}) =>
      '$_root/api/chapters?postId=$postId&skip=0&take=$take&order=desc&userid=';

  String postUrl(int postId) => '$_root/api/posts?id=$postId';

  /// Builds a reader page URL for a chapter of [seriesSlug].
  String chapterUrl(String seriesSlug, String chapterSlug) =>
      '$_root/series/$seriesSlug/$chapterSlug';

  /// Parses an ISO-ish API timestamp to an ISO day, or null.
  String? parseDate(String? raw) {
    if (raw == null) return null;
    final value = raw.trim();
    if (value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    final local = parsed.toLocal();
    return local.toIso8601String().substring(0, 10);
  }

  factory IkenSiteConfig.fromJson(Map<String, dynamic> json) {
    return IkenSiteConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String,
      language: json['language'] as String? ?? 'Manga, English',
      langCode: json['langCode'] as String? ?? 'en',
      iconUrl: json['iconUrl'] as String? ?? '',
      isNsfw: json['nsfw'] as bool? ?? false,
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
  };
}
