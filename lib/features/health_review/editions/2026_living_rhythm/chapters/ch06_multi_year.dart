import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../../ui/widgets/motion.dart';
import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';

/// Chapter 06 — Royal Indigo world: Family Health's signature Multi-Year Elevation Arc
/// (something Spotify & Apple Music can't do!). Shows real long-term progress across years.
class Ch06MultiYear extends StatefulWidget {
  const Ch06MultiYear({
    super.key,
    required this.review,
    required this.active,
    required this.edition,
  });

  final HealthReview review;
  final bool active;
  final ReviewEdition edition;

  @override
  State<Ch06MultiYear> createState() => _Ch06MultiYearState();
}

class _Ch06MultiYearState extends State<Ch06MultiYear> with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _draw.value = 1;
    } else if (widget.active && _draw.status == AnimationStatus.dismissed) {
      _draw.forward();
    }
  }

  @override
  void didUpdateWidget(Ch06MultiYear old) {
    super.didUpdateWidget(old);
    if (reduceMotion(context)) {
      _draw.value = 1;
      return;
    }
    if (widget.active && !old.active) {
      _draw.forward(from: 0);
    } else if (!widget.active && old.active) {
      _draw.value = 0;
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.edition.palette;
    final t = widget.edition.typography;
    final r = widget.review;
    final arc = r.multiYearArc;
    final metricPts = arc.where((e) => e.keyMetricValue != null).toList();
    final hasMetricArc = metricPts.length >= 2;
    final firstYear = arc.isNotEmpty ? arc.first.year : r.year;
    final lastYear = arc.isNotEmpty ? arc.last.year : r.year;
    final yearsSpan = max(1, lastYear - firstYear + 1);

    final headline = hasMetricArc
        ? '${metricPts.first.keyMetricLabel}\n${_fmt(metricPts.first.keyMetricValue!)} to ${_fmt(metricPts.last.keyMetricValue!)} ${metricPts.last.keyMetricUnit}'
        : '$yearsSpan years of\nrecorded care.';

    return ColoredBox(
      color: p.indigoDeep,
      child: Stack(
        fit: StackFit.expand,
        children: [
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
                      'THE LONG ARC · $firstYear–$lastYear',
                      style: t.monoLabel(size: 11, color: p.tealBright, letterSpacing: 1.8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 110,
                    child: Text(
                      headline,
                      style: t.display(size: 38, color: p.paper, height: 1.04, letterSpacing: -1.4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 180,
                    child: Text(
                      hasMetricArc
                          ? 'Tracked steadily across ${metricPts.length} calendar years.'
                          : 'Every saved year adds depth to your family timeline.',
                      style: t.editorial(size: 22, color: p.paper.withValues(alpha: 0.8)),
                    ),
                  ),
                  const SizedBox(height: 28),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 220,
                    child: SizedBox(
                      height: 214,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _draw,
                        builder: (_, _) => CustomPaint(
                          painter: _ElevationPainter(
                            points: hasMetricArc ? metricPts : arc,
                            useMetric: hasMetricArc,
                            progress: Curves.easeOutCubic.transform(_draw.value),
                            lineColor: p.tealBright,
                            fillColor: p.tealBright.withValues(alpha: 0.22),
                            textColor: p.paper,
                            mutedColor: p.paper.withValues(alpha: 0.56),
                            fontFamily: t.displayFamily,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (r.labsTotalWithRangeCount > 0) ...[
                    const SizedBox(height: 24),
                    EditorialReveal(
                      active: widget.active,
                      delayMs: 320,
                      child: Container(
                        padding: const EdgeInsets.only(top: 14),
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.18))),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'IN-RANGE BALANCE ($lastYear)',
                                      style: t.monoLabel(size: 10, color: p.tealBright, letterSpacing: 1.2),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${r.labsInRangeCount} of ${r.labsTotalWithRangeCount} values inside range',
                                      style: t.editorial(size: 19, color: p.paper.withValues(alpha: 0.86)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Text(
                              '${(r.inRangeFraction * 100).round()}%',
                              style: t.display(size: 36, color: p.tealBright, tabular: true, letterSpacing: -1.4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _ElevationPainter extends CustomPainter {
  _ElevationPainter({
    required this.points,
    required this.useMetric,
    required this.progress,
    required this.lineColor,
    required this.fillColor,
    required this.textColor,
    required this.mutedColor,
    required this.fontFamily,
  });

  final List<ReviewYearPoint> points;
  final bool useMetric;
  final double progress;
  final Color lineColor;
  final Color fillColor;
  final Color textColor;
  final Color mutedColor;
  final String fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final vals = [for (final p in points) useMetric ? p.keyMetricValue! : p.checkIns.toDouble()];
    final lo = vals.reduce(min);
    final hi = vals.reduce(max);
    final span = (hi - lo) == 0 ? 1.0 : hi - lo;

    const topPad = 32.0;
    const botPad = 32.0;
    const sidePad = 14.0;
    final usableW = size.width - sidePad * 2;
    final usableH = size.height - topPad - botPad;

    final coords = <Offset>[
      for (var i = 0; i < points.length; i++)
        Offset(
          sidePad + usableW * i / (points.length - 1),
          topPad + usableH * (1 - (vals[i] - lo) / span),
        ),
    ];

    // Baseline guide
    canvas.drawLine(
      Offset(sidePad, size.height - botPad + 4),
      Offset(size.width - sidePad, size.height - botPad + 4),
      Paint()..color = mutedColor.withValues(alpha: 0.3)..strokeWidth = 1,
    );

    final curve = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (var i = 1; i < coords.length; i++) {
      final midX = (coords[i - 1].dx + coords[i].dx) / 2;
      curve.cubicTo(midX, coords[i - 1].dy, midX, coords[i].dy, coords[i].dx, coords[i].dy);
    }

    for (final metric in curve.computeMetrics()) {
      final sub = metric.extractPath(0, metric.length * progress);
      final fill = Path.from(sub);
      final endPt = metric.getTangentForOffset(metric.length * progress)?.position ?? coords.last;
      fill
        ..lineTo(endPt.dx, size.height - botPad + 4)
        ..lineTo(coords.first.dx, size.height - botPad + 4)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [fillColor, fillColor.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        sub,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // Milestone dots & year/value labels
    for (var i = 0; i < coords.length; i++) {
      final frac = i / max(1, coords.length - 1);
      if (frac > progress + 0.04) continue;
      final pt = coords[i];
      final isEdge = i == 0 || i == coords.length - 1;
      canvas.drawCircle(pt, isEdge ? 8 : 5, Paint()..color = lineColor.withValues(alpha: 0.25));
      canvas.drawCircle(pt, isEdge ? 4.5 : 3.2, Paint()..color = Colors.white);

      final yLabel = TextPainter(
        text: TextSpan(
          text: '${points[i].year}',
          style: TextStyle(fontFamily: fontFamily, fontSize: 10, color: isEdge ? textColor : mutedColor, fontWeight: isEdge ? FontWeight.w700 : FontWeight.w500),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      yLabel.paint(canvas, Offset(pt.dx - yLabel.width / 2, size.height - botPad + 10));

      if (isEdge) {
        final vText = useMetric
            ? (vals[i] == vals[i].roundToDouble() ? vals[i].toInt().toString() : vals[i].toStringAsFixed(1))
            : '${vals[i].round()}';
        final vLabel = TextPainter(
          text: TextSpan(
            text: vText,
            style: TextStyle(fontFamily: fontFamily, fontSize: 13, color: lineColor, fontWeight: FontWeight.w700),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        vLabel.paint(canvas, Offset((pt.dx - vLabel.width / 2).clamp(0, size.width - vLabel.width), pt.dy - 24));
      }
    }
  }

  @override
  bool shouldRepaint(_ElevationPainter old) => old.progress != progress;
}
