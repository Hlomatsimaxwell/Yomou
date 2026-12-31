import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _protectPrefKey = 'appearance.protectApp';
const _legacyPinKey = 'security.pin';
const _legacyBiometricPrefKey = 'security.biometric_unlock';

/// State of the system app lock ("Protect the app").
class LockState {
  final bool locked;
  final bool authenticating;

  const LockState({this.locked = false, this.authenticating = false});
}

/// Handles OS authentication (fingerprint / face / device PIN, pattern or
/// passcode) through the system prompt. Yomou does not store its own PIN.
class AppLockService {
  AppLockService({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  /// Whether the device supports system authentication (biometrics or device
  /// credentials).
  Future<bool> isBiometricAvailable() async {
    try {
      final canAuthenticateWithBiometrics = await _localAuth.canCheckBiometrics;
      final canAuthenticate = await _localAuth.isDeviceSupported();
      return canAuthenticateWithBiometrics || canAuthenticate;
    } catch (e) {
      debugPrint('Error checking biometric availability: $e');
      return false;
    }
  }

  /// Available biometric types on the device.
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      debugPrint('Error getting available biometrics: $e');
      return [];
    }
  }

  Future<bool> hasFaceId() async {
    final biometrics = await getAvailableBiometrics();
    return biometrics.contains(BiometricType.face);
  }

  Future<bool> hasFingerprint() async {
    final biometrics = await getAvailableBiometrics();
    return biometrics.contains(BiometricType.fingerprint);
  }

  /// Prompts with the system lock UI. [biometricOnly] defaults to false so the
  /// device PIN / pattern / password also works.
  Future<bool> authenticate({
    String reason = 'Please authenticate to access the app',
    bool biometricOnly = false,
  }) async {
    try {
      final isAvailable = await isBiometricAvailable();
      if (!isAvailable) return false;

      // local_auth 3.x exposes stickyAuth via `persistAcrossBackgrounding`.
      return await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: biometricOnly,
        persistAcrossBackgrounding: true,
      );
    } catch (e) {
      debugPrint('Error during authentication: $e');
      return false;
    }
  }

  Future<bool> cancelAuthentication() async {
    try {
      return await _localAuth.stopAuthentication();
    } catch (e) {
      debugPrint('Error canceling authentication: $e');
      return false;
    }
  }
}

/// Manages "Protect the app" using the system authentication prompt.
class AppLockController extends StateNotifier<LockState> {
  AppLockController({AppLockService? service})
      : _service = service ?? AppLockService(),
        super(const LockState()) {
    _init();
  }

  final AppLockService _service;
  bool biometricAuthInProgress = false;
  bool _suppressRelockOnce = false;

  bool consumeSuppressRelock() {
    final v = _suppressRelockOnce;
    _suppressRelockOnce = false;
    return v;
  }

  Future<void> _init() async {
    try {
      final p = await SharedPreferences.getInstance();
      // Clean up secrets/flags from the retired custom PIN lock.
      if (p.containsKey(_legacyPinKey)) await p.remove(_legacyPinKey);
      if (p.containsKey(_legacyBiometricPrefKey)) {
        await p.remove(_legacyBiometricPrefKey);
      }
      final protect = p.getBool(_protectPrefKey) ?? false;
      if (mounted && protect && !biometricAuthInProgress) {
        // Cold start counts as away: start locked so the OS prompt runs first.
        state = const LockState(locked: true);
      }
    } catch (e) {
      debugPrint('AppLock init failed: $e');
    }
  }

  Future<bool> isBiometricAvailable() => _service.isBiometricAvailable();

  Future<List<BiometricType>> getAvailableBiometrics() =>
      _service.getAvailableBiometrics();

  Future<bool> authenticate({
    String reason = 'Unlock Yomou',
    bool biometricOnly = false,
  }) async {
    if (biometricAuthInProgress) return false;
    biometricAuthInProgress = true;
    if (mounted) {
      state = LockState(locked: state.locked, authenticating: true);
    }
    try {
      final ok = await _service.authenticate(
        reason: reason,
        biometricOnly: biometricOnly,
      );
      if (ok) _suppressRelockOnce = true;
      if (mounted) {
        state = LockState(locked: ok ? false : state.locked);
      }
      return ok;
    } finally {
      biometricAuthInProgress = false;
      if (mounted && state.authenticating) {
        state = LockState(locked: state.locked);
      }
    }
  }

  void setLocked(bool value) {
    if (!mounted) return;
    state = LockState(locked: value, authenticating: state.authenticating);
  }
}

final appLockProvider = StateNotifierProvider<AppLockController, LockState>(
  (ref) => AppLockController(),
);
