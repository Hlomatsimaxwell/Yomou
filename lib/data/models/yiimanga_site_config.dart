import 'package:intl/intl.dart';

/// Configuration for one Yiimanga-themed site.
///
/// Upstream ships a single multisrc driver whose subclasses only override a
/// handful of values: the manga path segment, the title-search parameter, the
/// optional popular category, one of three detail-page markup generations, and
/// the genre URL/date shape used by the Spanish sites. All of those live here
/// so [YiimangaSource] never needs to check a host name.
class YiimangaSiteConfig {
  const YiimangaSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, English',
    this.langCode = 'en',
    this.iconUrl = '',
    this.isNsfw = false,
    this.mangaPath = 'manga',
    this.searchParam = 's',
    this.popularPath = '',
    this.popularStyle = 'list',
    this.detailStyle = 'main-info',
    this.genrePath = 'genre',
    this.genrePageStyle = 'page',
    this.genreMode = 'dom',
  });

  /// Source id, also stored as `sourceId` on manga rows.
  final String id;

  /// Display name shown in the source list.
  final String name;

  /// Site origin, e.g. `https://4porncomic.com`.
  final String baseUrl;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  /// First path segment of a manga/chapter URL (`manga`, `comic`, `read`, ...).
  final String mangaPath;

  /// Query parameter used by `/search/` for a title query.
  final String searchParam;

  /// Optional category whose `/page/N/?order=views` listing is the popular
  /// catalogue. Empty means upstream delegates popular to the latest feed.
  final String popularPath;

  /// `list` for the paginated listings, `home` for the `.item-move` carousel
  /// used by ManhwaBuddy (which has no [popularPath]).
  final String popularStyle;

  /// Detail-page generation: `main-info`, `post-title` or `manga-detail`.
  final String detailStyle;

  /// Genre path segment: `genre` on English sites, `genero` on Spanish ones.
  final String genrePath;

  /// `page` for `/genre/slug/page/N/`, `number` for `/genre/slug/N/`.
  final String genrePageStyle;

  /// `dom` reads genre labels from the home page, `spanish` uses upstream's
  /// fixed Spanish list (those sites publish no genre links).
  final String genreMode;

  bool get hasPopularPath => popularPath.isNotEmpty;

  bool get isHomePopular => popularStyle == 'home';

  /// Absolute manga/chapter page URL, whether the caller passed a path or a
  /// full URL.
  String mangaUrl(String mangaId) {
    if (mangaId.startsWith('http')) return mangaId;
    final path = mangaId.startsWith('/') ? mangaId.substring(1) : mangaId;
    return Uri.parse(baseUrl).resolve(path).toString();
  }

  /// Title search endpoint. The upstream driver always uses `/search/` and
  /// carries the page number as a query parameter.
  String searchUrl(String query, {int page = 1}) => Uri.parse(
        '$baseUrl/search/',
      ).replace(queryParameters: {
        searchParam: query.trim(),
        'page': '$page',
      }).toString();

  /// Latest-updates endpoint, shared by every theme generation.
  String latestUrl(int page) => '$baseUrl/page/$page/';

  /// Popular endpoint for sites that declare a [popularPath].
  String popularUrl(int page) => Uri.parse(
        '$baseUrl/$popularPath/page/$page/',
      ).replace(queryParameters: {'order': 'views'}).toString();

  /// Genre listing endpoint. ToonGod omits the `page` segment.
  String genreUrl(String slug, int page) {
    if (genrePageStyle == 'number') {
      return '$baseUrl/$genrePath/$slug/$page/';
    }
    return '$baseUrl/$genrePath/$slug/page/$page/';
  }

  /// Parses the site's chapter dates (`Nov 26`, `09 Nov 26`, `20 Nov 2026`,
  /// relative English/Spanish phrases) into an ISO day for storage. Upstream
  /// defaults the day to 1 when only a month and two-digit year are present.
  String? parseDate(String? raw) {
    if (raw == null) return null;
    var value = raw.trim();
    if (value.isEmpty) return null;

    final seconds = int.tryParse(value);
    if (seconds != null) {
      final date = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      return date.toIso8601String().substring(0, 10);
    }

    final relative = RegExp(
      r'(?:hace\s+)?(\d+)\s*'
      r'(min|minuto|minutos|mo|mes|meses|months?|m|h|hr|hora|horas|'
      r'd|día|dias|dia|days?|w|semana|semanas|weeks?|y|año|anos|years?)'
      r'\s*(ago)?',
      caseSensitive: false,
    ).firstMatch(value);
    if (relative != null) {
      final amount = int.tryParse(relative.group(1)!) ?? 1;
      final unit = relative.group(2)!.toLowerCase();
      final duration = switch (unit) {
        'm' || 'min' || 'minuto' || 'minutos' => Duration(minutes: amount),
        'h' || 'hr' || 'hora' || 'horas' => Duration(hours: amount),
        'd' || 'dia' || 'días' || 'day' || 'days' =>
          Duration(days: amount),
        'w' || 'semana' || 'semanas' || 'week' || 'weeks' =>
          Duration(days: amount * 7),
        'mo' || 'mes' || 'meses' || 'month' || 'months' =>
          Duration(days: amount * 30),
        'y' || 'año' || 'anos' || 'year' || 'years' =>
          Duration(days: amount * 365),
        _ => Duration.zero,
      };
      return DateTime.now()
          .subtract(duration)
          .toIso8601String()
          .substring(0, 10);
    }

    final parts = value
        .replaceAll(RegExp(r'[,.]'), ' ')
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    int? day;
    int? month;
    int? year;
    if (parts.length == 2) {
      month = _monthNumber(parts[0]);
      if (month != null) {
        year = _yearNumber(parts[1]);
        day = 1;
      } else {
        day = int.tryParse(parts[0]);
        month = _monthNumber(parts[1]);
        year = DateTime.now().year;
      }
    } else if (parts.length >= 3) {
      month = _monthNumber(parts[0]);
      if (month != null) {
        day = int.tryParse(parts[1]);
        year = _yearNumber(parts[2]);
      } else {
        day = int.tryParse(parts[0]);
        month = _monthNumber(parts[1]);
        year = _yearNumber(parts[2]);
      }
    }
    if (day != null && month != null && year != null) {
      final clampedDay = day < 1 || day > 31 ? 1 : day;
      return DateTime(year, month, clampedDay).toIso8601String().substring(0, 10);
    }

    try {
      return DateFormat('MMM d, yyyy', 'en_US')
          .parse(value)
          .toIso8601String()
          .substring(0, 10);
    } catch (_) {
      return DateTime.tryParse(value)?.toIso8601String().substring(0, 10);
    }
  }

  static int? _monthNumber(String raw) {
    final value = raw.toLowerCase().replaceAll(RegExp(r'\.'), '');
    const months = <String, int>{
      'jan': 1, 'ene': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4, 'abr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8, 'ago': 8,
      'sep': 9, 'sept': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12, 'dic': 12,
    };
    for (final entry in months.entries) {
      if (value == entry.key || value.startsWith(entry.key)) return entry.value;
    }
    return null;
  }

  static int? _yearNumber(String raw) {
    final year = int.tryParse(raw);
    if (year == null) return null;
    if (year >= 1000) return year;
    return year >= 50 ? 1900 + year : 2000 + year;
  }

  factory YiimangaSiteConfig.fromJson(Map<String, dynamic> json) {
    return YiimangaSiteConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String,
      language: json['language'] as String? ?? 'Manga, English',
      langCode: json['langCode'] as String? ?? 'en',
      iconUrl: json['iconUrl'] as String? ?? '',
      isNsfw: json['nsfw'] as bool? ?? false,
      mangaPath: json['mangaPath'] as String? ?? 'manga',
      searchParam: json['searchParam'] as String? ?? 's',
      popularPath: json['popularPath'] as String? ?? '',
      popularStyle: json['popularStyle'] as String? ?? 'list',
      detailStyle: json['detailStyle'] as String? ?? 'main-info',
      genrePath: json['genrePath'] as String? ?? 'genre',
      genrePageStyle: json['genrePageStyle'] as String? ?? 'page',
      genreMode: json['genreMode'] as String? ?? 'dom',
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
        'searchParam': searchParam,
        'popularPath': popularPath,
        'popularStyle': popularStyle,
        'detailStyle': detailStyle,
        'genrePath': genrePath,
        'genrePageStyle': genrePageStyle,
        'genreMode': genreMode,
      };
}
