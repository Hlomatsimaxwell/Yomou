import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yomou/core/network/network_state.dart';

/// Manual offline mode. When enabled, remote source/network requests fail fast
/// (like airplane mode) while downloads/local/LAN content still work.
class OfflineModeNotifier extends StateNotifier<bool> {
  static const _key = 'manual_offline_mode';

  OfflineModeNotifier() : super(NetworkState.manualOffline) {
    restore();
  }

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    NetworkState.manualOffline = prefs.getBool(_key) ?? false;
    state = NetworkState.manualOffline;
  }

  Future<void> set(bool value) async {
    NetworkState.manualOffline = value;
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}

final offlineModeProvider = StateNotifierProvider<OfflineModeNotifier, bool>(
  (_) => OfflineModeNotifier(),
);
