import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// A themed background widget with animated laser patterns for Laser Escape game
class LaserBackground extends StatefulWidget {
  final Widget child;
  final bool animated;
  final double intensity;

  const LaserBackground({
    super.key,
    required this.child,
    this.animated = true,
    this.intensity = 1.0,
  });

  @override
  State<LaserBackground> createState() => _LaserBackgroundState();
}

class _LaserBackgroundState extends State<LaserBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    );
    if (widget.animated) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Base gradient
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0A0E14),
                Color(0xFF0D1117),
                Color(0xFF161B22),
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
        ),

        // Grid pattern
        CustomPaint(
          size: MediaQuery.of(context).size,
          painter: _GridPatternPainter(
            intensity: widget.intensity,
          ),
        ),

        // Animated laser beams
        if (widget.animated)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                size: MediaQuery.of(context).size,
                painter: _LaserBeamsPainter(
                  progress: _controller.value,
                  intensity: widget.intensity,
                ),
              );
            },
          ),

        // Floating particles
        if (widget.animated)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                size: MediaQuery.of(context).size,
                painter: _ParticlesPainter(
                  progress: _controller.value,
                  intensity: widget.intensity,
                ),
              );
            },
          ),

        // Corner glow effects
        Positioned(
          top: -100,
          right: -100,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  GameConstants.blueLaserColor.withValues(alpha: 0.08 * widget.intensity),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -150,
          left: -150,
          child: Container(
            width: 400,
            height: 400,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  GameConstants.purpleLaserColor.withValues(alpha: 0.06 * widget.intensity),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Vignette overlay
        Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.2,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.3),
              ],
            ),
          ),
        ),

        // Child content
        widget.child,
      ],
    );
  }
}

/// Draws a subtle grid pattern
class _GridPatternPainter extends CustomPainter {
  final double intensity;

  _GridPatternPainter({required this.intensity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1E2530).withValues(alpha: intensity)
      ..strokeWidth = 0.5;

    const spacing = 40.0;

    // Vertical lines
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // Horizontal lines
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    // Draw brighter lines at intersections
    final accentPaint = Paint()
      ..color = const Color(0xFF2A3441).withValues(alpha: intensity)
      ..strokeWidth = 1.0;

    for (double x = 0; x < size.width; x += spacing * 4) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), accentPaint);
    }

    for (double y = 0; y < size.height; y += spacing * 4) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), accentPaint);
    }
  }

  @override
  bool shouldRepaint(_GridPatternPainter oldDelegate) => false;
}

/// Draws animated laser beams crossing the screen
class _LaserBeamsPainter extends CustomPainter {
  final double progress;
  final double intensity;

  static const List<_LaserBeamConfig> _beams = [
    _LaserBeamConfig(
      startX: 0.0,
      startY: 0.2,
      angle: 0.3,
      color: GameConstants.redLaserColor,
      speed: 1.0,
      width: 2.0,
    ),
    _LaserBeamConfig(
      startX: 1.0,
      startY: 0.4,
      angle: 2.8,
      color: GameConstants.blueLaserColor,
      speed: 0.7,
      width: 1.5,
    ),
    _LaserBeamConfig(
      startX: 0.5,
      startY: 0.0,
      angle: 1.2,
      color: GameConstants.greenLaserColor,
      speed: 0.9,
      width: 1.0,
    ),
    _LaserBeamConfig(
      startX: 0.0,
      startY: 0.8,
      angle: 0.5,
      color: GameConstants.purpleLaserColor,
      speed: 1.2,
      width: 1.5,
    ),
  ];

  _LaserBeamsPainter({
    required this.progress,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final beam in _beams) {
      final beamProgress = (progress * beam.speed) % 1.0;

      // Calculate beam visibility (fade in/out)
      final fadeProgress = beamProgress < 0.1
          ? beamProgress / 0.1
          : beamProgress > 0.9
              ? (1.0 - beamProgress) / 0.1
              : 1.0;

      final alpha = 0.15 * intensity * fadeProgress;
      if (alpha <= 0) continue;

      final startX = beam.startX * size.width;
      final startY = beam.startY * size.height;
      final length = size.width * 1.5;

      final endX = startX + math.cos(beam.angle) * length;
      final endY = startY + math.sin(beam.angle) * length;

      // Glow
      final glowPaint = Paint()
        ..color = beam.color.withValues(alpha: alpha * 0.5)
        ..strokeWidth = beam.width * 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), glowPaint);

      // Core
      final corePaint = Paint()
        ..color = beam.color.withValues(alpha: alpha)
        ..strokeWidth = beam.width
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), corePaint);
    }
  }

  @override
  bool shouldRepaint(_LaserBeamsPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _LaserBeamConfig {
  final double startX;
  final double startY;
  final double angle;
  final Color color;
  final double speed;
  final double width;

  const _LaserBeamConfig({
    required this.startX,
    required this.startY,
    required this.angle,
    required this.color,
    required this.speed,
    required this.width,
  });
}

/// Draws floating particles
class _ParticlesPainter extends CustomPainter {
  final double progress;
  final double intensity;

  static const int _particleCount = 30;
  static const List<Color> _colors = [
    GameConstants.redLaserColor,
    GameConstants.blueLaserColor,
    GameConstants.greenLaserColor,
    GameConstants.yellowLaserColor,
    GameConstants.purpleLaserColor,
  ];

  _ParticlesPainter({
    required this.progress,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42); // Fixed seed for consistent particles

    for (int i = 0; i < _particleCount; i++) {
      final baseX = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;
      final speed = 0.3 + random.nextDouble() * 0.7;
      final particleSize = 1.0 + random.nextDouble() * 2.0;
      final color = _colors[i % _colors.length];

      // Floating motion
      final offsetX = math.sin((progress * speed + i * 0.5) * math.pi * 2) * 20;
      final offsetY = math.cos((progress * speed * 1.3 + i * 0.3) * math.pi * 2) * 15;

      final x = baseX + offsetX;
      final y = baseY + offsetY;

      // Pulsing alpha
      final pulseAlpha = 0.3 + math.sin((progress * 2 + i * 0.2) * math.pi * 2) * 0.2;
      final alpha = pulseAlpha * intensity;

      final paint = Paint()
        ..color = color.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

      canvas.drawCircle(Offset(x, y), particleSize, paint);

      // Glow effect for some particles
      if (i % 3 == 0) {
        final glowPaint = Paint()
          ..color = color.withValues(alpha: alpha * 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

        canvas.drawCircle(Offset(x, y), particleSize * 3, glowPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_ParticlesPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
