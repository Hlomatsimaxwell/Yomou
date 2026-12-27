import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yomou/core/database/database_helper.dart';
import 'package:yomou/features/history/providers/history_provider.dart';
import 'package:yomou/features/library/providers/favorites_provider.dart';

/// Time ranges the statistics dashboard can be sliced by (trailing windows).
enum StatsTimeRange { day, week, month, year, allTime }

final statsRangeProvider = StateProvider<StatsTimeRange>(
  (ref) => StatsTimeRange.month,
);

/// When true, the dashboard only includes titles on the favorites list.
final statsFavoritesOnlyProvider = StateProvider<bool>((ref) => false);

/// Estimate applied per legacy chapter-read row (before the reader started
/// measuring real session time). Keeps pre-existing history meaningful in the
/// charts without inventing per-manga numbers.
const int kLegacyMinPerChapter = 4;

/// One manga's contribution to the statistics dashboard.
class ReadingStatSlice {
  const ReadingStatSlice({
    required this.mangaId,
    required this.title,
    required this.minutes,
    required this.chaptersRead,
    this.progressPercent,
    this.coverUrl,
    this.sourceId,
  });

  final String mangaId;
  final String title;
  final int minutes;
  final int chaptersRead;

  /// Reading progress (0–100), or null when the manga has no known chapter total.
  final int? progressPercent;
  final String? coverUrl;
  final String? sourceId;
}

/// Aggregated metrics for the bento dashboard, computed from real tracked data.
///
/// Yomou records reading minutes per (manga, day) and chapter-read timestamps,
/// but not page counts or individual session boundaries. Those fields are
/// nullable so the UI can show an honest placeholder instead of inventing them.
class ReadingStatsOverview {
  const ReadingStatsOverview({
    required this.slices,
    required this.totalMinutes,
    required this.previousMinutes,
    required this.chaptersRead,
    required this.currentStreak,
    required this.longestStreak,
    required this.lastSevenDays,
    required this.dailyAverageMinutes,
    required this.range,
    required this.spanDays,
    this.pagesRead,
    this.sessions,
    this.averageSessionMinutes,
  });

  final List<ReadingStatSlice> slices;
  final int totalMinutes;
  final int previousMinutes;
  final int chaptersRead;
  final int currentStreak;
  final int longestStreak;

  /// Minutes per day for the trailing seven days, oldest first.
  final List<int> lastSevenDays;
  final int dailyAverageMinutes;
  final StatsTimeRange range;

  /// Number of days the selected range spans (used for "days tracked").
  final int spanDays;

  /// Populated only when the range contains imported reading sessions
  /// (Kotatsu backups). Null means Yomou has no measured data for these
  /// metrics and the UI shows an honest placeholder.
  final int? pagesRead;
  final int? sessions;
  final int? averageSessionMinutes;

  int get seriesCount => slices.length;

  /// Percentage change against the immediately preceding window of the same
  /// length, or null when there is no previous activity to compare with.
  double? get trendPercent => previousMinutes > 0
      ? (totalMinutes - previousMinutes) / previousMinutes * 100
      : null;

  bool get isEmpty => totalMinutes == 0 && chaptersRead == 0;
}

String _dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Number of days in [range], or null for all time.
int? rangeDays(StatsTimeRange range) => switch (range) {
      StatsTimeRange.day => 1,
      StatsTimeRange.week => 7,
      StatsTimeRange.month => 30,
      StatsTimeRange.year => 365,
      StatsTimeRange.allTime => null,
    };

/// Builds the dashboard overview: per-manga minutes, daily minutes, streaks,
/// chapter counts and a previous-period comparison. Real session time comes
/// from `reading_time`; for (manga, day) pairs that predate session tracking,
/// distinct chapter reads are estimated via [kLegacyMinPerChapter].
final readingStatisticsProvider =
    FutureProvider<ReadingStatsOverview>((ref) async {
  ref.watch(historyRevisionProvider);
  final favoritesOnly = ref.watch(statsFavoritesOnlyProvider);
  final range = ref.watch(statsRangeProvider);
  final startKey = rangeStartKey(range);
  final span = rangeDays(range);

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final todayKey = _dayKey(today);
  final previousStart = startKey == null || span == null
      ? null
      : _dayKey(today.subtract(Duration(days: span * 2 - 1)));
  final previousEnd = startKey == null || span == null
      ? null
      : _dayKey(today.subtract(Duration(days: span)));

  final measured = await DatabaseHelper.instance.getReadingTime();
  final sessionRows = await DatabaseHelper.instance.getReadingSessions();
  final progress = await DatabaseHelper.instance.getAllReadingProgress();

  final favoriteIds = favoritesOnly
      ? (await ref.watch(favoritesProvider.future)).map((f) => f.id).toSet()
      : null;
  bool allowed(String mangaId) =>
      favoriteIds == null || favoriteIds.contains(mangaId);

  // Aggregate imported sessions by (manga, day). They take precedence over
  // `reading_time` for the same pair so restoring a backup never double-counts
  // reading minutes.
  final sessionAgg = <String,
      ({String mangaId, String day, int durationMs, int pages, int count})>{};
  for (final row in sessionRows) {
    final mangaId = (row['mangaId'] ?? '').toString();
    final startedAt = (row['startedAt'] as num?)?.toInt();
    if (mangaId.isEmpty || startedAt == null || !allowed(mangaId)) continue;
    final day = _dayKey(DateTime.fromMillisecondsSinceEpoch(startedAt));
    if (day.compareTo(todayKey) > 0) continue;
    final key = '$mangaId|$day';
    final durationMs = (row['durationMs'] as num?)?.toInt() ?? 0;
    final pages = (row['pages'] as num?)?.toInt() ?? 0;
    final prev = sessionAgg[key];
    sessionAgg[key] = (
      mangaId: mangaId,
      day: day,
      durationMs: (prev?.durationMs ?? 0) + durationMs,
      pages: (prev?.pages ?? 0) + pages,
      count: (prev?.count ?? 0) + 1,
    );
  }

  ({
    Map<String, int> byManga,
    Map<String, int> byDay,
    Map<String, Set<String>> chaptersByManga,
    int sessions,
    int pages,
    int sessionDurationMs,
  }) accumulate(String? fromKey, String? toKey) {
    final byManga = <String, int>{};
    final byDay = <String, int>{};
    final chaptersByManga = <String, Set<String>>{};
    final measuredPairs = <String>{};
    var sessions = 0;
    var pages = 0;
    var sessionDurationMs = 0;

    for (final s in sessionAgg.values) {
      if (fromKey != null && s.day.compareTo(fromKey) < 0) continue;
      if (toKey != null && s.day.compareTo(toKey) > 0) continue;
      sessions += s.count;
      pages += s.pages;
      sessionDurationMs += s.durationMs;
      final pair = '${s.mangaId}|${s.day}';
      measuredPairs.add(pair);
      final minutes = (s.durationMs / 60000.0).round();
      if (minutes <= 0) continue;
      byManga[s.mangaId] = (byManga[s.mangaId] ?? 0) + minutes;
      byDay[s.day] = (byDay[s.day] ?? 0) + minutes;
    }

    for (final row in measured) {
      final mangaId = (row['mangaId'] ?? '').toString();
      final day = (row['day'] ?? '').toString();
      if (mangaId.isEmpty || day.isEmpty) continue;
      if (fromKey != null && day.compareTo(fromKey) < 0) continue;
      if (toKey != null && day.compareTo(toKey) > 0) continue;
      if (!allowed(mangaId)) continue;
      final pair = '$mangaId|$day';
      if (measuredPairs.contains(pair)) continue;
      final minutes = ((row['minutes'] as num?) ?? 0).toInt();
      measuredPairs.add(pair);
      byManga[mangaId] = (byManga[mangaId] ?? 0) + minutes;
      byDay[day] = (byDay[day] ?? 0) + minutes;
    }

    final seenChapterPairs = <String>{};
    for (final row in progress) {
      final at = DateTime.tryParse((row['lastReadAt'] ?? '').toString());
      if (at == null) continue;
      final day = _dayKey(at);
      if (fromKey != null && day.compareTo(fromKey) < 0) continue;
      if (toKey != null && day.compareTo(toKey) > 0) continue;
      final mangaId = (row['mangaId'] ?? '').toString();
      if (mangaId.isEmpty || !allowed(mangaId)) continue;
      chaptersByManga
          .putIfAbsent(mangaId, () => <String>{})
          .add(row['chapterId'].toString());
      final pair = '$mangaId|$day';
      if (measuredPairs.contains(pair)) continue;
      if (!seenChapterPairs.add('$pair|${row['chapterId']}')) continue;
      byManga[mangaId] = (byManga[mangaId] ?? 0) + kLegacyMinPerChapter;
      byDay[day] = (byDay[day] ?? 0) + kLegacyMinPerChapter;
    }

    return (
      byManga: byManga,
      byDay: byDay,
      chaptersByManga: chaptersByManga,
      sessions: sessions,
      pages: pages,
      sessionDurationMs: sessionDurationMs,
    );
  }

  final current = accumulate(startKey, todayKey);
  final previous = previousStart != null && previousEnd != null
      ? accumulate(previousStart, previousEnd)
      : null;
  final activityDays = accumulate(null, todayKey).byDay.keys.toList()..sort();

  final totalMinutes =
      current.byManga.values.fold<int>(0, (sum, m) => sum + m);
  final previousMinutes = previous == null
      ? 0
      : previous.byManga.values.fold<int>(0, (sum, m) => sum + m);

  // Consecutive-day streak ending today (or yesterday if today has no reads yet).
  var currentStreak = 0;
  var cursor = activityDays.contains(todayKey)
      ? today
      : today.subtract(const Duration(days: 1));
  while (activityDays.contains(_dayKey(cursor))) {
    currentStreak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }

  var longestStreak = 0;
  var run = 0;
  DateTime? lastDay;
  for (final key in activityDays) {
    final day = DateTime.tryParse(key);
    if (day == null) continue;
    run = lastDay != null && day.difference(lastDay).inDays == 1 ? run + 1 : 1;
    if (run > longestStreak) longestStreak = run;
    lastDay = day;
  }

  final lastSevenDays = [
    for (var i = 6; i >= 0; i--)
      current.byDay[_dayKey(today.subtract(Duration(days: i)))] ?? 0,
  ];

  final spanDays = span ??
      (activityDays.isEmpty
          ? 1
          : (today
                      .difference(
                        DateTime.tryParse(activityDays.first) ?? today,
                      )
                      .inDays +
                  1)
              .clamp(1, 36500));
  final dailyAverageMinutes = (totalMinutes / spanDays).round();

  final entries = current.byManga.entries
      .where((e) => e.value > 0)
      .toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  // Fallback chapter position for manga rows that predate `lastReadChapter`.
  final maxChapterByManga = <String, double>{};
  for (final row in progress) {
    final mangaId = (row['mangaId'] ?? '').toString();
    final chapter = (row['chapterNumber'] as num?)?.toDouble();
    if (mangaId.isEmpty || chapter == null) continue;
    if ((maxChapterByManga[mangaId] ?? -1) < chapter) {
      maxChapterByManga[mangaId] = chapter;
    }
  }

  final slices = await Future.wait(entries.map((e) async {
    final row = await DatabaseHelper.instance.getManga(e.key);
    final totalChapters = (row?['totalChapters'] as num?)?.toInt() ?? 0;
    final storedChapter = (row?['lastReadChapter'] as num?)?.toDouble() ?? -1;
    final chapter = storedChapter >= 0
        ? storedChapter
        : (maxChapterByManga[e.key] ?? -1);
    final progressPercent = totalChapters > 0 && chapter >= 0
        ? (chapter.clamp(0, totalChapters.toDouble()) / totalChapters * 100)
            .round()
            .clamp(0, 100)
        : null;
    return ReadingStatSlice(
      mangaId: e.key,
      title: (row?['title'] as String?)?.isNotEmpty == true
          ? row!['title'] as String
          : 'Unknown',
      minutes: e.value,
      chaptersRead: current.chaptersByManga[e.key]?.length ?? 0,
      progressPercent: progressPercent,
      coverUrl: row?['coverUrl'] as String?,
      sourceId: row?['sourceId'] as String?,
    );
  }));

  return ReadingStatsOverview(
    slices: slices,
    totalMinutes: totalMinutes,
    previousMinutes: previousMinutes,
    chaptersRead: current.chaptersByManga.values
        .fold<int>(0, (sum, ids) => sum + ids.length),
    currentStreak: currentStreak,
    longestStreak: longestStreak,
    lastSevenDays: lastSevenDays,
    dailyAverageMinutes: dailyAverageMinutes,
    range: range,
    spanDays: spanDays,
    pagesRead: current.sessions > 0 ? current.pages : null,
    sessions: current.sessions > 0 ? current.sessions : null,
    averageSessionMinutes: current.sessions > 0
        ? (current.sessionDurationMs / 60000.0 / current.sessions).round()
        : null,
  );
});

/// First day-key (inclusive) for a range, or null for all time.
String? rangeStartKey(StatsTimeRange range) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = switch (range) {
    StatsTimeRange.day => today,
    StatsTimeRange.week => today.subtract(const Duration(days: 6)),
    StatsTimeRange.month => today.subtract(const Duration(days: 29)),
    StatsTimeRange.year => today.subtract(const Duration(days: 364)),
    StatsTimeRange.allTime => null,
  };
  return start == null ? null : _dayKey(start);
}

/// How many weeks of activity the manga stats sheet charts.
const int kMangaStatsWeeks = 12;

/// One manga's slice for the stats sheet: chapters last read per week over
/// the trailing [kMangaStatsWeeks] weeks (oldest first, the current partial
/// week last), the all-time number of distinct chapters read, and the
/// earliest read of them.
///
/// Reading progress is keyed per (manga, chapter) with a unique conflict, so
/// a re-read rewrites its row's timestamp instead of adding one: the bars
/// show when chapters were *last* read, and the total counts chapters. Pages
/// are not recorded anywhere in the store, so the sheet counts chapters
/// rather than inventing pages.
class MangaStatsData {
  const MangaStatsData({
    required this.weekCounts,
    required this.totalChapters,
    required this.firstReadAt,
  });

  final List<int> weekCounts;
  final int totalChapters;
  final DateTime? firstReadAt;
}

final mangaStatsProvider =
    FutureProvider.family<MangaStatsData, String>((ref, mangaId) async {
      ref.watch(historyRevisionProvider);
      final rows = await DatabaseHelper.instance.getReadingProgressForManga(
        mangaId,
      );
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      // Weeks run Monday to Sunday; the current partial week is the last bar,
      // so the chart reads left to right into today.
      final currentWeekStart = today.subtract(
        Duration(days: today.weekday - 1),
      );
      final weekCounts = List<int>.filled(kMangaStatsWeeks, 0);
      var total = 0;
      DateTime? first;
      for (final row in rows) {
        final at = DateTime.tryParse((row['lastReadAt'] ?? '').toString());
        if (at == null) continue;
        total++;
        if (first == null || at.isBefore(first)) first = at;
        final readDate = DateTime(at.year, at.month, at.day);
        final weekStart = readDate.subtract(
          Duration(days: readDate.weekday - 1),
        );
        // Negative weeks are reads stamped into the future (a clock that ran
        // backwards): keep them in the total, off the chart.
        final weeksAgo = currentWeekStart.difference(weekStart).inDays ~/ 7;
        if (weeksAgo < 0 || weeksAgo >= kMangaStatsWeeks) continue;
        weekCounts[kMangaStatsWeeks - 1 - weeksAgo]++;
      }
      return MangaStatsData(
        weekCounts: weekCounts,
        totalChapters: total,
        firstReadAt: first,
      );
    });
