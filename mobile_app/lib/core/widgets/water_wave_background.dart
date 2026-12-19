import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Full-screen deep-ocean background (`#06182B` -> `#0B2E4A` -> `#0E4F6E`)
/// with smooth continuous multi-layered sine-wave water ripples.
class WaterWaveBackground extends StatefulWidget {
  final Widget child;

  const WaterWaveBackground({
    super.key,
    required this.child,
  });

  @override
  State<WaterWaveBackground> createState() => _WaterWaveBackgroundState();
}

class _WaterWaveBackgroundState extends State<WaterWaveBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF06182B),
            Color(0xFF0F172A),
            Color(0xFF0369A1),
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _WaterWavePainter(progress: _controller.value),
                size: Size.infinite,
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _WaterWavePainter extends CustomPainter {
  final double progress;

  const _WaterWavePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final twoPi = math.pi * 2;

    // Smooth deep-ocean layered sine-wave ripples only
    _drawWave(
      canvas: canvas,
      size: size,
      baseHeightRatio: 0.62,
      amplitude: 24,
      cycles: 1.35,
      phaseShift: progress * twoPi,
      color: const Color(0xFF38BDF8).withValues(alpha: 0.14),
    );
    _drawWave(
      canvas: canvas,
      size: size,
      baseHeightRatio: 0.73,
      amplitude: 28,
      cycles: 1.75,
      phaseShift: -progress * twoPi + 1.3,
      color: const Color(0xFF0EA5E9).withValues(alpha: 0.16),
    );
    _drawWave(
      canvas: canvas,
      size: size,
      baseHeightRatio: 0.84,
      amplitude: 20,
      cycles: 2.15,
      phaseShift: progress * twoPi * 2 + 2.5,
      color: Colors.white.withValues(alpha: 0.12),
    );
  }

  void _drawWave({
    required Canvas canvas,
    required Size size,
    required double baseHeightRatio,
    required double amplitude,
    required double cycles,
    required double phaseShift,
    required Color color,
  }) {
    final w = size.width;
    final h = size.height;
    final baseY = h * baseHeightRatio;
    final path = Path()..moveTo(0, h);
    const step = 12.0;

    for (double x = 0; x <= w + step; x += step) {
      final clampedX = x.clamp(0.0, w);
      final theta = (clampedX / (w == 0 ? 1 : w)) * math.pi * 2 * cycles;
      final y = baseY + math.sin(theta + phaseShift) * amplitude;
      path.lineTo(clampedX, y);
    }

    path
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _WaterWavePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
