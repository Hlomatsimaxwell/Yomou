import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart'
    show BackgroundIsolateBinaryMessenger, RootIsolateToken;
import 'package:yomou/core/backup/kotatsu_backup.dart';
import 'package:yomou/core/backup/tachiyomi_backup.dart';
import 'package:yomou/core/utils/concurrent.dart';
import 'package:yomou/core/utils/resilient_prefs.dart';
import 'package:yomou/data/models/manga.dart';
import 'package:yomou/data/models/manga_source.dart';
import 'package:yomou/data/models/manga_translation.dart';
import 'package:yomou/data/providers/sources_provider.dart';

/// Fills in a Tachiyomi import's missing entries by searching the sources the
/// reader actually has for the same title.
///
/// A Mihon backup commonly holds titles from extensions Yomou doesn't ship. The
/// codec keeps those as [TachiyomiMissingManga] instead of dropping them; here
/// each one is searched (by title) across [sources] and, on a confident match,
/// re-bound to that source's copy of the work. Favorite status and the
/// last-read chapter number carry over; the per-chapter ids and bookmarks do
/// not, because they belong to the original site.
///
/// Entries with no match are added to [TachiyomiImportResult.skippedMangas]
/// (reason [TachiyomiSkippedReason.unsupportedSource]) so the result screen can
/// tell the reader exactly which titles failed.
///
/// [preferredLanguages] holds the reader's content languages (display names
/// such as `"English"`). When a title is carried by more than one source, a
/// match in one of those languages is preferred; a language the reader did not
/// pick is only used when nothing in their languages has the title, so a rescue
/// never loses an entry it could otherwise have kept. An empty set means the
/// reader has no language preference and the best title match wins outright.
///
/// When several sources carry the same title, the one publishing the most
/// chapters wins: the last-read chapter carries over from the backup, and
/// rebinding progress to a shorter copy of the series ("256 of 100") is worse
/// than picking the longest one. A single match is used without counting its
/// chapters — there is nothing to prefer it over.
Future<TachiyomiImportResult> resolveTachiyomiMissing(
  TachiyomiImportResult parsed,
  List<MangaSource> sources, {
  Set<String> preferredLanguages = const <String>{},
  void Function(int done, int total)? onProgress,
  int maxConcurrent = 2,
  Duration searchTimeout = const Duration(seconds: 8),
  int fanoutConcurrency = 24,
}) async {
  final missing = parsed.missingMangas;
  if (missing.isEmpty) return parsed;

  final recovered = <TachiyomiImportedManga>[];
  final failed = <TachiyomiSkippedManga>[...parsed.skippedMangas];

  var completed = 0;
  final total = missing.length;
  onProgress?.call(0, total);

  var cursor = 0;
  Future<void> worker() async {
    while (true) {
      final index = cursor++;
      if (index >= missing.length) return;
      final entry = missing[index];
      final match = await _findMatch(
        entry.title,
        sources,
        searchTimeout,
        preferredLanguages,
        fanoutConcurrency,
      );
      if (match != null) {
        recovered.add(TachiyomiImportedManga(
          mangaId: match.id,
          title: match.title,
          coverUrl: match.coverUrl,
          sourceId: match.sourceId,
          lastReadChapter: entry.lastReadChapter,
          lastReadAt: entry.lastReadAt,
          isFavorite: entry.isFavorite,
          bookmarks: const <Map<String, dynamic>>[],
          lastReadPage: entry.lastReadPage,
          totalChapters: entry.totalChapters,
        ));
      } else {
        failed.add(TachiyomiSkippedManga(
          title: entry.title,
          url: entry.url,
          sourceName: entry.sourceName,
          reason: TachiyomiSkippedReason.unsupportedSource,
        ));
      }
      completed++;
      onProgress?.call(completed, total);
    }
  }

  // A few titles are searched at once so a long backup finishes in a sensible
  // time without firing every source's request at the phone at the same moment.
  await Future.wait([
    for (var i = 0; i < maxConcurrent && i < missing.length; i++) worker(),
  ]);

  return _rebuildResult(
    parsed,
    recoveredMangas: recovered,
    skippedMangas: failed,
  );
}

/// Rebuilds the result with recovered/skipped entries while keeping any
/// Kotatsu-specific statistics and id maps attached to [parsed].
TachiyomiImportResult _rebuildResult(
  TachiyomiImportResult parsed, {
  required List<TachiyomiImportedManga> recoveredMangas,
  required List<TachiyomiSkippedManga> skippedMangas,
}) {
  if (parsed is KotatsuImportResult) {
    return parsed.withRecovered(
      recoveredMangas: recoveredMangas,
      skippedMangas: skippedMangas,
    );
  }
  return TachiyomiImportResult(
    mangas: parsed.mangas,
    recoveredMangas: recoveredMangas,
    skippedMangas: skippedMangas,
  );
}

/// Same rescue as [resolveTachiyomiMissing], but with all searching done in a
/// background isolate so a large backup cannot starve the UI isolate.
///
/// [sources] is still passed in (the caller has already applied the reader's
/// enabled-source and variant caps); only their ids cross the isolate boundary.
/// Each id is rebuilt into a source inside the worker with
/// [getSourceBySourceId], mirroring the background update checker. Platform
/// channels need the caller's [RootIsolateToken] to work in the new isolate, so
/// it is captured here, before the closure is sent.
///
/// Progress is forwarded through a [ReceivePort] because a callback closure
/// cannot cross an isolate boundary. On an isolate failure the missing entries
/// are reported as unresolved rather than silently lost.
Future<TachiyomiImportResult> resolveTachiyomiMissingInBackground(
  TachiyomiImportResult parsed,
  List<MangaSource> sources, {
  Set<String> preferredLanguages = const <String>{},
  void Function(int done, int total)? onProgress,
  int maxConcurrent = 2,
  Duration searchTimeout = const Duration(seconds: 8),
  int fanoutConcurrency = 24,
}) async {
  final missing = parsed.missingMangas;
  if (missing.isEmpty) return parsed;

  final sourceIds = sources.map((s) => s.id).toSet().toList();
  if (sourceIds.isEmpty) {
    return resolveTachiyomiMissing(
      parsed,
      const <MangaSource>[],
      preferredLanguages: preferredLanguages,
      onProgress: onProgress,
    );
  }

  final missingJson = missing.map(_missingToJson).toList();
  final languages = preferredLanguages.toList();
  final token = RootIsolateToken.instance;
  final progressPort = onProgress == null ? null : ReceivePort();
  final progressSubscription = progressPort?.listen((message) {
    final values = message as List;
    onProgress?.call(values[0] as int, values[1] as int);
  });

  try {
    final progressSendPort = progressPort?.sendPort;
    final encoded = await Isolate.run<Map<String, dynamic>>(
      () async {
        if (token != null) {
          BackgroundIsolateBinaryMessenger.ensureInitialized(token);
        }
        ensureResilientSharedPreferences();
        final backgroundSources = sourceIds
            .map(getSourceBySourceId)
            .whereType<MangaSource>()
            .toList();
        void Function(int, int)? sendProgress;
        if (progressSendPort != null) {
          sendProgress = (done, total) => progressSendPort.send([done, total]);
        }
        return _resolveMissingJson(
          missingJson,
          backgroundSources,
          languages,
          maxConcurrent: maxConcurrent,
          searchTimeout: searchTimeout,
          fanoutConcurrency: fanoutConcurrency,
          onProgress: sendProgress,
        );
      },
    );

    final recovered = ((encoded['recovered'] as List?) ?? const [])
        .map((raw) => _importedFromJson((raw as Map).cast<String, dynamic>()))
        .toList();
    final unresolved = ((encoded['skipped'] as List?) ?? const [])
        .map((raw) => _skippedFromJson((raw as Map).cast<String, dynamic>()))
        .toList();
    return _rebuildResult(
      parsed,
      recoveredMangas: recovered,
      skippedMangas: [...parsed.skippedMangas, ...unresolved],
    );
  } catch (error) {
    debugPrint('Tachiyomi rescue isolate failed: $error');
    return _rebuildResult(
      parsed,
      recoveredMangas: const <TachiyomiImportedManga>[],
      skippedMangas: [
        ...parsed.skippedMangas,
        for (final entry in missing)
          TachiyomiSkippedManga(
            title: entry.title,
            url: entry.url,
            sourceName: entry.sourceName,
            reason: TachiyomiSkippedReason.unsupportedSource,
          ),
      ],
    );
  } finally {
    await progressSubscription?.cancel();
    progressPort?.close();
  }
}

/// JSON-only entry point used inside the rescue isolate. Only the missing
/// entries and resolved ids are rebuilt there; the result's already-imported
/// rows stay on the UI side and are merged back by the caller.
Future<Map<String, dynamic>> _resolveMissingJson(
  List<Map<String, dynamic>> missingJson,
  List<MangaSource> sources,
  List<String> languages, {
  required int maxConcurrent,
  required Duration searchTimeout,
  required int fanoutConcurrency,
  void Function(int done, int total)? onProgress,
}) async {
  final parsed = TachiyomiImportResult(
    mangas: const <TachiyomiImportedManga>[],
    skippedMangas: const <TachiyomiSkippedManga>[],
    missingMangas: missingJson.map(_missingFromJson).toList(),
  );
  final result = await resolveTachiyomiMissing(
    parsed,
    sources,
    preferredLanguages: languages.toSet(),
    onProgress: onProgress,
    maxConcurrent: maxConcurrent,
    searchTimeout: searchTimeout,
    fanoutConcurrency: fanoutConcurrency,
  );
  // jsonDecode/jsonEncode guarantee only sendable primitives cross back; the
  // maps are already JSON-shaped, so this is a cheap shape check rather than
  // a second serialization of a large library.
  return jsonDecode(jsonEncode(<String, dynamic>{
    'recovered': result.recoveredMangas.map(_importedToJson).toList(),
    'skipped': result.skippedMangas.map(_skippedToJson).toList(),
  })) as Map<String, dynamic>;
}

Map<String, dynamic> _missingToJson(TachiyomiMissingManga entry) =>
    <String, dynamic>{
      'title': entry.title,
      'url': entry.url,
      'sourceName': entry.sourceName,
      'coverUrl': entry.coverUrl,
      'lastReadChapter': entry.lastReadChapter,
      'lastReadAt': entry.lastReadAt?.toIso8601String(),
      'isFavorite': entry.isFavorite,
      'lastReadPage': entry.lastReadPage,
      'totalChapters': entry.totalChapters,
    };

TachiyomiMissingManga _missingFromJson(Map<String, dynamic> json) =>
    TachiyomiMissingManga(
      title: json['title'] as String? ?? '',
      url: json['url'] as String? ?? '',
      sourceName: json['sourceName'] as String?,
      coverUrl: json['coverUrl'] as String? ?? '',
      lastReadChapter: _asDouble(json['lastReadChapter']),
      lastReadAt: DateTime.tryParse(json['lastReadAt'] as String? ?? ''),
      isFavorite: json['isFavorite'] as bool? ?? true,
      lastReadPage: (json['lastReadPage'] as num?)?.toInt() ?? 0,
      totalChapters: (json['totalChapters'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _importedToJson(TachiyomiImportedManga entry) =>
    <String, dynamic>{
      'mangaId': entry.mangaId,
      'title': entry.title,
      'coverUrl': entry.coverUrl,
      'sourceId': entry.sourceId,
      'lastReadChapter': entry.lastReadChapter,
      'lastReadAt': entry.lastReadAt?.toIso8601String(),
      'isFavorite': entry.isFavorite,
      'lastReadPage': entry.lastReadPage,
      'totalChapters': entry.totalChapters,
    };

TachiyomiImportedManga _importedFromJson(Map<String, dynamic> json) =>
    TachiyomiImportedManga(
      mangaId: json['mangaId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      coverUrl: json['coverUrl'] as String? ?? '',
      sourceId: json['sourceId'] as String? ?? '',
      lastReadChapter: _asDouble(json['lastReadChapter']),
      lastReadAt: DateTime.tryParse(json['lastReadAt'] as String? ?? ''),
      isFavorite: json['isFavorite'] as bool? ?? true,
      bookmarks: const <Map<String, dynamic>>[],
      lastReadPage: (json['lastReadPage'] as num?)?.toInt() ?? 0,
      totalChapters: (json['totalChapters'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _skippedToJson(TachiyomiSkippedManga entry) =>
    <String, dynamic>{
      'title': entry.title,
      'url': entry.url,
      'sourceName': entry.sourceName,
      'reason': entry.reason.name,
    };

TachiyomiSkippedManga _skippedFromJson(Map<String, dynamic> json) {
  final name = json['reason'] as String?;
  TachiyomiSkippedReason? reason;
  if (name != null) {
    for (final value in TachiyomiSkippedReason.values) {
      if (value.name == name) {
        reason = value;
        break;
      }
    }
  }
  return TachiyomiSkippedManga(
    title: json['title'] as String?,
    url: json['url'] as String?,
    sourceName: json['sourceName'] as String?,
    reason: reason ?? TachiyomiSkippedReason.unsupportedSource,
  );
}

double _asDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

/// Searches every source for [title] and returns the single best match, or null
/// when nothing lines up. Searches are fanned out but capped at
/// [fanoutConcurrency] in flight so a large source list cannot fire hundreds of
/// requests at once; the fan-out still stops early once one returns an
/// acceptable match, so a title only one source carries isn't held up by the
/// slowest one.
///
/// When [preferredLanguages] is non-empty, a same-language match is preferred:
/// if the fastest acceptable match is in another language, the fan-out gets a
/// short extra window to hear from a preferred source before falling back. The
/// window only opens when no preferred match has arrived yet, so the common
/// case (already preferred, or no preference set) pays nothing.
Future<Manga?> _findMatch(
  String title,
  List<MangaSource> sources,
  Duration timeout,
  Set<String> preferredLanguages,
  int fanoutConcurrency,
) async {
  final query = title.trim();
  if (query.isEmpty) return null;

  // Only a small slice of the source list does network work at once. Queued
  // searches still share the same timeout window as before, so a slow source
  // cannot hold the whole title open; they simply wait for a free slot.
  final slots = _SlotLimiter(fanoutConcurrency < 1 ? 1 : fanoutConcurrency);
  final futures = <Future<_Candidate?>>[
    for (final source in sources)
      Future<_Candidate?>.sync(() async {
        await slots.acquire();
        try {
          final results = await source.searchByTitle(query);
          return _bestIn(results, query, source, preferredLanguages);
        } finally {
          slots.release();
        }
      }).timeout(timeout).catchError((_, _) => null),
  ];

  final settled = await waitFastest(
    futures,
    deadline: timeout,
    grace: const Duration(seconds: 3),
    hasResult: (candidates) => candidates.any((c) => c != null && c.rank <= 2),
  );

  var matches = settled.whereType<_Candidate>().toList();

  if (matches.isNotEmpty &&
      preferredLanguages.isNotEmpty &&
      !matches.any((c) => c.preferred)) {
    final late = await waitFastest(
      futures,
      deadline: const Duration(seconds: 2),
      grace: Duration.zero,
      hasResult: (candidates) =>
          candidates.any((c) => c != null && c.rank <= 2 && c.preferred),
    );
    matches = [...matches, ...late.whereType<_Candidate>()];
  }

  if (matches.isEmpty) return null;

  final preferred = matches.where((c) => c.preferred).toList();
  var pool = preferred.isNotEmpty ? preferred : matches;

  // Sources can carry the same title at very different lengths (a scan that
  // stopped at 100 chapters, another site's copy that runs to 256). When
  // several compete, learn each one's chapter count and prefer the fullest, so
  // the backup's carried-over progress isn't bound to a short copy of the
  // series. A single candidate needs no count: there is nothing to prefer it
  // over, and counting costs an extra request.
  if (pool.length > 1) {
    await Future.wait([for (final candidate in pool) _countChapters(candidate)]);
  }

  var best = pool.first;
  for (final candidate in pool) {
    if (candidate.rank < best.rank ||
        (candidate.rank == best.rank && candidate.chapters > best.chapters)) {
      best = candidate;
    }
  }
  return best.manga;
}

/// Fills in [candidate]'s chapter count from its source's authoritative
/// [MangaSource.getTotalChapters] (0 stays 0 when the source doesn't know).
Future<void> _countChapters(_Candidate candidate) async {
  try {
    candidate.chapters = await candidate.source
        .getTotalChapters(candidate.manga.id)
        .timeout(const Duration(seconds: 5));
  } catch (_) {
    candidate.chapters = 0;
  }
}

/// Hands out a fixed number of concurrent slots for source searches. Waiting
/// callers are queued rather than dropped, so every source still gets its turn
/// while the fan-out stays polite to the network.
class _SlotLimiter {
  _SlotLimiter(this.limit);

  final int limit;
  var _active = 0;
  final _waiting = <Completer<void>>[];

  Future<void> acquire() {
    if (_active < limit) {
      _active++;
      return Future.value();
    }
    final completer = Completer<void>();
    _waiting.add(completer);
    return completer.future;
  }

  void release() {
    if (_waiting.isEmpty) {
      _active--;
      return;
    }
    // Hand the slot straight to the next waiter; _active stays constant.
    _waiting.removeAt(0).complete();
  }
}

/// One source's best acceptable answer for a query, tagged with whether the
/// source publishes in one of the reader's languages.
class _Candidate {
  _Candidate(this.manga, this.rank, this.preferred, this.source);

  final Manga manga;
  final int rank;
  final bool preferred;
  final MangaSource source;

  /// How many chapters [manga] carries on [source]; 0 when unknown. Only filled
  /// in by [_countChapters] when competing candidates make it worth asking.
  int chapters = 0;
}

_Candidate? _bestIn(
  List<Manga> results,
  String query,
  MangaSource source,
  Set<String> preferredLanguages,
) {
  Manga? best;
  var bestRank = 99;
  for (final m in results) {
    final rank = _titleRank(query, m.title);
    if (rank < bestRank) {
      bestRank = rank;
      best = m;
    }
  }
  if (best == null || bestRank > 2) return null;
  return _Candidate(best, bestRank, _languageWanted(source, preferredLanguages), source);
}

/// Whether [source] publishes in one of the reader's [preferredLanguages]
/// (display names such as "English"). An empty set means the reader has no
/// language preference, so every source counts as preferred and the title match
/// is decided on its own.
bool _languageWanted(MangaSource source, Set<String> preferredLanguages) {
  if (preferredLanguages.isEmpty) return true;
  final wanted = preferredLanguages.map((l) => l.trim().toLowerCase()).toSet();
  final tag = MangaLanguage.label(source.languageCode).toLowerCase();
  if (wanted.contains(tag)) return true;
  // Regional spellings ("Portuguese (Brazil)") count as their base language,
  // the same way the Explore filter treats them.
  final paren = tag.indexOf(' (');
  return paren > 0 && wanted.contains(tag.substring(0, paren));
}

/// How well [candidate] matches [query]: 0 exact, 1 near-identical (token
/// overlap >= 0.8), 2 one title contains the other, 99 no usable match.
///
/// Deliberately strict: a wrong re-bind silently attaches the reader's progress
/// to an unrelated title, which is worse than reporting the entry as failed.
int _titleRank(String query, String candidate) {
  final a = _normalize(query);
  final b = _normalize(candidate);
  if (a.isEmpty || b.isEmpty) return 99;
  if (a == b) return 0;

  final ta = a.split(' ').toSet();
  final tb = b.split(' ').toSet();
  final inter = ta.intersection(tb).length;
  final union = ta.union(tb).length;
  if (union > 0 && inter / union >= 0.8) return 1;

  final shorter = a.length <= b.length ? a : b;
  if (shorter.length >= 4 && (a.contains(b) || b.contains(a))) return 2;
  return 99;
}

/// Lowercases and reduces a title to space-separated alphanumerics so casing,
/// punctuation and extra spacing don't defeat equality.
String _normalize(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();
