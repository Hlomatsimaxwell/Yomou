import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/core/app_update/app_update_service.dart';

void main() {
  group('AppUpdateService.isInstalledAtLeast', () {
    test('treats an equal version as installed', () {
      expect(AppUpdateService.isInstalledAtLeast('1.6.0', '1.6.0'), isTrue);
    });

    test('treats a newer installed version as installed', () {
      expect(AppUpdateService.isInstalledAtLeast('1.6.0', '1.6.1'), isTrue);
      expect(AppUpdateService.isInstalledAtLeast('1.6.9', '1.7.0'), isTrue);
    });

    test('keeps the update pending when the installed version is older', () {
      expect(AppUpdateService.isInstalledAtLeast('1.6.0', '1.5.0'), isFalse);
      expect(AppUpdateService.isInstalledAtLeast('1.6.9', '1.6.1'), isFalse);
      expect(AppUpdateService.isInstalledAtLeast('2.0.0', '1.9.9'), isFalse);
    });

    test('handles versions with differing segment counts', () {
      expect(AppUpdateService.isInstalledAtLeast('1.6', '1.6.0'), isTrue);
      expect(AppUpdateService.isInstalledAtLeast('1.6.0', '1.6'), isTrue);
      expect(AppUpdateService.isInstalledAtLeast('1.6.1', '1.6'), isFalse);
    });
  });
}
