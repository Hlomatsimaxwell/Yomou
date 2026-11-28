import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yomou/features/settings/providers/backup_scan_provider.dart';
import 'package:yomou/features/settings/screens/backup_restore_screen.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> load(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);
    await SharedPreferences.getInstance();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(skipBackupScanProvider.notifier);
    await notifier.loaded;
    return container;
  }

  test('scan runs by default', () async {
    final container = await load({});
    expect(container.read(skipBackupScanProvider), isFalse);
  });

  test('a saved skip choice is restored', () async {
    final container = await load({
      'skip_backup_missing_title_scan': true,
    });
    expect(container.read(skipBackupScanProvider), isTrue);
  });

  test('flipping the toggle persists the choice', () async {
    final container = await load({});
    await container.read(skipBackupScanProvider.notifier).set(true);

    expect(container.read(skipBackupScanProvider), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('skip_backup_missing_title_scan'), isTrue);
  });

  testWidgets('backup screen exposes the skip-scan toggle', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const BackupRestoreScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Skip missing-title scan'), findsOneWidget);
    final toggle = find.byType(SwitchListTile);
    expect(toggle, findsOneWidget);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('skip_backup_missing_title_scan'), isTrue);
  });
}
