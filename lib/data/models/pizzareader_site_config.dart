/// Configuration for one PizzaReader-themed site.
///
/// Upstream PizzaReader sites expose the same small JSON API:
/// `/api/comics` for the catalogue, `/api/search/{query}` for title search,
/// `/api/comics/{slug}` for details and chapters, and `/api/read/...` for page
/// URLs. The bundled sites only vary base URL, language, icon and numeric id.
class PizzareaderSiteConfig {
  const PizzareaderSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, English',
    this.langCode = 'en',
    this.iconUrl = '',
    this.isNsfw = false,
    this.apiPath = '/api',
  });

  final String id;
  final String name;
  final String baseUrl;
  final String language;
  final String langCode;
  final String iconUrl;
  final bool isNsfw;
  final String apiPath;

  String get apiUrl => '$baseUrl$apiPath';

  /// Absolute page URL, whether the caller passed a path or a full URL.
  String pageUrl(String id) {
    if (id.startsWith('http')) return id;
    final path = id.startsWith('/') ? id : '/$id';
    return Uri.parse(baseUrl).resolve(path).toString();
  }

  /// API endpoint for a comic or chapter URL returned by the API itself.
  ///
  /// Idempotent for values already shaped like an API URL, so ids stored from
  /// list responses can be passed back through detail/chapter/page fetches.
  String apiFor(String pathOrUrl) {
    if (pathOrUrl.startsWith('http')) {
      final uri = Uri.parse(pathOrUrl);
      final path = uri.path;
      if (path.startsWith(apiPath)) return '$baseUrl$path';
      return '$baseUrl$apiPath$path';
    }
    final path = pathOrUrl.startsWith('/') ? pathOrUrl : '/$pathOrUrl';
    if (path.startsWith(apiPath)) return '$baseUrl$path';
    return '$apiUrl$path';
  }

  factory PizzareaderSiteConfig.fromJson(Map<String, dynamic> json) {
    return PizzareaderSiteConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String,
      language: json['language'] as String? ?? 'Manga, English',
      langCode: json['langCode'] as String? ?? 'en',
      iconUrl: json['iconUrl'] as String? ?? '',
      isNsfw: json['nsfw'] as bool? ?? false,
      apiPath: json['apiPath'] as String? ?? '/api',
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
    'apiPath': apiPath,
  };
}
