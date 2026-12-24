import 'dart:async';
import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:yomou/core/providers/incognito_provider.dart';
import 'package:yomou/data/models/manga.dart';

class DatabaseHelper {
  // Singleton pattern to ensure only one database connection exists
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    // Get the default path for databases on Android/iOS
    String path = join(await getDatabasesPath(), 'manga_reader.db');

    return await openDatabase(
      path,
      version: 21,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS manga (
          mangaId TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          coverUrl TEXT,
          sourceId TEXT,
          totalChapters INTEGER DEFAULT 0,
          lastReadChapter REAL DEFAULT -1,
          lastReadPage INTEGER DEFAULT 0,
          lastTrayTotalChapters INTEGER DEFAULT 0,
          lastReadAt TEXT,
          isFavorite INTEGER DEFAULT 0,
          isReadLater INTEGER DEFAULT 0,
          isPinned INTEGER DEFAULT 0,
          tags TEXT DEFAULT '[]'
        )
      ''');
    }
    if (oldVersion < 3) {
      await _createBookmarksTable(db);
    }
    if (oldVersion < 4) {
      await db.execute(
        'ALTER TABLE manga ADD COLUMN lastReadPage INTEGER DEFAULT 0',
      );
    }
    if (oldVersion < 5) {
      await db.execute(
        'ALTER TABLE manga ADD COLUMN lastTrayTotalChapters INTEGER DEFAULT 0',
      );
    }
    if (oldVersion < 6) {
      await db.execute("ALTER TABLE manga ADD COLUMN tags TEXT DEFAULT '[]'");
    }
    if (oldVersion < 7) {
      await _createDownloadsTable(db);
    }
    if (oldVersion < 8) {
      await db.execute('ALTER TABLE downloads ADD COLUMN pageUrls TEXT');
      await _createSourceCacheTable(db);
    }
    if (oldVersion < 9) {
      await db.execute('ALTER TABLE manga ADD COLUMN originalTitle TEXT');
      await db.execute('ALTER TABLE manga ADD COLUMN originalCoverUrl TEXT');
    }
    if (oldVersion < 10) {
      await db.execute(
        'ALTER TABLE manga ADD COLUMN lastNotifiedChapters INTEGER DEFAULT 0',
      );
    }
    if (oldVersion < 11) {
      await _createNotificationLogTable(db);
    }
    if (oldVersion < 12) {
      await db.execute(
        'ALTER TABLE manga ADD COLUMN lastSeenChapters INTEGER DEFAULT 0',
      );
    }
    if (oldVersion < 13) {
      await _createReadingTimeTable(db);
    }
    if (oldVersion < 14) {
      await _createDownloadJobsTable(db);
    }
    if (oldVersion < 16) {
      await _repairShuffledSourceIds(db);
    }
    if (oldVersion < 17) {
      await repairCachedSourceIds(db);
    }
    if (oldVersion < 18) {
      await db.execute(
        'ALTER TABLE manga ADD COLUMN isPinned INTEGER DEFAULT 0',
      );
    }
    if (oldVersion < 19) {
      await _createDismissedSuggestionsTable(db);
    }
    if (oldVersion < 20) {
      try { await db.execute("ALTER TABLE manga ADD COLUMN status TEXT DEFAULT ''"); } catch (_) {}
      try { await db.execute("ALTER TABLE manga ADD COLUMN author TEXT DEFAULT ''"); } catch (_) {}
    }
    if (oldVersion < 21) {
      await _createReadingSessionsTable(db);
    }
  }

  /// Repairs `sourceId` values that hold a manga's own address.
  ///
  /// Eight listing parsers wrote the manga's slug or URL into this column
  /// instead of the source's id, so the two columns ended up holding the same
  /// text. Every title they listed reported itself as coming from a source
  /// that was not installed, and its details could not be fetched.
  ///
  /// The true source is recoverable rather than guessed. The list cache is
  /// keyed `<sourceId>/list/...` and holds the same ids, and no title appeared
  /// under two of the affected sources, so the key's prefix is the answer. The
  /// Manhwa18 rows carry the site's own host and need no cache to identify.
  /// Whatever is still unresolved afterwards is cleared: an empty id reports
  /// the title honestly as having no known source, and the correct value is
  /// written again as soon as its details are fetched.
  Future _repairShuffledSourceIds(Database db) async {
    // `instr` rather than `LIKE`: slugs contain `%` and `_`, which `LIKE` would
    // read as wildcards and match the wrong rows.
    await db.rawUpdate('''
      UPDATE manga
      SET sourceId = (
        SELECT substr(sc.key, 1, instr(sc.key, '/') - 1)
        FROM source_cache sc
        WHERE instr(sc.json, '"id":"' || manga.mangaId || '"') > 0
        LIMIT 1
      )
      WHERE sourceId = mangaId
        AND sourceId NOT LIKE 'https://manhwa18.com/%'
        AND EXISTS (
          SELECT 1 FROM source_cache sc
          WHERE instr(sc.json, '"id":"' || manga.mangaId || '"') > 0
        )
    ''');
    await db.rawUpdate(
      "UPDATE manga SET sourceId = 'manhwa18' "
      "WHERE sourceId LIKE 'https://manhwa18.com/%'",
    );
    await db.rawUpdate(
      "UPDATE manga SET sourceId = '' "
      "WHERE sourceId = mangaId AND TRIM(sourceId) <> ''",
    );
  }

  /// Rewrites the `sourceId` inside cached list payloads, and returns how many
  /// payloads it changed.
  ///
  /// Repairing the `manga` table is not enough on its own, and finding that out
  /// was the whole point of writing this down. The grids and the featured hero
  /// do not read the library table at all -- they read their rows straight out
  /// of this cache -- and those payloads still held the slug the broken parsers
  /// wrote. A title would have been repaired in the library and still reported
  /// itself as coming from `manga/1861/slug` in the grid it was opened from,
  /// which is exactly the report this work was answering.
  ///
  /// Nothing is inferred here. A list cache row is keyed `<sourceId>/list/...`
  /// and was written by that source, so every entry in it belongs to the prefix
  /// of its own key -- the one place in the repair where the source is known
  /// outright rather than recovered.
  ///
  /// Only list payloads are touched. `tags` rows hold strings, `details` and
  /// `chapters` rows were written by parsers that passed the source correctly,
  /// and a payload that will not decode was already unreadable, so rewriting it
  /// would achieve nothing.
  static Future<int> repairCachedSourceIds(Database db) async {
    final rows = await db.query(
      'source_cache',
      columns: ['key', 'json'],
      where: "key LIKE '%/list/%'",
    );
    var repaired = 0;
    for (final row in rows) {
      final key = row['key']! as String;
      final slash = key.indexOf('/');
      if (slash <= 0) continue;
      final sourceId = key.substring(0, slash);

      final List<dynamic> entries;
      try {
        final decoded = jsonDecode(row['json']! as String);
        if (decoded is! List) continue;
        entries = decoded;
      } catch (_) {
        continue;
      }

      var changed = false;
      for (final entry in entries) {
        if (entry is! Map<String, dynamic>) continue;
        if (entry['sourceId'] == sourceId) continue;
        entry['sourceId'] = sourceId;
        changed = true;
      }
      if (!changed) continue;

      await db.update(
        'source_cache',
        {'json': jsonEncode(entries)},
        where: 'key = ?',
        whereArgs: [key],
      );
      repaired++;
    }
    return repaired;
  }

  Future _createDB(Database db, int version) async {
    // Store per-chapter reading records
    await db.execute('''
      CREATE TABLE reading_progress (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mangaId TEXT NOT NULL,
        chapterId TEXT NOT NULL,
        chapterNumber REAL NOT NULL,
        lastReadAt TEXT NOT NULL
      )
    ''');

    // Store manga metadata used to build the History screen
    await db.execute('''
      CREATE TABLE manga (
        mangaId TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        coverUrl TEXT,
        sourceId TEXT,
        totalChapters INTEGER DEFAULT 0,
        lastReadChapter REAL DEFAULT -1,
        lastReadPage INTEGER DEFAULT 0,
        lastTrayTotalChapters INTEGER DEFAULT 0,
        lastReadAt TEXT,
        isFavorite INTEGER DEFAULT 0,
        isReadLater INTEGER DEFAULT 0,
        isPinned INTEGER DEFAULT 0,
        tags TEXT DEFAULT '[]',
        originalTitle TEXT,
        originalCoverUrl TEXT,
        lastNotifiedChapters INTEGER DEFAULT 0,
        lastSeenChapters INTEGER DEFAULT 0,
        status TEXT DEFAULT '',
        author TEXT DEFAULT ''
      )
    ''');

    await _createBookmarksTable(db);
    await _createDownloadsTable(db);
    await _createSourceCacheTable(db);
    await _createNotificationLogTable(db);
    await _createReadingTimeTable(db);
    await _createReadingSessionsTable(db);
    await _createDownloadJobsTable(db);
    await _createDismissedSuggestionsTable(db);
  }

  // Accumulates measured reading time per manga per calendar day. Feeds the
  // reading-statistics charts; bursts of reading within a day share a row.
  Future _createReadingTimeTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reading_time (
        mangaId TEXT NOT NULL,
        day TEXT NOT NULL,
        minutes INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (mangaId, day)
      )
    ''');
  }

  // One row per reading session restored from a Kotatsu backup, mirroring
  // Kotatsu's `stats` table (pk: manga_id + started_at). Pages and session
  // boundaries are only available for imported sessions; live reading records
  // still accumulate in `reading_time`.
  Future _createReadingSessionsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reading_sessions (
        mangaId TEXT NOT NULL,
        startedAt INTEGER NOT NULL,
        durationMs INTEGER NOT NULL DEFAULT 0,
        pages INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (mangaId, startedAt)
      )
    ''');
  }

  // One row per enqueued download batch, keyed by the WorkManager unique work
  // name so job state can be reconciled with `getWorkInfo`.
  //
  // The chapter page lists live here rather than in the work's `inputData`:
  // WorkManager caps `Data` at 10KB, which a batch of chapter URLs blows
  // through. `inputData` only carries the jobId.
  Future _createDownloadJobsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS download_jobs (
        jobId TEXT PRIMARY KEY,
        mangaId TEXT NOT NULL,
        mangaTitle TEXT,
        coverUrl TEXT,
        sourceId TEXT,
        headers TEXT,
        chapters TEXT NOT NULL,
        totalChapters INTEGER NOT NULL DEFAULT 0,
        totalPages INTEGER NOT NULL DEFAULT 0,
        doneChapters INTEGER NOT NULL DEFAULT 0,
        donePages INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL,
        error TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_download_jobs_manga '
      'ON download_jobs (mangaId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_download_jobs_status '
      'ON download_jobs (status)',
    );
  }

  Future _createNotificationLogTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notification_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        at TEXT NOT NULL,
        type TEXT NOT NULL,
        summary TEXT NOT NULL
      )
    ''');
  }

  Future _createSourceCacheTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS source_cache (
        key TEXT PRIMARY KEY,
        json TEXT NOT NULL,
        fetchedAt TEXT NOT NULL
      )
    ''');
  }

  Future _createBookmarksTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookmarks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mangaId TEXT NOT NULL,
        chapterId TEXT NOT NULL,
        chapterTitle TEXT NOT NULL,
        pageIndex INTEGER NOT NULL,
        pageUrl TEXT NOT NULL,
        note TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future _createDownloadsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS downloads (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mangaId TEXT NOT NULL,
        chapterId TEXT NOT NULL,
        chapterNumber REAL DEFAULT 0,
        chapterTitle TEXT,
        pageCount INTEGER DEFAULT 0,
        localDir TEXT,
        pageUrls TEXT,
        downloadedAt TEXT NOT NULL,
        UNIQUE(mangaId, chapterId)
      )
    ''');
  }

  Future _createDismissedSuggestionsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS dismissed_suggestions (
        key TEXT PRIMARY KEY,
        mangaId TEXT NOT NULL,
        sourceId TEXT NOT NULL,
        title TEXT NOT NULL,
        tags TEXT DEFAULT '[]',
        dismissedAt TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_dismissed_suggestions_dismissedAt '
      'ON dismissed_suggestions (dismissedAt DESC)',
    );
  }

  // Method to mark a chapter as read
  Future<void> markChapterAsRead(
    String mangaId,
    String chapterId,
    double chapterNum,
  ) async {
    if (incognitoActive) return;
    final db = await instance.database;

    // We use 'conflictAlgorithm: ConflictAlgorithm.replace'
    // so that if the chapter is already there, it just updates the number.
    await db.insert('reading_progress', {
      'mangaId': mangaId,
      'chapterId': chapterId,
      'chapterNumber': chapterNum,
      'lastReadAt': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Records a per-chapter read event (used when seeding an imported backup).
  Future<void> recordReadingProgress({
    required String mangaId,
    required String chapterId,
    double chapterNumber = 0,
    DateTime? at,
  }) async {
    if (incognitoActive) return;
    final db = await instance.database;
    await db.insert('reading_progress', {
      'mangaId': mangaId,
      'chapterId': chapterId,
      'chapterNumber': chapterNumber,
      'lastReadAt': (at ?? DateTime.now()).toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // You can add a method here later to get the last read chapter
  Future<Map<String, dynamic>?> getLastReadChapter(String mangaId) async {
    final db = await instance.database;
    final result = await db.query(
      'reading_progress',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
      orderBy: 'chapterNumber DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  // Returns the set of chapter numbers already read for a given manga.
  Future<Set<double>> getReadChapterNumbers(String mangaId) async {
    final db = await instance.database;
    final rows = await db.query(
      'reading_progress',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
    );
    return rows
        .map((r) => ((r['chapterNumber'] ?? 0) as num).toDouble())
        .toSet();
  }

  // Returns all chapter reading-progress rows (used for backups).
  Future<List<Map<String, dynamic>>> getAllReadingProgress() async {
    final db = await instance.database;
    return db.query('reading_progress');
  }

  // Returns one manga's reading-progress rows: one per chapter, carrying the
  // timestamp of its last read. The stats sheet buckets these by week.
  Future<List<Map<String, dynamic>>> getReadingProgressForManga(
    String mangaId,
  ) async {
    final db = await instance.database;
    return db.query(
      'reading_progress',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
    );
  }

  // Adds [minutes] of measured reading time for a manga. Time is bucketed per
  // calendar day (local), so charts can slice by day/week/month.
  Future<void> addReadingTime(String mangaId, int minutes) async {
    if (incognitoActive || minutes <= 0) return;
    final db = await instance.database;
    final day = DateTime.now().toIso8601String().substring(0, 10);
    await db.rawInsert(
      'INSERT INTO reading_time (mangaId, day, minutes) VALUES (?, ?, ?) '
      'ON CONFLICT(mangaId, day) DO UPDATE SET '
      'minutes = minutes + excluded.minutes',
      [mangaId, day, minutes],
    );
  }

  // All recorded reading-time rows (used by the statistics charts).
  Future<List<Map<String, dynamic>>> getReadingTime() async {
    final db = await instance.database;
    return db.query('reading_time');
  }

  /// All imported reading sessions (`statistics` from a Kotatsu backup).
  Future<List<Map<String, dynamic>>> getReadingSessions() async {
    final db = await instance.database;
    return db.query('reading_sessions');
  }

  /// Inserts restored reading sessions in a single batch. Conflict replaces so
  /// re-importing the same backup is idempotent.
  Future<void> insertReadingSessions(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    final db = await instance.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final row in rows) {
        batch.insert(
          'reading_sessions',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  // Resets the statistics data: measured reading time, imported sessions and
  // the per-chapter log.
  Future<void> clearStatisticsData() async {
    final db = await instance.database;
    await db.delete('reading_time');
    await db.delete('reading_sessions');
    await db.delete('reading_progress');
  }

  // Record a manga's metadata + latest read chapter (used to build History).
  // Upserts: preserves favorite/readLater state if already present.
  Future<void> saveMangaProgress({
    required String mangaId,
    required String title,
    String? coverUrl,
    String? sourceId,
    int totalChapters = 0,
    required double lastReadChapter,
    int lastReadPage = 0,
    int lastTrayTotalChapters = 0,
    DateTime? lastReadAt,
    String? status,
    String? author,
  }) async {
    if (incognitoActive) return;
    final db = await instance.database;
    final now = (lastReadAt ?? DateTime.now()).toIso8601String();

    final existing = await db.query(
      'manga',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final row = existing.first;
      final newChapter = lastReadChapter;
      // A user-customized title/cover (set via Edit metadata) must survive
      // progress updates coming in from the source.
      final keepCustomTitle =
          (row['originalTitle'] as String?)?.isNotEmpty == true;
      final keepCustomCover =
          (row['originalCoverUrl'] as String?)?.isNotEmpty == true;

      await db.update(
        'manga',
        {
          'title': keepCustomTitle ? (row['title'] ?? title) : title,
          'coverUrl': keepCustomCover
              ? (row['coverUrl'])
              : (coverUrl ?? row['coverUrl']),
          'sourceId': sourceId ?? row['sourceId'],
          'totalChapters': totalChapters > 0
              ? totalChapters
              : (row['totalChapters'] as int? ?? 0),
          'lastReadChapter': newChapter,
          'lastReadPage': lastReadPage,
          'lastTrayTotalChapters': lastTrayTotalChapters > 0
              ? lastTrayTotalChapters
              : (row['lastTrayTotalChapters'] as int? ?? 0),
          'lastReadAt': now,
          if (status != null && status.isNotEmpty) 'status': status,
          if (author != null && author.isNotEmpty) 'author': author,
        },
        where: 'mangaId = ?',
        whereArgs: [mangaId],
      );
    } else {
      await db.insert('manga', {
        'mangaId': mangaId,
        'title': title,
        'coverUrl': coverUrl,
        'sourceId': sourceId,
        'totalChapters': totalChapters,
        'lastReadChapter': lastReadChapter,
        'lastReadPage': lastReadPage,
        'lastTrayTotalChapters': lastTrayTotalChapters,
        'lastReadAt': now,
        'isFavorite': 0,
        'isReadLater': 0,
        'status': status ?? '',
        'author': author ?? '',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // Clears the update feed: marks every manga as seen (so nothing shows as
  // new) and, when [clearNewChapters] is set, also resets the new-chapters
  // counters so the "new" badges disappear.
  Future<void> clearUpdates({required bool clearNewChapters}) async {
    final db = await instance.database;
    await db.rawUpdate(
      'UPDATE manga SET lastSeenChapters = totalChapters WHERE totalChapters > 0',
    );
    if (clearNewChapters) {
      await db.rawUpdate(
        'UPDATE manga SET lastTrayTotalChapters = totalChapters',
      );
    }
  }

  // Returns all manga that have reading history, most recently read first.
  Future<List<Map<String, dynamic>>> getHistory() async {
    final db = await instance.database;
    final result = await db.query(
      'manga',
      where: 'lastReadChapter >= 0',
      orderBy: 'lastReadAt DESC',
    );
    return result;
  }

  Future<Map<String, dynamic>?> getManga(String mangaId) async {
    final db = await instance.database;
    final result = await db.query(
      'manga',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
      limit: 1,
    );
    return result.isNotEmpty ? result.first : null;
  }

  // Applies a user's "Edit metadata" changes (custom title/cover or resets).
  // The first customization snapshots the source values (originalTitle/
  // originalCoverUrl) so "use default" can restore them later. Writing a value
  // that equals the original clears the override automatically.
  Future<void> saveMangaMetadata({
    required String mangaId,
    String? newTitle,
    String? newCoverUrl,
    bool resetTitle = false,
    bool resetCover = false,
  }) async {
    final db = await instance.database;
    final existing = await db.query(
      'manga',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
      limit: 1,
    );
    if (existing.isEmpty) return;

    final row = existing.first;
    final updates = <String, dynamic>{};

    if (resetTitle) {
      updates['title'] = (row['originalTitle'] as String?) ?? row['title'];
      updates['originalTitle'] = null;
    } else if (newTitle != null && newTitle != row['title']) {
      if ((row['originalTitle'] as String?) == null) {
        updates['originalTitle'] = row['title'];
      }
      updates['title'] = newTitle;
    }

    if (resetCover) {
      updates['coverUrl'] =
          (row['originalCoverUrl'] as String?) ?? row['coverUrl'];
      updates['originalCoverUrl'] = null;
    } else if (newCoverUrl != null && newCoverUrl != row['coverUrl']) {
      if ((row['originalCoverUrl'] as String?) == null) {
        updates['originalCoverUrl'] = row['coverUrl'];
      }
      updates['coverUrl'] = newCoverUrl;
    }

    // If the edited value matches the original, drop the override entirely.
    if (row['originalTitle'] is String &&
        updates['title'] == row['originalTitle']) {
      updates['originalTitle'] = null;
    }
    if (row['originalCoverUrl'] is String &&
        updates['coverUrl'] == row['originalCoverUrl']) {
      updates['originalCoverUrl'] = null;
    }

    if (updates.isEmpty) return;
    await db.update(
      'manga',
      updates,
      where: 'mangaId = ?',
      whereArgs: [mangaId],
    );
  }

  // ---- Favorites ----

  // Whether the given manga is currently favorited.
  Future<bool> getIsFavorite(String mangaId) async {
    final db = await instance.database;
    final result = await db.query(
      'manga',
      where: 'mangaId = ? AND isFavorite = 1',
      whereArgs: [mangaId],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  // Adds or removes a manga from favorites.
  Future<void> setFavorite({
    required String mangaId,
    required String title,
    String? coverUrl,
    String? sourceId,
    required bool isFavorite,
  }) async {
    if (incognitoActive) return;
    final db = await instance.database;
    final existing = await db.query(
      'manga',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      await db.update(
        'manga',
        {'isFavorite': isFavorite ? 1 : 0},
        where: 'mangaId = ?',
        whereArgs: [mangaId],
      );
    } else {
      await db.insert('manga', {
        'mangaId': mangaId,
        'title': title,
        'coverUrl': coverUrl,
        'sourceId': sourceId,
        'totalChapters': 0,
        'lastReadChapter': -1,
        'lastReadAt': DateTime.now().toIso8601String(),
        'isFavorite': isFavorite ? 1 : 0,
        'isReadLater': 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // Pins or unpins a favorite so it sorts to the top of the list, the way
  // Kotatsu-Redo pins favourites to the top of a category.
  Future<void> setPinned({
    required String mangaId,
    required bool isPinned,
  }) async {
    final db = await instance.database;
    await db.update(
      'manga',
      {'isPinned': isPinned ? 1 : 0},
      where: 'mangaId = ?',
      whereArgs: [mangaId],
    );
  }

  Future<Set<String>> getPinnedFavoriteIds() async {
    final db = await instance.database;
    final rows = await db.query(
      'manga',
      columns: ['mangaId'],
      where: 'isFavorite = 1 AND isPinned = 1',
    );
    return rows.map((r) => r['mangaId'] as String).toSet();
  }

  // Re-binds a stored manga entry to a different source extension.
  Future<void> updateMangaSource({
    required String mangaId,
    required String sourceId,
  }) async {
    final db = await instance.database;
    await db.update(
      'manga',
      {'sourceId': sourceId},
      where: 'mangaId = ?',
      whereArgs: [mangaId],
    );
  }

  /// Migrates a stored manga entry onto a different source's copy of the same
  /// work: the row adopts the new `mangaId`/`sourceId` (plus the new title and
  /// cover) while keeping its favorites/history/progress state. All rows that
  /// key off `mangaId` (reading progress, bookmarks, downloads, reading time)
  /// are re-pointed to the new id so nothing is orphaned.
  Future<void> rebindManga({
    required String oldMangaId,
    required String newMangaId,
    required String sourceId,
    required String title,
    required String coverUrl,
    required int totalChapters,
    required double lastReadChapter,
  }) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      // The old row must exist for there to be anything to migrate.
      final existing = await txn.query(
        'manga',
        columns: ['mangaId'],
        where: 'mangaId = ?',
        whereArgs: [oldMangaId],
      );
      if (existing.isEmpty) return;

      // If the target id is already in the library, drop that duplicate first
      // so the primary-key rename (and its child rows) cannot collide. When the
      // ids are the same there is nothing to drop (and the row is the one being
      // migrated).
      if (oldMangaId != newMangaId) {
        for (final table in ['manga', 'reading_progress', 'bookmarks', 'downloads', 'reading_time', 'reading_sessions']) {
          await txn.delete(table, where: 'mangaId = ?', whereArgs: [newMangaId]);
        }
      }

      await txn.update(
        'manga',
        {
          'mangaId': newMangaId,
          'sourceId': sourceId,
          'title': title,
          'coverUrl': coverUrl,
          'originalTitle': null,
          'originalCoverUrl': null,
          'totalChapters': totalChapters,
          'lastTrayTotalChapters': 0,
          'lastReadChapter': lastReadChapter,
          'lastReadPage': 0,
          'lastSeenChapters': totalChapters,
          'lastNotifiedChapters': totalChapters,
        },
        where: 'mangaId = ?',
        whereArgs: [oldMangaId],
      );

      for (final table in ['reading_progress', 'bookmarks', 'downloads', 'reading_time', 'reading_sessions']) {
        if (oldMangaId == newMangaId) continue;
        await txn.update(
          table,
          {'mangaId': newMangaId},
          where: 'mangaId = ?',
          whereArgs: [oldMangaId],
        );
      }
    });
  }

  // Returns stored manga entries whose id can never resolve for their source
  // (e.g. backup imports whose urls were aliased to another site).
  Future<List<Map<String, dynamic>>> findInvalidLibraryEntries(
    bool Function(String sourceId, String mangaId) isInvalid,
  ) async {
    final db = await instance.database;
    final rows = await db.query('manga');
    return rows.where((r) {
      final sourceId = r['sourceId']?.toString() ?? '';
      final mangaId = r['mangaId']?.toString() ?? '';
      return isInvalid(sourceId, mangaId);
    }).toList();
  }

  // Deletes the given manga along with every related row (progress, bookmarks,
  // reading time, downloads). Returns the removed rows for reporting.
  Future<List<Map<String, dynamic>>> removeLibraryManga(
    List<String> mangaIds,
  ) async {
    if (mangaIds.isEmpty) return const [];
    final db = await instance.database;
    final placeholders = List.filled(mangaIds.length, '?').join(',');
    final removed = List<Map<String, dynamic>>.from(
      await db.query(
        'manga',
        where: 'mangaId IN ($placeholders)',
        whereArgs: mangaIds,
      ),
    );
    for (final table in const [
      'manga',
      'reading_progress',
      'bookmarks',
      'reading_time',
      'reading_sessions',
      'downloads',
    ]) {
      await db.delete(
        table,
        where: 'mangaId IN ($placeholders)',
        whereArgs: mangaIds,
      );
    }
    return removed;
  }

  // Finds and deletes every stored entry that can never resolve for its
  // source. Returns the removed rows for reporting.
  Future<List<Map<String, dynamic>>> removeInvalidLibraryEntries(
    bool Function(String sourceId, String mangaId) isInvalid,
  ) async {
    final invalid = await findInvalidLibraryEntries(isInvalid);
    if (invalid.isEmpty) return const [];
    final removed = await removeLibraryManga(
      invalid.map((r) => r['mangaId'] as String).toList(),
    );
    return removed;
  }

  // Returns all favorited manga.
  Future<List<Map<String, dynamic>>> getFavorites() async {
    final db = await instance.database;
    return db.query(
      'manga',
      where: 'isFavorite = 1',
      orderBy: 'isPinned DESC, title COLLATE NOCASE ASC',
    );
  }

  // Remove all reading history (leaves favorites intact).
  Future<void> clearHistory() async {
    final db = await instance.database;
    await db.delete('manga', where: 'lastReadChapter >= 0');
    await db.delete('reading_progress');
  }

  /// Every table that holds user data. Used by "Erase all data" so the wipe
  /// clears them all without dropping the schema out from under the open
  /// connection.
  static const List<String> userDataTables = [
    'reading_progress',
    'reading_time',
    'reading_sessions',
    'download_jobs',
    'notification_log',
    'source_cache',
    'bookmarks',
    'downloads',
    'manga',
  ];

  /// Deletes every row from every user table, leaving the schema in place.
  ///
  /// The database connection stays open and valid, so the caller can rebuild
  /// the widget tree without reopening the database.
  Future<void> wipeAllData() async {
    final db = await instance.database;
    await db.transaction((txn) async {
      for (final table in userDataTables) {
        await txn.delete(table);
      }
    });
  }

  // Removes the given manga from history (manga row + per-chapter progress),
  // snapshotting the deleted rows so they can be restored via undo.
  Future<
    ({List<Map<String, dynamic>> manga, List<Map<String, dynamic>> progress})
  >
  deleteFromHistory(List<String> mangaIds) async {
    final db = await instance.database;
    final placeholders = List.filled(mangaIds.length, '?').join(',');
    final mangaRows = List<Map<String, dynamic>>.from(
      await db.query(
        'manga',
        where: 'mangaId IN ($placeholders)',
        whereArgs: mangaIds,
      ),
    );
    final progressRows = List<Map<String, dynamic>>.from(
      await db.query(
        'reading_progress',
        where: 'mangaId IN ($placeholders)',
        whereArgs: mangaIds,
      ),
    );
    await db.delete(
      'manga',
      where: 'mangaId IN ($placeholders)',
      whereArgs: mangaIds,
    );
    await db.delete(
      'reading_progress',
      where: 'mangaId IN ($placeholders)',
      whereArgs: mangaIds,
    );
    return (manga: mangaRows, progress: progressRows);
  }

  // Re-inserts rows captured by [deleteFromHistory] (used by the undo action).
  Future<void> restoreHistoryRows(
    List<Map<String, dynamic>> mangaRows,
    List<Map<String, dynamic>> progressRows,
  ) async {
    final db = await instance.database;
    for (final row in mangaRows) {
      await db.insert(
        'manga',
        Map<String, dynamic>.of(row),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    for (final row in progressRows) {
      await db.insert(
        'reading_progress',
        Map<String, dynamic>.of(row),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }

  // Save tags for a manga (JSON array string).
  Future<void> saveMangaTags(String mangaId, List<String> tags) async {
    if (incognitoActive) return;
    final db = await instance.database;
    final existing = await db.query(
      'manga',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
      limit: 1,
    );
    final tagsJson = jsonEncode(tags);
    if (existing.isNotEmpty) {
      await db.update(
        'manga',
        {'tags': tagsJson},
        where: 'mangaId = ?',
        whereArgs: [mangaId],
      );
    } else {
      await db.insert('manga', {
        'mangaId': mangaId,
        'title': '',
        'tags': tagsJson,
        'lastReadAt': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // Records the chapter total that was last surfaced in a notification, so a
  // background check only reports chapters newer than the previous check.
  Future<void> setLastNotifiedChapters(String mangaId, int total) async {
    final db = await instance.database;
    await db.update(
      'manga',
      {'lastNotifiedChapters': total},
      where: 'mangaId = ?',
      whereArgs: [mangaId],
    );
  }

  // Get the top N most frequent tags across all history + favorites manga.
  Future<List<String>> getUserTopTags({int limit = 5}) async {
    final db = await instance.database;
    final rows = await db.query(
      'manga',
      columns: ['tags'],
      where: "tags IS NOT NULL AND tags != '[]'",
    );

    final freq = <String, int>{};
    for (final row in rows) {
      final raw = row['tags'] as String? ?? '[]';
      try {
        final List<dynamic> list = jsonDecode(raw);
        for (final tag in list) {
          final t = tag.toString();
          freq[t] = (freq[t] ?? 0) + 1;
        }
      } catch (_) {}
    }

    final sorted = freq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(limit).map((e) => e.key).toList();
  }

  // Get all manga rows with non-empty tags (for suggestions).
  Future<List<Map<String, dynamic>>> getMangaWithTags() async {
    final db = await instance.database;
    return db.query('manga', where: "tags IS NOT NULL AND tags != '[]'");
  }

  // ---- Bookmarks ----

  Future<int> addBookmark({
    required String mangaId,
    required String chapterId,
    required String chapterTitle,
    required int pageIndex,
    required String pageUrl,
    String? note,
  }) async {
    final db = await instance.database;
    return db.insert('bookmarks', {
      'mangaId': mangaId,
      'chapterId': chapterId,
      'chapterTitle': chapterTitle,
      'pageIndex': pageIndex,
      'pageUrl': pageUrl,
      'note': note,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getBookmarks(String mangaId) async {
    final db = await instance.database;
    return db.query(
      'bookmarks',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
      orderBy: 'createdAt DESC',
    );
  }

  Future<int?> findBookmarkId({
    required String mangaId,
    required String chapterId,
    required int pageIndex,
  }) async {
    final db = await instance.database;
    final rows = await db.query(
      'bookmarks',
      where: 'mangaId = ? AND chapterId = ? AND pageIndex = ?',
      whereArgs: [mangaId, chapterId, pageIndex],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['id'] as int;
  }

  Future<void> deleteBookmark(int id) async {
    final db = await instance.database;
    await db.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Dismissed suggestions ("Not interested") ----

  static String suggestionDismissKey({
    required String sourceId,
    required String mangaId,
  }) {
    final s = sourceId.trim();
    final m = mangaId.trim();
    if (s.isNotEmpty) return 'id:$s\u0000$m';
    return 'title:${m.toLowerCase().replaceAll(RegExp(r"[^a-z0-9]"), "")}';
  }

  Future<void> dismissSuggestions(List<Manga> manga) async {
    if (manga.isEmpty) return;
    final db = await instance.database;
    final now = DateTime.now().toIso8601String();
    final batch = db.batch();
    for (final m in manga) {
      final key = suggestionDismissKey(sourceId: m.sourceId, mangaId: m.id);
      if (key == 'id:\u0000' || key == 'title:') continue;
      batch.insert('dismissed_suggestions', {
        'key': key,
        'mangaId': m.id,
        'sourceId': m.sourceId,
        'title': m.title,
        'tags': jsonEncode(m.tags),
        'dismissedAt': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> undismissSuggestions(List<String> keys) async {
    if (keys.isEmpty) return;
    final db = await instance.database;
    final batch = db.batch();
    for (final key in keys) {
      batch.delete('dismissed_suggestions', where: 'key = ?', whereArgs: [key]);
    }
    await batch.commit(noResult: true);
  }

  Future<Set<String>> getDismissedSuggestionKeys() async {
    final db = await instance.database;
    final rows = await db.query('dismissed_suggestions', columns: ['key']);
    return rows.map((r) => r['key']?.toString() ?? '').where((k) => k.isNotEmpty).toSet();
  }

  Future<List<List<String>>> getDismissedSuggestionTagSets() async {
    final db = await instance.database;
    final rows = await db.query('dismissed_suggestions', columns: ['tags']);
    final out = <List<String>>[];
    for (final row in rows) {
      final raw = row['tags'] as String? ?? '[]';
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! List) continue;
        final tags = [for (final e in decoded) if (e is String && e.trim().isNotEmpty) e];
        if (tags.isNotEmpty) out.add(tags);
      } catch (_) {}
    }
    return out;
  }

  // ---- Downloads ----

  Future<void> addDownload({
    required String mangaId,
    required String chapterId,
    double chapterNumber = 0,
    String? chapterTitle,
    int pageCount = 0,
    String? localDir,
    String? pageUrls,
  }) async {
    final db = await instance.database;
    await db.insert('downloads', {
      'mangaId': mangaId,
      'chapterId': chapterId,
      'chapterNumber': chapterNumber,
      'chapterTitle': chapterTitle,
      'pageCount': pageCount,
      'localDir': localDir,
      'pageUrls': pageUrls,
      'downloadedAt': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Lightweight upsert of manga identity metadata (title/cover/source) used by
  // the download cache and offline catalog so joins have data to display.
  // Preserves unrelated columns (favorites, progress, tags, ...).
  Future<void> upsertManga({
    required String mangaId,
    String title = 'Unknown',
    String? coverUrl,
    String? sourceId,
    int totalChapters = 0,
    String? status,
    String? author,
  }) async {
    await upsertMangaList([
      {
        'mangaId': mangaId,
        'title': title,
        'coverUrl': coverUrl,
        'sourceId': sourceId,
        'totalChapters': totalChapters,
        'status': status,
        'author': author,
      }
    ]);
  }

  /// Batched metadata upsert used by source-cache/list ingestion. Runs in one
  /// transaction to avoid lock contention when many items arrive at once.
  Future<void> upsertMangaList(List<Map<String, dynamic>> items) async {
    if (items.isEmpty) return;
    final db = await instance.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final item in items) {
        final mangaId = item['mangaId']?.toString() ?? '';
        if (mangaId.isEmpty) continue;
        final title = (item['title']?.toString() ?? 'Unknown');
        final coverUrl = item['coverUrl']?.toString();
        final sourceId = item['sourceId']?.toString();
        final totalChapters = (item['totalChapters'] as int?) ?? 0;
        final status = item['status']?.toString() ?? '';
        final author = item['author']?.toString() ?? '';

        final existing = await txn.query(
          'manga',
          columns: [
            'coverUrl',
            'sourceId',
            'totalChapters',
            'title',
            'originalTitle',
            'originalCoverUrl',
            'status',
            'author',
          ],
          where: 'mangaId = ?',
          whereArgs: [mangaId],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          final row = existing.first;
          final keepCustomTitle =
              (row['originalTitle'] as String?)?.isNotEmpty == true;
          final keepCustomCover =
              (row['originalCoverUrl'] as String?)?.isNotEmpty == true;
          batch.update(
            'manga',
            {
              'title': keepCustomTitle ? (row['title'] ?? title) : title,
              'coverUrl': keepCustomCover
                  ? (row['coverUrl'])
                  : (coverUrl ?? row['coverUrl']),
              'sourceId': sourceId ?? row['sourceId'],
              'totalChapters': totalChapters > 0
                  ? totalChapters
                  : (row['totalChapters'] as int? ?? 0),
              if (status.isNotEmpty) 'status': status,
              if (author.isNotEmpty) 'author': author,
            },
            where: 'mangaId = ?',
            whereArgs: [mangaId],
          );
        } else {
          batch.insert('manga', {
            'mangaId': mangaId,
            'title': title,
            'coverUrl': coverUrl,
            'sourceId': sourceId,
            'totalChapters': totalChapters,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
      await batch.commit(noResult: true);
    });
  }

  // Records that the user opened the manga detail when [liveTotal] chapters
  // were available, so the updates feed can hide the "new" dot for exactly
  // this manga (the entry and its chapter count are kept).
  Future<void> markMangaSeen(String mangaId, int liveTotal) async {
    if (liveTotal <= 0) return;
    final db = await instance.database;
    await db.rawUpdate(
      'UPDATE manga SET lastSeenChapters = MAX(COALESCE(lastSeenChapters, 0), ?) '
      'WHERE mangaId = ?',
      [liveTotal, mangaId],
    );
  }

  // Records one background update check for the "check log" screen.
  Future<void> addNotificationLog({
    required String type,
    required String summary,
    DateTime? at,
  }) async {
    final db = await instance.database;
    await db.insert('notification_log', {
      'at': (at ?? DateTime.now()).toIso8601String(),
      'type': type,
      'summary': summary,
    });
  }

  // Most-recent background check entries, newest first.
  Future<List<Map<String, dynamic>>> getNotificationLogs({
    int limit = 100,
  }) async {
    final db = await instance.database;
    return db.query('notification_log', orderBy: 'id DESC', limit: limit);
  }

  // Library manga ids that were read within [within].
  Future<Set<String>> getRecentlyReadMangaIds(
    Duration within, {
    DateTime? now,
  }) async {
    final db = await instance.database;
    final cutoff = ((now ?? DateTime.now()).subtract(within)).toIso8601String();
    final rows = await db.query(
      'reading_progress',
      columns: ['mangaId'],
      where: 'lastReadAt >= ?',
      whereArgs: [cutoff],
    );
    return rows.map((r) => r['mangaId']?.toString() ?? '').toSet();
  }

  Future<List<Map<String, dynamic>>> getDownloads(String mangaId) async {
    final db = await instance.database;
    return db.query(
      'downloads',
      where: 'mangaId = ?',
      whereArgs: [mangaId],
      orderBy: 'downloadedAt DESC',
    );
  }

  Future<Map<String, dynamic>?> getDownload(
    String mangaId,
    String chapterId,
  ) async {
    final db = await instance.database;
    final rows = await db.query(
      'downloads',
      where: 'mangaId = ? AND chapterId = ?',
      whereArgs: [mangaId, chapterId],
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }

  Future<bool> isChapterDownloaded(String mangaId, String chapterId) async {
    return (await getDownload(mangaId, chapterId)) != null;
  }

  Future<void> removeDownload(String mangaId, String chapterId) async {
    final db = await instance.database;
    await db.delete(
      'downloads',
      where: 'mangaId = ? AND chapterId = ?',
      whereArgs: [mangaId, chapterId],
    );
  }

  // --- Download jobs -------------------------------------------------------

  /// Creates or replaces a job row. The page lists are serialised into
  /// [DownloadJob.chapters] because WorkManager's `inputData` caps at 10KB.
  Future<void> upsertDownloadJob({
    required String jobId,
    required String mangaId,
    required List<Map<String, dynamic>> chapters,
    required String status,
    String? mangaTitle,
    String? coverUrl,
    String? sourceId,
    Map<String, String>? headers,
    int totalPages = 0,
    int doneChapters = 0,
    int donePages = 0,
    String? error,
  }) async {
    final db = await instance.database;
    final now = DateTime.now().toIso8601String();
    await db.insert('download_jobs', {
      'jobId': jobId,
      'mangaId': mangaId,
      'mangaTitle': mangaTitle,
      'coverUrl': coverUrl,
      'sourceId': sourceId,
      'headers': jsonEncode(headers ?? const <String, String>{}),
      'chapters': jsonEncode(chapters),
      'totalChapters': chapters.length,
      'totalPages': totalPages,
      'doneChapters': doneChapters,
      'donePages': donePages,
      'status': status,
      'error': error,
      'createdAt': now,
      'updatedAt': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getDownloadJobRow(String jobId) async {
    final db = await instance.database;
    final rows = await db.query(
      'download_jobs',
      where: 'jobId = ?',
      whereArgs: [jobId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Jobs in the given [statuses], newest first. Pass none to get everything.
  Future<List<Map<String, dynamic>>> getDownloadJobRows({
    List<String> statuses = const [],
  }) async {
    final db = await instance.database;
    if (statuses.isEmpty) {
      return db.query('download_jobs', orderBy: 'createdAt DESC');
    }
    final placeholders = List.filled(statuses.length, '?').join(',');
    return db.query(
      'download_jobs',
      where: 'status IN ($placeholders)',
      whereArgs: statuses,
      orderBy: 'createdAt DESC',
    );
  }

  /// Records worker progress. Only touches the counters when [doneChapters] /
  /// [donePages] are supplied, so a status-only update can't zero them.
  Future<void> setDownloadJobProgress(
    String jobId, {
    required String status,
    int? doneChapters,
    int? donePages,
    String? error,
  }) async {
    final db = await instance.database;
    final values = <String, Object?>{
      'status': status,
      'error': error,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    if (doneChapters != null) values['doneChapters'] = doneChapters;
    if (donePages != null) values['donePages'] = donePages;
    await db.update(
      'download_jobs',
      values,
      where: 'jobId = ?',
      whereArgs: [jobId],
    );
  }

  /// Records the running worker's counters only, leaving status untouched.
  ///
  /// A repaint lands seconds after a pause or cancel can be written from the
  /// notification's buttons; restamping `running` here would resurrect the
  /// row over the user's verdict and orphan the paused batch.
  Future<void> touchDownloadJobCounters(
    String jobId, {
    int? doneChapters,
    int? donePages,
  }) async {
    final db = await instance.database;
    final values = <String, Object?>{
      'updatedAt': DateTime.now().toIso8601String(),
    };
    if (doneChapters != null) values['doneChapters'] = doneChapters;
    if (donePages != null) values['donePages'] = donePages;
    await db.update(
      'download_jobs',
      values,
      where: 'jobId = ?',
      whereArgs: [jobId],
    );
  }

  Future<void> deleteDownloadJob(String jobId) async {
    final db = await instance.database;
    await db.delete(
      'download_jobs',
      where: 'jobId = ?',
      whereArgs: [jobId],
    );
  }

  /// Drops rows for jobs the platform no longer knows about, so a crash or a
  /// force-stop can't leave the Downloads screen showing phantom work.
  Future<void> pruneDownloadJobs(Set<String> liveJobIds) async {
    final db = await instance.database;
    final rows = await db.query('download_jobs', columns: ['jobId']);
    final stale = rows
        .map((r) => r['jobId'].toString())
        .where((id) => !liveJobIds.contains(id))
        .toList();
    for (final id in stale) {
      await db.delete(
        'download_jobs',
        where: 'jobId = ?',
        whereArgs: [id],
      );
    }
  }

  /// All downloaded chapters across every manga, most recently downloaded
  /// first, with the owning manga's title/cover/source joined in.
  Future<List<Map<String, dynamic>>> getAllDownloads() async {
    final db = await instance.database;
    return db.rawQuery('''
      SELECT d.*, m.title AS mangaTitle, m.coverUrl AS mangaCover,
             m.sourceId AS mangaSource, m.lastReadChapter AS mangaLastReadChapter
      FROM downloads d
      LEFT JOIN manga m ON m.mangaId = d.mangaId
      ORDER BY d.downloadedAt DESC
    ''');
  }

  /// All bookmarks across every manga, most recently bookmarked first, with
  /// the owning manga's title/cover/source joined in.
  Future<List<Map<String, dynamic>>> getAllBookmarks() async {
    final db = await instance.database;
    return db.rawQuery('''
      SELECT b.*, m.title AS mangaTitle, m.coverUrl AS mangaCover,
             m.sourceId AS mangaSource
      FROM bookmarks b
      LEFT JOIN manga m ON m.mangaId = b.mangaId
      ORDER BY b.createdAt DESC
    ''');
  }

  // Manga ids that have at least one chapter downloaded.
  Future<Set<String>> getMangaIdsWithDownloads() async {
    final db = await instance.database;
    final rows = await db.rawQuery('SELECT DISTINCT mangaId FROM downloads');
    return rows
        .map((r) => (r['mangaId'] as String? ?? ''))
        .where((s) => s.isNotEmpty)
        .toSet();
  }

  // Chapter ids currently downloaded for a given manga.
  Future<Set<String>> getDownloadedChapterIds(String mangaId) async {
    final db = await instance.database;
    final rows = await db.query(
      'downloads',
      columns: ['chapterId'],
      where: 'mangaId = ?',
      whereArgs: [mangaId],
    );
    return rows
        .map((r) => (r['chapterId'] as String? ?? ''))
        .where((s) => s.isNotEmpty)
        .toSet();
  }
}
