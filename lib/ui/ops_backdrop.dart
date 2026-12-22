import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

class OpsBackdrop extends StatelessWidget {
  final Widget child;
  const OpsBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: CustomPaint(painter: _GridGlowPainter()),
        ),
        child,
      ],
    );
  }
}

class _GridGlowPainter extends CustomPainter {
  const _GridGlowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Deep ambient gradient base
    final bgRect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF070C11), Color(0xFF0A1219), Color(0xFF080D12)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // Emerald top-left ambient orb
    canvas.drawCircle(
      Offset(size.width * 0.14, size.height * 0.06),
      size.width * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: [OpsColors.emerald.withValues(alpha: 0.12), Colors.transparent],
        ).createShader(Rect.fromCircle(
          center: Offset(size.width * 0.14, size.height * 0.06),
          radius: size.width * 0.55,
        )),
    );

    // Cyan/violet subtle orb right
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.24),
      size.width * 0.45,
      Paint()
        ..shader = RadialGradient(
          colors: [OpsColors.cyan.withValues(alpha: 0.09), Colors.transparent],
        ).createShader(Rect.fromCircle(
          center: Offset(size.width * 0.9, size.height * 0.24),
          radius: size.width * 0.45,
        )),
    );

    // Subtle dot matrix
    final dotPaint = Paint()..color = const Color(0xFF233244).withValues(alpha: 0.35);
    const step = 28.0;
    for (double x = 14; x < size.width; x += step) {
      for (double y = 14; y < size.height * 0.65; y += step) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GridGlowPainter oldDelegate) => false;
}

class OpsProgressRing extends StatelessWidget {
  final double progress;
  final String centerText;
  final String subText;
  final Color color;
  final double size;

  const OpsProgressRing({
    super.key,
    required this.progress,
    required this.centerText,
    required this.subText,
    this.color = OpsColors.emerald,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(progress: progress.clamp(0.0, 1.0), color: color),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                centerText,
                style: monoStyle.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: OpsColors.textPrimary),
              ),
              Text(
                subText,
                style: const TextStyle(fontSize: 8.8, color: OpsColors.textMuted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 10) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = OpsColors.surfaceElevated
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );

    if (progress > 0) {
      final sweep = math.pi * 2 * progress;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..shader = SweepGradient(
            startAngle: -math.pi / 2,
            endAngle: math.pi * 1.5,
            colors: [color, OpsColors.cyan, color],
          ).createShader(Rect.fromCircle(center: center, radius: radius))
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 7,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
