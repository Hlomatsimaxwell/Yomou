import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yomou/core/security/app_lock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.flutter.io/local_auth');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  var canCheckBiometrics = true;
  var deviceSupported = true;
  List<String> enrolled = ['fingerprint'];
  var authResult = true;
  Object? availabilityError;
  Object? authError;

  String? lastReason;
  bool? lastBiometricOnly;
  bool? lastStickyAuth;
  int authCalls = 0;
  int stopCalls = 0;

  setUp(() {
    canCheckBiometrics = true;
    deviceSupported = true;
    enrolled = ['fingerprint'];
    authResult = true;
    availabilityError = null;
    authError = null;
    lastReason = null;
    lastBiometricOnly = null;
    lastStickyAuth = null;
    authCalls = 0;
    stopCalls = 0;

    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getAvailableBiometrics':
          if (availabilityError != null) throw availabilityError!;
          if (!canCheckBiometrics) return <String>[];
          return enrolled;
        case 'isDeviceSupported':
          if (availabilityError != null) throw availabilityError!;
          return deviceSupported;
        case 'authenticate':
          authCalls++;
          final args = (call.arguments as Map).cast<String, Object>();
          lastReason = args['localizedReason'] as String?;
          lastBiometricOnly = args['biometricOnly'] as bool?;
          lastStickyAuth = args['stickyAuth'] as bool?;
          if (authError != null) throw authError!;
          return authResult;
        case 'stopAuthentication':
          stopCalls++;
          return true;
      }
      return null;
    });
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  group('AppLockService', () {
    test('uses system lock (biometricOnly false by default, stickyAuth true)',
        () async {
      final service = AppLockService();
      final ok = await service.authenticate(reason: 'Unlock Yomou');
      expect(ok, isTrue);
      expect(lastReason, 'Unlock Yomou');
      expect(lastBiometricOnly, isFalse);
      expect(lastStickyAuth, isTrue);
    });

    test('allows opting into biometricOnly when requested', () async {
      final service = AppLockService();
      await service.authenticate(biometricOnly: true);
      expect(lastBiometricOnly, isTrue);
    });

    test('reports availability when device credentials exist without biometrics',
        () async {
      canCheckBiometrics = false;
      deviceSupported = true;
      final service = AppLockService();
      expect(await service.isBiometricAvailable(), isTrue);
      expect(await service.authenticate(), isTrue);
      expect(authCalls, 1);
    });

    test('does not prompt when device has no auth capability', () async {
      canCheckBiometrics = false;
      deviceSupported = false;
      final service = AppLockService();
      expect(await service.authenticate(), isFalse);
      expect(authCalls, 0);
    });

    test('swallows platform/auth errors and returns false', () async {
      authError = PlatformException(code: 'auth_error', message: 'fail');
      final service = AppLockService();
      expect(await service.authenticate(), isFalse);

      availabilityError = PlatformException(code: 'no_hw');
      expect(await service.isBiometricAvailable(), isFalse);
      expect(await service.getAvailableBiometrics(), isEmpty);
    });

    test('hasFaceId / hasFingerprint / cancelAuthentication', () async {
      enrolled = ['face'];
      final service = AppLockService();
      expect(await service.hasFaceId(), isTrue);
      expect(await service.hasFingerprint(), isFalse);
      expect(await service.cancelAuthentication(), isTrue);
      expect(stopCalls, 1);
      expect(BiometricType.face, isNotNull);
    });
  });

  group('AppLockController (system lock)', () {
    test('starts locked when protectApp is enabled and removes legacy PIN prefs',
        () async {
      SharedPreferences.setMockInitialValues({
        'appearance.protectApp': true,
        'security.pin': 'deadbeef',
        'security.biometric_unlock': true,
      });
      final controller = AppLockController();
      await pumpEventQueue();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('appearance.protectApp'), isTrue);
      expect(prefs.containsKey('security.pin'), isFalse);
      expect(prefs.containsKey('security.biometric_unlock'), isFalse);
      expect(controller.state.locked, isTrue);
    });

    test('unlocks on successful system auth and suppresses immediate relock',
        () async {
      final controller = AppLockController();
      await pumpEventQueue();
      controller.setLocked(true);
      expect(controller.state.locked, isTrue);

      final ok = await controller.authenticate(reason: 'Unlock Yomou');
      expect(ok, isTrue);
      expect(controller.state.locked, isFalse);
      expect(controller.state.authenticating, isFalse);
      expect(controller.consumeSuppressRelock(), isTrue);
      expect(controller.consumeSuppressRelock(), isFalse);
    });

    test('stays locked when system prompt is cancelled/fails', () async {
      authResult = false;
      final controller = AppLockController();
      await pumpEventQueue();
      controller.setLocked(true);

      final ok = await controller.authenticate(reason: 'Unlock Yomou');
      expect(ok, isFalse);
      expect(controller.state.locked, isTrue);
      expect(controller.state.authenticating, isFalse);
      expect(controller.consumeSuppressRelock(), isFalse);
    });

    test('does not start concurrent auth prompts', () async {
      final controller = AppLockController();
      await pumpEventQueue();
      controller.setLocked(true);

      final first = controller.authenticate();
      final second = await controller.authenticate();
      final firstResult = await first;
      expect(second, isFalse);
      expect(firstResult, isTrue);
      expect(authCalls, 1);
    });
  });
}
