// Renders screenshots of every v2 Living Rhythm chapter, poster colorway, Settings,
// and widescreen web split stage using REAL bundled fonts.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:family_health/core/theme.dart';
import 'package:family_health/data/store.dart';
import 'package:family_health/features/health_review/editions/2026_living_rhythm/chapters/ch02_peak_quiz.dart';
import 'package:family_health/features/health_review/health_review_module.dart';
import 'package:family_health/ui/screens/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/sample_data.dart';

Future<void> _loadFonts() async {
  const mat = '/opt/flutter/bin/cache/artifacts/material_fonts';
  Future<ByteData> load(String path) async => ByteData.sublistView(await File(path).readAsBytes());

  await (FontLoader('Roboto')
        ..addFont(load('$mat/Roboto-Regular.ttf'))
        ..addFont(load('$mat/Roboto-Medium.ttf'))
        ..addFont(load('$mat/Roboto-Bold.ttf')))
      .load();
  await (FontLoader('MaterialIcons')..addFont(load('$mat/MaterialIcons-Regular.otf'))).load();
  await (FontLoader('SpaceGrotesk')
        ..addFont(load('assets/fonts/SpaceGrotesk-400.ttf'))
        ..addFont(load('assets/fonts/SpaceGrotesk-500.ttf'))
        ..addFont(load('assets/fonts/SpaceGrotesk-600.ttf'))
        ..addFont(load('assets/fonts/SpaceGrotesk-700.ttf')))
      .load();
  await (FontLoader('InstrumentSerif')
        ..addFont(load('assets/fonts/InstrumentSerif-Regular.ttf'))
        ..addFont(load('assets/fonts/InstrumentSerif-Italic.ttf')))
      .load();
}

void main() {
  late AppStore store;
  final out = Directory('build/review_v2_shots')..createSync(recursive: true);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    SharedPreferences.setMockInitialValues({});
    store = await AppStore.load();
    seedDemoData(store);
  });

  Future<void> snap(
    WidgetTester t,
    String name,
    Widget page, {
    Size size = const Size(390, 844),
    double dpr = 2.0,
  }) async {
    t.view.physicalSize = Size(size.width * dpr, size.height * dpr);
    t.view.devicePixelRatio = dpr;
    final key = GlobalKey();
    await t.pumpWidget(
      ChangeNotifierProvider<AppStore>.value(
        value: store,
        child: RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light),
            home: MediaQuery(
              data: MediaQueryData(size: size, devicePixelRatio: dpr, disableAnimations: true),
              child: page,
            ),
          ),
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.runAsync(() async {
      final obj = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await obj.toImage(pixelRatio: 1.0);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  testWidgets('capture v2 Living Rhythm screenshots', (t) async {
    debugDisableShadows = false;
    addTearDown(() {
      store.flushPendingSave();
      debugDisableShadows = true;
      t.view.reset();
    });

    final familyYearly = buildHealthReview(
      store,
      kind: ReviewKind.yearly,
      memberId: null,
      year: 2026,
      editionId: kActiveReviewEdition.id,
      now: DateTime(2026, 12, 30),
    ).copyWith(userNote: 'Steady morning habits all year.');

    final fatherYearly = buildHealthReview(
      store,
      kind: ReviewKind.yearly,
      memberId: 'father',
      year: 2026,
      editionId: kActiveReviewEdition.id,
      now: DateTime(2026, 12, 30),
    );

    final familySep = buildHealthReview(
      store,
      kind: ReviewKind.monthly,
      memberId: null,
      year: 2026,
      month: 9,
      editionId: kActiveReviewEdition.id,
      now: DateTime(2026, 12, 30),
    );

    store.saveReview(familyYearly);
    store.saveReview(familySep.copyWith(posterThemeId: 'paper-print'));

    await snap(t, '01_opening', HealthReviewStoryScreen(review: familyYearly, initialSlide: 0, autoPlay: false));
    await snap(t, '02_quiz_unanswered', HealthReviewStoryScreen(review: familyYearly, initialSlide: 1, autoPlay: false));
    await snap(
      t,
      '02b_quiz_revealed',
      Scaffold(
        body: Ch02PeakQuiz(
          review: familyYearly,
          active: true,
          edition: kActiveReviewEdition,
          initialGuess: familyYearly.peakPeriodLabel,
        ),
      ),
    );
    await snap(t, '03_dot_matrix', HealthReviewStoryScreen(review: familyYearly, initialSlide: 2, autoPlay: false));
    await snap(t, '04_seasons', HealthReviewStoryScreen(review: familyYearly, initialSlide: 3, autoPlay: false));
    await snap(t, '05_living_pulse', HealthReviewStoryScreen(review: fatherYearly, initialSlide: 4, autoPlay: false));
    await snap(t, '06_multi_year', HealthReviewStoryScreen(review: fatherYearly, initialSlide: 5, autoPlay: false));
    await snap(t, '07_family_arc', HealthReviewStoryScreen(review: familyYearly, initialSlide: 6, autoPlay: false));
    await snap(t, '08_poster_teal', HealthReviewStoryScreen(review: familyYearly.copyWith(posterThemeId: 'teal-kinetic'), initialSlide: 7, autoPlay: false));
    await snap(t, '08b_poster_paper', HealthReviewStoryScreen(review: familyYearly.copyWith(posterThemeId: 'paper-print'), initialSlide: 7, autoPlay: false));
    await snap(t, '08c_poster_indigo', HealthReviewStoryScreen(review: familyYearly.copyWith(posterThemeId: 'indigo-night'), initialSlide: 7, autoPlay: false));
    await snap(t, '09_web_split_light', HealthReviewStoryScreen(review: familyYearly, initialSlide: 1, autoPlay: false), size: const Size(1440, 900), dpr: 1.0);
    await snap(t, '09b_web_split_dark', HealthReviewStoryScreen(review: fatherYearly, initialSlide: 5, autoPlay: false), size: const Size(1440, 900), dpr: 1.0);
    await snap(t, '10_settings', const SettingsScreen());
    await snap(t, '11_reviews_hub_web', const ReviewsHubScreen(), size: const Size(1024, 860), dpr: 1.0);
  });
}
