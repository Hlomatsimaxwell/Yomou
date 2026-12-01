import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yomou/core/cache/app_cache.dart';

/// Image-cache configuration surfaced in Settings > Storage and network.
///
/// [maxCacheObjects] mirrors flutter_cache_manager's `maxNrOfCacheObjects`
/// (the maximum number of page/cover files kept before the least-recently-used
/// entries are evicted; the historical default is 200). [staleDays] sets the
/// `stalePeriod` after which an unused entry is treated as old and refreshed
/// on its next read.
class CacheSettings {
  const CacheSettings({
    required this.staleDays,
    required this.maxCacheObjects,
    required this.precacheNextChapter,
    required this.backupFrequency,
    required this.enablePeriodicBackups,
    required this.backupsOutputDirectory,
    required this.deleteOldBackups,
    required this.maxNumberOfBackups,
    required this.lastBackupAt,
    required this.lastBackupError,
    required this.disableNsfw,
    required this.sourceSortOrder,
    required this.showSourcesInGrid,
    required this.enableAllSources,
    required this.chooseMirrorAutomatically,
    required this.handleLinks,
    required this.incognitoMode,
    required this.suggestionsRefreshMinutes,
  });

  factory CacheSettings.defaults() => const CacheSettings(
        staleDays: 30,
        maxCacheObjects: 200,
        precacheNextChapter: true,
        backupFrequency: '1d',
        enablePeriodicBackups: false,
        backupsOutputDirectory: '',
        deleteOldBackups: true,
        maxNumberOfBackups: 8,
        lastBackupAt: 0,
        lastBackupError: '',
        disableNsfw: true,
        sourceSortOrder: 'name',
        showSourcesInGrid: true,
        enableAllSources: false,
        chooseMirrorAutomatically: false,
        handleLinks: false,
        incognitoMode: 'ask',
        suggestionsRefreshMinutes: 720,
      );

  final int staleDays;
  final int maxCacheObjects;
  final bool precacheNextChapter;
  final String backupFrequency;
  final bool enablePeriodicBackups;
  final String backupsOutputDirectory;
  final bool deleteOldBackups;
  final int maxNumberOfBackups;

  /// Milliseconds since epoch of the last successful backup to the configured
  /// cloud target, or 0 when the app has never completed one. Exports to a
  /// local folder deliberately do not update this: they are a different
  /// destination, and counting them would starve the automatic Drive backup.
  final int lastBackupAt;

  /// Why the last automatic backup failed, or '' when it did not. Kept in
  /// preferences so a run that fails on launch still leaves a trace the Drive
  /// screen can show: a schedule that silently stops is worse than an error.
  final String lastBackupError;

  /// When true, sources flagged as NSFW are hidden from discovery surfaces.
  final bool disableNsfw;

  /// Source list sort. One of the `SourceSortOrder` values: 'manual', 'name',
  /// 'popular', 'lastUsed' or 'popularReliable'.
  final String sourceSortOrder;

  /// Whether the source-management screen shows a grid instead of a row list.
  final bool showSourcesInGrid;

  /// When toggled on, every source in the registry is enabled.
  final bool enableAllSources;

  /// Mirrors for a source are picked automatically rather than manually.
  final bool chooseMirrorAutomatically;

  /// Whether the app should handle source link intents.
  final bool handleLinks;

  /// Incognito prompt for NSFW manga: 'enable', 'ask', or 'disable'.
  final String incognitoMode;

  /// How often (in minutes) the suggestions feed and the Explore featured
  /// carousel re-roll themselves automatically while the app is open.
  final int suggestionsRefreshMinutes;

  CacheSettings copyWith({
    int? staleDays,
    int? maxCacheObjects,
    bool? precacheNextChapter,
    String? backupFrequency,
    bool? enablePeriodicBackups,
    String? backupsOutputDirectory,
    bool? deleteOldBackups,
    int? maxNumberOfBackups,
    int? lastBackupAt,
    String? lastBackupError,
    bool? disableNsfw,
    String? sourceSortOrder,
    bool? showSourcesInGrid,
    bool? enableAllSources,
    bool? chooseMirrorAutomatically,
    bool? handleLinks,
    String? incognitoMode,
    int? suggestionsRefreshMinutes,
  }) => CacheSettings(
        staleDays: staleDays ?? this.staleDays,
        maxCacheObjects: maxCacheObjects ?? this.maxCacheObjects,
        precacheNextChapter: precacheNextChapter ?? this.precacheNextChapter,
        backupFrequency: backupFrequency ?? this.backupFrequency,
        enablePeriodicBackups: enablePeriodicBackups ?? this.enablePeriodicBackups,
        backupsOutputDirectory: backupsOutputDirectory ?? this.backupsOutputDirectory,
        deleteOldBackups: deleteOldBackups ?? this.deleteOldBackups,
        maxNumberOfBackups: maxNumberOfBackups ?? this.maxNumberOfBackups,
        lastBackupAt: lastBackupAt ?? this.lastBackupAt,
        lastBackupError: lastBackupError ?? this.lastBackupError,
        disableNsfw: disableNsfw ?? this.disableNsfw,
        sourceSortOrder: sourceSortOrder ?? this.sourceSortOrder,
        showSourcesInGrid: showSourcesInGrid ?? this.showSourcesInGrid,
        enableAllSources: enableAllSources ?? this.enableAllSources,
        chooseMirrorAutomatically: chooseMirrorAutomatically ?? this.chooseMirrorAutomatically,
        handleLinks: handleLinks ?? this.handleLinks,
        incognitoMode: incognitoMode ?? this.incognitoMode,
        suggestionsRefreshMinutes:
            suggestionsRefreshMinutes ?? this.suggestionsRefreshMinutes,
      );
}

class _CacheSettingsPersistence {
  static const _prefix = 'cache.';
  static const _staleDays = '${_prefix}staleDays';
  static const _maxObjects = '${_prefix}maxObjects';
  static const _precacheNext = '${_prefix}precacheNext';
  static const _backupFrequency = '${_prefix}backupFrequency';
  static const _enablePeriodic = '${_prefix}enablePeriodic';
  static const _outputDirectory = '${_prefix}outputDirectory';
  static const _deleteOld = '${_prefix}deleteOld';
  static const _maxBackups = '${_prefix}maxBackups';
  static const _lastBackup = '${_prefix}lastBackup';
  static const _lastBackupError = '${_prefix}lastBackupError';
  static const _disableNsfw = '${_prefix}disableNsfw';
  static const _sourceSortOrder = '${_prefix}sourceSortOrder';
  static const _showSourcesInGrid = '${_prefix}showSourcesInGrid';
  static const _enableAllSources = '${_prefix}enableAllSources';
  static const _chooseMirror = '${_prefix}chooseMirror';
  static const _handleLinks = '${_prefix}handleLinks';
  static const _incognitoMode = '${_prefix}incognitoMode';
  static const _suggestionsRefresh = '${_prefix}suggestionsRefresh';

  static Future<CacheSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return CacheSettings(
      staleDays: p.getInt(_staleDays) ?? 30,
      maxCacheObjects: p.getInt(_maxObjects) ?? 200,
      precacheNextChapter: p.getBool(_precacheNext) ?? true,
      backupFrequency: p.getString(_backupFrequency) ?? '1d',
      enablePeriodicBackups: p.getBool(_enablePeriodic) ?? false,
      backupsOutputDirectory: p.getString(_outputDirectory) ?? '',
      deleteOldBackups: p.getBool(_deleteOld) ?? true,
      maxNumberOfBackups: p.getInt(_maxBackups) ?? 8,
      lastBackupAt: p.getInt(_lastBackup) ?? 0,
      lastBackupError: p.getString(_lastBackupError) ?? '',
      disableNsfw: p.getBool(_disableNsfw) ?? true,
      sourceSortOrder: p.getString(_sourceSortOrder) ?? 'name',
      showSourcesInGrid: p.getBool(_showSourcesInGrid) ?? true,
      enableAllSources: p.getBool(_enableAllSources) ?? false,
      chooseMirrorAutomatically: p.getBool(_chooseMirror) ?? false,
      handleLinks: p.getBool(_handleLinks) ?? false,
      incognitoMode: p.getString(_incognitoMode) ?? 'ask',
      suggestionsRefreshMinutes: p.getInt(_suggestionsRefresh) ?? 720,
    );
  }

  static Future<void> save(CacheSettings s) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_staleDays, s.staleDays);
    await p.setInt(_maxObjects, s.maxCacheObjects);
    await p.setBool(_precacheNext, s.precacheNextChapter);
    await p.setString(_backupFrequency, s.backupFrequency);
    await p.setBool(_enablePeriodic, s.enablePeriodicBackups);
    await p.setString(_outputDirectory, s.backupsOutputDirectory);
    await p.setBool(_deleteOld, s.deleteOldBackups);
    await p.setInt(_maxBackups, s.maxNumberOfBackups);
    await p.setInt(_lastBackup, s.lastBackupAt);
    await p.setString(_lastBackupError, s.lastBackupError);
    await p.setBool(_disableNsfw, s.disableNsfw);
    await p.setString(_sourceSortOrder, s.sourceSortOrder);
    await p.setBool(_showSourcesInGrid, s.showSourcesInGrid);
    await p.setBool(_enableAllSources, s.enableAllSources);
    await p.setBool(_chooseMirror, s.chooseMirrorAutomatically);
    await p.setBool(_handleLinks, s.handleLinks);
    await p.setString(_incognitoMode, s.incognitoMode);
    await p.setInt(_suggestionsRefresh, s.suggestionsRefreshMinutes);
  }
}

class CacheSettingsNotifier extends StateNotifier<CacheSettings> {
  CacheSettingsNotifier() : super(CacheSettings.defaults()) {
    // Held as a Future so every setter can gate on it: the persisted values
    // land asynchronously, and a flip made while the load is still in flight
    // must not be wiped out by the load's trailing `state =` assignment --
    // Disable NSFW did exactly that, silently resetting itself to false.
    _ready = _load();
  }

  late final Future<void> _ready;

  Future<void> _load() async {
    state = await _CacheSettingsPersistence.load();
    await applyToCache();
  }

  // Keep the app-wide cache manager in sync with the persisted values so the
  // stale period / size limit take effect immediately (not just on restart).
  Future<void> applyToCache() async {
    await AppImageCache.instance.reconfigure(
      staleDays: state.staleDays,
      maxCacheObjects: state.maxCacheObjects,
    );
  }

  Future<void> setStaleDays(int days) async {
    await _ready;
    state = state.copyWith(staleDays: days);
    await _persist();
  }

  Future<void> setMaxCacheObjects(int objects) async {
    await _ready;
    state = state.copyWith(maxCacheObjects: objects);
    await _persist();
  }

  Future<void> togglePrecacheNextChapter() async {
    await _ready;
    state = state.copyWith(precacheNextChapter: !state.precacheNextChapter);
    await _persist();
  }

  Future<void> setBackupFrequency(String frequency) async {
    await _ready;
    state = state.copyWith(backupFrequency: frequency);
    await _persist();
  }

  Future<void> setEnablePeriodicBackups(bool enabled) async {
    await _ready;
    state = state.copyWith(enablePeriodicBackups: enabled);
    await _persist();
  }

  Future<void> setBackupsOutputDirectory(String directory) async {
    await _ready;
    state = state.copyWith(backupsOutputDirectory: directory);
    await _persist();
  }

  /// Completes when the persisted settings have been read. The scheduler runs
  /// outside the widget tree and needs real values, not the defaults a fresh
  /// notifier starts with.
  Future<void> ensureLoaded() => _ready;

  /// A manual or automatic backup succeeded: move the clock forward and clear
  /// the previous failure so the screen stops warning about it.
  Future<void> recordBackupSuccess(int at) async {
    await _ready;
    state = state.copyWith(lastBackupAt: at, lastBackupError: '');
    await _persist();
  }

  Future<void> recordBackupFailure(String error) async {
    await _ready;
    state = state.copyWith(lastBackupError: error);
    await _persist();
  }

  Future<void> setDeleteOldBackups(bool delete) async {
    await _ready;
    state = state.copyWith(deleteOldBackups: delete);
    await _persist();
  }

  Future<void> setMaxNumberOfBackups(int count) async {
    await _ready;
    state = state.copyWith(maxNumberOfBackups: count);
    await _persist();
  }

  Future<void> setDisableNsfw(bool disable) async {
    await _ready;
    state = state.copyWith(
      disableNsfw: disable,
      // NSFW sources stop being part of "all sources" once they are filtered
      // out, so "Enable all manga sources" can no longer claim to be on.
      enableAllSources: disable ? false : state.enableAllSources,
    );
    await _persist();
  }

  Future<void> setEnableAllSources(bool enable) async {
    await _ready;
    state = state.copyWith(
      enableAllSources: enable,
      // "Enable all manga sources" includes NSFW sources, so the NSFW filter
      // cannot stay on at the same time.
      disableNsfw: enable ? false : state.disableNsfw,
    );
    await _persist();
  }

  Future<void> setSourceSortOrder(String order) async {
    await _ready;
    state = state.copyWith(sourceSortOrder: order);
    await _persist();
  }

  Future<void> setShowSourcesInGrid(bool show) async {
    await _ready;
    state = state.copyWith(showSourcesInGrid: show);
    await _persist();
  }

  Future<void> setChooseMirrorAutomatically(bool enable) async {
    await _ready;
    state = state.copyWith(chooseMirrorAutomatically: enable);
    await _persist();
  }

  Future<void> setHandleLinks(bool handle) async {
    await _ready;
    state = state.copyWith(handleLinks: handle);
    await _persist();
  }

  Future<void> setIncognitoMode(String mode) async {
    await _ready;
    state = state.copyWith(incognitoMode: mode);
    await _persist();
  }

  Future<void> setSuggestionsRefreshMinutes(int minutes) async {
    await _ready;
    state = state.copyWith(suggestionsRefreshMinutes: minutes);
    await _persist();
  }

  Future<void> _persist() async {
    await _CacheSettingsPersistence.save(state);
    await applyToCache();
  }
}

final cacheSettingsProvider =
    StateNotifierProvider<CacheSettingsNotifier, CacheSettings>(
        (ref) => CacheSettingsNotifier());

final backupFrequencyProvider = StateProvider<String>((ref) {
  return ref.watch(cacheSettingsProvider).backupFrequency;
});

final enablePeriodicBackupsProvider = StateProvider<bool>((ref) {
  return ref.watch(cacheSettingsProvider).enablePeriodicBackups;
});

final backupsOutputDirectoryProvider = StateProvider<String>((ref) {
  return ref.watch(cacheSettingsProvider).backupsOutputDirectory;
});

final deleteOldBackupsProvider = StateProvider<bool>((ref) {
  return ref.watch(cacheSettingsProvider).deleteOldBackups;
});

final maxNumberOfBackupsProvider = StateProvider<int>((ref) {
  return ref.watch(cacheSettingsProvider).maxNumberOfBackups;
});

/// When true, NSFW-flagged sources are hidden from discovery surfaces.
final disableNsfwProvider = StateProvider<bool>((ref) {
  return ref.watch(cacheSettingsProvider).disableNsfw;
});

final sourceSortOrderProvider = StateProvider<String>((ref) {
  return ref.watch(cacheSettingsProvider).sourceSortOrder;
});

final showSourcesInGridProvider = StateProvider<bool>((ref) {
  return ref.watch(cacheSettingsProvider).showSourcesInGrid;
});

final enableAllSourcesProvider = StateProvider<bool>((ref) {
  return ref.watch(cacheSettingsProvider).enableAllSources;
});

final chooseMirrorAutomaticallyProvider = StateProvider<bool>((ref) {
  return ref.watch(cacheSettingsProvider).chooseMirrorAutomatically;
});

final handleLinksProvider = StateProvider<bool>((ref) {
  return ref.watch(cacheSettingsProvider).handleLinks;
});

final incognitoModeProvider = StateProvider<String>((ref) {
  return ref.watch(cacheSettingsProvider).incognitoMode;
});

/// How often the suggestions feed and Explore's featured carousel are
/// re-rolled automatically (minutes).
final suggestionsRefreshMinutesProvider = StateProvider<int>((ref) {
  return ref.watch(cacheSettingsProvider).suggestionsRefreshMinutes;
});

/// Human-readable image-cache disk usage (e.g. "124.5 MB") recomputed on demand.
final appCacheUsageLabelProvider = FutureProvider<String>(
  (ref) => AppImageCache.instance.usageLabel(),
);

/// Drops the entire image cache and invalidates the usage label above.
Future<void> clearAppCache() async {
  await AppImageCache.instance.emptyCache();
}