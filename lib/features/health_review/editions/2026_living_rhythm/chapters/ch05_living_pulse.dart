import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../../ui/widgets/motion.dart';
import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';

/// Chapter 05 — Deep Botanical Teal world: full-bleed breathing topographic contour
/// ripples behind borderless asymmetric vital callouts (pure magazine layout, no boxes!).
class Ch05LivingPulse extends StatefulWidget {
  const Ch05LivingPulse({
    super.key,
    required this.review,
    required this.active,
    required this.edition,
  });

  final HealthReview review;
  final bool active;
  final ReviewEdition edition;

  @override
  State<Ch05LivingPulse> createState() => _Ch05LivingPulseState();
}

class _Ch05LivingPulseState extends State<Ch05LivingPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _ripple.stop();
      _ripple.value = 0.25;
    } else if (!_ripple.isAnimating) {
      _ripple.repeat();
    }
  }

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.edition.palette;
    final t = widget.edition.typography;
    final r = widget.review;

    final rows = <(String, String, String, String)>[
      if (r.avgBpSys != null && r.avgBpDia != null)
        ('BLOOD PRESSURE', '${r.avgBpSys!.round()}/${r.avgBpDia!.round()}', 'mmHg', 'Avg across ${r.bpReadingsCount} readings'),
      if (r.avgFastingSugar != null)
        ('FASTING SUGAR', '${r.avgFastingSugar!.round()}', 'mg/dL', 'Avg across ${r.sugarReadingsCount} sugar logs'),
      if (r.latestWeight != null)
        (
          'WEIGHT',
          r.latestWeight!.toStringAsFixed(1),
          'kg',
          r.weightDelta == null || r.weightDelta!.abs() < 0.05
              ? 'Steady across ${r.weightReadingsCount} logs'
              : '${r.weightDelta! > 0 ? 'Up' : 'Down'} ${r.weightDelta!.abs().toStringAsFixed(1)} kg in period',
        ),
      if (r.avgSpo2 != null)
        ('OXYGEN (SPO2)', '${r.avgSpo2!.round()}', '%', 'Avg across ${r.spo2ReadingsCount} readings'),
    ];

    return ColoredBox(
      color: p.botanical,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _ripple,
            builder: (_, _) => CustomPaint(
              painter: _ContourPainter(t: _ripple.value, lineColor: p.tealBright),
            ),
          ),
          const GrainTextureOverlay(opacity: 0.045),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(26, 86, 26, 72),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 30,
                    child: Text(
                      'THE LIVING PULSE',
                      style: t.monoLabel(size: 11, color: p.tealBright, letterSpacing: 1.8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 100,
                    child: Text(
                      rows.isEmpty ? 'Quiet baseline.' : '${r.vitalsCount} moments\nlistened in.',
                      style: t.display(size: 40, color: p.paper, height: 1.0, letterSpacing: -1.6),
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (rows.isEmpty)
                    EditorialReveal(
                      active: widget.active,
                      delayMs: 200,
                      child: Text(
                        'Log BP, sugar, weight, or SpO2 anytime to trace your steady baseline here.',
                        style: t.editorial(size: 24, color: p.paper.withValues(alpha: 0.8)),
                      ),
                    )
                  else
                    for (var i = 0; i < rows.length; i++)
                      EditorialReveal(
                        active: widget.active,
                        delayMs: 180 + i * 80,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(color: p.tealBright.withValues(alpha: 0.24)),
                              bottom: i == rows.length - 1
                                  ? BorderSide(color: p.tealBright.withValues(alpha: 0.24))
                                  : BorderSide.none,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(rows[i].$1, style: t.monoLabel(size: 10, color: p.tealBright, letterSpacing: 1.3)),
                                    const SizedBox(height: 2),
                                    Text(rows[i].$4, style: t.editorial(size: 18, color: p.paper.withValues(alpha: 0.72))),
                                  ],
                                ),
                              ),
                              Text(
                                rows[i].$2,
                                style: t.display(size: 38, color: p.paper, tabular: true, letterSpacing: -1.4),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                rows[i].$3,
                                style: t.monoLabel(size: 11, color: p.tealBright.withValues(alpha: 0.9), letterSpacing: 0),
                              ),
                            ],
                          ),
                        ),
                      ),
                  if (r.cultFitCount > 0) ...[
                    const SizedBox(height: 16),
                    EditorialReveal(
                      active: widget.active,
                      delayMs: 420,
                      child: Text(
                        'Plus ${r.cultFitCount} Cult Smart Scale body composition scan${r.cultFitCount == 1 ? '' : 's'}.',
                        style: t.editorial(size: 19, color: p.tealBright.withValues(alpha: 0.85)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContourPainter extends CustomPainter {
  _ContourPainter({required this.t, required this.lineColor});
  final double t;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.92, size.height * 0.22);
    for (var ring = 0; ring < 9; ring++) {
      final baseR = size.width * (0.14 + ring * 0.14);
      final breathe = sin((t * pi * 2) - ring * 0.55) * 6;
      final path = Path();
      const segs = 72;
      for (var i = 0; i <= segs; i++) {
        final a = i * pi * 2 / segs;
        final wobble = sin(a * 3 + t * pi * 2 + ring * 0.4) * (4 + ring * 1.1);
        final r = baseR + breathe + wobble;
        final pt = Offset(origin.dx + r * cos(a), origin.dy + r * sin(a));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor.withValues(alpha: (0.16 - ring * 0.014).clamp(0.03, 0.16))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  @override
  bool shouldRepaint(_ContourPainter old) => old.t != t;
}
