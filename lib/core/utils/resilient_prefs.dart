import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_preferences_android/shared_preferences_android.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/// Installs [ResilientSharedPreferencesStore] on Android.
///
/// Idempotent per isolate; call once at the start of every isolate that touches
/// [SharedPreferences] (main, WorkManager callback, background `Isolate.run`).
/// On non-Android platforms the default store is left untouched.
void ensureResilientSharedPreferences() {
  if (!Platform.isAndroid) return;
  final current = SharedPreferencesStorePlatform.instance;
  if (current is ResilientSharedPreferencesStore) return;
  SharedPreferencesStorePlatform.instance = ResilientSharedPreferencesStore();
}

/// Wraps Android's [SharedPreferencesAndroid] so a transient WorkManager engine
/// cannot permanently break SharedPreferences writes.
///
/// Why this exists (`shared_preferences_android` 2.5.5):
/// - Kotlin's `SharedPreferencesApiRegistrar` registers each engine's wrapper
///   under a negative synthetic key (because `FlutterPluginBinding.getEngineId`
///   is absent on current Flutter), while Dart resolves by
///   `PlatformDispatcher.instance.engineId` (a positive int). Exact matching
///   therefore never hits, and `getInstance()` falls back to `list.lastOrNull()`
///   — the most recently registered engine.
/// - `SharedPreferencesAndroid.api` is `late final`, and native interop caches
///   `_jniApi` forever. If main's prefs store first resolves while a WorkManager
///   engine is alive, main holds that engine's wrapper. When WorkManager stops
///   and destroys its engine, `onDetachedFromEngine` sets that wrapper's `api`
///   to null. Main's cached reads keep returning stale values while every write
///   throws `PlatformException(code: unregistered-instance)` forever.
///
/// Creating a fresh [SharedPreferencesAndroid] on failure asks the native
/// registry again; wrappers of destroyed engines have already been removed from
/// the registry's list, so a fresh lookup resolves a live wrapper (main's own
/// engine once WorkManager's engine is gone). All wrappers for the default name
/// also read/write the same Android `FlutterSharedPreferences` file, so using
/// another live engine's wrapper while a WorkManager job is running is safe.
class ResilientSharedPreferencesStore extends SharedPreferencesStorePlatform {
  ResilientSharedPreferencesStore({
    SharedPreferencesStorePlatform Function()? createDelegate,
  }) : _createDelegate = createDelegate ?? SharedPreferencesAndroid.new,
       _delegate =
           (createDelegate ?? SharedPreferencesAndroid.new)();

  final SharedPreferencesStorePlatform Function() _createDelegate;
  SharedPreferencesStorePlatform _delegate;

  static bool _isRecoverable(Object error) {
    if (error is PlatformException) {
      if (error.code == 'unregistered-instance') return true;
      final msg = error.message;
      if (msg != null &&
          (msg.contains('has not been registered') ||
              msg.contains('unregistered-instance'))) {
        return true;
      }
      return false;
    }
    // `getInstance()` throws ArgumentError when no wrapper is registered yet
    // (e.g. an engine is mid-attach and the registry list is momentarily empty).
    if (error is ArgumentError) {
      final msg = error.message?.toString() ?? '';
      if (msg.contains('No instance')) return true;
    }
    return false;
  }

  Future<T> _withRetry<T>(
    Future<T> Function(SharedPreferencesStorePlatform d) run,
  ) async {
    // Delays before retry 1..5. Total worst-case added latency ~0.85s, bounded.
    const delays = <Duration>[
      Duration(milliseconds: 25),
      Duration(milliseconds: 75),
      Duration(milliseconds: 150),
      Duration(milliseconds: 250),
      Duration(milliseconds: 400),
    ];
    for (var attempt = 0; ; attempt++) {
      try {
        return await run(_delegate);
      } catch (e, st) {
        if (!_isRecoverable(e) || attempt >= delays.length) {
          Error.throwWithStackTrace(e, st);
        }
        // Drop the delegate holding the dead wrapper and re-resolve on retry.
        _delegate = _createDelegate();
        await Future<void>.delayed(delays[attempt]);
      }
    }
  }

  @override
  Future<bool> remove(String key) =>
      _withRetry((d) => d.remove(key));

  @override
  Future<bool> setValue(String valueType, String key, Object value) =>
      _withRetry((d) => d.setValue(valueType, key, value));

  @override
  Future<bool> clear() => _withRetry((d) => d.clear());

  @override
  Future<Map<String, Object>> getAll() => _withRetry((d) => d.getAll());

  @override
  Future<bool> clearWithPrefix(String prefix) =>
      // Forwarded directly so older callers get identical behavior (with retry).
      // ignore: deprecated_member_use
      _withRetry((d) => d.clearWithPrefix(prefix));

  @override
  Future<bool> clearWithParameters(ClearParameters parameters) =>
      _withRetry((d) => d.clearWithParameters(parameters));

  @override
  Future<Map<String, Object>> getAllWithPrefix(String prefix) =>
      // ignore: deprecated_member_use
      _withRetry((d) => d.getAllWithPrefix(prefix));

  @override
  Future<Map<String, Object>> getAllWithParameters(GetAllParameters parameters) =>
      _withRetry((d) => d.getAllWithParameters(parameters));
}
