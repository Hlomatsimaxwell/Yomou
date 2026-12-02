/// Configuration for one GalleryAdults-themed site.
///
/// Upstream GalleryAdults is a multisrc base with per-engine overrides. The
/// bundled engines share the same gallery shape (list/search/detail/pages) but
/// differ in selectors, URL paths, search modes, and page loading. [engine]
/// selects the behavior variant; path and flag fields keep the parser free of
/// host checks.
class GalleryAdultsSiteConfig {
  const GalleryAdultsSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.engine,
    this.language = 'Manga, English',
    this.langCode = 'en',
    this.iconUrl = '',
    this.isNsfw = true,
  });

  /// Source id, also stored as `sourceId` on manga rows.
  final String id;

  /// Display name shown in the source list.
  final String name;

  /// Site origin, e.g. `https://asmhentai.com`.
  final String baseUrl;

  /// Upstream engine name, e.g. `asmhentai`, `hentaiera`.
  final String engine;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata and site filtering.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  /// Absolute page URL, whether the caller passed a path or a full URL.
  String pageUrl(String id) {
    if (id.startsWith('http')) return id;
    final path = id.startsWith('/') ? id : '/$id';
    return Uri.parse(baseUrl).resolve(path).toString();
  }

  /// Manga detail path prefix used by this engine.
  String get idPrefixUri => switch (engine) {
        'asmhentai' => 'g',
        'nhentaixxx' => 'g',
        _ => 'gallery',
      };

  /// Reader/page path prefix used by this engine.
  String get pageUri => switch (engine) {
        'asmhentai' => 'gallery',
        'hentaiera' => 'view',
        'imhentai' => 'view',
        _ => 'g',
      };

  /// Whether this engine supports a latest-updates listing.
  bool get supportsLatest => langCode != 'all' || engine == 'hentaiera' || engine == 'nhentaixxx';

  /// Whether the site exposes a speechless language filter.
  bool get supportSpeechless => switch (engine) {
        'asmhentai' ||
        'hentaienvy' ||
        'hentaiera' ||
        'hentairox' ||
        'hentaizap' ||
        'imhentai' ||
        'nhentaito' ||
        'nhentaixxx' =>
          true,
        _ => false,
      };

  /// Whether the site uses intermediate search (`/search/?key=...&pp=...`).
  bool get useIntermediateSearch => switch (engine) {
        'hentaiera' || 'hentaizap' || 'imhentai' => true,
        _ => false,
      };

  /// Whether the site supports advanced search fields.
  bool get supportAdvancedSearch => switch (engine) {
        'hentaienvy' || 'imhentai' => true,
        _ => false,
      };

  /// Whether the site filters listing cards by language data attributes.
  bool get filtersByLanguage => langCode != 'all';

  factory GalleryAdultsSiteConfig.fromJson(Map<String, dynamic> json) {
    return GalleryAdultsSiteConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String,
      engine: json['engine'] as String,
      language: json['language'] as String? ?? 'Manga, English',
      langCode: json['langCode'] as String? ?? 'en',
      iconUrl: json['iconUrl'] as String? ?? '',
      isNsfw: json['nsfw'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'baseUrl': baseUrl,
        'engine': engine,
        'language': language,
        'langCode': langCode,
        'iconUrl': iconUrl,
        'nsfw': isNsfw,
      };
}
