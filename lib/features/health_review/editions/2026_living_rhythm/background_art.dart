import 'dart:math' as math;

import 'package:flutter/material.dart';

enum ReviewBackgroundMotif { ribbons, orbits, weave }

/// Decorative linework anchored to a lower corner of the review stage.
class ReviewBackgroundArt extends StatelessWidget {
  const ReviewBackgroundArt({super.key, required this.motif, required this.color});

  final ReviewBackgroundMotif motif;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(child: CustomPaint(painter: _BackgroundPainter(motif, color))),
  );
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter(this.motif, this.color);

  final ReviewBackgroundMotif motif;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    switch (motif) {
      case ReviewBackgroundMotif.ribbons:
        canvas.translate(size.width * 0.7, size.height * 0.8);
        canvas.rotate(-0.34);
        for (var i = 0; i < 15; i++) {
          final y = (i - 7) * scale * 0.028;
          final path = Path()
            ..moveTo(-scale, y + scale * 0.24)
            ..cubicTo(-scale * 0.48, y - scale * 0.39, -scale * 0.12, y + scale * 0.36, scale * 0.65, y - scale * 0.23);
          canvas.drawPath(path, paint);
        }
      case ReviewBackgroundMotif.orbits:
        canvas.translate(size.width * 0.8, size.height * 0.76);
        for (var i = 0; i < 9; i++) {
          canvas.save();
          canvas.rotate(i * math.pi / 9);
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: scale * 0.84, height: scale * 0.34), paint);
          canvas.restore();
        }
      case ReviewBackgroundMotif.weave:
        canvas.translate(size.width * 0.83, size.height * 0.78);
        canvas.rotate(-math.pi / 8);
        for (var i = 0; i < 12; i++) {
          final radius = scale * (0.09 + i * 0.032);
          final bounds = Rect.fromCenter(center: Offset.zero, width: radius * 2, height: radius * 2);
          canvas.drawRRect(RRect.fromRectAndRadius(bounds, Radius.circular(radius * 0.38)), paint);
        }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) => oldDelegate.motif != motif || oldDelegate.color != color;
}
