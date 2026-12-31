import 'package:flutter/material.dart';

import '../../data/health_review.dart';
import '../../edition_contract.dart';
import '../../engine/review_transitions.dart';

/// Three collectible Spotify-Wrapped-inspired poster colorways exported as real PNGs.
List<ReviewPosterTemplate> buildLivingRhythmPosters() => [
      ReviewPosterTemplate(
        id: 'teal-kinetic',
        name: 'Teal Kinetic',
        swatch: const Color(0xFF0F766E),
        isLight: false,
        builder: (ctx, review, edition, note) => _CollectiblePoster(
          review: review,
          edition: edition,
          note: note,
          bgTop: const Color(0xFF0F766E),
          bgBottom: const Color(0xFF092A2D),
          ink: const Color(0xFFF8FAFC),
          accent: const Color(0xFF5EEAD4),
          rule: const Color(0x38FFFFFF),
          isLight: false,
        ),
      ),
      ReviewPosterTemplate(
        id: 'paper-print',
        name: 'Paper Print',
        swatch: const Color(0xFFF4F6FB),
        isLight: true,
        builder: (ctx, review, edition, note) => _CollectiblePoster(
          review: review,
          edition: edition,
          note: note,
          bgTop: const Color(0xFFF8FAFC),
          bgBottom: const Color(0xFFEAF0F7),
          ink: const Color(0xFF0F172A),
          accent: const Color(0xFF0F766E),
          rule: const Color(0x260F172A),
          isLight: true,
        ),
      ),
      ReviewPosterTemplate(
        id: 'indigo-night',
        name: 'Indigo Night',
        swatch: const Color(0xFF2E298E),
        isLight: false,
        builder: (ctx, review, edition, note) => _CollectiblePoster(
          review: review,
          edition: edition,
          note: note,
          bgTop: const Color(0xFF312E81),
          bgBottom: const Color(0xFF090E1A),
          ink: const Color(0xFFF8FAFC),
          accent: const Color(0xFFA5B4FC),
          rule: const Color(0x33FFFFFF),
          isLight: false,
        ),
      ),
    ];

class _CollectiblePoster extends StatelessWidget {
  const _CollectiblePoster({
    required this.review,
    required this.edition,
    required this.note,
    required this.bgTop,
    required this.bgBottom,
    required this.ink,
    required this.accent,
    required this.rule,
    required this.isLight,
  });

  final HealthReview review;
  final ReviewEdition edition;
  final String note;
  final Color bgTop;
  final Color bgBottom;
  final Color ink;
  final Color accent;
  final Color rule;
  final bool isLight;

  @override
  Widget build(BuildContext context) {
    final t = edition.typography;
    final r = review;
    final heroStamp = r.isYearly ? '${r.year}' : r.periodShort.split(' ').first.toUpperCase();

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgTop, bgBottom],
        ),
        border: Border.all(color: rule, width: 1.2),
      ),
      child: Stack(
        children: [
          // Oversized edge-bleeding decorative stamp
          Positioned(
            right: -18,
            top: -16,
            child: IgnorePointer(
              child: Text(
                heroStamp,
                style: t.display(
                  size: r.isYearly ? 116 : 82,
                  color: ink.withValues(alpha: isLight ? 0.06 : 0.08),
                  letterSpacing: -5,
                  height: 0.9,
                ),
              ),
            ),
          ),
          Positioned.fill(child: GrainTextureOverlay(isLight: isLight, opacity: isLight ? 0.03 : 0.045)),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      r.periodBadge,
                      style: t.monoLabel(size: 10, color: accent, letterSpacing: 1.5),
                    ),
                    const Spacer(),
                    Text(
                      r.memberName.toUpperCase(),
                      style: t.monoLabel(size: 10, color: ink.withValues(alpha: 0.65), letterSpacing: 1.3),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  r.personaTitle,
                  style: t.display(size: 32, color: ink, height: 1.04, letterSpacing: -1.2),
                ),
                const SizedBox(height: 6),
                Text(
                  r.personaSubtitle,
                  style: t.editorial(size: 19, color: ink.withValues(alpha: 0.8), height: 1.2),
                ),
                if (note.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: accent, width: 2.5)),
                      color: ink.withValues(alpha: 0.05),
                    ),
                    child: Text(
                      '"${note.trim()}"',
                      style: t.editorial(size: 16, color: ink.withValues(alpha: 0.92)),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: rule),
                      bottom: BorderSide(color: rule),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: _cell('${r.totalCheckIns}', 'Check-ins', ink, accent, t)),
                      Expanded(child: _cell('${r.activeDays}d', 'Active', ink, accent, t)),
                      Expanded(
                        child: _cell(
                          r.labsTotalWithRangeCount > 0
                              ? '${(r.inRangeFraction * 100).round()}%'
                              : '${r.longestStreakDays}d',
                          r.labsTotalWithRangeCount > 0 ? 'In range' : 'Streak',
                          ink,
                          accent,
                          t,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'FAMILY HEALTH',
                      style: t.monoLabel(size: 10, color: ink.withValues(alpha: 0.65), letterSpacing: 1.4),
                    ),
                    const Spacer(),
                    Text(
                      r.peakPeriodCount > 0 ? 'Peak: ${r.peakPeriodLabel}' : edition.name,
                      style: t.monoLabel(size: 10, color: accent, letterSpacing: 0.6),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(String value, String label, Color ink, Color accent, ReviewTypography t) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: t.display(size: 26, color: ink, tabular: true, letterSpacing: -0.9)),
          const SizedBox(height: 2),
          Text(label, style: t.monoLabel(size: 10, color: accent, letterSpacing: 0.6)),
        ],
      );
}
