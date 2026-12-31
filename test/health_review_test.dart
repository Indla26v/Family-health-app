import 'package:family_health/core/theme.dart';
import 'package:family_health/data/store.dart';
import 'package:family_health/features/health_review/health_review_module.dart';
import 'package:family_health/ui/screens/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/sample_data.dart';

void main() {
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
      expect(review.multiYearArc.first.year, lessThanOrEqualTo(2020));
      expect(review.hasFamilyConstellation, isTrue);
      expect(review.familyContributions.length, 4);
      expect(review.peakQuizOptions().length, 4);
      expect(review.peakQuizOptions(), contains(review.peakPeriodLabel));
      expect(review.shareSummaryText(), contains('Not medical advice.'));
    });

    test('monthly review populates weekly cadence and omits family constellation for single member', () {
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
      expect(review.hasFamilyConstellation, isFalse);
      expect(review.rhythm.length, inInclusiveRange(4, 5));
      expect(review.rhythm.any((p) => p.reports > 0 || p.vitals > 0), isTrue);
    });

    test('empty data stays graceful with Open Chapter archetype', () async {
      SharedPreferences.setMockInitialValues({});
      final empty = await AppStore.load();
      seedEmptyFamily(empty);

      final review = buildHealthReview(
        empty,
        kind: ReviewKind.yearly,
        memberId: 'son',
        year: 2026,
        now: DateTime(2026, 12, 30),
      );

      expect(review.hasActivity, isFalse);
      expect(review.personaTitle, 'Open Chapter');
      expect(review.activeDayKeys, isEmpty);
      expect(review.peakQuizOptions(), isEmpty);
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

    testWidgets('mobile story traverses all 8 chapters and reveals interactive quiz', (t) async {
      t.view.physicalSize = const Size(390 * 2, 844 * 2);
      t.view.devicePixelRatio = 2;
      addTearDown(() {
        store.flushPendingSave();
        t.view.reset();
      });

      final rev = buildHealthReview(
        store,
        kind: ReviewKind.yearly,
        memberId: null,
        year: 2026,
        editionId: kActiveReviewEdition.id,
        now: DateTime(2026, 12, 30),
      );
      await t.pumpWidget(wrap(HealthReviewStoryScreen(review: rev, autoPlay: false)));
      await t.pumpAndSettle();

      expect(find.text('Your year,\nin living rhythm.'), findsOneWidget);
      expect(store.savedReviews.length, 1);

      // Ch.2 interactive peak quiz
      await t.tap(find.text('Next'));
      await t.pumpAndSettle();
      expect(find.text('QUICK GUESS'), findsOneWidget);
      await t.tap(find.text(rev.peakQuizOptions().first));
      await t.pumpAndSettle();
      expect(find.text('PEAK MONTH'), findsOneWidget);

      // Traverse remaining chapters cleanly to Poster Studio
      for (var i = 0; i < 6; i++) {
        await t.tap(find.text('Next'));
        await t.pumpAndSettle();
      }
      expect(find.text('COLLECTIBLE POSTER'), findsOneWidget);
      expect(find.text('Save poster PNG'), findsOneWidget);
    });

    testWidgets('widescreen web renders asymmetric chapter rail and keyboard nav works', (t) async {
      t.view.physicalSize = const Size(1440, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(() {
        store.flushPendingSave();
        t.view.reset();
      });

      final rev = buildHealthReview(
        store,
        kind: ReviewKind.yearly,
        memberId: null,
        year: 2026,
        editionId: kActiveReviewEdition.id,
        now: DateTime(2026, 12, 30),
      );
      await t.pumpWidget(wrap(HealthReviewStoryScreen(review: rev, autoPlay: false), size: const Size(1440, 900)));
      await t.pumpAndSettle();

      expect(find.text('LIVING RHYTHM'), findsOneWidget);
      expect(find.text('Tapestry'), findsOneWidget);
      expect(find.text('Household'), findsOneWidget);

      await t.sendKeyEvent(LogicalKeyboardKey.digit3);
      await t.pumpAndSettle();
      expect(find.text('365-DAY TAPESTRY'), findsOneWidget);
    });

    testWidgets('Settings and ReviewsHub display Living Rhythm edition and keepsake note', (t) async {
      t.view.physicalSize = const Size(1024, 860);
      t.view.devicePixelRatio = 1;
      addTearDown(() {
        store.flushPendingSave();
        t.view.reset();
      });

      store.saveReview(
        buildHealthReview(store, kind: ReviewKind.yearly, memberId: null, year: 2026, editionId: kActiveReviewEdition.id, now: DateTime(2026, 12, 30))
            .copyWith(userNote: 'Best family streak'),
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
