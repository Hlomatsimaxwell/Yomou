/// Configuration for one FoolSlide-themed site.
///
/// Upstream ships one multisrc driver with a small set of per-site overrides:
/// Menudo-Fansub and NIFTeam live under `/slide`, Juin Jutsu Team Reader uses a
/// different listing/search/detail markup, and a few sites put their details
/// and reader behind an "adult content" gate. All of that is expressed here so
/// [FoolslideSource] never branches on a host name.
class FoolslideSiteConfig {
  const FoolslideSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, English',
    this.langCode = 'en',
    this.iconUrl = '',
    this.isNsfw = false,
    this.urlModifier = '',
    this.popularFromLatest = false,
    this.popularSelector = 'div.group',
    this.latestSelector = 'div.group',
    this.searchSelector = 'div.group',
    this.chapterListSelector = 'div.group div.element, div.list div.element',
    this.detailTitleSelector = 'h1',
    this.detailInfoSelector = 'div.info',
    this.detailThumbnailSelector =
        'div.thumbnail img, table.thumb img, div.thumb img',
    this.adultGate = false,
    this.stripNumericChapterTitles = false,
  });

  /// Source id, also stored as `sourceId` on manga rows.
  final String id;

  /// Display name shown in the source list.
  final String name;

  /// Site origin, e.g. `https://reader.deathtollscans.net`.
  final String baseUrl;

  /// Human-readable language shown on the source tile.
  final String language;

  /// ISO language code used for localized metadata.
  final String langCode;

  /// Logo shown on the source tile.
  final String iconUrl;

  /// Whether the catalog marks this site as adult-only.
  final bool isNsfw;

  /// Path prefix the site mounts the reader under, e.g. `/slide`. Empty for
  /// the default installation.
  final String urlModifier;

  /// Whether the catalogue should be read from `/latest/` instead of
  /// `/directory/`. Upstream sets this for Juin Jutsu, which serves a mixed
  /// latest-updates list as its popular page.
  final bool popularFromLatest;

  /// Card selector for the popular/directory listing.
  final String popularSelector;

  /// Card selector for the latest-updates listing.
  final String latestSelector;

  /// Card selector for search results.
  final String searchSelector;

  /// Chapter-row selector on a series page.
  final String chapterListSelector;

  /// Title element on a series page (`h1` on the base theme, a styled div on
  /// Juin Jutsu).
  final String detailTitleSelector;

  /// Container holding the labelled author/synopsis rows.
  final String detailInfoSelector;

  /// Cover image selector on a series page.
  final String detailThumbnailSelector;

  /// Whether series and reader pages answer an "adult content" notice until
  /// they are requested with `adult=true`.
  final bool adultGate;

  /// Juin Jutsu lists volume separators as numeric-only chapter rows; upstream
  /// drops them.
  final bool stripNumericChapterTitles;

  String get _root => baseUrl.replaceAll(RegExp(r'/+$'), '');

  /// Absolute series page, whether the caller passed a path or a full URL.
  String mangaUrl(String mangaId) {
    if (mangaId.startsWith('http')) return mangaId;
    return Uri.parse('$_root/').resolve(mangaId).toString();
  }

  /// Resolves a scraped href against the site root.
  String absoluteUrl(String href) {
    final value = href.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http')) return value;
    return Uri.parse('$_root/').resolve(value).toString();
  }

  /// Listing thumbnails carry a `/thumb_` marker; the original sits beside it.
  String coverUrl(String src) => absoluteUrl(src).replaceAll('/thumb_', '/');

  String directoryUrl(int page) => '$_root$urlModifier/directory/$page/';

  String latestUrl(int page) => '$_root$urlModifier/latest/$page/';

  String popularUrl(int page) =>
      popularFromLatest ? latestUrl(page) : directoryUrl(page);

  String get searchUrl => '$_root$urlModifier/search/';

  /// Parses the date forms FoolSlide prints in `div.meta_r`: `2020.01.11`,
  /// `11 days ago`, `yesterday`, `11th January, 2020` and plain ISO stamps.
  /// Returns an ISO day for storage, or null when the text carries no date.
  String? parseDate(String? raw) {
    if (raw == null) return null;
    final value = raw.trim();
    if (value.isEmpty) return null;

    final lower = value.toLowerCase();
    final now = DateTime.now();
    String day(DateTime date) => date.toIso8601String().substring(0, 10);

    if (lower == 'today') return day(now);
    if (lower == 'yesterday') {
      return day(now.subtract(const Duration(days: 1)));
    }
    if (lower == 'tomorrow') return day(now.add(const Duration(days: 1)));

    final relative = RegExp(
      r'(\d+)\s*(second|sec|minute|min|hour|hr|day|week|wk|month|year|yr)s?\s+ago',
      caseSensitive: false,
    ).firstMatch(value);
    if (relative != null) {
      final amount = int.tryParse(relative.group(1)!) ?? 1;
      final unit = relative.group(2)!.toLowerCase();
      final duration = switch (unit) {
        'second' || 'sec' => Duration(seconds: amount),
        'minute' || 'min' => Duration(minutes: amount),
        'hour' || 'hr' => Duration(hours: amount),
        'day' => Duration(days: amount),
        'week' || 'wk' => Duration(days: amount * 7),
        'month' => Duration(days: amount * 30),
        'year' || 'yr' => Duration(days: amount * 365),
        _ => Duration.zero,
      };
      return day(now.subtract(duration));
    }

    final dotted = RegExp(
      r'(\d{4})[.\-/](\d{1,2})[.\-/](\d{1,2})',
    ).firstMatch(value);
    if (dotted != null) {
      final year = int.parse(dotted.group(1)!);
      final month = int.parse(dotted.group(2)!);
      final dayOfMonth = int.parse(dotted.group(3)!);
      if (_valid(month, dayOfMonth)) {
        return day(DateTime(year, month, dayOfMonth));
      }
    }

    const months = {
      'january': 1,
      'jan': 1,
      'february': 2,
      'feb': 2,
      'march': 3,
      'mar': 3,
      'april': 4,
      'apr': 4,
      'may': 5,
      'june': 6,
      'jun': 6,
      'july': 7,
      'jul': 7,
      'august': 8,
      'aug': 8,
      'september': 9,
      'sep': 9,
      'sept': 9,
      'october': 10,
      'oct': 10,
      'november': 11,
      'nov': 11,
      'december': 12,
      'dec': 12,
    };

    final ordinal = RegExp(
      r'(\d{1,2})(?:st|nd|rd|th)\s+([A-Za-z]+)(?:,?\s*(\d{4}))?',
      caseSensitive: false,
    ).firstMatch(value);
    if (ordinal != null) {
      final dayOfMonth = int.parse(ordinal.group(1)!);
      final month = months[ordinal.group(2)!.toLowerCase()];
      final year = int.tryParse(ordinal.group(3) ?? '') ?? now.year;
      if (month != null && _valid(month, dayOfMonth)) {
        return day(DateTime(year, month, dayOfMonth));
      }
    }

    final named = RegExp(
      r'(\d{1,2})\s+([A-Za-z]+),?\s+(\d{4})',
      caseSensitive: false,
    ).firstMatch(value);
    if (named != null) {
      final dayOfMonth = int.parse(named.group(1)!);
      final month = months[named.group(2)!.toLowerCase()];
      final year = int.parse(named.group(3)!);
      if (month != null && _valid(month, dayOfMonth)) {
        return day(DateTime(year, month, dayOfMonth));
      }
    }

    final parsed = DateTime.tryParse(value);
    return parsed == null ? null : day(parsed.toLocal());
  }

  static bool _valid(int month, int day) =>
      month >= 1 && month <= 12 && day >= 1 && day <= 31;

  factory FoolslideSiteConfig.fromJson(Map<String, dynamic> json) {
    return FoolslideSiteConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String,
      language: json['language'] as String? ?? 'Manga, English',
      langCode: json['langCode'] as String? ?? 'en',
      iconUrl: json['iconUrl'] as String? ?? '',
      isNsfw: json['nsfw'] as bool? ?? false,
      urlModifier: json['urlModifier'] as String? ?? '',
      popularFromLatest: json['popularFromLatest'] as bool? ?? false,
      popularSelector: json['popularSelector'] as String? ?? 'div.group',
      latestSelector: json['latestSelector'] as String? ?? 'div.group',
      searchSelector: json['searchSelector'] as String? ?? 'div.group',
      chapterListSelector:
          json['chapterListSelector'] as String? ??
          'div.group div.element, div.list div.element',
      detailTitleSelector: json['detailTitleSelector'] as String? ?? 'h1',
      detailInfoSelector: json['detailInfoSelector'] as String? ?? 'div.info',
      detailThumbnailSelector:
          json['detailThumbnailSelector'] as String? ??
          'div.thumbnail img, table.thumb img, div.thumb img',
      adultGate: json['adultGate'] as bool? ?? false,
      stripNumericChapterTitles:
          json['stripNumericChapterTitles'] as bool? ?? false,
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
    'urlModifier': urlModifier,
    'popularFromLatest': popularFromLatest,
    'popularSelector': popularSelector,
    'latestSelector': latestSelector,
    'searchSelector': searchSelector,
    'chapterListSelector': chapterListSelector,
    'detailTitleSelector': detailTitleSelector,
    'detailInfoSelector': detailInfoSelector,
    'detailThumbnailSelector': detailThumbnailSelector,
    'adultGate': adultGate,
    'stripNumericChapterTitles': stripNumericChapterTitles,
  };
}
