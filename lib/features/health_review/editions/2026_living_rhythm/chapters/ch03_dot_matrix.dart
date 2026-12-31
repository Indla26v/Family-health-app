import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../../ui/widgets/motion.dart';
import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';
import '../background_art.dart';

/// Chapter 03 — Midnight Ink world: oversized split-flap Odometer numeral + a REAL
/// 365-day (or 31-day) dot-matrix tapestry where every glowing dot is an actual logged day.
/// Zero frosted card boxes. Zero floating orb.
class Ch03DotMatrix extends StatefulWidget {
  const Ch03DotMatrix({
    super.key,
    required this.review,
    required this.active,
    required this.edition,
  });

  final HealthReview review;
  final bool active;
  final ReviewEdition edition;

  @override
  State<Ch03DotMatrix> createState() => _Ch03DotMatrixState();
}

class _Ch03DotMatrixState extends State<Ch03DotMatrix> with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _fill.value = 1;
    } else if (widget.active && _fill.status == AnimationStatus.dismissed) {
      _fill.forward();
    }
  }

  @override
  void didUpdateWidget(Ch03DotMatrix old) {
    super.didUpdateWidget(old);
    if (reduceMotion(context)) {
      _fill.value = 1;
      return;
    }
    if (widget.active && !old.active) {
      _fill.forward(from: 0);
    } else if (!widget.active && old.active) {
      _fill.value = 0;
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.edition.palette;
    final t = widget.edition.typography;
    final r = widget.review;

    return ColoredBox(
      color: p.ink,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ReviewBackgroundArt(motif: ReviewBackgroundMotif.weave, color: p.indigoBright),
          const GrainTextureOverlay(opacity: 0.045),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 86, 26, 72),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 30,
                    child: Text(
                      'MOMENTUM · ${r.comparisonLabel.toUpperCase()}',
                      style: t.monoLabel(size: 11, color: p.tealBright, letterSpacing: 1.4),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Oversized kinetic odometer numeral directly on the ink canvas
                  OdometerNumber(
                    value: r.totalCheckIns,
                    active: widget.active,
                    style: t.display(
                      size: 104,
                      color: p.paper,
                      height: 0.94,
                      letterSpacing: -5.0,
                      tabular: true,
                    ),
                  ),
                  const SizedBox(height: 4),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 140,
                    child: Text(
                      r.totalCheckIns == 1
                          ? 'check-in kept across ${r.activeDays} day.'
                          : 'check-ins kept across ${r.activeDays} days.',
                      style: t.editorial(size: 24, color: p.paper.withValues(alpha: 0.85)),
                    ),
                  ),
                  const SizedBox(height: 26),
                  // Real day-by-day living dot-matrix tapestry
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 200,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              r.isYearly ? '365-DAY TAPESTRY' : 'MONTH TAPESTRY',
                              style: t.monoLabel(size: 10, color: p.inkMuted, letterSpacing: 1.4),
                            ),
                            Text(
                              '${r.activeDays} lit',
                              style: t.monoLabel(size: 10, color: p.tealBright, letterSpacing: 1.0),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: r.isYearly ? 186 : 124,
                          width: double.infinity,
                          child: AnimatedBuilder(
                            animation: _fill,
                            builder: (_, _) => CustomPaint(
                              painter: _DotMatrixPainter(
                                review: r,
                                progress: Curves.easeOutCubic.transform(_fill.value),
                                activeStart: p.tealBright,
                                activeEnd: p.indigoBright,
                                idleColor: Colors.white.withValues(alpha: 0.11),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  // Hairline-ruled editorial stats strip (no boxes!)
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 320,
                    child: Container(
                      padding: const EdgeInsets.only(top: 16),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.16))),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: _plainStat('${r.reportsCount}', 'Reports', p, t)),
                          Expanded(child: _plainStat('${r.vitalsCount}', 'Readings', p, t)),
                          Expanded(child: _plainStat('${r.longestStreakDays}d', 'Best streak', p, t)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _plainStat(String value, String label, ReviewEditionPalette p, ReviewTypography t) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: t.display(size: 26, color: p.paper, tabular: true, letterSpacing: -0.8)),
          const SizedBox(height: 2),
          Text(label, style: t.monoLabel(size: 11, color: p.inkMuted, letterSpacing: 0.4, weight: FontWeight.w500)),
        ],
      );
}

class _DotMatrixPainter extends CustomPainter {
  _DotMatrixPainter({
    required this.review,
    required this.progress,
    required this.activeStart,
    required this.activeEnd,
    required this.idleColor,
  });

  final HealthReview review;
  final double progress;
  final Color activeStart;
  final Color activeEnd;
  final Color idleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final activeSet = review.activeDayKeys.toSet();
    final start = review.isYearly
        ? DateTime(review.year, 1, 1)
        : DateTime(review.year, review.month ?? 1, 1);
    final totalDays = review.isYearly
        ? DateTime(review.year + 1, 1, 1).difference(start).inDays
        : DateTime(review.year, (review.month ?? 1) + 1, 0).day;

    final cols = review.isYearly ? 25 : 7;
    final rows = (totalDays / cols).ceil();
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final radius = min(cellW, cellH) * (review.isYearly ? 0.30 : 0.28);

    for (var i = 0; i < totalDays; i++) {
      final col = i % cols;
      final row = i ~/ cols;
      final frac = i / max(1, totalDays - 1);
      final d = start.add(Duration(days: i));
      final key =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final isLit = activeSet.contains(key) && frac <= progress;
      final center = Offset(col * cellW + cellW / 2, row * cellH + cellH / 2);

      if (isLit) {
        final colMix = Color.lerp(activeStart, activeEnd, frac)!;
        canvas.drawCircle(center, radius * 1.45, Paint()..color = colMix.withValues(alpha: 0.24));
        canvas.drawCircle(center, radius, Paint()..color = colMix);
      } else {
        canvas.drawCircle(center, radius * 0.72, Paint()..color = idleColor);
      }
    }
  }

  @override
  bool shouldRepaint(_DotMatrixPainter old) =>
      old.progress != progress || old.review.id != review.id;
}
