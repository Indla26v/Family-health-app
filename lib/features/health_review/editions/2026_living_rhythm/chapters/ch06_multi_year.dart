import 'package:flutter/material.dart';

import '../../../../../ui/widgets/motion.dart';
import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';
import '../background_art.dart';

/// Calendar-aligned history with explicit gaps for missing readings.
class Ch06MultiYear extends StatefulWidget {
  const Ch06MultiYear({super.key, required this.review, required this.metric, required this.active, required this.edition});

  final ReviewMetricSpotlight metric;
  final HealthReview review;
  final bool active;
  final ReviewEdition edition;

  @override
  State<Ch06MultiYear> createState() => _Ch06MultiYearState();
}

class _Ch06MultiYearState extends State<Ch06MultiYear> with SingleTickerProviderStateMixin {
  bool _details = false;
  late final AnimationController _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 1150));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context) || !widget.active) {
      _draw.value = 1;
    } else if (widget.active && _draw.status == AnimationStatus.dismissed) {
      _draw.forward();
    }
  }

  @override
  void didUpdateWidget(Ch06MultiYear old) {
    super.didUpdateWidget(old);
    if (reduceMotion(context) || !widget.active) {
      _draw.value = 1;
      return;
    }
    if (widget.active && !old.active) {
      _draw.forward(from: 0);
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
    const accent = Color(0xFFF2A9FF);
    final count = r.isYearly ? 5 : 6;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    String period(int i) {
      if (r.isYearly) return '${r.year - count + 1 + i}';
      final d = DateTime(r.year, r.month! - count + 1 + i);
      return '${months[d.month - 1]} ${d.year % 100}';
    }

    return ColoredBox(
      color: p.indigoDeep,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ReviewBackgroundArt(motif: ReviewBackgroundMotif.ribbons, color: accent),
          const GrainTextureOverlay(opacity: 0.045),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 94, 22, 70),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.isYearly ? 'FIVE YEARS' : 'SIX MONTHS', style: t.monoLabel(size: 12, color: accent)),
                      EditorialReveal(
                        active: widget.active,
                        delayMs: 45,
                        offsetY: 12,
                        child: Text(r.periodLabel, style: t.editorial(size: 40, color: Colors.white)),
                      ),
                      if (r.through.isNotEmpty) Text('Through ${r.through}', style: t.display(size: 14, color: p.paper)),
                      for (final m in [widget.metric]) ...[
                        const SizedBox(height: 32),
                        EditorialReveal(
                          active: widget.active,
                          delayMs: 120,
                          offsetY: 14,
                          child: Text('${m.label} · ${m.unit}', style: t.display(size: 28, color: Colors.white, letterSpacing: -1)),
                        ),
                        const SizedBox(height: 12),
                        if (m.values.length > 1 && m.points.length > 1)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                            ),
                            child: CustomPaint(
                              size: const Size(double.infinity, 100),
                              painter: _TrendPainter(m, accent, const Color(0xFFB7FA57), _draw),
                            ),
                          ),
                        if (!_details) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 12,
                              children: [
                                for (final i in {m.history.indexWhere((v) => v != '—'), m.history.lastIndexWhere((v) => v != '—')})
                                  if (i >= 0) Text('${period(i)} · ${m.history[i]}', style: t.display(size: 14, color: p.paper)),
                              ],
                            ),
                          ),
                        ] else
                          LayoutBuilder(
                            builder: (context, box) {
                              final columns = box.maxWidth / count < 76 ? 3 : count;
                              return Wrap(
                                runSpacing: 12,
                                children: [
                                  for (var i = 0; i < m.history.length; i++)
                                    SizedBox(
                                      width: box.maxWidth / columns,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(period(i), style: t.monoLabel(size: 11, color: p.paper.withValues(alpha: 0.78))),
                                          const SizedBox(height: 4),
                                          Text(
                                            m.history[i],
                                            style: t.display(size: 15, color: m.history[i] == '—' ? p.inkMuted : accent, tabular: true),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        if (m.values.length == 1) Text(m.dates.split(" → ").last, style: t.display(size: 13, color: p.paper)),
                        const SizedBox(height: 12),
                        Divider(color: p.paper.withValues(alpha: 0.2)),
                      ],
                      if (widget.metric.history.length > 1)
                        TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: accent),
                          onPressed: () => setState(() => _details = !_details),
                          icon: Icon(_details ? Icons.expand_less : Icons.expand_more),
                          label: Text(_details ? 'Show less' : 'Show readings'),
                        ),
                      if (_details && widget.metric.history.contains('—'))
                        Text('—  No reading recorded', style: t.display(size: 13, color: p.paper)),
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

/// Missing calendar buckets break the line. Both BP series share a scale.
class _TrendPainter extends CustomPainter {
  _TrendPainter(this.metric, this.primary, this.secondary, this.reveal) : super(repaint: reveal);
  final Animation<double> reveal;
  final ReviewMetricSpotlight metric;
  final Color primary, secondary;
  @override
  void paint(Canvas canvas, Size size) {
    final readings = [...metric.points, ...metric.secondary].whereType<double>().toList()..sort();
    if (readings.isEmpty) return;
    final low = readings.first;
    final range = readings.last - low;
    void draw(List<double?> data, Color color) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 3;
      final dots = <Offset>[];
      final ridge = Path();
      final fill = Path();
      Offset? last;
      void closeFill() {
        if (last != null) {
          fill.lineTo(last.dx, size.height);
          fill.close();
        }
      }

      for (var i = 0; i < data.length; i++) {
        final value = data[i];
        if (value == null) {
          closeFill();
          last = null;
          continue;
        }
        final point = Offset(
          5 + (size.width - 10) * i / (data.length - 1),
          5 + (size.height - 10) * (range == 0 ? 0.5 : 1 - (value - low) / range),
        );
        if (last case final previous?) {
          final middle = (previous.dx + point.dx) / 2;
          ridge.cubicTo(middle, previous.dy, middle, point.dy, point.dx, point.dy);
          fill.cubicTo(middle, previous.dy, middle, point.dy, point.dx, point.dy);
        } else {
          ridge.moveTo(point.dx, point.dy);
          fill
            ..moveTo(point.dx, size.height)
            ..lineTo(point.dx, point.dy);
        }
        dots.add(point);
        last = point;
      }
      closeFill();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.26), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(ridge, paint..style = PaintingStyle.stroke);
      paint.style = PaintingStyle.fill;
      for (final point in dots) {
        canvas.drawCircle(point, 3.5, paint);
      }
    }

    canvas.save();
    final progress = Curves.easeInOutCubic.transform(reveal.value);
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    draw(metric.points, primary);
    draw(metric.secondary, secondary);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      reveal != old.reveal || metric != old.metric || primary != old.primary || secondary != old.secondary;
}
