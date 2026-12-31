import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../../ui/widgets/motion.dart';
import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';

/// Chapter 05 — Deep Botanical Teal world: full-bleed breathing topographic contour
/// ripples behind borderless asymmetric vital callouts (pure magazine layout, no boxes!).
class Ch05LivingPulse extends StatefulWidget {
  const Ch05LivingPulse({super.key, required this.review, required this.metric, required this.active, required this.edition});

  final ReviewMetricSpotlight metric;
  final HealthReview review;
  final bool active;
  final ReviewEdition edition;

  @override
  State<Ch05LivingPulse> createState() => _Ch05LivingPulseState();
}

class _Ch05LivingPulseState extends State<Ch05LivingPulse> with SingleTickerProviderStateMixin {
  bool _details = false;
  late final AnimationController _ripple = AnimationController(vsync: this, duration: const Duration(seconds: 10));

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

    const accent = Color(0xFFB7FA57);
    final rows = [widget.metric];
    return ColoredBox(
      color: p.botanical,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _ripple,
            builder: (_, _) => CustomPaint(
              painter: _ContourPainter(t: _ripple.value, lineColor: accent),
            ),
          ),
          const GrainTextureOverlay(opacity: 0.045),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 90, 26, 72),
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EditorialReveal(
                        active: widget.active,
                        delayMs: 30,
                        child: Text('THE LIVING PULSE', style: t.monoLabel(size: 11, color: accent, letterSpacing: 1.8)),
                      ),
                      const SizedBox(height: 10),
                      EditorialReveal(
                        active: widget.active,
                        delayMs: 100,
                        child: Text(widget.metric.label, style: t.display(size: 38, color: Colors.white, height: 1.0, letterSpacing: -1.8)),
                      ),
                      const SizedBox(height: 28),
                      for (var i = 0; i < rows.length; i++)
                        EditorialReveal(
                          active: widget.active,
                          delayMs: 140 + i * 80,
                          offsetY: 14,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [accent.withValues(alpha: 0.18), accent.withValues(alpha: 0.04)],
                              ),
                              border: Border.all(color: accent.withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 6),
                                _ReadingReveal(
                                  value: rows[i].latestText,
                                  unit: rows[i].unit,
                                  active: widget.active,
                                  style: t.display(size: 64, color: accent, letterSpacing: -3.5, tabular: true),
                                ),
                                if (_details && rows[i].previousText.isNotEmpty)
                                  Text('Previous ${rows[i].previousText} ${rows[i].unit}', style: t.display(size: 16, color: Colors.white)),
                                if (rows[i].deltaText.isNotEmpty) Text(rows[i].deltaText, style: t.display(size: 18, color: Colors.white)),
                                if (_details || rows[i].statusWord == "Last tested")
                                  Text(rows[i].dates, style: t.display(size: 14, color: p.paper.withValues(alpha: 0.84))),
                              ],
                            ),
                          ),
                        ),
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: accent),
                        onPressed: () => setState(() => _details = !_details),
                        icon: Icon(_details ? Icons.expand_less : Icons.expand_more),
                        label: Text(_details ? 'Show less' : 'Show details'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadingReveal extends StatelessWidget {
  const _ReadingReveal({required this.value, required this.unit, required this.active, required this.style});

  final String value;
  final String unit;
  final bool active;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final parts = value.split('/');
    final animate = active && !reduceMotion(context) && parts.every((part) => double.tryParse(part)?.isFinite ?? false);
    return Semantics(
      label: '$value $unit',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(animate),
        tween: Tween(begin: animate ? 0.0 : 1.0, end: 1.0),
        duration: animate ? const Duration(milliseconds: 950) : Duration.zero,
        curve: Curves.easeOutQuart,
        builder: (_, progress, _) {
          final display = progress == 1
              ? value
              : parts
                    .map((part) {
                      final decimal = part.indexOf('.');
                      final precision = decimal < 0 ? 0 : part.length - decimal - 1;
                      return (double.parse(part) * progress).toStringAsFixed(precision);
                    })
                    .join('/');
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('$display $unit', style: style),
          );
        },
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
