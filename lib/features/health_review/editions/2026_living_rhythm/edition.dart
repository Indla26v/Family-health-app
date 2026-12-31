import 'package:flutter/material.dart';

import '../../edition_contract.dart';
import 'chapters/ch01_opening.dart';
import 'chapters/ch02_peak_quiz.dart';
import 'chapters/ch03_dot_matrix.dart';
import 'chapters/ch04_seasons.dart';
import 'chapters/ch05_living_pulse.dart';
import 'chapters/ch06_multi_year.dart';
import 'chapters/ch07_family_arc.dart';
import 'chapters/ch08_poster_studio.dart';
import 'posters.dart';

const _palette2026 = ReviewEditionPalette(
  tealDeep: Color(0xFF0F766E),
  tealBright: Color(0xFF2DD4BF),
  indigoDeep: Color(0xFF24134D),
  indigoBright: Color(0xFF818CF8),
  paper: Color(0xFFF4F6FB),
  paperMist: Color(0xFFEBF0F7),
  paperSand: Color(0xFFFFF2DA),
  ink: Color(0xFF090E1A),
  inkMuted: Color(0xFF9AA8BF),
  botanical: Color(0xFF092720),
  emerald: Color(0xFF047857),
  amber: Color(0xFFF59E0B),
  coral: Color(0xFFE11D48),
  sky: Color(0xFF0EA5E9),
);

const _typography2026 = ReviewTypography(displayFamily: 'SpaceGrotesk', editorialFamily: 'InstrumentSerif', bodyFamily: 'SpaceGrotesk');

/// Edition 2026 — "Living Rhythm"
/// Alternating brand-color & paper worlds, editorial display + italic serif typography,
/// interactive peak quiz, real 365-day dot-matrix tapestry, scrubbable seasonal chart,
/// topographic living pulse, multi-year elevation ridge, non-competitive family constellation,
/// and 3 collectible PNG-exportable posters.
final ReviewEdition kLivingRhythm2026 = ReviewEdition(
  id: 'living-rhythm-2026',
  year: 2026,
  name: 'Living Rhythm',
  tagline: 'A quiet, living portrait of the year you showed up.',
  palette: _palette2026,
  typography: _typography2026,
  posters: buildLivingRhythmPosters(),
  chapters: (review) => [
    ReviewChapterSpec(
      id: 'opening',
      title: 'Cover',
      worldColor: _palette2026.tealDeep,
      foregroundColor: _palette2026.paper,
      mutedColor: const Color(0xFFB6E3DC),
      isLightWorld: false,
      transition: ReviewTransitionKind.irisExpand,
      builder: (_, review, active, edition, _) => Ch01Opening(review: review, active: active, edition: edition),
    ),
    for (final (index, metric) in review.spotlights.indexed)
      ReviewChapterSpec(
        id: 'living_pulse_$index',
        title: metric.label,
        worldColor: _palette2026.botanical,
        foregroundColor: _palette2026.paper,
        mutedColor: const Color(0xFFA7DCD4),
        isLightWorld: false,
        transition: ReviewTransitionKind.depthScale,
        autoAdvance: const Duration(seconds: 16),
        builder: (_, review, active, edition, _) => Ch05LivingPulse(metric: metric, review: review, active: active, edition: edition),
      ),
    for (final (index, metric) in review.spotlights.indexed)
      if (metric.values.isNotEmpty)
        ReviewChapterSpec(
          id: 'multi_year_$index',
          title: '${metric.label} trend',
          autoAdvance: const Duration(seconds: 16),
          worldColor: _palette2026.indigoDeep,
          foregroundColor: _palette2026.paper,
          mutedColor: const Color(0xFFC7D2FE),
          isLightWorld: false,
          transition: ReviewTransitionKind.parallaxSlide,
          builder: (_, review, active, edition, _) => Ch06MultiYear(metric: metric, review: review, active: active, edition: edition),
        ),
    ReviewChapterSpec(
      id: 'peak_quiz',
      title: 'Quick guess',
      worldColor: _palette2026.paper,
      foregroundColor: _palette2026.ink,
      mutedColor: const Color(0xFF5A6A82),
      isLightWorld: true,
      transition: ReviewTransitionKind.verticalCurtain,
      isAvailable: (r) => r.peakPeriodCount > 0 && r.peakQuizOptions().length >= 2,
      builder: (_, review, active, edition, _) => Ch02PeakQuiz(review: review, active: active, edition: edition),
    ),
    ReviewChapterSpec(
      id: 'dot_matrix',
      title: 'Tapestry',
      worldColor: _palette2026.ink,
      foregroundColor: _palette2026.paper,
      mutedColor: _palette2026.inkMuted,
      isLightWorld: false,
      transition: ReviewTransitionKind.chromaticWipe,
      isAvailable: (r) => r.hasActivity,
      builder: (_, review, active, edition, _) => Ch03DotMatrix(review: review, active: active, edition: edition),
    ),
    ReviewChapterSpec(
      id: 'seasons',
      title: 'Seasons',
      worldColor: _palette2026.paperMist,
      foregroundColor: _palette2026.ink,
      mutedColor: const Color(0xFF5A6A82),
      isLightWorld: true,
      transition: ReviewTransitionKind.parallaxSlide,
      isAvailable: (r) => r.totalCheckIns > 0,
      builder: (_, review, active, edition, _) => Ch04Seasons(review: review, active: active, edition: edition),
    ),
    if (review.hasFamilyConstellation)
      for (final member in [null, ...review.familyContributions.where((m) => m.activeDays > 0)])
        ReviewChapterSpec(
          id: member == null ? 'family_arc' : 'family_arc_${member.memberId}',
          title: member?.name ?? 'Household',
          autoAdvance: const Duration(seconds: 16),
          worldColor: _palette2026.paperSand,
          foregroundColor: _palette2026.ink,
          mutedColor: const Color(0xFF5A6A82),
          isLightWorld: true,
          transition: ReviewTransitionKind.chromaticWipe,
          builder: (_, review, active, edition, _) => Ch07FamilyArc(member: member, review: review, active: active, edition: edition),
        ),
    ReviewChapterSpec(
      id: 'poster_studio',
      title: 'Poster',
      worldColor: _palette2026.ink,
      foregroundColor: _palette2026.paper,
      mutedColor: _palette2026.inkMuted,
      isLightWorld: false,
      transition: ReviewTransitionKind.irisExpand,
      builder: (_, review, active, edition, callbacks) =>
          Ch08PosterStudio(review: review, active: active, edition: edition, callbacks: callbacks),
    ),
  ],
);
