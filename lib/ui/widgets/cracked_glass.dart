import 'dart:math' as math;

import 'package:flutter/material.dart';

class CrackedGlassOverlay extends StatelessWidget {
  final Widget child;
  const CrackedGlassOverlay({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _CrackPainter(),
            ),
          ),
        )
      ],
    );
  }
}

class _CrackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.18);

    final center = Offset(size.width * 0.45, size.height * 0.35);

    void crack(double angle, double length, int segments) {
      final path = Path()..moveTo(center.dx, center.dy);
      var p = center;
      for (var i = 0; i < segments; i++) {
        final t = (i + 1) / segments;
        final jitter = (math.sin(t * 18) + math.cos(t * 11)) * 2.2;
        final a = angle + (jitter / 180 * math.pi);
        final step = length / segments;
        p = Offset(p.dx + math.cos(a) * step, p.dy + math.sin(a) * step);
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }

    crack(-0.4, size.shortestSide * 0.55, 10);
    crack(0.35, size.shortestSide * 0.58, 11);
    crack(1.15, size.shortestSide * 0.50, 9);
    crack(2.25, size.shortestSide * 0.45, 8);

    final sparkle = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withValues(alpha: 0.07);
    for (int i = 0; i < 14; i++) {
      final r = (i % 3 + 1) * 1.5;
      final dx = (i * 37) % size.width;
      final dy = (i * 53) % size.height;
      canvas.drawCircle(Offset(dx.toDouble(), dy.toDouble()), r, sparkle);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

