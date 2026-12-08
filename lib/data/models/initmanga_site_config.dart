/// Configuration for one InitManga-themed WordPress site.
///
/// InitManga sites share the same WP structure: `/manga/<slug>/` series pages,
/// `/?s=&post_type=wp-manga` listing/search, chapter pages at
/// `/manga/<slug>/<chapter-slug>/`, and a JS-decrypted reader payload
/// (`InitMangaEncryptedChapter`) on chapter pages. Per-site differences are
/// only origin/language/branding, so no host checks are needed in the parser.
class InitmangaSiteConfig {
  const InitmangaSiteConfig({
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

  /// Site origin, e.g. `https://mangadrama.com`.
  final String baseUrl;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  factory InitmangaSiteConfig.fromJson(Map<String, dynamic> json) {
    return InitmangaSiteConfig(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      baseUrl: (json['baseUrl'] ?? '').toString(),
      language: (json['language'] ?? 'Manga, English').toString(),
      langCode: (json['langCode'] ?? 'en').toString(),
      iconUrl: (json['iconUrl'] ?? '').toString(),
      isNsfw: json['nsfw'] == true || json['isNsfw'] == true,
    );
  }

  String get _root => baseUrl.replaceAll(RegExp(r'/+$'), '');

  /// The stored manga id is the series slug (`otherworld-squad`).
  static String normalizeMangaId(String mangaId) {
    final value = mangaId.trim();
    if (value.isEmpty) return value;
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) {
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      final idx = segments.indexOf('manga');
      if (idx >= 0 && idx + 1 < segments.length) return segments[idx + 1];
      if (segments.isNotEmpty) return segments.last;
    }
    // tolerate stored full path like /manga/slug/
    final cleaned = value.replaceAll(RegExp(r'^/+|/+$'), '');
    final parts = cleaned.split('/');
    final idx = parts.indexOf('manga');
    if (idx >= 0 && idx + 1 < parts.length) return parts[idx + 1];
    return cleaned.isEmpty ? value : cleaned;
  }

  String seriesUrl(String mangaId) {
    final slug = normalizeMangaId(mangaId);
    return '$_root/manga/$slug/';
  }

  /// Builds the listing/search URL. `page` is 1-based; page 1 omits the page
  /// segment (these themes commonly expose only the first search page).
  String listingUrl({String query = '', int page = 1}) {
    final q = Uri.encodeQueryComponent(query);
    if (page <= 1) {
      return '$_root/?s=$q&post_type=wp-manga';
    }
    // Some installs accept paged=; others don't paginate search at all. We
    // still build a deterministic URL; the parser will just return empty when
    // the site has no such page.
    return '$_root/page/$page/?s=$q&post_type=wp-manga';
  }

  /// Resolves a scraped href against the site root.
  String absoluteUrl(String href) {
    final value = href.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http')) return value;
    return Uri.parse('$_root/').resolve(value).toString();
  }

  /// Extracts a chapter id from a chapter page URL like
  /// `https://host/manga/<series>/<chapter>/`.
  static String chapterIdFromUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return url.trim();
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    final mangaIdx = segments.indexOf('manga');
    if (mangaIdx >= 0 && mangaIdx + 2 < segments.length) {
      // series slug + chapter slug
      return '${segments[mangaIdx + 1]}/${segments[mangaIdx + 2]}';
    }
    if (segments.length >= 2) {
      return '${segments[segments.length - 2]}/${segments.last}';
    }
    return segments.isNotEmpty ? segments.last : url.trim();
  }
}
