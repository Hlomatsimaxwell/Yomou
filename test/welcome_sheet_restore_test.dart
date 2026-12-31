import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:yomou/core/database/database_helper.dart';
import 'package:yomou/features/onboarding/welcome_sheet.dart';
import 'package:yomou/features/settings/screens/import_results_screen.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';

import 'isolated_database.dart';

class _FakeFilePicker extends FilePicker {
  _FakeFilePicker(this.result);

  final FilePickerResult? result;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    @Deprecated(
      'allowCompression is deprecated and has no effect. Use compressionQuality instead.',
    )
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async =>
      result;
}

/// Simulates the Android native-interop failure where SharedPreferences throws
/// `PlatformException(unregistered-instance, SharedPreferencesApi has not been
/// registered.)` from setBool -- which used to abort markWelcomeCompleted and
/// leave the welcome sheet open.
class _FailingPrefsStore extends InMemorySharedPreferencesStore {
  _FailingPrefsStore() : super.empty();

  @override
  bool get isMock => true;

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    return Future<bool>.error(
      PlatformException(
        code: 'unregistered-instance',
        message: 'SharedPreferencesApi has not been registered.',
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedTestDatabase();

  tearDown(() {
    SharedPreferences.setMockInitialValues({});
  });

  /// Real SQLite work completes on the real event loop, while widget tests run
  /// in fake time; `pumpAndSettle` also spins forever on indeterminate progress
  /// or toast timers. So advance real async in `runAsync` and only `pump`.
  Future<void> pumpUntil(
    WidgetTester tester,
    bool Function() done, {
    String because = '',
    int maxIterations = 150,
  }) async {
    for (var i = 0; i < maxIterations && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(done(), isTrue, reason: because);
  }

  Future<void> pumpRealFrames(WidgetTester tester, [int frames = 5]) async {
    for (var i = 0; i < frames; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  Future<void> openWelcome(
    WidgetTester tester, {
    required Uint8List bytes,
    String fileName = 'backup.json',
    Map<String, Object> initialPrefs = const {},
    bool failPrefsWrites = false,
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    if (failPrefsWrites) {
      SharedPreferencesStorePlatform.instance = _FailingPrefsStore();
    }
    FilePicker.platform = _FakeFilePicker(
      FilePickerResult([
        PlatformFile(name: fileName, size: bytes.length, bytes: bytes),
      ]),
    );

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () =>
                      showWelcomeSheet(context, isDismissible: false),
                  child: const Text('open-welcome'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('open-welcome'));
    await pumpUntil(
      tester,
      () => find.byType(WelcomeSheetContent).evaluate().isNotEmpty,
      because: 'welcome sheet opens',
    );
    await pumpRealFrames(tester, 5);
  }

  Future<void> tapRestore(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Restore from backup'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Restore from backup'));
    await pumpRealFrames(tester, 3);
  }

  Future<void> cleanUpTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  }

  testWidgets(
    'normal Yomou restore (no scan) closes the welcome sheet and restores data',
    (tester) async {
      const mangaId = 'welcome-yomou-plain-1';
      final bytes = Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'favorites': [
              {
                'mangaId': mangaId,
                'title': 'Welcome Yomou Plain',
                'coverUrl': '',
                'sourceId': 'asurascans',
                'totalChapters': 12,
              },
            ],
          }),
        ),
      );

      await openWelcome(tester, bytes: bytes);
      await tapRestore(tester);
      await pumpUntil(
        tester,
        () => find.byType(WelcomeSheetContent).evaluate().isEmpty,
        because: 'welcome sheet closes after a plain restore finishes',
      );
      await pumpRealFrames(tester, 5);

      expect(find.text('open-welcome'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final row = await tester.runAsync(
        () => DatabaseHelper.instance.getManga(mangaId),
      );
      expect(row, isNotNull);
      expect(row!['isFavorite'], 1);
      final prefs = await tester.runAsync(SharedPreferences.getInstance);
      expect(prefs!.getBool('onboarding.welcomeCompleted'), isTrue);
      await cleanUpTree(tester);
    },
  );

  testWidgets(
    'restore still closes the welcome sheet when SharedPreferences writes throw',
    (tester) async {
      const mangaId = 'welcome-yomou-prefs-fail';
      final bytes = Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'favorites': [
              {
                'mangaId': mangaId,
                'title': 'Welcome Prefs Failure',
                'coverUrl': '',
                'sourceId': 'asurascans',
              },
            ],
          }),
        ),
      );

      await openWelcome(tester, bytes: bytes, failPrefsWrites: true);
      await tapRestore(tester);
      await pumpUntil(
        tester,
        () => find.byType(WelcomeSheetContent).evaluate().isEmpty,
        because: 'welcome sheet closes even if markWelcomeCompleted throws',
      );
      await pumpRealFrames(tester, 5);

      expect(find.text('open-welcome'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final row = await tester.runAsync(
        () => DatabaseHelper.instance.getManga(mangaId),
      );
      expect(row, isNotNull);
      await cleanUpTree(tester);
    },
  );

  testWidgets('Start reading button closes the sheet even if prefs writes fail', (
    tester,
  ) async {
    await openWelcome(
      tester,
      bytes: Uint8List.fromList(utf8.encode('{}')),
      failPrefsWrites: true,
    );

    await tester.ensureVisible(find.text('Start reading'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Start reading'));
    await pumpUntil(
      tester,
      () => find.byType(WelcomeSheetContent).evaluate().isEmpty,
      because: 'Start reading closes the sheet without waiting on prefs',
    );
    await pumpRealFrames(tester, 3);

    expect(find.text('open-welcome'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await cleanUpTree(tester);
  });

  testWidgets(
    'Kotatsu restore needing no scan closes welcome and Back does not return to it',
    (tester) async {
      final bytes = _kotatsuZip(favourites: [
        _favRow(1, 'Nano Machine', '/comics/nano-machine-9a7a1ac5', 'ASURASCANS'),
      ]);

      await openWelcome(tester, bytes: bytes, fileName: 'backup.bk.zip');
      await tapRestore(tester);

      await pumpUntil(
        tester,
        () => find.byType(WelcomeSheetContent).evaluate().isEmpty &&
            find.byType(ImportResultsScreen).evaluate().isNotEmpty,
        because: 'welcome closes and results screen opens after Kotatsu import',
      );
      await pumpRealFrames(tester, 8);

      expect(find.byType(WelcomeSheetContent), findsNothing);
      expect(find.byType(ImportResultsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Back from results lands on home, not back on the closed welcome sheet.
      await tester.runAsync(() => tester.binding.handlePopRoute());
      await pumpUntil(
        tester,
        () => find.byType(ImportResultsScreen).evaluate().isEmpty &&
            find.text('open-welcome').evaluate().isNotEmpty,
        because: 'Back from results returns to home',
      );
      await pumpRealFrames(tester, 5);
      expect(find.byType(WelcomeSheetContent), findsNothing);
      expect(find.text('open-welcome'), findsOneWidget);
      await cleanUpTree(tester);
    },
  );

  testWidgets(
    'Kotatsu restore with skip-scan enabled closes the welcome sheet after skip path',
    (tester) async {
      final bytes = _kotatsuZip(favourites: [
        // Unmapped source -> missing title -> skipped without network scan.
        _favRow(1, 'Unknown Source Title', '/comics/unknown-1', 'UNKNOWN_SRC'),
        _favRow(2, 'Nano Machine', '/comics/nano-machine-9a7a1ac5', 'ASURASCANS'),
      ]);

      await openWelcome(
        tester,
        bytes: bytes,
        fileName: 'backup-skip.bk.zip',
        initialPrefs: {'skip_backup_missing_title_scan': true},
      );
      await tapRestore(tester);

      await pumpUntil(
        tester,
        () => find.byType(WelcomeSheetContent).evaluate().isEmpty &&
            find.byType(ImportResultsScreen).evaluate().isNotEmpty,
        because: 'welcome closes after skip-scan restore finishes',
      );
      await pumpRealFrames(tester, 8);

      expect(find.byType(WelcomeSheetContent), findsNothing);
      expect(find.byType(ImportResultsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await cleanUpTree(tester);
    },
  );
}

Map<String, Object> _favRow(
  int id,
  String title,
  String url,
  String source,
) {
  return {
    'manga_id': id,
    'category_id': 0,
    'sort_key': id,
    'pinned': false,
    'created_at': 1000,
    'manga': {
      'id': id,
      'title': title,
      'url': url,
      'source': source,
      'cover_url': '',
      'tags': <Object>[],
    },
  };
}

Uint8List _kotatsuZip({required List<Map<String, Object>> favourites}) {
  final files = <String, Object>{
    'index': [
      {
        'app_id': 'io.github.kotatsuapp.kotatsu',
        'app_version': 2045,
        'created_at': 1000,
      },
    ],
    'favourites': favourites,
    'history': <Object>[],
    'bookmarks': <Object>[],
    'sources': <Object>[],
  };
  final archive = Archive();
  for (final entry in files.entries) {
    final data = utf8.encode(jsonEncode(entry.value));
    archive.addFile(ArchiveFile(entry.key, data.length, data));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}
