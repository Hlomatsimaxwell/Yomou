import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:yomou/core/utils/resilient_prefs.dart';

class _FlakyPrefsStore extends InMemorySharedPreferencesStore {
  int writeAttempts = 0;
  int readAttempts = 0;
  Object? Function(int attempt) errorForWrite;
  Object? Function(int attempt) errorForRead;

  _FlakyPrefsStore.withBehavior({
    required Map<String, Object> data,
    Object? Function(int attempt)? onWrite,
    Object? Function(int attempt)? onRead,
  })  : errorForWrite = onWrite ?? ((_) => null),
        errorForRead = onRead ?? ((_) => null),
        super.withData(data);

  @override
  bool get isMock => true;

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    final e = errorForWrite(writeAttempts++);
    if (e != null) return Future<bool>.error(e);
    return super.setValue(valueType, key, value);
  }

  @override
  Future<Map<String, Object>> getAll() {
    final e = errorForRead(readAttempts++);
    if (e != null) return Future<Map<String, Object>>.error(e);
    return super.getAll();
  }
}

void main() {
  final deadWrapperError = PlatformException(
    code: 'unregistered-instance',
    message: 'SharedPreferencesApi has not been registered.',
  );

  test('re-resolves delegate when a cached wrapper reports unregistered-instance', () async {
    var created = 0;
    final store = ResilientSharedPreferencesStore(
      createDelegate: () {
        created++;
        if (created == 1) {
          // Simulates the dead WorkManager wrapper held in `late final api`.
          return _FlakyPrefsStore.withBehavior(
            data: {},
            onWrite: (_) => deadWrapperError,
            onRead: (_) => deadWrapperError,
          );
        }
        return _FlakyPrefsStore.withBehavior(data: {'flutter.existing': true});
      },
    );

    final ok = await store.setValue('Bool', 'flutter.flag', true);
    expect(ok, isTrue);
    expect(created, 2);

    final all = await store.getAll();
    expect(all['flutter.existing'], isTrue);
    expect(all['flutter.flag'], isTrue);
  });

  test('retries when instance registry is briefly empty (ArgumentError)', () async {
    var created = 0;
    var totalReads = 0;
    final store = ResilientSharedPreferencesStore(
      createDelegate: () {
        created++;
        return _FlakyPrefsStore.withBehavior(
          data: {'flutter.n': 1},
          onRead: (_) => totalReads++ == 0
              ? ArgumentError('No instance with no name has been registered.')
              : null,
        );
      },
    );

    final all = await store.getAll();
    expect(all['flutter.n'], 1);
    expect(created, 2);
  });

  test('does not swallow non-recoverable errors and does not recreate delegate', () async {
    var created = 0;
    final realError = PlatformException(code: 'InvalidOperation', message: 'bad type');
    final store = ResilientSharedPreferencesStore(
      createDelegate: () {
        created++;
        return _FlakyPrefsStore.withBehavior(data: {}, onWrite: (_) => realError);
      },
    );

    await expectLater(
      store.setValue('Bool', 'flutter.flag', true),
      throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'InvalidOperation')),
    );
    expect(created, 1);
  });

  test('gives up after bounded retries when wrapper never recovers', () async {
    var created = 0;
    final store = ResilientSharedPreferencesStore(
      createDelegate: () {
        created++;
        return _FlakyPrefsStore.withBehavior(data: {}, onWrite: (_) => deadWrapperError);
      },
    );

    await expectLater(
      store.setValue('Bool', 'flutter.flag', true),
      throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'unregistered-instance')),
    );
    // 1 initial attempt + 5 retries.
    expect(created, 6);
  });
}
