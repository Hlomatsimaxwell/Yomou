import 'package:intl/intl.dart';

/// Configuration for one Keyoapp-themed site.
///
/// The upstream multisrc driver has one base class plus two generations of
/// markup: the original server-rendered theme (`v1`) and the HTMX "ru" theme
/// (`v2`). Within v1, a few sites moved their catalogue to `/search` and their
/// reader to an Alpine `immersiveReader` JSON payload (`layout: modern`), and
/// each site overrides a handful of selectors. All of that is folded into this
/// config so [KeyoappSource] has no host checks, exactly like the other
/// generated catalog families.
class KeyoappSiteConfig {
  const KeyoappSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, English',
    this.langCode = 'en',
    this.iconUrl = '',
    this.isNsfw = false,
    this.variant = 'v1',
    this.layout = 'legacy',
    this.detailStyle = 'legacy',
    this.popularMode = 'home',
    this.popularStrategy = 'heading',
    this.popularHeading = '',
    this.popularHeadingTag = 'div',
    this.popularSelector = '',
    this.latestSelector = '',
  });

  /// Source id, also stored as `sourceId` on manga rows.
  final String id;

  /// Display name shown in the source list.
  final String name;

  /// Site origin, e.g. `https://artlapsa.com`.
  final String baseUrl;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  /// `v1` (server-rendered theme) or `v2` (HTMX "ru" theme).
  final String variant;

  /// `legacy` (`#searched_series_page` + `#pages > img[uid]`) or `modern`
  /// (`/search` + Alpine reader JSON). Ignored for v2 sites.
  final String layout;

  /// Detail-page layout: `legacy`, `modern`, `eris` or `nyanukafe`.
  final String detailStyle;

  /// `home` (cards in a home-page section) or `search` (the paginated search
  /// listing is the popular catalogue, as on Art Lapsa and Genz Toons).
  final String popularMode;

  /// How [popularSelector] finds cards:
  /// `heading` (default: heading + sibling + `.group.overflow-hidden.grid`),
  /// `headingNext` (heading + sibling + [popularSelector]) or `selector`
  /// (use [popularSelector] directly).
  final String popularStrategy;

  /// Heading of the popular section, e.g. `Trending`. Empty means the driver
  /// tries Popular / Popularie / Trending in order.
  final String popularHeading;

  /// Tag that carries [popularHeading]; TimelessToons uses `h2` where the
  /// other sites use `div`.
  final String popularHeadingTag;

  /// Optional CSS selector for the popular cards.
  final String popularSelector;

  /// Optional CSS selector for the latest cards.
  final String latestSelector;

  bool get isV2 => variant == 'v2';

  bool get isModern => layout == 'modern';

  /// Absolute manga page URL, whether the caller passed a path or a full URL.
  String mangaUrl(String mangaId) {
    if (mangaId.startsWith('http')) return mangaId;
    final path = mangaId.startsWith('/') ? mangaId.substring(1) : mangaId;
    return Uri.parse(baseUrl).resolve(path).toString();
  }

  /// V2 chapter requests need the bare series slug, which is the last path
  /// segment of the manga URL.
  String slugFromMangaUrl(String mangaId) {
    final segments = Uri.parse(mangaUrl(mangaId)).pathSegments
        .where((s) => s.isNotEmpty)
        .toList();
    return segments.isEmpty ? '' : segments.last;
  }

  /// The V2 `_ajax=search` pagination is 20 rows per request.
  int get searchPageSize => 20;

  /// Title search endpoint. V2 answers JSON; v1 answers HTML.
  String searchUrl(String query, {int page = 1, String? genre, String? status,
      String? type, String? sort}) {
    final params = <String, String>{
      if (isV2) '_ajax': 'search',
      if (isV2) 'offset': '${(page - 1) * searchPageSize}',
      if (!isV2 && isModern && page > 1) 'page': '$page',
      if (query.trim().isNotEmpty)
        (isModern && !isV2) ? 'title' : 'q': query.trim(),
      if (genre != null && genre.isNotEmpty)
        isV2 ? 'tag[]': 'genre': genre,
      if (status != null && status.isNotEmpty) 'status': status,
      if (type != null && type.isNotEmpty) 'type': type,
      if (sort != null && sort.isNotEmpty) 'sort': sort,
    };
    final path = (isV2 || isModern) ? '/' : '/series';
    return Uri.parse(baseUrl + path).replace(queryParameters: params).toString();
  }

  /// Popular listing endpoint. V2 uses the same AJAX search with a sort.
  String popularUrl(int page) {
    if (isV2) {
      return Uri.parse(baseUrl).replace(queryParameters: {
        '_ajax': 'search',
        'sort': 'popular',
        'offset': '${(page - 1) * searchPageSize}',
      }).toString();
    }
    if (popularMode == 'search') {
      return Uri.parse(baseUrl + (isModern ? '/search' : '/series'))
          .replace(queryParameters: isModern
              ? {'sort': 'popular', 'page': '$page'}
              : {'page': '$page'})
          .toString();
    }
    return baseUrl;
  }

  /// Latest-chapter endpoint; v2 returns an HTML fragment instead of JSON.
  String latestUrl(int page) {
    if (isV2) {
      return Uri.parse(baseUrl).replace(queryParameters: {
        '_ajax': 'recent-chapters',
        'page': '$page',
      }).toString();
    }
    if (isModern) {
      return Uri.parse('$baseUrl/latest')
          .replace(queryParameters: {'page': '$page'})
          .toString();
    }
    return '$baseUrl/latest';
  }

  /// Chapter index for a V2 series. The response's `rows_html` carries the
  /// actual rows; the series page itself only ships loading placeholders.
  String chaptersUrl(String slug) => Uri.parse(baseUrl).replace(
        queryParameters: {'_chapters_html': '1', 'series_slug': slug},
      ).toString();

  /// Filter values used by the V2 browse sheet.
  String browseUrl() =>
      Uri.parse(baseUrl).replace(queryParameters: {'browse': '1'}).toString();

  /// Genre endpoint used by v1. Modern sites render them as a select on the
  /// search page; legacy sites hide them in an `initializeDropdownMenu` script.
  String genresUrl() => '$baseUrl${isModern ? '/search' : '/series/'}';

  /// Parses a chapter date from the site's `MMM d, yyyy`, relative
  /// (`19 hours ago`) or unix-seconds forms. Returns an ISO day for storage.
  String? parseDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final value = raw.trim();
    final seconds = int.tryParse(value);
    if (seconds != null) {
      final date = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      return date.toIso8601String().substring(0, 10);
    }
    final relative = RegExp(r'(?:a|one|\d+)\s*(\w+)\s+ago', caseSensitive: false)
        .firstMatch(value);
    if (relative != null) {
      final first = value.split(RegExp(r'\s+')).first.toLowerCase();
      final amount = int.tryParse(first == 'a' || first == 'one' ? '1' : first) ?? 1;
      final unit = relative.group(1)!.toLowerCase();
      final now = DateTime.now();
      final duration = switch (unit) {
        'm' || 'min' || 'mins' || 'minute' || 'minutes' =>
          Duration(minutes: amount),
        'h' || 'hr' || 'hrs' || 'hour' || 'hours' => Duration(hours: amount),
        'd' || 'day' || 'days' => Duration(days: amount),
        'w' || 'wk' || 'wks' || 'week' || 'weeks' =>
          Duration(days: amount * 7),
        'mo' || 'mos' || 'month' || 'months' => Duration(days: amount * 30),
        'y' || 'yr' || 'yrs' || 'year' || 'years' =>
          Duration(days: amount * 365),
        _ => Duration.zero,
      };
      return now.subtract(duration).toIso8601String().substring(0, 10);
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

  factory KeyoappSiteConfig.fromJson(Map<String, dynamic> json) {
    return KeyoappSiteConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String,
      language: json['language'] as String? ?? 'Manga, English',
      langCode: json['langCode'] as String? ?? 'en',
      iconUrl: json['iconUrl'] as String? ?? '',
      isNsfw: json['nsfw'] as bool? ?? false,
      variant: json['variant'] as String? ?? 'v1',
      layout: json['layout'] as String? ?? 'legacy',
      detailStyle: json['detailStyle'] as String? ?? 'legacy',
      popularMode: json['popularMode'] as String? ?? 'home',
      popularStrategy: json['popularStrategy'] as String? ?? 'heading',
      popularHeading: json['popularHeading'] as String? ?? '',
      popularHeadingTag: json['popularHeadingTag'] as String? ?? 'div',
      popularSelector: json['popularSelector'] as String? ?? '',
      latestSelector: json['latestSelector'] as String? ?? '',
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
    'variant': variant,
    'layout': layout,
    'detailStyle': detailStyle,
    'popularMode': popularMode,
    'popularStrategy': popularStrategy,
    'popularHeading': popularHeading,
    'popularHeadingTag': popularHeadingTag,
    'popularSelector': popularSelector,
    'latestSelector': latestSelector,
  };
}
