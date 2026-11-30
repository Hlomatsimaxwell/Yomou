import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:yomou/core/database/database_helper.dart';
import 'package:yomou/core/database/source_cache.dart';
import 'package:yomou/data/models/chapter.dart';
import 'package:yomou/data/sources/captcha_gate.dart';

import 'isolated_database.dart';

/// A transient block must not poison the cache with an empty chapter list: the
/// next successful fetch has to reach the network and replace it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedTestDatabase();

  test('an empty cached chapter list is refreshed by a real result', () async {
    const sourceId = '9999999999999990002';
    const mangaId = 'https://example.test/manga/two/';
    final db = await DatabaseHelper.instance.database;
    final key = '$sourceId/chapters/$mangaId';
    await db.insert('source_cache', {
      'key': key,
      'json': '[]',
      'fetchedAt': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    final chapter = Chapter(
      id: 'https://example.test/chapter/1',
      title: 'Chapter 1',
      chapterNumber: '1',
      url: 'https://example.test/chapter/1',
    );
    final result = await SourceCache.chapters(
      sourceId: sourceId,
      mangaId: mangaId,
      fetch: () async => [chapter],
    );

    expect(result, hasLength(1));
    expect(result.single.title, 'Chapter 1');
    final rows = await db.query(
      'source_cache',
      where: 'key = ?',
      whereArgs: [key],
    );
    expect(rows, hasLength(1));
    expect(jsonDecode(rows.single['json'] as String), hasLength(1));

    await db.delete('source_cache', where: 'key = ?', whereArgs: [key]);
  });

  test('an empty fetch is not written to the cache', () async {
    const sourceId = '9999999999999990003';
    const mangaId = 'https://example.test/manga/three/';
    final db = await DatabaseHelper.instance.database;
    final key = '$sourceId/chapters/$mangaId';
    final chapter = Chapter(
      id: 'https://example.test/chapter/2',
      title: 'Chapter 2',
      chapterNumber: '2',
      url: 'https://example.test/chapter/2',
    );

    expect(
      await SourceCache.chapters(
        sourceId: sourceId,
        mangaId: mangaId,
        fetch: () async => <Chapter>[],
      ),
      isEmpty,
    );
    final rows = await db.query(
      'source_cache',
      where: 'key = ?',
      whereArgs: [key],
    );
    expect(rows, isEmpty);

    expect(
      await SourceCache.chapters(
        sourceId: sourceId,
        mangaId: mangaId,
        fetch: () async => [chapter],
      ),
      hasLength(1),
    );
    await db.delete('source_cache', where: 'key = ?', whereArgs: [key]);
  });

  test('a captcha is not hidden by stale cached rows', () async {
    const sourceId = '9999999999999990004';
    const mangaId = 'https://example.test/manga/four/';
    final db = await DatabaseHelper.instance.database;
    final key = '$sourceId/chapters/$mangaId';
    await db.insert('source_cache', {
      'key': key,
      'json': '[]',
      'fetchedAt': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await expectLater(
      SourceCache.chapters(
        sourceId: sourceId,
        mangaId: mangaId,
        fetch: () async => throw const CaptchaRequiredException(
          sourceId: sourceId,
          challengeUrl: 'https://example.test/manga/four/',
        ),
      ),
      throwsA(isA<CaptchaRequiredException>()),
    );
    await db.delete('source_cache', where: 'key = ?', whereArgs: [key]);
  });
}
