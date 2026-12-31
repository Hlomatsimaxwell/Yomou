import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yomou/core/storage/storage_stats.dart';
import 'package:yomou/features/settings/providers/download_settings_provider.dart';
import 'package:yomou/features/settings/screens/manga_directories_screen.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProviderChannel =
      MethodChannel('plugins.flutter.io/path_provider');
  const storageChannel = MethodChannel('com.hlomatsi.yomou/storage');
  const safChannel = MethodChannel('com.hlomatsi.yomou/saf');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory tempRoot;
  late String supportPath;
  late String docsPath;
  late String publicPath;
  final statsRequests = <String>[];

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('yomou_dirs_test_');
    supportPath = p.join(tempRoot.path, 'support');
    docsPath = p.join(tempRoot.path, 'docs');
    publicPath = p.join(tempRoot.path, 'public_downloads');
    // Public downloads exists on real devices; support/chapters deliberately
    // does NOT exist yet (fresh install before any download).
    await Directory(publicPath).create(recursive: true);
    statsRequests.clear();

    messenger.setMockMethodCallHandler(pathProviderChannel, (call) async {
      switch (call.method) {
        case 'getApplicationSupportDirectory':
          return supportPath;
        case 'getApplicationDocumentsDirectory':
          return docsPath;
        case 'getDownloadsDirectory':
          return p.join(tempRoot.path, 'downloads');
      }
      return null;
    });

    messenger.setMockMethodCallHandler(storageChannel, (call) async {
      switch (call.method) {
        case 'getPublicDownloadsPath':
          return publicPath;
        case 'getStats':
          statsRequests.add(call.arguments as String);
          return <String, int>{
            'total': 128 * 1073741824,
            'free': (39.4 * 1073741824).round(),
          };
      }
      return null;
    });

    messenger.setMockMethodCallHandler(safChannel, (call) async {
      if (call.method == 'resolveTreeUri') {
        return p.join(tempRoot.path, 'custom_picked');
      }
      return null;
    });

    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(pathProviderChannel, null);
    messenger.setMockMethodCallHandler(storageChannel, null);
    messenger.setMockMethodCallHandler(safChannel, null);
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  group('write-permission & path helpers (item 7 audit)', () {
    test('isDirWritable creates a missing directory and writes into it',
        () async {
      final target = p.join(supportPath, 'chapters');
      expect(await Directory(target).exists(), isFalse);
      expect(await isDirWritable(target), isTrue);
      expect(await Directory(target).exists(), isTrue);
      expect(await File(p.join(target, '.yomou-write-probe')).exists(), isFalse);
    });

    test('isDirWritable still returns false when path cannot be created',
        () async {
      // A regular file where a parent directory would need to be: mkdir fails.
      final blocker =
          File(p.join(tempRoot.path, 'blocker'))..writeAsStringSync('x');
      expect(await isDirWritable(p.join(blocker.path, 'child')), isFalse);
    });

    test('resolveDownloadLocationPath is canonical per id, not active folder',
        () async {
      SharedPreferences.setMockInitialValues({'dl.folder': kFolderPublic});
      expect(
        await resolveDownloadLocationPath(kFolderChapters),
        p.join(supportPath, 'chapters'),
      );
      expect(await resolveDownloadLocationPath(kFolderPublic), publicPath);
      expect(await resolveDownloadLocationPath(kFolderDocuments), docsPath);
    });

    test('chaptersRoot honors writable custom path and public path', () async {
      SharedPreferences.setMockInitialValues({
        'dl.folder': '$kFolderCustomPrefix${Uri.encodeComponent('content://tree')}',
      });
      final customRoot = await DownloadSettings.chaptersRoot();
      expect(customRoot.path, p.join(tempRoot.path, 'custom_picked'));

      SharedPreferences.setMockInitialValues({'dl.folder': kFolderPublic});
      final publicRoot = await DownloadSettings.chaptersRoot();
      expect(publicRoot.path, p.join(publicPath, 'chapters'));

      SharedPreferences.setMockInitialValues({'dl.folder': kFolderChapters});
      final privateRoot = await DownloadSettings.chaptersRoot();
      expect(privateRoot.path, p.join(supportPath, 'chapters'));
    });

    test('getStorageStats falls back to existing ancestor for missing dir',
        () async {
      final leaf = p.join(supportPath, 'chapters', 'nested_missing');
      final stats = await getStorageStats(leaf);
      expect(stats, isNotNull);
      expect(stats!.freeBytes, (39.4 * 1073741824).round());
      expect(statsRequests.last, tempRoot.path);
    });

    test('getStorageStats never walks above /storage into root partition',
        () async {
      messenger.setMockMethodCallHandler(storageChannel, (call) async {
        if (call.method == 'getStats') {
          statsRequests.add(call.arguments as String);
          // Simulate Android StatFs throwing on a non-existent SD mount.
          throw PlatformException(code: 'statfs', message: 'Invalid argument');
        }
        return null;
      });
      final sdPath = '/storage/FFFF-FFFF/nonexistent';
      final stats = await getStorageStats(sdPath);
      expect(stats, isNull);
      expect(statsRequests, isNotEmpty);
      expect(statsRequests.last, isNot('/'));
      expect(statsRequests.last, isNot('/storage'));
    });
  });

  group('MangaDirectoriesScreen Inspo layout', () {
    Future<void> pumpScreen(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: MangaDirectoriesScreen(),
          ),
        ),
      );
      // _load() and getStorageStats() do real dart:io work: alternate real
      // event-loop time (runAsync) with fake-time pumps instead of pumpAndSettle
      // (which times out on indeterminate animations/toast timers).
      Future<void> pumpReal([int frames = 20]) async {
        for (var i = 0; i < frames; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await pumpReal(25);
      final ctx = tester.element(find.byType(MangaDirectoriesScreen));
      final l = AppLocalizations.of(ctx);
      for (var i = 0; i < 20 && find.text(l.dlsChaptersName).evaluate().isEmpty; i++) {
        await pumpReal(5);
      }
      expect(find.text(l.dlsChaptersName), findsOneWidget,
          reason: 'location cards should finish loading');
      // Let StatFs FutureBuilders settle too.
      await pumpReal(5);
    }

    testWidgets(
        'no drive icon, no pill badge, per-card bottom captions and horizontal bar',
        (tester) async {
      await pumpScreen(tester);
      final ctx = tester.element(find.byType(MangaDirectoriesScreen));
      final l = AppLocalizations.of(ctx);

      // 3 built-in cards, all writable once missing folders are created.
      expect(find.text(l.dlsChaptersName), findsOneWidget);
      expect(find.text(l.dlsPublicName), findsOneWidget);
      expect(find.text(l.dlsDocumentsName), findsOneWidget);
      expect(find.text(l.dlsNoWritePermission), findsNothing);
      expect(find.text(l.dlsNoStats), findsNothing);

      // 1. No leading drive icon column.
      expect(find.byIcon(MdiIcons.harddisk), findsNothing);

      // 3 + 5. Plain bottom default caption + disclaimer in each card, no
      // global footer disclaimer.
      expect(find.text('Default directory'), findsNothing);
      expect(find.text(l.dlsDefaultCaption), findsOneWidget);
      expect(find.text(l.dlsWarning), findsNWidgets(3));

      // 4. Sans-serif SemiBold 12.5sp path.
      final pathFinder = find.text(p.join(supportPath, 'chapters'));
      expect(pathFinder, findsOneWidget);
      final pathText = tester.widget<Text>(pathFinder);
      expect(pathText.style?.fontFamily, isNull);
      expect(pathText.style?.fontWeight, FontWeight.w600);
      expect(pathText.style?.fontSize, 12.5);

      // 2. Horizontal storage row with "X GB available" left and 10dp track right.
      final availableFinder = find.text('39.4 GB available');
      expect(availableFinder, findsNWidgets(3));
      final barFinder = find.byWidgetPredicate(
        (w) => w is SizedBox && w.height == 10 && w.width != null,
      );
      expect(barFinder, findsNWidgets(3));
      for (final e in barFinder.evaluate()) {
        final row = find.ancestor(of: find.byWidget(e.widget), matching: find.byType(Row));
        expect(row, findsWidgets);
      }

      // 6. Extended FAB: 56dp tall, radius 16, wide 20dp icon-label gap.
      final fabText = find.text(l.dlsAdd);
      expect(fabText, findsOneWidget);
      final fabContainer = find
          .ancestor(of: fabText, matching: find.byType(Container))
          .first;
      final container = tester.widget<Container>(fabContainer);
      expect(container.constraints?.maxHeight ?? container.constraints?.minHeight,
          isNotNull);
      final box = tester.renderObject<RenderBox>(fabContainer);
      expect(box.size.height, 56);
      final fabMaterial = tester.widget<Material>(
        find.ancestor(of: fabText, matching: find.byType(Material)).first,
      );
      expect(fabMaterial.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('custom folders get cards with captions and remove action',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'dl.customDirs': jsonEncode([
          {'uri': 'content://com.android.externalstorage/tree/primary%3AYomou', 'title': 'SD Yomou'},
        ]),
      });
      await pumpScreen(tester);
      final ctx = tester.element(find.byType(MangaDirectoriesScreen));
      final l = AppLocalizations.of(ctx);

      expect(find.text('SD Yomou'), findsOneWidget);
      expect(find.text(l.dlsWarning), findsNWidgets(4));
      expect(find.byIcon(MdiIcons.deleteOutline), findsOneWidget);
    });
  });
}
