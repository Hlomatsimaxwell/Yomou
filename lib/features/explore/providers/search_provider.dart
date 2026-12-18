import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yomou/core/database/source_cache.dart';
import 'package:yomou/core/utils/concurrent.dart';
import 'package:yomou/data/models/manga.dart';
import 'package:yomou/data/models/manga_source.dart';
import 'package:yomou/data/providers/sources_provider.dart';

enum SourceContentType { all, manga, manhwa, manhua, novels }

extension SourceContentTypeLabel on SourceContentType {
  String get label => switch (this) {
        SourceContentType.all => 'All',
        SourceContentType.manga => 'Manga',
        SourceContentType.manhwa => 'Manhwa',
        SourceContentType.manhua => 'Manhua',
        SourceContentType.novels => 'Novels',
      };
}

final globalSearchContentTypeProvider =
    StateProvider<SourceContentType>((ref) => SourceContentType.all);

SourceContentType classifySourceContentType(Map<String, dynamic> row) {
  final lang = (row['language'] as String? ?? '').toLowerCase();
  final name = (row['name'] as String? ?? '').toLowerCase();
  final hasManga = lang.contains('manga');
  final hasManhwa = lang.contains('manhwa');
  final hasManhua = lang.contains('manhua');
  final hasNovel = lang.contains('novel') || lang.contains('book') || name.contains('novel');
  final kinds = [hasManga, hasManhwa, hasManhua, hasNovel].where((e) => e).length;
  if (hasNovel && !hasManga && !hasManhwa && !hasManhua) return SourceContentType.novels;
  if (kinds > 1 || kinds == 0) return SourceContentType.all;
  if (hasManhwa) return SourceContentType.manhwa;
  if (hasManhua) return SourceContentType.manhua;
  if (hasManga) return SourceContentType.manga;
  return SourceContentType.all;
}

bool sourceRowMatchesContentType(Map<String, dynamic> row, SourceContentType type) {
  if (type == SourceContentType.all) return true;
  final lang = (row['language'] as String? ?? '').toLowerCase();
  final name = (row['name'] as String? ?? '').toLowerCase();
  return switch (type) {
    SourceContentType.all => true,
    SourceContentType.manga => lang.contains('manga'),
    SourceContentType.manhwa => lang.contains('manhwa'),
    SourceContentType.manhua => lang.contains('manhua'),
    SourceContentType.novels => lang.contains('novel') || lang.contains('book') || name.contains('novel'),
  };
}

bool sourceMatchesContentType(MangaSource source, SourceContentType type) {
  if (type == SourceContentType.all) return true;
  // Best-effort from source name/id; row metadata is richer but not always available here.
  final hay = '${source.name} ${source.id}'.toLowerCase();
  return switch (type) {
    SourceContentType.all => true,
    SourceContentType.manga => !hay.contains('novel'), // fallback permissive
    SourceContentType.manhwa => hay.contains('manhwa'),
    SourceContentType.manhua => hay.contains('manhua'),
    SourceContentType.novels => hay.contains('novel'),
  };
}

/// Searches manga by query text against the active source.
///
/// If the query exactly matches a known genre/theme tag, it searches by tag
/// (genre chips on the search screen rely on this). Otherwise it does a
/// free-text title search.
final searchResultsProvider = FutureProvider.family<List<Manga>, String>((
  ref,
  query,
) async {
  final source = ref.watch(currentSourceProvider);
  final trimmed = query.trim();
  if (trimmed.isEmpty) return [];

  // Kick off the title search and the tag-based search concurrently. The tag
  // lookup (and its genre results) only ever wins if it resolves *first*, so
  // a cold tag cache can never delay the (common) free-text results.
  final titleFuture = SourceCache.mangaList(
    sourceId: source.id,
    kind: 'title',
    arg: trimmed.toLowerCase(),
    page: 1,
    fetch: () => source.searchByTitle(trimmed),
  );
  final tagFuture = SourceCache.tags(
    sourceId: source.id,
    fetch: source.getAvailableTags,
  ).then<List<Manga>?>(
    (tags) async {
      final exactTag = tags
          .where((t) => t.toLowerCase() == trimmed.toLowerCase())
          .toList();
      if (exactTag.isEmpty) return null;
      final matches = await SourceCache.mangaList(
        sourceId: source.id,
        kind: 'tags',
        arg: exactTag.join(',').toLowerCase(),
        page: 1,
        fetch: () => source.searchMangaByTags(exactTag),
      );
      return matches;
    },
    onError: (_, _) => null,
  );

  final winner = await Future.any<Object?>([
    titleFuture,
    tagFuture,
  ]);
  if (winner is List && winner.isNotEmpty) return winner as List<Manga>;
  return titleFuture;
});

/// Popular manga from the active source (used for "Trending" on the search
/// screen).
final trendingMangaProvider = FutureProvider<List<Manga>>((ref) async {
  final source = ref.watch(currentSourceProvider);
  return SourceCache.mangaList(
    sourceId: source.id,
    kind: 'popular',
    page: 1,
    fetch: source.getPopularManga,
  );
});

/// A single source's contribution to a global multi-source search.
class SourceSearchResult {
  final String sourceId;
  final String sourceName;
  final List<Manga> manga;
  final bool hasError;
  final String? errorMessage;

  const SourceSearchResult({
    required this.sourceId,
    required this.sourceName,
    this.manga = const [],
    this.hasError = false,
    this.errorMessage,
  });

  bool get hasResults => manga.isNotEmpty;
}

/// Global multi-source search.
///
/// Fans the query out to every implemented source in parallel and returns one
/// entry per source so the UI can group results under source headers. Sources
/// that return nothing or throw are reported (via [SourceSearchResult.hasError])
/// so callers can hide them by default and optionally reveal them.
///
/// The title fan-out and the genre/theme tag fan-out run concurrently; both are
/// bounded by a shared deadline so one slow source can't stall the whole page.
final globalSearchProvider =
    FutureProvider.family<List<SourceSearchResult>, String>((ref, query) async {
      final trimmed = query.trim();
      if (trimmed.isEmpty) return [];

      final contentType = ref.watch(globalSearchContentTypeProvider);
      // Resolve enabled sources (dedupe by id), bounded per variant family so
      // 42 MangaBall languages don't queue the single WebView behind a search
      // (each variant's per-source timeout starts before its queue turn, so
      // most would time out empty anyway - see [boundVariantFamilies]).
      final rows = ref.watch(visibleSourceRowsProvider)
          .where((r) => sourceRowMatchesContentType(r, contentType))
          .toList();
      final sources = boundVariantFamilies(resolveActiveSources(rows));

      // Title search: the common path, started immediately.
      final titleFuture = _searchAllSources(
        sources,
        kind: 'title',
        arg: trimmed.toLowerCase(),
        fetch: (source) => source.searchByTitle(trimmed),
      );

      // Tag detection runs concurrently with the title search: if the query
      // exactly matches a genre/theme tag we prefer the targeted tag search.
      // A cold tag cache must never delay the (common) free-text results, so
      // tag detection carries its own short timeout.
      final tagFuture = Future<List<String>?>.sync(() async {
        try {
          final tags = await SourceCache.tags(
            sourceId: 'mangadex',
            fetch: () => getSourceByName('MangaDex').getAvailableTags(),
          ).timeout(const Duration(seconds: 2), onTimeout: () => const <String>[]);
          final match = tags
              .where((t) => t.toLowerCase() == trimmed.toLowerCase())
              .toList();
          return match.isNotEmpty ? match : null;
        } catch (_) {
          return null;
        }
      }).then<List<SourceSearchResult>>((exactTag) async {
        if (exactTag == null || exactTag.isEmpty) return const [];
        return _searchAllSources(
          sources,
          kind: 'tags',
          arg: exactTag.join(',').toLowerCase(),
          fetch: (source) => source.searchMangaByTags(exactTag),
        );
      });

      // Both fan-outs run in parallel; whichever resolves shows up first,
      // but targeted tag results win over plain title results when present.
      final titleResults = await titleFuture;
      final tagResults = await tagFuture;
      if (tagResults.any((s) => s.hasResults)) return tagResults;
      return titleResults;
    });

Future<List<SourceSearchResult>> _searchAllSources(
  List<MangaSource> sources, {
  required String kind,
  required String arg,
  required Future<List<Manga>> Function(MangaSource source) fetch,
}) async {
  return waitFastest(
    sources
        .map(
          (source) => SourceCache.mangaList(
            sourceId: source.id,
            kind: kind,
            arg: arg,
            page: 1,
            fetch: () => fetch(source),
          ).then(
            (manga) => SourceSearchResult(
              sourceId: source.id,
              sourceName: source.name,
              manga: manga,
            ),
            onError: (e) => SourceSearchResult(
              sourceId: source.id,
              sourceName: source.name,
              hasError: true,
              errorMessage: e.toString(),
            ),
          ),
        )
        .toList(),
    deadline: const Duration(seconds: 10),
  );
}
