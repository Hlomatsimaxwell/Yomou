import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yomou/core/database/source_cache.dart';
import 'package:yomou/data/models/manga.dart';
import 'package:yomou/data/models/manga_source.dart';
import 'package:yomou/data/providers/sources_provider.dart';

/// A configured source (enabled/disabled + declared language) participating in
/// an Alternatives search.
class AltSource {
  final MangaSource source;
  final bool isEnabled;
  final String language;

  const AltSource({
    required this.source,
    required this.isEnabled,
    required this.language,
  });

  String get id => source.id;
  String get name => source.name;
}

/// One search hit for the same work on another source. The chapter count stays
/// null until the (slow) count request for that manga resolves.
class AltMangaHit {
  final Manga manga;
  final int? totalChapters;

  const AltMangaHit(this.manga, {this.totalChapters});
}

/// A single source's contribution to an Alternatives search: the hits found by
/// searching that one source, or an empty/error report.
class SourceAltResult {
  final String sourceId;
  final List<AltMangaHit> hits;
  final bool hasError;

  const SourceAltResult({
    required this.sourceId,
    this.hits = const [],
    this.hasError = false,
  });

  bool get hasHits => hits.isNotEmpty;
}

/// The list of configured (de-duplicated) sources, with their
/// enabled state and declared language. This drives the watch-loop in the
/// screen: each source is searched independently so results appear the moment
/// that source finishes.
final configuredAltSourcesProvider = Provider<List<AltSource>>((ref) {
  final rows = ref.watch(visibleSourceRowsProvider);
  final list = <AltSource>[];
  final seen = <String>{};
  for (final row in rows) {
    final name = row['name']?.toString() ?? '';
    if (name.isEmpty) continue;
    final source = getSourceByName(name);
    if (seen.add(source.id)) {
      list.add(
        AltSource(
          source: source,
          isEnabled: isSourceEnabled(row),
          language: row['language']?.toString() ?? '',
        ),
      );
    }
  }
  return list;
});

/// In-memory chapter-count cache shared across sources and queries: re-editing
/// the search box or re-opening the screen never refetches counts that were
/// already loaded.
final Map<String, int> _altTotals = {};

/// One row emitted by the alternatives search.
typedef AltSearchRow = ({AltSource alt, AltMangaHit hit});

class AlternativesSearchState {
  const AlternativesSearchState({
    this.rows = const <AltSearchRow>[],
    this.completedSources = 0,
    this.totalSources = 0,
    this.running = false,
    this.query = '',
  });

  final List<AltSearchRow> rows;
  final int completedSources;
  final int totalSources;
  final bool running;
  final String query;

  AlternativesSearchState copyWith({
    List<AltSearchRow>? rows,
    int? completedSources,
    int? totalSources,
    bool? running,
    String? query,
  }) {
    return AlternativesSearchState(
      rows: rows ?? this.rows,
      completedSources: completedSources ?? this.completedSources,
      totalSources: totalSources ?? this.totalSources,
      running: running ?? this.running,
      query: query ?? this.query,
    );
  }
}

final alternativesSearchProvider = StateNotifierProvider.autoDispose<
    AlternativesSearchController, AlternativesSearchState>((ref) {
  return AlternativesSearchController();
});

class AlternativesSearchController extends StateNotifier<AlternativesSearchState> {
  AlternativesSearchController() : super(const AlternativesSearchState());

  int _job = 0;

  void clear() {
    _job++;
    state = const AlternativesSearchState();
  }

  Future<void> search(String query, List<AltSource> sources) async {
    final trimmed = query.trim();
    final job = ++_job;
    if (trimmed.isEmpty) {
      state = AlternativesSearchState(query: trimmed);
      return;
    }
    state = AlternativesSearchState(
      running: true,
      totalSources: sources.length,
      query: trimmed,
    );
    if (sources.isEmpty) {
      state = state.copyWith(running: false);
      return;
    }

    const maxParallelism = 6;
    var index = 0;
    var completed = 0;
    final rows = <AltSearchRow>[];

    Future<void> worker() async {
      while (true) {
        if (job != _job) return;
        final i = index++;
        if (i >= sources.length) return;
        final alt = sources[i];
        try {
          final source = getSourceBySourceId(alt.id) ?? alt.source;
          final manga = await SourceCache.mangaList(
            sourceId: source.id,
            kind: 'title',
            arg: trimmed.toLowerCase(),
            page: 1,
            fetch: () => source.searchByTitle(trimmed),
          );
          final unique = <Manga>[];
          final seenIds = <String>{};
          for (final m in manga) {
            if (seenIds.add(m.id)) unique.add(m);
          }
          await _fillTotals(source, unique);
          if (job != _job) return;
          for (final m in unique) {
            rows.add((
              alt: alt,
              hit: AltMangaHit(
                m,
                totalChapters: _altTotals['${source.id}|${m.id}'],
              ),
            ));
          }
        } catch (_) {
          // ignore per-source failure; progress still advances
        }
        if (job != _job) return;
        completed++;
        state = state.copyWith(
          rows: List<AltSearchRow>.of(rows),
          completedSources: completed,
          totalSources: sources.length,
          running: completed < sources.length,
          query: trimmed,
        );
      }
    }

    final workerCount = sources.length < maxParallelism ? sources.length : maxParallelism;
    await Future.wait([for (var i = 0; i < workerCount; i++) worker()]);
    if (job == _job) {
      state = state.copyWith(
        rows: List<AltSearchRow>.of(rows),
        completedSources: completed,
        totalSources: sources.length,
        running: false,
        query: trimmed,
      );
    }
  }
}


/// Global limiter for chapter-count requests. The old per-source pool (4
/// workers) was multiplied by every source being searched at once, which
/// flooded slow devices/network and made the screen janky.
class _AsyncPool {
  _AsyncPool(this._max);
  final int _max;
  int _active = 0;
  final List<void Function()> _queue = <void Function()>[];

  Future<T> run<T>(Future<T> Function() task) {
    final c = Completer<T>();
    void start() {
      _active++;
      () async {
        try {
          c.complete(await task());
        } catch (e, st) {
          c.completeError(e, st);
        } finally {
          _active--;
          if (_queue.isNotEmpty) {
            _queue.removeAt(0)();
          }
        }
      }();
    }
    if (_active < _max) {
      start();
    } else {
      _queue.add(start);
    }
    return c.future;
  }
}

final _altTotalsPool = _AsyncPool(3);

/// Searches ONE configured source for [query] and returns its hits (with
/// chapter counts filled in from the shared cache). Each source resolves
/// independently so the UI can append rows and bump the source counter as each
/// one finishes, instead of waiting for the whole fan-out.
final sourceAlternativesProvider = FutureProvider.family<SourceAltResult, ({
  String sourceId,
  String sourceName,
  String query,
})>((ref, args) async {
  final trimmed = args.query.trim();
  if (trimmed.isEmpty) return SourceAltResult(sourceId: args.sourceId);
  final source = getSourceBySourceId(args.sourceId) ??
      getSourceByName(args.sourceName);
  try {
    final manga = await SourceCache.mangaList(
      sourceId: source.id,
      kind: 'title',
      arg: trimmed.toLowerCase(),
      page: 1,
      fetch: () => source.searchByTitle(trimmed),
    );
    final unique = <Manga>[];
    final seenIds = <String>{};
    for (final m in manga) {
      if (seenIds.add(m.id)) unique.add(m);
    }
    await _fillTotals(source, unique);
    return SourceAltResult(
      sourceId: args.sourceId,
      hits: [
        for (final m in unique)
          AltMangaHit(
            m,
            totalChapters: _altTotals['${source.id}|${m.id}'],
          ),
      ],
    );
  } catch (_) {
    return SourceAltResult(sourceId: args.sourceId, hasError: true);
  }
});

Future<void> _fillTotals(MangaSource source, List<Manga> manga) async {
  // Only count a small top slice; counting every hit from every source is
  // expensive and the UI only needs enough to compare/rank likely matches.
  final targets = manga.take(8).toList();
  await Future.wait([
    for (final m in targets)
      () async {
        final key = '${source.id}|${m.id}';
        if (_altTotals.containsKey(key)) return;
        try {
          final total = await _altTotalsPool.run(
            () => source
                .getTotalChapters(m.id)
                .timeout(const Duration(seconds: 6)),
          );
          _altTotals[key] = total;
        } catch (_) {}
      }(),
  ]);
}

/// Simple deterministic relevance score for "Best match" ordering: prefer exact
/// (case-insensitive) title equality, then title starts-with the query, then
/// earliest occurrence of the query within the title, then short titles first.
double relevanceScore(Manga m, String query) {
  final title = m.title.toLowerCase();
  final q = query.toLowerCase();
  if (title == q) return 0;
  if (title.startsWith(q)) return 1;
  final idx = title.indexOf(q);
  if (idx >= 0) return 2 + idx / 100.0;
  return 3;
}