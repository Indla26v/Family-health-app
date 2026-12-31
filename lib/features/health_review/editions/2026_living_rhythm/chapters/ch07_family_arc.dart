import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../../ui/widgets/motion.dart';
import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';

/// Chapter 07 — Warm Sunrise Sand paper world: non-competitive Family Constellation
/// connecting everyone in the household around one shared year of care.
class Ch07FamilyArc extends StatefulWidget {
  const Ch07FamilyArc({
    super.key,
    required this.review,
    required this.active,
    required this.edition,
  });

  final HealthReview review;
  final bool active;
  final ReviewEdition edition;

  @override
  State<Ch07FamilyArc> createState() => _Ch07FamilyArcState();
}

class _Ch07FamilyArcState extends State<Ch07FamilyArc> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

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
    final members = widget.review.familyContributions;

    return ColoredBox(
      color: p.paperSand,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const GrainTextureOverlay(isLight: true, opacity: 0.035),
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
                      'ONE SHARED TIMELINE',
                      style: t.monoLabel(size: 11, color: p.tealDeep, letterSpacing: 1.8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 100,
                    child: Text(
                      '${members.length} people.\nOne household rhythm.',
                      style: t.display(size: 36, color: p.ink, height: 1.04, letterSpacing: -1.4),
                    ),
                  ),
                  const SizedBox(height: 18),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 180,
                    child: SizedBox(
                      height: 224,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _pulse,
                        builder: (_, _) => CustomPaint(
                          painter: _ConstellationPainter(
                            members: members,
                            t: _pulse.value,
                            ink: p.ink,
                            fontFamily: t.displayFamily,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < members.length && i < 4; i++)
                    EditorialReveal(
                      active: widget.active,
                      delayMs: 260 + i * 60,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: p.ink.withValues(alpha: 0.12))),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: members[i].color),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                members[i].name,
                                style: t.display(size: 15, color: p.ink, letterSpacing: -0.2),
                              ),
                            ),
                            Text(
                              '${members[i].reports} rep · ${members[i].activeDays}d',
                              style: t.monoLabel(size: 11, color: const Color(0xFF475569), letterSpacing: 0.3),
                            ),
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
