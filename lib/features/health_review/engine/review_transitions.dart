import 'dart:math';

import 'package:flutter/material.dart';

import '../../../ui/widgets/motion.dart';
import '../edition_contract.dart';

/// Tactile micro-grain overlay so large flat color fields feel printed/editorial
/// instead of sterile digital gradients.
class GrainTextureOverlay extends StatelessWidget {
  const GrainTextureOverlay({super.key, this.opacity = 0.045, this.isLight = false});
  final double opacity;
  final bool isLight;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _GrainPainter(opacity: opacity, isLight: isLight),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter({required this.opacity, required this.isLight});
  final double opacity;
  final bool isLight;

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(2026);
    final paint = Paint()
      ..color = (isLight ? Colors.black : Colors.white).withValues(alpha: opacity)
      ..strokeWidth = 1.0;
    final count = ((size.width * size.height) / 520).clamp(180, 900).toInt();
    for (var i = 0; i < count; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      canvas.drawCircle(Offset(x, y), rng.nextDouble() < 0.7 ? 0.65 : 1.05, paint);
    }
  }

  @override
  bool shouldRepaint(_GrainPainter old) => old.opacity != opacity || old.isLight != isLight;
}

/// Applies the edition chapter's bespoke transition grammar during entry/exit.
class ChapterTransitionWrapper extends StatelessWidget {
  const ChapterTransitionWrapper({
    super.key,
    required this.kind,
    required this.progress,
    required this.child,
    required this.worldColor,
  });

  final ReviewTransitionKind kind;

  /// `0.0` = entering/hidden, `1.0` = fully visible.
  final double progress;
  final Widget child;
  final Color worldColor;

  @override
  Widget build(BuildContext context) {
    // Keep the wrapper mounted at completion so the page retains its animation state.
    final t = reduceMotion(context) ? 1.0 : Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    return switch (kind) {
      ReviewTransitionKind.irisExpand => ClipOval(
          clipper: _IrisClipper(t),
          child: Transform.scale(scale: 1.06 - 0.06 * t, child: child),
        ),
      ReviewTransitionKind.verticalCurtain => ClipRect(
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: t.clamp(0.01, 1.0),
            child: child,
          ),
        ),
      ReviewTransitionKind.chromaticWipe => ClipPath(
          clipper: _DiagonalWipeClipper(t),
          child: Opacity(opacity: (0.4 + 0.6 * t).clamp(0.0, 1.0), child: child),
        ),
      ReviewTransitionKind.parallaxSlide => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset((1 - t) * 44, 0), child: child),
        ),
      ReviewTransitionKind.depthScale => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.92 + 0.08 * t, child: child),
        ),
    };
  }
}

class _IrisClipper extends CustomClipper<Rect> {
  _IrisClipper(this.t);
  final double t;
  @override
  Rect getClip(Size size) {
    final maxR = sqrt(size.width * size.width + size.height * size.height) * 0.62;
    final r = max(24.0, maxR * t);
    return Rect.fromCircle(center: size.center(Offset.zero), radius: r);
  }

  @override
  bool shouldReclip(_IrisClipper old) => old.t != t;
}

class _DiagonalWipeClipper extends CustomClipper<Path> {
  _DiagonalWipeClipper(this.t);
  final double t;
  @override
  Path getClip(Size size) {
    final slant = size.width * 0.18;
    final edge = (size.width + slant) * t;
    return Path()
      ..moveTo(0, 0)
      ..lineTo(edge, 0)
      ..lineTo(edge - slant, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_DiagonalWipeClipper old) => old.t != t;
}

/// Mask-clipped editorial rise entrance (crisp magazine motion, zero sloppy bounce).
class EditorialReveal extends StatefulWidget {
  const EditorialReveal({
    super.key,
    required this.active,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 520,
    this.offsetY = 26,
  });

  final bool active;
  final Widget child;
  final int delayMs;
  final int durationMs;
  final double offsetY;

  @override
  State<EditorialReveal> createState() => _EditorialRevealState();
}

class _EditorialRevealState extends State<EditorialReveal> with SingleTickerProviderStateMixin {
  late final int _total = widget.delayMs + widget.durationMs;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _total),
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(widget.delayMs / _total, 1.0, curve: Curves.easeOutCubic),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = 1;
    } else if (widget.active && _c.status == AnimationStatus.dismissed) {
      _c.forward();
    }
  }

  @override
  void didUpdateWidget(EditorialReveal old) {
    super.didUpdateWidget(old);
    if (reduceMotion(context)) {
      _c.value = 1;
      return;
    }
    if (widget.active && !old.active) {
      _c.forward(from: 0);
    } else if (!widget.active && old.active) {
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: _t.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - _t.value) * widget.offsetY),
          child: child,
        ),
      ),
    );
  }
}

/// Split-flap / vertical odometer roll for giant kinetic integers.
class OdometerNumber extends StatefulWidget {
  const OdometerNumber({
    super.key,
    required this.value,
    required this.active,
    required this.style,
    this.durationMs = 950,
    this.suffix = '',
  });

  final int value;
  final bool active;
  final TextStyle style;
  final int durationMs;
  final String suffix;

  @override
  State<OdometerNumber> createState() => _OdometerNumberState();
}

class _OdometerNumberState extends State<OdometerNumber> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.durationMs),
  );
  late final Animation<double> _ease = CurvedAnimation(parent: _c, curve: Curves.easeOutQuart);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = 1;
    } else if (widget.active && _c.status == AnimationStatus.dismissed) {
      _c.forward();
    }
  }

  @override
  void didUpdateWidget(OdometerNumber old) {
    super.didUpdateWidget(old);
    if (reduceMotion(context)) {
      _c.value = 1;
      return;
    }
    if (widget.active && !old.active) {
      _c.forward(from: 0);
    } else if (!widget.active && old.active) {
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final digits = widget.value.abs().toString().split('');
    final lineHeight = (widget.style.fontSize ?? 72) * (widget.style.height ?? 1.0);
    return AnimatedBuilder(
      animation: _ease,
      builder: (_, _) {
        final v = _ease.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            if (widget.value < 0) Text('-', style: widget.style),
            for (var i = 0; i < digits.length; i++) _buildDigitReel(int.parse(digits[i]), i, digits.length, v, lineHeight),
            if (widget.suffix.isNotEmpty) Text(widget.suffix, style: widget.style),
          ],
        );
      },
    );
  }

  Widget _buildDigitReel(int target, int idx, int len, double progress, double lineHeight) {
    // Stagger each column slightly so digits land left-to-right like an airport board.
    final start = (idx / max(1, len)) * 0.25;
    final local = ((progress - start) / (1 - start)).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(local);
    final display = ((target + 10) * eased) % 10;
    final whole = display.floor();
    final frac = display - whole;
    if (local >= 0.999) {
      return Text('$target', style: widget.style);
    }
    return ClipRect(
      child: SizedBox(
        height: lineHeight,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: Offset(0, -frac * lineHeight),
              child: Text('$whole', style: widget.style),
            ),
            Transform.translate(
              offset: Offset(0, (1 - frac) * lineHeight),
              child: Text('${(whole + 1) % 10}', style: widget.style),
            ),
          ],
        ),
      ),
    );
  }
}
