/// Configuration for one Masonry-themed gallery site.
///
/// Masonry sites share the same WordPress theme/markup:
/// - listing: `/sort/newest/` (and other sort pages), cards in
///   `ul.list-gallery > li > figure > a[href]` with an `img`
/// - search: `/search/photos/<query>/`
/// - detail: gallery page with `ul.list-gallery.static a[data-fancybox][href]`
///   pointing at full-size images
///
/// Per-site differences are only origin/name/icon/flags, so the parser has no
/// host checks.
class MasonrySiteConfig {
  const MasonrySiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, All',
    this.langCode = 'all',
    this.iconUrl = '',
    this.isNsfw = true,
  });

  /// Source id, also stored as `sourceId` on manga rows.
  final String id;

  /// Display name shown in the source list.
  final String name;

  /// Site origin, e.g. `https://www.elitebabes.com`.
  final String baseUrl;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  factory MasonrySiteConfig.fromJson(Map<String, dynamic> json) {
    return MasonrySiteConfig(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      baseUrl: (json['baseUrl'] ?? '').toString(),
      language: (json['language'] ?? 'Manga, All').toString(),
      langCode: (json['langCode'] ?? 'all').toString(),
      iconUrl: (json['iconUrl'] ?? '').toString(),
      isNsfw: json['nsfw'] == true || json['isNsfw'] == true,
    );
  }

  String get _root => baseUrl.replaceAll(RegExp(r'/+$'), '');

  /// Stored manga id is the absolute gallery URL path/URL.
  static String normalizeMangaId(String mangaId) {
    final value = mangaId.trim();
    if (value.isEmpty) return value;
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) {
      return uri.toString();
    }
    final cleaned = value.replaceAll(RegExp(r'^/+'), '');
    return cleaned;
  }

  String pageUrl(String mangaId) {
    final v = normalizeMangaId(mangaId);
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    return '$_root/$v';
  }

  String listingUrl({String sort = 'newest', int page = 1}) {
    final safeSort = sort.trim().isEmpty ? 'newest' : sort.trim();
    if (page <= 1) return '$_root/sort/$safeSort/';
    return '$_root/sort/$safeSort/page/$page/';
  }

  String searchUrl(String query, {int page = 1}) {
    final q = query
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s-]'), '')
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final encoded = q.isEmpty ? Uri.encodeComponent(query.trim()) : q;
    if (page <= 1) return '$_root/search/photos/$encoded/';
    return '$_root/search/photos/$encoded/page/$page/';
  }

  String absoluteUrl(String href) {
    final value = href.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    return Uri.parse('$_root/').resolve(value).toString();
  }
}
