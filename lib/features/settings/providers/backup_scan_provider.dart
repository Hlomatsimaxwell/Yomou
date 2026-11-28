import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether restoring a Tachiyomi/Mihon or Kotatsu backup should skip the
/// missing-title rescue scan across the reader's enabled sources.
///
/// The scan is useful but slow, and some backups carry hundreds of titles from
/// sources Yomou doesn't ship. Keeping the choice in prefs means the toggle on
/// the backup screen also applies to an import started from onboarding.
class BackupScanNotifier extends StateNotifier<bool> {
  BackupScanNotifier() : super(false) {
    loaded = _load();
  }

  static const _key = 'skip_backup_missing_title_scan';

  /// Completes once the saved choice has been read from prefs.
  late final Future<void> loaded;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_key) ?? false;
  }

  Future<void> set(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}

final skipBackupScanProvider =
    StateNotifierProvider<BackupScanNotifier, bool>(
      (_) => BackupScanNotifier(),
    );
