import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:yomou/core/database/database_helper.dart';
import 'package:yomou/core/database/source_cache.dart';
import 'package:yomou/data/models/manga.dart';

import 'isolated_database.dart';

/// Listing rows cached by an older build carry an empty coverUrl. Bumping the
/// list-cache key makes one fresh fetch replace those rows instead of showing
/// book placeholders for the rest of the cache's lifetime.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedTestDatabase();

  test('v2 list rows with blank covers are replaced by the v3 fetch', () async {
    const sourceId = '9999999999999990001';
    const mangaId = 'https://example.test/manga/one/';
    final db = await DatabaseHelper.instance.database;
    await db.insert('source_cache', {
      'key': '$sourceId/list/v2/popular//1',
      'json': jsonEncode([
        Manga(
          id: mangaId,
          title: 'One',
          coverUrl: '',
          sourceId: sourceId,
        ).toJson(),
      ]),
      'fetchedAt': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    final result = await SourceCache.mangaList(
      sourceId: sourceId,
      kind: 'popular',
      fetch: () async => [
        Manga(
          id: mangaId,
          title: 'One',
          coverUrl: 'https://example.test/cover.png',
          sourceId: sourceId,
        ),
      ],
    );

    expect(result.single.coverUrl, 'https://example.test/cover.png');
    final rows = await db.query(
      'source_cache',
      where: 'key = ?',
      whereArgs: ['$sourceId/list/v3/popular//1'],
    );
    expect(rows, hasLength(1));

    await db.delete(
      'source_cache',
      where: 'key LIKE ?',
      whereArgs: ['$sourceId/list/%'],
    );
  });
}
