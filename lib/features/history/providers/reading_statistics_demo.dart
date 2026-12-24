import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:yomou/core/database/database_helper.dart';

/// Prefix for demo-only rows so they can be removed without touching real data.
const String kDemoStatsPrefix = '__demo__';

class _DemoSeries {
  const _DemoSeries(
    this.title,
    this.source,
    this.totalChapters,
    this.currentMinutes,
    this.previousMinutes,
    this.progressPercent,
  );

  final String title;
  final String source;
  final int totalChapters;
  final int currentMinutes;
  final int previousMinutes;
  final int progressPercent;
}

/// Kotatsu-like sample catalogue: 13 series, ~16.6h in the current month and
/// ~11.8h in the previous month (~+43% trend), varied streaks and progress bars.
const List<_DemoSeries> _kDemoSeries = [
  _DemoSeries('Legend Of The Northern Blade', 'ComicK', 156, 346, 195, 100),
  _DemoSeries('Nano Machine', 'Asura Scans', 180, 278, 180, 72),
  _DemoSeries('Solo Leveling', 'MangaFire English', 200, 224, 148, 88),
  _DemoSeries('Omniscient Reader', 'MangaDex', 240, 176, 128, 45),
  _DemoSeries('Tower of God', 'Webtoon', 210, 138, 110, 34),
  _DemoSeries('The Beginning After The End', 'Tapas', 190, 108, 88, 61),
  _DemoSeries('Reaper Of The Drifting Moon', 'Flame Scans', 145, 92, 75, 21),
  _DemoSeries('Return of the Mount Hua Sect', 'MangaDex', 160, 78, 64, 58),
  _DemoSeries('The Western Hero Returns', 'MangaPill', 130, 64, 55, 40),
  _DemoSeries('Second Life Ranker', 'MangaFire English', 170, 52, 46, 27),
  _DemoSeries('A Returner\'s Magic Should Be Special', 'Arenascan', 150, 44, 38, 53),
  _DemoSeries('Dungeon Odyssey', 'MangaKatana', 140, 36, 32, 19),
  _DemoSeries('My Disciplinary High School', 'Manhwa18', 120, 28, 22, 12),
];

String _dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// Splits [total] across [weights], rounded to whole minutes.
List<int> _split(int total, List<double> weights) {
  final sum = weights.fold<double>(0, (a, b) => a + b);
  if (sum <= 0) return List<int>.filled(weights.length, 0);
  var remaining = total;
  final out = <int>[];
  for (var i = 0; i < weights.length - 1; i++) {
    final part = (total * weights[i] / sum).round().clamp(0, remaining);
    out.add(part);
    remaining -= part;
  }
  out.add(remaining);
  return out;
}

/// Inserts deterministic demo rows into `manga`, `reading_time` and
/// `reading_progress`. Debug builds only; demo manga keep `lastReadChapter = -1`
/// so they never appear in the real History list.
Future<void> seedDummyStatistics() async {
  if (!kDebugMode) return;
  await clearDummyStatistics();

  final db = await DatabaseHelper.instance.database;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final rng = Random(20261224);
  final batch = db.batch();

  // Trailing 7 days (oldest first): 5 active days, a quiet day 3 days ago,
  // and a healthy streak running into today.
  const recentWeights = [0.9, 1.5, 2.0, 0.0, 1.2, 0.6, 1.3];

  for (var s = 0; s < _kDemoSeries.length; s++) {
    final item = _kDemoSeries[s];
    final mangaId = '$kDemoStatsPrefix$s';
    batch.insert(
      'manga',
      {
        'mangaId': mangaId,
        'title': item.title,
        'coverUrl': null,
        'sourceId': item.source,
        'totalChapters': item.totalChapters,
        'lastReadChapter': -1,
        'lastReadPage': 0,
        'lastTrayTotalChapters': 0,
        'lastReadAt': today.toIso8601String(),
        'isFavorite': 0,
        'isReadLater': 0,
        'isPinned': 0,
        'tags': '[]',
        'status': '',
        'author': '',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    final currentWeights = <double>[
      ...recentWeights,
      for (var d = 7; d < 30; d++) rng.nextDouble() < 0.25 ? 0 : 0.3 + rng.nextDouble(),
    ];
    final previousWeights = <double>[
      for (var d = 30; d < 60; d++)
        rng.nextDouble() < 0.3 ? 0 : 0.2 + rng.nextDouble(),
    ];
    final currentMinutes = _split(item.currentMinutes, currentWeights);
    final previousMinutes = _split(item.previousMinutes, previousWeights);

    final activeDays = <int>[];
    for (var i = 0; i < 30; i++) {
      final day = today.subtract(Duration(days: 29 - i));
      final minutes = currentMinutes[i];
      if (minutes <= 0) continue;
      activeDays.add(29 - i);
      batch.insert(
        'reading_time',
        {
          'mangaId': mangaId,
          'day': _dayKey(day),
          'minutes': minutes,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    for (var i = 0; i < previousWeights.length; i++) {
      final minutes = previousMinutes[i];
      if (minutes <= 0) continue;
      final day = today.subtract(Duration(days: 30 + (previousWeights.length - 1 - i)));
      batch.insert(
        'reading_time',
        {
          'mangaId': mangaId,
          'day': _dayKey(day),
          'minutes': minutes,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    // Distinct read chapters spread over the active days. The largest chapter
    // number matches `progressPercent`, so the progress bar reflects the demo
    // percentage.
    final targetChapter =
        (item.totalChapters * item.progressPercent / 100).round();
    final chapterCount = (targetChapter / 4).clamp(1, 40).round();
    final startChapter = targetChapter - chapterCount + 1;
    for (var c = 0; c < chapterCount; c++) {
      final chapter = startChapter + c;
      final daysAgo = activeDays.isEmpty
          ? 0
          : activeDays[rng.nextInt(activeDays.length)];
      // Keep the timestamp on the same day as the seeded reading_time row so
      // the provider does not add legacy per-chapter minute estimates.
      final at = today.subtract(
        Duration(days: daysAgo),
      ).add(Duration(hours: rng.nextInt(12)));
      batch.insert(
        'reading_progress',
        {
          'mangaId': mangaId,
          'chapterId': '$mangaId-ch-$chapter',
          'chapterNumber': chapter.toDouble(),
          'lastReadAt': at.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  await batch.commit(noResult: true);
}

/// Removes only demo-prefixed rows, leaving real statistics untouched.
Future<void> clearDummyStatistics() async {
  if (!kDebugMode) return;
  final db = await DatabaseHelper.instance.database;
  for (final table in ['manga', 'reading_time', 'reading_progress']) {
    await db.delete(
      table,
      where: 'mangaId LIKE ?',
      whereArgs: ['$kDemoStatsPrefix%'],
    );
  }
}
