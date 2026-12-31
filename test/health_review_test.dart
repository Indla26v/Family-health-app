import 'package:family_health/core/theme.dart';
import 'package:family_health/data/store.dart';
import 'package:family_health/data/models.dart';
import 'package:family_health/features/health_review/health_review_module.dart';
import 'package:family_health/ui/screens/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/sample_data.dart';

void main() {
  testWidgets('Completing a chapter transition preserves the page element', (tester) async {
    for (final kind in ReviewTransitionKind.values) {
      final pageKey = UniqueKey();
      Widget frame(double progress) => MaterialApp(
        home: ChapterTransitionWrapper(
          kind: kind,
          progress: progress,
          worldColor: Colors.black,
          child: SizedBox.expand(key: pageKey),
        ),
      );
      await tester.pumpWidget(frame(0.5));
      final enteringPage = tester.element(find.byKey(pageKey));
      await tester.pumpWidget(frame(1));
      expect(tester.element(find.byKey(pageKey)), same(enteringPage), reason: kind.name);
    }
  });

  late AppStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await AppStore.load();
    seedDemoData(store);
  });

  group('v2 Living Rhythm data & analytics', () {
    test('yearly family review populates dot-matrix, seasons, multi-year arc, and constellation', () {
      final review = buildHealthReview(
        store,
        kind: ReviewKind.yearly,
        memberId: null,
        year: 2026,
        editionId: kActiveReviewEdition.id,
        now: DateTime(2026, 12, 30),
      );

      expect(review.editionId, 'living-rhythm-2026');
      expect(review.activeDayKeys, isNotEmpty);
      expect(review.activeDayKeys.length, review.activeDays);
      expect(review.seasons.length, 4);
      expect(review.hasMultiYear, isTrue);
      expect(review.multiYearArc.first.year, 2022);
      expect(review.hasFamilyConstellation, isTrue);
      expect(review.familyContributions.length, 4);
      expect(review.peakQuizOptions().length, 4);
      expect(review.peakQuizOptions(), contains(review.peakPeriodLabel));
      expect(review.shareSummaryText(), contains('Not medical advice.'));
    });

    test('monthly review populates weekly cadence and includes a separate household chapter', () {
      final review = buildHealthReview(
        store,
        kind: ReviewKind.monthly,
        memberId: 'father',
        year: 2026,
        month: 9,
        editionId: kActiveReviewEdition.id,
        now: DateTime(2026, 12, 30),
      );

      expect(review.isYearly, isFalse);
      expect(review.hasFamilyConstellation, isTrue);
      expect(review.rhythm.length, inInclusiveRange(4, 5));
      expect(review.rhythm.any((p) => p.reports > 0 || p.vitals > 0), isTrue);
    });

    test('empty data stays graceful with Open Chapter archetype', () async {
      SharedPreferences.setMockInitialValues({});
      final empty = await AppStore.load();
      seedEmptyFamily(empty);

      final review = buildHealthReview(empty, kind: ReviewKind.yearly, memberId: 'son', year: 2026, now: DateTime(2026, 12, 30));

      expect(review.hasActivity, isFalse);
      expect(review.personaTitle, 'Open Chapter');
      expect(review.activeDayKeys, isEmpty);
      expect(review.peakQuizOptions(), isEmpty);
    });
  });

  group('Profile and period boundaries', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = await AppStore.load();
      seedEmptyFamily(store);
    });
    void vital(
      int month,
      double value, {
      String id = 'father',
      VitalType type = VitalType.weight,
      bool after = false,
      double b = 0,
      int day = 1,
    }) {
      store.putSyncedVital(
        Vital(id: 'v${store.vitals.length}', memberId: id, type: type, at: DateTime(2026, month, day), a: value, b: b, afterMeal: after),
      );
    }

    void lab(int month, double value, {String id = 'father', String unit = '%', bool confirmed = true, int day = 1}) {
      store.labs.add(
        LabResult(
          id: 'l${store.labs.length}',
          memberId: id,
          testKey: 'hba1c',
          date: DateTime(2026, month, day),
          value: value,
          unit: unit,
          confirmed: confirmed,
          docId: 'doc',
          lab: 'lab',
        ),
      );
    }

    HealthReview month(int m, {String? id = 'father', DateTime? now}) =>
        buildHealthReview(store, kind: ReviewKind.monthly, year: 2026, month: m, memberId: id, now: now ?? DateTime(2027));
    test('Device default, explicit selection and invalid profile', () {
      expect(reviewProfile(store), 'son');
      store.prefs.deviceUserId = 'mother';
      expect(reviewProfile(store), 'mother');
      expect(reviewProfile(store, 'father'), 'father');
      store.prefs.deviceUserId = 'gone';
      expect(reviewProfile(store), isNull);
      expect(() => month(4, id: 'gone'), throwsStateError);
    });
    test('Weight and HbA1c stay personal and stop at month end', () {
      vital(3, 77.2);
      vital(4, 76);
      vital(4, 105, id: 'mother');
      vital(5, 82);
      lab(1, 7.2);
      lab(4, 6.4);
      lab(4, 9.5, id: 'mother');
      lab(5, 4);
      final r = month(4);
      expect(r.weightDelta, closeTo(-1.2, 0.001));
      expect(r.spotlights.first.deltaText, '−1.2 kg');
      final a = r.spotlights.last;
      expect(a.deltaText, '−0.8 percentage points');
      expect(a.history, ['—', '—', '7.2', '—', '—', '6.4']);
      expect(a.dates, '1 Jan 2026 → 1 Apr 2026');
      expect(r.householdSummary, contains('1 active day'));
      expect(month(4, id: 'daughter').spotlights, isEmpty);
      final family = month(4, id: null);
      expect(family.latestWeight, isNull);
      expect(family.spotlights, isEmpty);
      expect(family.avgBpSys, isNull);
      final saved = HealthReview.fromJson(r.toJson());
      expect(saved.shareSummaryText(), r.shareSummaryText());
      store.members.removeWhere((m) => m.id == 'mother');
      expect(saved.accessible(store)!.shareSummaryText(), isNot(contains('Mother')));
      expect(saved.accessible(store)!.householdSummary, contains('1 check-in'));
      store.members.removeWhere((m) => m.id == 'father');
      expect(saved.accessible(store), isNull);
    });
    test('Confirmed labs, missing result, incompatible units and partial cutoff', () {
      lab(1, 44, unit: 'mmol/mol');
      lab(4, 7);
      expect(month(4).spotlights.single.previousText, isEmpty);
      lab(4, 6.5, day: 4);
      lab(4, 6.2, day: 9);
      lab(4, 11, confirmed: false, day: 10);
      expect(month(4).spotlights.single.previousText, '6.5');
      final partial = month(4, now: DateTime(2026, 4, 5));
      expect(partial.through, '5 Apr 2026');
      expect(partial.spotlights.single.latestText, '6.5');
      expect(month(5).spotlights.single.deltaText, isEmpty);
      expect(month(5).spotlights.single.dates, 'Last tested 9 Apr 2026');
      final annual = buildHealthReview(store, memberId: 'father', kind: ReviewKind.yearly, year: 2026, now: DateTime(2027));
      expect(annual.spotlights.single.history, ['—', '—', '—', '—', '6.2']);
      expect(annual.hasActivity, isTrue);
    });
    test('January uses December and keeps both BP components and glucose contexts', () {
      vital(0, 78);
      vital(1, 77);
      vital(0, 130, type: VitalType.bp, b: 85);
      vital(1, 110, type: VitalType.bp, b: 70);
      vital(1, 120, type: VitalType.bp, b: 80);
      vital(1, 90, type: VitalType.sugar);
      vital(1, 100, type: VitalType.sugar);
      vital(1, 140, type: VitalType.sugar, after: true);
      final rows = {for (final m in month(1).spotlights) m.key: m};
      expect(rows['weight']!.previousText, '78.0');
      expect(rows['bp']!.latestText, '115.0/75.0');
      expect(rows['bp']!.deltaText, '−15.0/−10.0 mmHg');
      expect(rows['fasting']!.latestText, '95.0');
      expect(rows['postMeal']!.latestText, '140.0');
      expect(rows['fasting']!.dates, contains('2 readings'));
    });
    test('Old pooled snapshots are rebuilt without pooled clinical results', () {
      vital(4, 70);
      final json = month(4, id: null).toJson()
        ..remove('schema')
        ..['latestWeight'] = 400.0;
      final safe = HealthReview.fromJson(json).accessible(store)!;
      expect(safe.latestWeight, isNull);
      expect(safe.shareSummaryText(), isNot(contains('400')));
      store.members.removeWhere((m) => m.id != 'father');
      expect(month(4).hasFamilyConstellation, isFalse);
    });
  });

  group('persistence & edition compatibility', () {
    test('persists userNote, posterThemeId, and reloads legacy v1 snapshots cleanly', () async {
      final r = buildHealthReview(
        store,
        kind: ReviewKind.yearly,
        memberId: 'father',
        year: 2026,
        editionId: kActiveReviewEdition.id,
        now: DateTime(2026, 12, 30),
      ).copyWith(userNote: 'Morning walks paid off', posterThemeId: 'paper-print');

      store.saveReview(r);
      store.saveNow();

      final reloaded = await AppStore.load();
      final saved = reloaded.savedReviews.single;
      expect(saved.userNote, 'Morning walks paid off');
      expect(saved.posterThemeId, 'paper-print');
      expect(saved.shareSummaryText(), contains('Morning walks paid off'));

      // Simulate a v1 snapshot without new v2 fields
      final legacy = saved.toJson()
        ..remove('seasons')
        ..remove('multiYearArc')
        ..remove('familyContributions')
        ..remove('activeDayKeys')
        ..remove('userNote')
        ..remove('posterThemeId')
        ..remove('editionId');
      final parsed = HealthReview.fromJson(legacy);
      expect(parsed.userNote, '');
      expect(parsed.seasons, isEmpty);
      expect(resolveReviewEdition(editionId: parsed.editionId).id, kActiveReviewEdition.id);
    });

    test('member deletion removes only that member saved reviews', () {
      store.saveReview(buildHealthReview(store, kind: ReviewKind.yearly, memberId: null, year: 2026));
      store.saveReview(buildHealthReview(store, kind: ReviewKind.yearly, memberId: 'father', year: 2026));
      expect(store.savedReviews.length, 2);
      store.deleteMember('father');
      expect(store.savedReviews.length, 1);
      expect(store.savedReviews.first.memberId, isNull);
      expect(store.savedReviews.first.familyContributions.any((m) => m.memberId == 'father'), isFalse);
    });
  });

  group('responsive app + web chapter UI', () {
    Widget wrap(Widget child, {Size size = const Size(390, 844)}) => ChangeNotifierProvider<AppStore>.value(
      value: store,
      child: MaterialApp(
        theme: buildTheme(Brightness.light),
        home: MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: true),
          child: child,
        ),
      ),
    );

    testWidgets('mobile story traverses the review pages and reveals interactive quiz', (t) async {
      t.view.physicalSize = const Size(390 * 2, 844 * 2);
      t.view.devicePixelRatio = 2;
      addTearDown(() {
        store.flushPendingSave();
        t.view.reset();
      });

      final rev = buildHealthReview(
        store,
        kind: ReviewKind.yearly,
        memberId: 'father',
        year: 2026,
        editionId: kActiveReviewEdition.id,
        now: DateTime(2026, 12, 30),
      );
      await t.pumpWidget(wrap(HealthReviewStoryScreen(review: rev, autoPlay: false)));
      await t.pumpAndSettle();

      expect(find.text('Your year,\nin living rhythm.'), findsOneWidget);
      expect(store.savedReviews.length, 1);

      final chapters = kActiveReviewEdition.chaptersFor(rev);
      final quiz = chapters.indexWhere((c) => c.id == 'peak_quiz');
      for (var index = 1; index <= quiz; index++) {
        await t.tap(find.text('Next'));
        await t.pumpAndSettle();
        if (index <= 2) {
          final page = find.byKey(ValueKey('cur-${chapters[index].id}'));
          expect(find.descendant(of: page, matching: find.text(rev.spotlights[index - 1].label)), findsOneWidget);
          expect(find.descendant(of: page, matching: find.text(rev.spotlights[2 - index].label)), findsNothing);
        }
      }
      expect(find.text('QUICK GUESS'), findsOneWidget);
      await t.tap(find.text(rev.peakQuizOptions().first));
      await t.pumpAndSettle();
      expect(find.text('PEAK MONTH'), findsOneWidget);

      // Traverse remaining chapters cleanly to Poster Studio
      for (var i = 0; i < chapters.length - quiz - 1; i++) {
        await t.tap(find.text('Next'));
        await t.pumpAndSettle();
      }
      expect(find.text('COLLECTIBLE POSTER'), findsOneWidget);
      expect(find.text('Save poster PNG'), findsOneWidget);
    });

    testWidgets('Monthly navigation, back and profile removal during replay', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(() {
        store.flushPendingSave();
        t.view.reset();
      });
      final review = buildHealthReview(store, memberId: 'father', kind: ReviewKind.monthly, year: 2026, month: 9, now: DateTime(2027));
      await t.pumpWidget(wrap(HealthReviewStoryScreen(review: review, autoPlay: false, autoSave: false)));
      await t.pumpAndSettle();
      for (var i = 0; i <= review.spotlights.length; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await t.pumpAndSettle();
      }
      expect(find.text('SIX MONTHS'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pumpAndSettle();
      expect(find.text('THE LIVING PULSE').hitTestable(), findsOneWidget);
      store.deleteMember('father');
      store.flushPendingSave();
      await t.pumpAndSettle();
      expect(find.text('Review unavailable'), findsOneWidget);
    });

    testWidgets('widescreen chapter rail scrolls and opens a selected page', (t) async {
      t.view.physicalSize = const Size(1440, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(() {
        store.flushPendingSave();
        t.view.reset();
      });

      final rev = buildHealthReview(
        store,
        kind: ReviewKind.yearly,
        memberId: 'father',
        year: 2026,
        editionId: kActiveReviewEdition.id,
        now: DateTime(2026, 12, 30),
      );
      await t.pumpWidget(wrap(HealthReviewStoryScreen(review: rev, autoPlay: false), size: const Size(1440, 900)));
      await t.pumpAndSettle();

      expect(find.text('LIVING RHYTHM'), findsOneWidget);
      expect(find.text('Tapestry'), findsOneWidget);
      expect(find.text('Household'), findsOneWidget);

      final tapestry = find.text('Tapestry');
      await t.ensureVisible(tapestry);
      await t.tap(tapestry);
      await t.pumpAndSettle();
      expect(find.text('365-DAY TAPESTRY'), findsOneWidget);
    });

    testWidgets('Family archive omits legacy pooled lab badges', (t) async {
      final legacy = buildHealthReview(store, kind: ReviewKind.yearly, year: 2026).toJson()
        ..remove('schema')
        ..['labsInRangeCount'] = 1
        ..['labsTotalWithRangeCount'] = 2;
      store.savedReviews.add(HealthReview.fromJson(legacy));
      await t.pumpWidget(wrap(const ReviewsHubScreen()));
      await t.pumpAndSettle();
      final archive = find.text('Family archive');
      await t.ensureVisible(archive);
      await t.tap(archive);
      await t.pumpAndSettle();
      expect(find.text('Family'), findsOneWidget);
      expect(find.text('50% in range'), findsNothing);
    });

    testWidgets('Settings and ReviewsHub display Living Rhythm edition and keepsake note', (t) async {
      t.view.physicalSize = const Size(1024, 860);
      t.view.devicePixelRatio = 1;
      addTearDown(() {
        store.flushPendingSave();
        t.view.reset();
      });

      store.selectedId = "father";
      store.saveReview(
        buildHealthReview(
          store,
          kind: ReviewKind.yearly,
          memberId: 'father',
          year: 2026,
          editionId: kActiveReviewEdition.id,
          now: DateTime(2026, 12, 30),
        ).copyWith(userNote: 'Best family streak'),
      );

      await t.pumpWidget(wrap(const SettingsScreen(), size: const Size(390, 844)));
      await t.pumpAndSettle();
      expect(find.text('HEALTH REVIEWS'), findsOneWidget);
      expect(find.text('1 saved'), findsOneWidget);

      await t.pumpWidget(wrap(const ReviewsHubScreen(), size: const Size(1024, 860)));
      await t.pumpAndSettle();
      expect(find.text('LIVING RHYTHM'), findsOneWidget);
      expect(find.text('"Best family streak"'), findsOneWidget);
    });
  });
}
