import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../../ui/widgets/motion.dart';
import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';

/// Chapter 01 — Full-bleed Kinetic Brand Teal cover with edge-bleeding year numerals
/// and Instrument Serif italic counterpoint. Zero card boxes. Zero JPG halos.
class Ch01Opening extends StatefulWidget {
  const Ch01Opening({
    super.key,
    required this.review,
    required this.active,
    required this.edition,
  });

  final HealthReview review;
  final bool active;
  final ReviewEdition edition;

  @override
  State<Ch01Opening> createState() => _Ch01OpeningState();
}

class _Ch01OpeningState extends State<Ch01Opening> with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _drift.stop();
      _drift.value = 0.35;
    } else if (!_drift.isAnimating) {
      _drift.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.edition.palette;
    final t = widget.edition.typography;
    final r = widget.review;
    final still = reduceMotion(context);
    final bigTop = r.isYearly ? r.year.toString().substring(0, 2) : r.periodShort.split(' ').first.toUpperCase();
    final bigBot = r.isYearly ? r.year.toString().substring(2) : '${r.year}'.substring(2);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.tealDeep, const Color(0xFF0A3236), const Color(0xFF172052)],
          stops: const [0.0, 0.58, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Fine architectural radial arcs (crisp vector lines, zero smudge)
          AnimatedBuilder(
            animation: _drift,
            builder: (_, _) => CustomPaint(
              painter: _EditorialArcPainter(
                t: _drift.value,
                color: p.tealBright,
                accent: p.indigoBright,
              ),
            ),
          ),
          // Giant edge-cropped kinetic background typography
          AnimatedBuilder(
            animation: _drift,
            builder: (_, _) {
              final dx = still ? 0.0 : sin(_drift.value * pi) * 14;
              return Stack(
                children: [
                  Positioned(
                    top: 66,
                    left: -18 + dx,
                    child: IgnorePointer(
                      child: Text(
                        bigTop,
                        style: t.display(
                          size: r.isYearly ? 210 : 128,
                          color: Colors.white.withValues(alpha: 0.09),
                          height: 0.85,
                          letterSpacing: -9,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 86,
                    right: -24 - dx,
                    child: IgnorePointer(
                      child: Text(
                        bigBot,
                        style: t.display(
                          size: 224,
                          color: p.tealBright.withValues(alpha: 0.14),
                          height: 0.82,
                          letterSpacing: -10,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const GrainTextureOverlay(opacity: 0.055),
          // Asymmetric bottom-left editorial lockup (Spotify poster poise + Apple calm)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 96, 26, 76),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 60,
                    child: Row(
                      children: [
                        Container(width: 28, height: 2, color: p.tealBright),
                        const SizedBox(width: 10),
                        Text(
                          '${widget.edition.name.toUpperCase()} · ${r.year}',
                          style: t.monoLabel(size: 11, color: p.tealBright, letterSpacing: 1.8),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 140,
                    child: Text(
                      r.isYearly ? 'Your year,\nin living rhythm.' : 'Your month,\nin focus.',
                      style: t.display(
                        size: 50,
                        color: p.paper,
                        height: 0.98,
                        letterSpacing: -2.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 240,
                    child: Text(
                      r.isYearly
                          ? 'Every report, quiet reading, and steady season — kept for ${r.memberName}.'
                          : 'A calm snapshot of ${r.periodLabel} for ${r.memberName}.',
                      style: t.editorial(
                        size: 25,
                        color: p.paper.withValues(alpha: 0.88),
                        height: 1.18,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 340,
                    child: Text(
                      '${r.totalCheckIns} check-ins · ${r.activeDays} active days',
                      style: t.monoLabel(
                        size: 12,
                        color: p.paper.withValues(alpha: 0.68),
                        letterSpacing: 1.1,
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
}

class _EditorialArcPainter extends CustomPainter {
  _EditorialArcPainter({required this.t, required this.color, required this.accent});
  final double t;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.82, size.height * 0.30);
    for (var i = 0; i < 4; i++) {
      final r = size.width * (0.28 + i * 0.16) + sin(t * pi + i) * 6;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = (i.isEven ? color : accent).withValues(alpha: 0.16 - i * 0.025)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
    // Single bright orbiting dot on arc 1
    final angle = pi * 0.6 + t * pi * 0.5;
    final r1 = size.width * 0.44;
    final dot = Offset(c.dx + r1 * cos(angle), c.dy + r1 * sin(angle));
    canvas.drawCircle(dot, 7, Paint()..color = color.withValues(alpha: 0.35));
    canvas.drawCircle(dot, 3.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_EditorialArcPainter old) => old.t != t;
}
