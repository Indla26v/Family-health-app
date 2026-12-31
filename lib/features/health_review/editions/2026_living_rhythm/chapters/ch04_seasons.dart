import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../ui/widgets/motion.dart';
import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';
import '../background_art.dart';

/// Chapter 04 — Mist Paper world: Swiss-editorial "Four Seasons of Care" +
/// interactive scrubbable rhythm bars showing exact reports + vitals per period.
class Ch04Seasons extends StatefulWidget {
  const Ch04Seasons({
    super.key,
    required this.review,
    required this.active,
    required this.edition,
  });

  final HealthReview review;
  final bool active;
  final ReviewEdition edition;

  @override
  State<Ch04Seasons> createState() => _Ch04SeasonsState();
}

class _Ch04SeasonsState extends State<Ch04Seasons> with SingleTickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  int? _selected;

  @override
  void initState() {
    super.initState();
    _pickPeak();
  }

  void _pickPeak() {
    final pts = widget.review.rhythm;
    if (pts.isEmpty) return;
    var bestIdx = 0;
    for (var i = 1; i < pts.length; i++) {
      if (pts[i].count >= pts[bestIdx].count) bestIdx = i;
    }
    _selected = bestIdx;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _grow.value = 1;
    } else if (widget.active && _grow.status == AnimationStatus.dismissed) {
      _grow.forward();
    }
  }

  @override
  void didUpdateWidget(Ch04Seasons old) {
    super.didUpdateWidget(old);
    if (old.review.id != widget.review.id) _pickPeak();
    if (reduceMotion(context)) {
      _grow.value = 1;
      return;
    }
    if (widget.active && !old.active) {
      _grow.forward(from: 0);
    } else if (!widget.active && old.active) {
      _grow.value = 0;
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  void _selectIndex(int i) {
    if (_selected == i) return;
    HapticFeedback.selectionClick();
    setState(() => _selected = i);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.edition.palette;
    final t = widget.edition.typography;
    final r = widget.review;
    final pts = r.rhythm;
    final selIdx = (_selected ?? 0).clamp(0, max(0, pts.length - 1)).toInt();
    final selPt = pts.isEmpty ? null : pts[selIdx];
    final maxCount = pts.isEmpty ? 1 : max(1, pts.map((e) => e.count).reduce(max));

    return ColoredBox(
      color: p.paperMist,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ReviewBackgroundArt(motif: ReviewBackgroundMotif.ribbons, color: p.indigoDeep),
          const GrainTextureOverlay(isLight: true, opacity: 0.03),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 86, 24, 72),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 30,
                    child: Text(
                      r.isYearly ? 'FOUR SEASONS OF CARE' : 'WEEKLY CADENCE',
                      style: t.monoLabel(size: 11, color: p.indigoDeep, letterSpacing: 1.7),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (selPt != null)
                    EditorialReveal(
                      active: widget.active,
                      delayMs: 100,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selPt.detail.isNotEmpty ? selPt.detail : selPt.label,
                                  style: t.display(size: 38, color: p.ink, letterSpacing: -1.4, height: 1.0),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${selPt.reports} report${selPt.reports == 1 ? '' : 's'}  ·  ${selPt.vitals} reading${selPt.vitals == 1 ? '' : 's'}',
                                  style: t.editorial(size: 21, color: const Color(0xFF475569)),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${selPt.count}',
                            style: t.display(size: 48, color: p.tealDeep, tabular: true, letterSpacing: -2.0),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 22),
                  // Scrubbable editorial bar chart
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 180,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 186,
                          child: AnimatedBuilder(
                            animation: _grow,
                            builder: (_, _) => Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (var i = 0; i < pts.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 4),
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => _selectIndex(i),
                                      child: _buildBar(i, pts[i], maxCount, i == selIdx, p, t),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap any bar to inspect',
                          style: t.monoLabel(size: 10, color: const Color(0xFF64748B), letterSpacing: 0.8),
                        ),
                      ],
                    ),
                  ),
                  if (r.seasons.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    EditorialReveal(
                      active: widget.active,
                      delayMs: 280,
                      child: Builder(builder: (_) {
                        final peakSeason = r.seasons.map((s) => s.count).reduce(max);
                        return Container(
                          padding: const EdgeInsets.only(top: 14),
                          decoration: BoxDecoration(
                            border: Border(top: BorderSide(color: p.ink.withValues(alpha: 0.14))),
                          ),
                          child: Row(
                            children: [
                              for (var i = 0; i < r.seasons.length; i++)
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(right: i < r.seasons.length - 1 ? 8 : 0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          r.seasons[i].span,
                                          style: t.monoLabel(
                                            size: 9,
                                            color: r.seasons[i].count == peakSeason && peakSeason > 0
                                                ? p.tealDeep
                                                : const Color(0xFF64748B),
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${r.seasons[i].count}',
                                          style: t.display(
                                            size: 20,
                                            color: r.seasons[i].count == peakSeason && peakSeason > 0
                                                ? p.tealDeep
                                                : p.ink,
                                            tabular: true,
                                            letterSpacing: -0.6,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      }),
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

  Widget _buildBar(
    int i,
    ReviewSeriesPoint pt,
    int maxCount,
    bool selected,
    ReviewEditionPalette p,
    ReviewTypography t,
  ) {
    final start = (i * 0.04).clamp(0.0, 0.45);
    final local = Curves.easeOutCubic.transform(((_grow.value - start) / (1 - start)).clamp(0.0, 1.0));
    final maxBar = 148.0;
    final ratio = maxCount == 0 ? 0.0 : pt.count / maxCount;
    final barH = (max(8.0, ratio * maxBar) * local).clamp(8.0, maxBar);
    final shortLabel = widget.review.rhythm.length > 8 ? pt.label.substring(0, 1) : pt.label;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: barH,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: selected
                ? p.tealDeep
                : pt.count > 0
                    ? p.indigoDeep.withValues(alpha: 0.34)
                    : p.ink.withValues(alpha: 0.09),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          shortLabel,
          style: t.monoLabel(
            size: 10,
            color: selected ? p.tealDeep : const Color(0xFF64748B),
            weight: selected ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}
