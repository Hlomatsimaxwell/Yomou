import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pinKey = 'security.pin';
const _protectPrefKey = 'appearance.protectApp';
const _biometricPrefKey = 'security.biometric_unlock';

/// Whether the app is currently locked and whether a PIN has been set.
class LockState {
  final bool locked;
  final bool hasPin;
  final bool biometricEnabled;

  const LockState({
    required this.locked,
    required this.hasPin,
    this.biometricEnabled = false,
  });
}

/// Hashes the PIN with a static salt so it isn't stored in plaintext. This is
/// a lightweight local deterrent, not a cryptographic key derivation.
String _hashPin(String pin) {
  var h = 0x811c9dc5;
  for (final code in 'yomou:$pin'.codeUnits) {
    h ^= code;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h.toRadixString(16);
}

/// Manages the optional app PIN lock ("Protect the app").
class AppLockController extends StateNotifier<LockState> {
  AppLockController() : super(const LockState(locked: false, hasPin: false)) {
    _init();
  }

  String? _hash;
  final LocalAuthentication _auth = LocalAuthentication();
  bool biometricAuthInProgress = false;
  bool _suppressRelockOnce = false;

  bool consumeSuppressRelock() {
    final v = _suppressRelockOnce;
    _suppressRelockOnce = false;
    return v;
  }

  Future<void> _init() async {
    final p = await SharedPreferences.getInstance();
    _hash = p.getString(_pinKey);
    final protect = p.getBool(_protectPrefKey) ?? false;
    final biometricEnabled = p.getBool(_biometricPrefKey) ?? false;
    state = LockState(
      locked: _hash != null && protect,
      hasPin: _hash != null,
      biometricEnabled: biometricEnabled,
    );
  }

  bool verify(String pin) => _hash != null && _hashPin(pin) == _hash;

  bool get hasPin => _hash != null;

  Future<void> setPin(String pin) async {
    _hash = _hashPin(pin);
    final p = await SharedPreferences.getInstance();
    await p.setString(_pinKey, _hash!);
    state = LockState(
      locked: false,
      hasPin: true,
      biometricEnabled: state.biometricEnabled,
    );
  }

  Future<void> removePin() async {
    _hash = null;
    final p = await SharedPreferences.getInstance();
    await p.remove(_pinKey);
    await p.remove(_biometricPrefKey);
    state = const LockState(locked: false, hasPin: false, biometricEnabled: false);
  }

  void setLocked(bool value) {
    state = LockState(
      locked: value,
      hasPin: _hash != null,
      biometricEnabled: state.biometricEnabled,
    );
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_biometricPrefKey, enabled);
    state = LockState(
      locked: state.locked,
      hasPin: _hash != null,
      biometricEnabled: enabled,
    );
  }

  Future<bool> canUseBiometrics() async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      final canCheck = await _auth.canCheckBiometrics;
      final available = await _auth.getAvailableBiometrics();
      return canCheck || available.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric(String reason) async {
    if (biometricAuthInProgress) return false;
    biometricAuthInProgress = true;
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      if (ok) _suppressRelockOnce = true;
      return ok;
    } catch (_) {
      return false;
    } finally {
      biometricAuthInProgress = false;
    }
  }
}

final appLockProvider = StateNotifierProvider<AppLockController, LockState>(
  (ref) => AppLockController(),
);