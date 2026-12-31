import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../../ui/widgets/motion.dart';
import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';
import '../background_art.dart';

/// Chapter 07 — Warm Sunrise Sand paper world: non-competitive Family Constellation
/// connecting everyone in the household around one shared year of care.
class Ch07FamilyArc extends StatefulWidget {
  const Ch07FamilyArc({super.key, required this.review, required this.member, required this.active, required this.edition});

  final ReviewMemberArc? member;
  final HealthReview review;
  final bool active;
  final ReviewEdition edition;

  @override
  State<Ch07FamilyArc> createState() => _Ch07FamilyArcState();
}

class _Ch07FamilyArcState extends State<Ch07FamilyArc> with SingleTickerProviderStateMixin {
  bool _details = false;
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 9));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _pulse.stop();
      _pulse.value = 0.2;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.edition.palette;
    final t = widget.edition.typography;
    final member = widget.member;
    final members = widget.review.familyContributions;

    return ColoredBox(
      color: p.paperSand,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ReviewBackgroundArt(motif: ReviewBackgroundMotif.orbits, color: p.tealDeep),
          const GrainTextureOverlay(isLight: true, opacity: 0.035),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 90, 26, 72),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    EditorialReveal(
                      active: widget.active,
                      delayMs: 30,
                      child: Text('FAMILY HIGHLIGHTS', style: t.monoLabel(size: 11, color: p.tealDeep, letterSpacing: 1.8)),
                    ),
                    const SizedBox(height: 10),
                    EditorialReveal(
                      active: widget.active,
                      delayMs: 100,
                      child: Text(
                        member?.name ?? (_details ? widget.review.householdSummary : widget.review.householdSummary.split('\n').first),
                        style: t.display(size: member == null ? 28 : 48, color: p.ink, height: 1.05, letterSpacing: -1.4),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (member == null)
                      EditorialReveal(
                        active: widget.active,
                        delayMs: 180,
                        child: SizedBox(
                          height: 148,
                          width: double.infinity,
                          child: AnimatedBuilder(
                            animation: _pulse,
                            builder: (_, _) => CustomPaint(
                              painter: _ConstellationPainter(members: members, t: _pulse.value, ink: p.ink, fontFamily: t.displayFamily),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    if (member != null)
                      EditorialReveal(
                        active: widget.active,
                        delayMs: 200,
                        offsetY: 14,
                        child: Text(
                          _details || member.shortChange.isEmpty ? member.summary : member.shortChange,
                          style: t.display(size: 28, color: p.tealDeep, height: 1.2),
                        ),
                      ),
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: p.tealDeep),
                      onPressed: () => setState(() => _details = !_details),
                      icon: Icon(_details ? Icons.expand_less : Icons.expand_more),
                      label: Text(_details ? 'Show less' : 'Show details'),
                    ),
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

class _ConstellationPainter extends CustomPainter {
  _ConstellationPainter({required this.members, required this.t, required this.ink, required this.fontFamily});
  final List<ReviewMemberArc> members;
  final double t;
  final Color ink;
  final String fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final orbit = min(size.width, size.height) * 0.34;

    canvas.drawCircle(
      center,
      orbit,
      Paint()
        ..color = ink.withValues(alpha: 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final pts = <Offset>[];
    for (var i = 0; i < members.length; i++) {
      final a = -pi / 2 + i * (pi * 2 / members.length) + sin(t * pi) * 0.12;
      pts.add(Offset(center.dx + orbit * cos(a), center.dy + orbit * sin(a)));
    }

    // Gentle connecting constellation chords
    for (var i = 0; i < pts.length; i++) {
      for (var j = i + 1; j < pts.length; j++) {
        canvas.drawLine(
          pts[i],
          pts[j],
          Paint()
            ..color = ink.withValues(alpha: 0.11)
            ..strokeWidth = 1.0,
        );
      }
    }

    // Central shared heart dot
    canvas.drawCircle(center, 14 + sin(t * pi * 2) * 2, Paint()..color = const Color(0xFF0F766E).withValues(alpha: 0.14));
    canvas.drawCircle(center, 5, Paint()..color = const Color(0xFF0F766E));

    final maxDays = max(1, members.map((e) => e.activeDays).fold(1, max));
    for (var i = 0; i < members.length; i++) {
      final m = members[i];
      final nodeR = 16.0 + (m.activeDays / maxDays) * 14.0;
      canvas.drawCircle(pts[i], nodeR + 6, Paint()..color = m.color.withValues(alpha: 0.14));
      canvas.drawCircle(pts[i], nodeR, Paint()..color = m.color);

      final tp = TextPainter(
        text: TextSpan(
          text: m.initial,
          style: TextStyle(fontFamily: fontFamily, fontSize: nodeR * 0.72, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pts[i].dx - tp.width / 2, pts[i].dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_ConstellationPainter old) => old.t != t;
}
