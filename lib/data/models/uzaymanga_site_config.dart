/// Configuration for one UzayManga-themed Turkish manga site.
///
/// These sites share the same SvelteKit/UzayManga structure:
/// - catalog: `/manga` (paged with `?page=N`)
/// - search: `/search?search=<q>` (paged with `&page=N`)
/// - series: `/manga/<slug>`
/// - chapter: `/manga/<slug>/<chapter>-bolum-oku`
///
/// Reader images are either absolute CDN URLs (`/_manga/...`) or `/upload/...`
/// paths on the site/CDN. Per-site differences are only origin/name/icon.
class UzayMangaSiteConfig {
  const UzayMangaSiteConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.language = 'Manga, Turkish',
    this.langCode = 'tr',
    this.iconUrl = '',
    this.isNsfw = false,
  });

  final String id;
  final String name;
  final String baseUrl;
  final String language;
  final String langCode;
  final String iconUrl;
  final bool isNsfw;

  factory UzayMangaSiteConfig.fromJson(Map<String, dynamic> json) {
    return UzayMangaSiteConfig(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      baseUrl: (json['baseUrl'] ?? '').toString(),
      language: (json['language'] ?? 'Manga, Turkish').toString(),
      langCode: (json['langCode'] ?? 'tr').toString(),
      iconUrl: (json['iconUrl'] ?? '').toString(),
      isNsfw: json['nsfw'] == true || json['isNsfw'] == true,
    );
  }

  String get _root => baseUrl.replaceAll(RegExp(r'/+$'), '');

  static String normalizeMangaId(String mangaId) {
    final value = mangaId.trim();
    if (value.isEmpty) return value;
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) {
      final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      final i = segs.indexOf('manga');
      if (i >= 0 && i + 1 < segs.length) return segs[i + 1];
      if (segs.isNotEmpty) return segs.last;
    }
    return value.replaceAll(RegExp(r'^/+|/+$'), '').split('/').last;
  }

  static String normalizeChapterId(String chapterId) {
    final value = chapterId.trim();
    if (value.isEmpty) return value;
    final uri = Uri.tryParse(value);
    List<String> segs;
    if (uri != null && uri.hasScheme) {
      segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    } else {
      segs = value.replaceAll(RegExp(r'^/+|/+$'), '').split('/').where((s) => s.isNotEmpty).toList();
    }
    final i = segs.indexOf('manga');
    if (i >= 0 && i + 2 < segs.length) return '${segs[i + 1]}/${segs[i + 2]}';
    if (segs.length >= 2) return '${segs[segs.length - 2]}/${segs.last}';
    return segs.join('/');
  }

  String seriesUrl(String mangaId) {
    final slug = normalizeMangaId(mangaId);
    return '$_root/manga/$slug';
  }

  String chapterUrl(String chapterId) {
    final v = normalizeChapterId(chapterId);
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    return '$_root/manga/$v';
  }

  String listingUrl({int page = 1}) {
    if (page <= 1) return '$_root/manga';
    return '$_root/manga?page=$page';
  }

  String searchUrl(String query, {int page = 1}) {
    final q = Uri.encodeQueryComponent(query.trim());
    if (page <= 1) return '$_root/search?search=$q';
    return '$_root/search?search=$q&page=$page';
  }

  String absoluteUrl(String href) {
    final value = href.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    if (value.startsWith('//')) return 'https:$value';
    return Uri.parse('$_root/').resolve(value).toString();
  }
}
