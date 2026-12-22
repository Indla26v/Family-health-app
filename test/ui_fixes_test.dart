// Regression tests for the lock screen, review, upload, bulk import and logging fixes.
import 'dart:io';

import 'package:family_health/core/theme.dart';
import 'package:family_health/data/models.dart';
import 'package:family_health/data/store.dart';
import 'package:family_health/services/bulk.dart';
import 'package:family_health/services/reminders.dart' show navigatorKey;
import 'package:family_health/ui/app_root.dart';
import 'package:family_health/ui/screens/bulk_import.dart';
import 'package:family_health/ui/screens/lock_screen.dart';
import 'package:family_health/ui/screens/log_reading.dart';
import 'package:family_health/ui/screens/reading_history.dart';
import 'package:family_health/ui/screens/review.dart';
import 'package:family_health/ui/screens/shell.dart';
import 'package:family_health/ui/screens/upload.dart';
import 'package:family_health/ui/widgets/common.dart';
import 'package:family_health/ui/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/sample_data.dart';

void main() {
  late AppStore store;

  late Directory tmp;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmp = Directory.systemTemp.createTempSync('family_health_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => tmp.path);
    // Real letter widths: the default test font is far wider than the phone's.
    final roboto = FontLoader('Roboto');
    for (final style in ['regular', 'medium', 'bold']) {
      roboto.addFont(File('C:/src/flutter/bin/cache/artifacts/material_fonts/roboto-$style.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await roboto.load();
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await AppStore.load();
    seedDemoData(store);
  });
  tearDown(() {
    store.saveNow(); // cancels the debounced save timer
    store.dispose();
  });

  Future<void> mount(WidgetTester t, Widget page) async {
    t.view.physicalSize = const Size(430, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ChangeNotifierProvider<AppStore>.value(
      value: store,
      child: MaterialApp(navigatorKey: navigatorKey, theme: buildTheme(Brightness.light), home: page),
    ));
    await t.pumpAndSettle();
  }

  testWidgets('locking again covers open pages, blocks Back, and unlocking returns to them', (t) async {
    store.setPin('1234');
    store.prefs
      ..setupDone = true
      ..deviceUserAsked = true
      ..lockEnabled = true;
    store.unlocked = true;
    await mount(t, const AppRoot(relockAfter: Duration.zero));
    navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const ReadingHistoryScreen(memberId: 'father')));
    await t.pumpAndSettle();
    expect(find.byType(ReadingHistoryScreen).hitTestable(), findsOneWidget);

    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byType(ReadingHistoryScreen), findsNothing);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);

    if (find.text('Use PIN instead').evaluate().isNotEmpty) {
      await t.tap(find.text('Use PIN instead'));
      await t.pumpAndSettle();
    }
    for (final d in ['1', '2', '3', '4']) {
      await t.tap(find.text(d));
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(ReadingHistoryScreen).hitTestable(), findsOneWidget);
  });

  testWidgets('Review: confirming while a value is being edited saves the edit', (t) async {
    final doc = store.docs.firstWhere((d) => d.status == DocStatus.needsReview && d.lab == 'Apollo Clinic');
    final urea = store.labsOfDoc(doc.id).firstWhere((l) => l.testKey == 'urea');
    await mount(t, ReviewScreen(docId: doc.id));
    await t.scrollUntilVisible(find.text('28.00'), 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.text('28.00'));
    await t.pumpAndSettle();
    await t.tap(find.text('28.00'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '.');
    await t.tap(find.textContaining('Confirm 9'));
    await t.pumpAndSettle();
    expect(doc.status, DocStatus.needsReview, reason: 'an invalid number must not be confirmed');
    await t.enterText(find.byType(TextField), '38');
    await t.tap(find.textContaining('Confirm 9'));
    await t.pumpAndSettle();
    expect(urea.value, 38);
    expect(urea.confirmed, isTrue);
    expect(doc.status, DocStatus.parsed);
  });

  PickedFile junk(int i) => PickedFile('r$i.pdf', Uint8List.fromList([i, 2, 3]));

  testWidgets('Upload: leaving the page still reads the remaining files', (t) async {
    final before = store.docs.length;
    await mount(t, const Scaffold(body: Text('home')));
    await t.runAsync(() async {
      navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => UploadScreen(memberId: 'father', shared: [junk(1), junk(2), junk(3)])));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      navigatorKey.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(UploadScreen), findsNothing);
      for (var i = 0; i < 100 && store.docs.length < before + 3; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    expect(store.docs.length, before + 3);
  });

  testWidgets('Upload: files that fail never end on a green tick', (t) async {
    await mount(t, const SizedBox());
    await t.runAsync(() async {
      navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => UploadScreen(memberId: 'father', cultOnly: true, shared: [junk(1), junk(2)])));
      for (var i = 0; i < 60 && find.text('Couldn’t read these files').evaluate().isEmpty; i++) {
        await t.pump(const Duration(milliseconds: 100));
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Couldn’t read these files'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(find.textContaining('r1.pdf'), findsOneWidget);
  });

  test('Bulk import: pausing and resuming at once reads each file once', () async {
    final before = store.docs.length;
    final run = BulkImporter.start(store, 'father', [junk(1), junk(2), junk(3)]);
    BulkImporter.pause(store);
    final again = BulkImporter.resume(store);
    await Future.wait([run, again]);
    expect(store.docs.length, before + 3);
    expect(store.job!.done, 3);
    expect(store.job!.running, isFalse);
  });

  testWidgets('Bulk import: a job cut short by closing the app can be started again', (t) async {
    store.job = ImportJob(total: 142, done: 98, needReview: 0, byYear: {0: [44, 0, 0]});
    await mount(t, const BulkImportScreen());
    expect(find.textContaining('stopped after 98 of 142'), findsOneWidget);
    expect(find.text('Choose files'), findsOneWidget);
  });

  testWidgets('Log reading: an impossible pulse is refused and 104.25 kg can be typed', (t) async {
    final before = store.vitals.length;
    await mount(t, const LogReadingScreen(memberId: 'father'));
    Future<void> type(String keys) async {
      for (final k in keys.split('')) {
        await t.tap(find.descendant(of: find.byType(GridView), matching: find.text(k)));
        await t.pump();
      }
    }

    await type('120');
    await type('80');
    await t.tap(find.text('Next'));
    await t.pump();
    await type('5');
    await t.pumpAndSettle();
    expect(find.text('Check the numbers'), findsOneWidget);
    await t.tap(find.text('Save reading'));
    await t.pumpAndSettle();
    expect(store.vitals.length, before);

    await t.tap(find.text('Weight'));
    await t.pumpAndSettle();
    await type('104.257');
    await t.pumpAndSettle();
    await t.tap(find.text('Save reading'));
    await t.pumpAndSettle();
    expect(store.vitals.last.a, 104.25);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
  });

  testWidgets('Back goes to Today before leaving the app', (t) async {
    await mount(t, const HomeShell());
    bool canLeave() => t.widget<PopScope>(find.descendant(of: find.byType(HomeShell), matching: find.byWidgetPredicate((w) => w is PopScope)).first).canPop;
    expect(canLeave(), isTrue);
    await t.tap(find.text('Family').last);
    await t.pumpAndSettle();
    expect(canLeave(), isFalse);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(canLeave(), isTrue);
  });

  testWidgets('a pressed card lets go when the finger starts scrolling', (t) async {
    await mount(t, Scaffold(body: ListView(children: [SurfaceCard(onTap: () {}, child: const SizedBox(height: 100)), const SizedBox(height: 3000)])));
    double scale() => t.widget<AnimatedScale>(find.descendant(of: find.byType(Pressable), matching: find.byType(AnimatedScale))).scale;
    final g = await t.startGesture(const Offset(200, 50));
    await t.pump();
    expect(scale(), lessThan(1));
    await g.moveBy(const Offset(0, -30));
    await t.pump();
    expect(scale(), 1);
    await g.up();
    await t.pumpAndSettle();
  });

  test('ago: tomorrow is a date, never "-1 days ago"', () {
    final d = DateTime.now().add(const Duration(days: 1));
    expect(ago(d), fmtDate(d));
    expect(ago(DateTime.now().subtract(const Duration(days: 3))), '3 days ago');
  });
}
