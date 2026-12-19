import 'dart:async';
import 'dart:convert';
import 'package:yomou/core/database/database_helper.dart';
import 'package:yomou/data/models/chapter.dart';
import 'package:yomou/data/models/manga.dart';
import 'package:yomou/data/models/manga_details.dart';
import 'package:yomou/data/sources/captcha_gate.dart';
import 'package:yomou/core/network/network_state.dart';
import 'package:sqflite/sqflite.dart';

/// Disk-backed, stale-while-revalidate cache for source fetch results.
///
/// Every source call that produces a browsable result (popular/search lists,
/// manga details, chapter lists, page URL lists, tag lists) can be routed
/// through here so the app keeps working offline with the last-seen data.
///
/// Behavior:
///  - Fresh cache (< [maxAge]) -> returned immediately, no network.
///  - Stale cache, online      -> network fetch wins and re-stores.
///  - Any cache, offline       -> fall back to it when the network fetch fails.
///  - No cache, offline        -> error propagates (screens show their usual
///    error states).
///
/// Keys are namespaced by source id + type + args, stored in the `source_cache`
/// table as JSON blobs.
class SourceCache {
  SourceCache._();

  static const _maxAgePopular = Duration(minutes: 60);
  static const _maxAgeSearch = Duration(minutes: 30);
  static const _maxAgeDetails = Duration(hours: 2);
  static const _maxAgeChapters = Duration(minutes: 30);
  static const _maxAgePageUrls = Duration(days: 7);
  static const _maxAgeTags = Duration(days: 7);

  /// Keys (prefixes) that must skip the fresh-cache shortcut on their next run
  /// (used by pull-to-refresh). A prefix applies to every key starting with it.
  static final Set<String> _forceFetchPrefixes = {};

  /// Network fetches currently running, keyed like the cache rows.
  ///
  /// Two callers asking for the same key at the same time both read the table
  /// before either has written to it, so both miss and both go to the network.
  /// That is not just wasted work: on a WebView-backed source the fetches are
  /// serialized, so the duplicate does not overlap the original - it queues
  /// behind it and then repeats it.
  static final Map<String, Future<dynamic>> _inFlight = {};

  /// Marks [future]'s errors as deliberately unobserved.
  ///
  /// A completer completed with an error that nobody is listening to is
  /// reported as an unhandled async error, which in Flutter is an uncaught
  /// exception. Most keys here have no second caller, so their fetches fail
  /// with no waiter attached, and every failing source would have thrown one.
  /// This only suppresses the *unobserved* report - callers that await the
  /// future still receive the error.
  static void _ignoreIfUnobserved(Future<Object?> future) => future.ignore();

  // --- Public cache entry points -------------------------------------------

  static Future<List<Manga>> mangaList({
    required String sourceId,
    required String kind,
    String arg = '',
    int page = 1,
    bool forceRefresh = false,
    required Future<List<Manga>> Function() fetch,
  }) async {
    return _run<List<Manga>>(
      // v3: listing rows now carry baked covers for the fixed-list catalogs.
      // v2 rows cached by an older build had empty coverUrl values and would
      // keep showing placeholders for a full hour after an app update.
      key: '$sourceId/list/v3/$kind/$arg/$page',
      maxAge: kind == 'popular' ? _maxAgePopular : _maxAgeSearch,
      forceRefresh: forceRefresh,
      decode: (json) {
        final list = (jsonDecode(json) as List).cast<Map<String, dynamic>>();
        return list.map(Manga.fromJson).toList();
      },
      encode: (v) =>
          jsonEncode(v.map((m) => m.toJson()).toList(growable: false)),
      fetch: fetch,
      onFresh: (items) => _persistMangaList(sourceId, items),
    );
  }

  static Future<MangaDetails?> mangaDetails({
    required String sourceId,
    required String mangaId,
    bool forceRefresh = false,
    required Future<MangaDetails?> Function() fetch,
  }) async {
    return _run<MangaDetails?>(
      key: '$sourceId/details/$mangaId',
      maxAge: _maxAgeDetails,
      forceRefresh: forceRefresh,
      decode: (json) =>
          MangaDetails.fromJson(jsonDecode(json) as Map<String, dynamic>),
      // Never called with null: _run returns early on a null result instead
      // of caching it, so the unwrap here can only fail if that changes.
      encode: (v) => jsonEncode(v!.toJson()),
      fetch: fetch,
      onFresh: (details) {
        if (details != null) {
          DatabaseHelper.instance.upsertManga(
            mangaId: details.id,
            title: details.title,
            coverUrl: details.coverUrl,
            sourceId: details.sourceId,
            totalChapters: details.totalChapters,
          );
        }
      },
    );
  }

  static Future<List<Chapter>> chapters({
    required String sourceId,
    required String mangaId,
    bool forceRefresh = false,
    required Future<List<Chapter>> Function() fetch,
  }) async {
    return _run<List<Chapter>>(
      key: '$sourceId/chapters/$mangaId',
      maxAge: _maxAgeChapters,
      forceRefresh: forceRefresh,
      decode: (json) {
        final list = (jsonDecode(json) as List).cast<Map<String, dynamic>>();
        return list.map(Chapter.fromJson).toList();
      },
      encode: (v) =>
          jsonEncode(v.map((c) => c.toJson()).toList(growable: false)),
      fetch: fetch,
    );
  }

  static Future<List<String>> pageUrls({
    required String sourceId,
    required String chapterId,
    bool forceRefresh = false,
    required Future<List<String>> Function() fetch,
  }) async {
    return _run<List<String>>(
      key: '$sourceId/pages/$chapterId',
      maxAge: _maxAgePageUrls,
      forceRefresh: forceRefresh,
      decode: (json) => (jsonDecode(json) as List).cast<String>(),
      encode: jsonEncode,
      fetch: fetch,
    );
  }

  static Future<List<String>> tags({
    required String sourceId,
    bool forceRefresh = false,
    required Future<List<String>> Function() fetch,
  }) async {
    return _run<List<String>>(
      key: '$sourceId/tags',
      maxAge: _maxAgeTags,
      forceRefresh: forceRefresh,
      decode: (json) => (jsonDecode(json) as List).cast<String>(),
      encode: jsonEncode,
      fetch: fetch,
    );
  }

  /// Marks every cached entry whose key starts with [prefix] for revalidation.
  /// The next lookup with such a key goes to the network even when cached, and
  /// falls back to the old cached value if the network fails.
  static void invalidatePrefix(String prefix) {
    _forceFetchPrefixes.add(prefix);
  }

  // --- Internals -----------------------------------------------------------

  static Future<T> _run<T>({
    required String key,
    required Duration maxAge,
    required bool forceRefresh,
    required T Function(String json) decode,
    required String Function(T value) encode,
    required Future<T> Function() fetch,
    void Function(T value)? onFresh,
  }) async {
    var force = forceRefresh;
    for (final prefix in _forceFetchPrefixes.toList()) {
      if (key.startsWith(prefix)) {
        _forceFetchPrefixes.remove(prefix);
        force = true;
        break;
      }
    }

    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'source_cache',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );

    T? cached;
    var fresh = false;
    if (rows.isNotEmpty) {
      try {
        cached = decode(rows.first['json'] as String);
        if (!force) {
          final fetchedAt = DateTime.tryParse(
            rows.first['fetchedAt'] as String? ?? '',
          );
          // A cached empty list/map is a recorded miss, not a usable answer:
          // treat it as stale so the next lookup actually retries the source.
          final emptyCached = cached is List
              ? cached.isEmpty
              : cached is Map
              ? cached.isEmpty
              : false;
          fresh =
              fetchedAt != null &&
              !emptyCached &&
              DateTime.now().difference(fetchedAt) <= maxAge;
        }
      } catch (_) {
        cached = null;
      }
    }

    if (fresh) return cached as T;
    final fallback = cached;

    // Someone else is already fetching this key: wait for their result rather
    // than starting a second identical request. `forceRefresh` is deliberately
    // not honoured here - a refresh that is already in flight is a refresh.
    final running = _inFlight[key];
    if (running != null) {
      try {
        return await running as T;
      } catch (e) {
        // A challenge is a verdict about the site, not a network miss: stale
        // rows must not replace the Solve prompt with old (often empty) data.
        if (e is CaptchaRequiredException) rethrow;
        if (fallback != null) return fallback;
        rethrow;
      }
    }

    // Fail fast when offline/stalled: prefer cached content, then local/empty
    // callers can still proceed without waiting on doomed network timeouts.
    if (await NetworkState.shouldBlockRemote()) {
      if (fallback != null) return fallback;
      throw const OfflineException();
    }

    final completer = Completer<T>();
    _inFlight[key] = completer.future;
    _ignoreIfUnobserved(completer.future);
    try {
      final value = await fetch();
      // An empty result is a miss, not an answer: a source that swallows a
      // transient block would otherwise put "no chapters" on disk for the
      // whole cache lifetime. Keep older cached data when there is any, but
      // never write the empty result back.
      //
      // A null result is the same situation, and additionally has no JSON:
      // there is no encoding of "nothing", so encode() cannot be called on
      // it at all and a cached null would decode back to null forever. So
      // null is handled here rather than being written.
      final isEmptyResult =
          value == null ||
          (value is List && value.isEmpty) ||
          (value is Map && value.isEmpty);
      if (isEmptyResult) {
        final answer = fallback ?? value;
        completer.complete(answer);
        return answer;
      }
      await db.insert('source_cache', {
        'key': key,
        'json': encode(value),
        'fetchedAt': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      // Don't block the returned result on metadata persistence; it can be
      // many DB writes (fan-out) and was causing DB lock contention/jank.
      if (onFresh != null) {
        unawaited(Future<void>(() async {
          try {
            await Future<void>.sync(() => onFresh(value));
          } catch (_) {}
        }));
      }
      completer.complete(value);
      return value;
    } catch (e) {
      if (e is CaptchaRequiredException) {
        completer.completeError(e);
        rethrow;
      }
      if (fallback != null) {
        completer.complete(fallback);
        return fallback;
      }
      if (e is OfflineException) {
        completer.completeError(e);
        rethrow;
      }
      completer.completeError(e);
      rethrow;
    } finally {
      _inFlight.remove(key);
    }
  }

  static Future<void> _persistMangaList(String sourceId, List<Manga> items) async {
    if (items.isEmpty) return;
    await DatabaseHelper.instance.upsertMangaList([
      for (final m in items)
        {
          'mangaId': m.id,
          'title': m.title,
          'coverUrl': m.coverUrl,
          'sourceId': m.sourceId.isEmpty ? sourceId : m.sourceId,
          'totalChapters': 0,
        },
    ]);
  }
}
