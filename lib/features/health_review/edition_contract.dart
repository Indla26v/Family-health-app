import 'package:flutter/material.dart';

import 'data/health_review.dart';

/// Transition grammar assigned per chapter inside a [ReviewEdition].
enum ReviewTransitionKind {
  irisExpand,
  verticalCurtain,
  chromaticWipe,
  parallaxSlide,
  depthScale,
}

/// Callbacks supplied by the story engine to chapter slides.
@immutable
class ReviewChapterCallbacks {
  const ReviewChapterCallbacks({
    required this.onAdvance,
    required this.onGoToChapter,
    required this.onSaveNote,
    required this.onSelectPosterTheme,
    required this.onExportPng,
    required this.onCopySummary,
    required this.onToggleSave,
    required this.onClose,
    required this.saved,
    required this.exporting,
    required this.posterThemeId,
    required this.userNote,
  });

  final VoidCallback onAdvance;
  final ValueChanged<int> onGoToChapter;
  final ValueChanged<String> onSaveNote;
  final ValueChanged<String> onSelectPosterTheme;
  final Future<void> Function(GlobalKey boundaryKey) onExportPng;
  final Future<void> Function() onCopySummary;
  final VoidCallback onToggleSave;
  final VoidCallback onClose;
  final bool saved;
  final bool exporting;
  final String posterThemeId;
  final String userNote;
}

typedef ReviewChapterBuilder = Widget Function(
  BuildContext context,
  HealthReview review,
  bool active,
  ReviewEdition edition,
  ReviewChapterCallbacks callbacks,
);

/// One self-contained chapter in a yearly Review Edition.
@immutable
class ReviewChapterSpec {
  const ReviewChapterSpec({
    required this.id,
    required this.title,
    required this.worldColor,
    required this.foregroundColor,
    required this.mutedColor,
    required this.isLightWorld,
    required this.transition,
    required this.builder,
    this.isAvailable,
  });

  final String id;
  final String title;
  final Color worldColor;
  final Color foregroundColor;
  final Color mutedColor;
  final bool isLightWorld;
  final ReviewTransitionKind transition;
  final ReviewChapterBuilder builder;

  /// Optional predicate to omit chapters when irrelevant (e.g. family arc for 1 person).
  final bool Function(HealthReview review)? isAvailable;
}

/// Selectable collectible poster template for the finale & Reviews Hub export.
@immutable
class ReviewPosterTemplate {
  const ReviewPosterTemplate({
    required this.id,
    required this.name,
    required this.swatch,
    required this.isLight,
    required this.builder,
  });

  final String id;
  final String name;
  final Color swatch;
  final bool isLight;
  final Widget Function(
    BuildContext context,
    HealthReview review,
    ReviewEdition edition,
    String note,
  ) builder;
}

/// Typographic pairing for a Review Edition (bundled offline — zero network).
@immutable
class ReviewTypography {
  const ReviewTypography({
    required this.displayFamily,
    required this.editorialFamily,
    this.bodyFamily,
  });

  final String displayFamily;
  final String editorialFamily;
  final String? bodyFamily;

  TextStyle display({
    required double size,
    required Color color,
    FontWeight weight = FontWeight.w700,
    double height = 1.0,
    double letterSpacing = -0.8,
    bool tabular = false,
  }) =>
      TextStyle(
        fontFamily: displayFamily,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  TextStyle editorial({
    required double size,
    required Color color,
    bool italic = true,
    double height = 1.15,
    double letterSpacing = -0.2,
  }) =>
      TextStyle(
        fontFamily: editorialFamily,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        fontSize: size,
        fontWeight: FontWeight.w400,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );

  TextStyle monoLabel({
    required double size,
    required Color color,
    FontWeight weight = FontWeight.w600,
    double letterSpacing = 1.4,
  }) =>
      TextStyle(
        fontFamily: bodyFamily ?? displayFamily,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

/// Complete color system for a Review Edition's alternating light/dark worlds.
@immutable
class ReviewEditionPalette {
  const ReviewEditionPalette({
    required this.tealDeep,
    required this.tealBright,
    required this.indigoDeep,
    required this.indigoBright,
    required this.paper,
    required this.paperMist,
    required this.paperSand,
    required this.ink,
    required this.inkMuted,
    required this.botanical,
    required this.emerald,
    required this.amber,
    required this.coral,
    required this.sky,
  });

  final Color tealDeep;
  final Color tealBright;
  final Color indigoDeep;
  final Color indigoBright;
  final Color paper;
  final Color paperMist;
  final Color paperSand;
  final Color ink;
  final Color inkMuted;
  final Color botanical;
  final Color emerald;
  final Color amber;
  final Color coral;
  final Color sky;

  Color forTone(String tone) => switch (tone) {
        'ok' => emerald,
        'warn' => amber,
        'danger' => coral,
        'accent' => tealBright,
        _ => indigoBright,
      };
}

/// Full pluggable contract for an annual Review Design Edition.
///
/// To completely reinvent the review every year:
/// 1. Create `editions/<YEAR>_<slug>/` implementing a `ReviewEdition`.
/// 2. Flip the single line in `editions/active_edition.dart`.
/// Zero edits to `store.dart`, `settings.dart`, or `today.dart`.
@immutable
class ReviewEdition {
  const ReviewEdition({
    required this.id,
    required this.year,
    required this.name,
    required this.tagline,
    required this.palette,
    required this.typography,
    required this.chapters,
    required this.posters,
    this.autoAdvance = const Duration(seconds: 7),
  });

  final String id;
  final int year;
  final String name;
  final String tagline;
  final ReviewEditionPalette palette;
  final ReviewTypography typography;
  final List<ReviewChapterSpec> chapters;
  final List<ReviewPosterTemplate> posters;
  final Duration autoAdvance;

  List<ReviewChapterSpec> chaptersFor(HealthReview review) => [
        for (final c in chapters)
          if (c.isAvailable == null || c.isAvailable!(review)) c,
      ];

  ReviewPosterTemplate posterById(String? posterId) {
    if (posterId != null) {
      for (final p in posters) {
        if (p.id == posterId) return p;
      }
    }
    return posters.first;
  }
}
