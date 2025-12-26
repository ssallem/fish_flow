import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../laser_game.dart';

class Target extends PositionComponent {
  final int gridX;
  final int gridY;
  final LaserColor? requiredColor;
  bool isHit = false;
  double pulseTime = 0;

  Target({
    required this.gridX,
    required this.gridY,
    this.requiredColor,
  }) : super(
          size: Vector2.all(GameConstants.cellSize - 4),
          priority: 3,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    position = Vector2(
      gridX * GameConstants.cellSize + GameConstants.cellSize / 2 + LaserGame.edgePadding,
      gridY * GameConstants.cellSize + GameConstants.cellSize / 2 + LaserGame.edgePadding,
    );
    anchor = Anchor.center;
  }

  @override
  void update(double dt) {
    super.update(dt);
    pulseTime += dt;
  }

  @override
  void render(Canvas canvas) {
    final centerX = size.x / 2;
    final centerY = size.y / 2;
    final pulseScale = 1 + math.sin(pulseTime * 3) * 0.05;

    final baseColor = requiredColor?.color ?? GameConstants.targetColor;

    // 외부 링
    final outerPaint = Paint()
      ..color = isHit
          ? baseColor
          : baseColor.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawCircle(
      Offset(centerX, centerY),
      size.x * 0.4 * pulseScale,
      outerPaint,
    );

    // 내부 링
    final innerPaint = Paint()
      ..color = isHit
          ? baseColor
          : baseColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(
      Offset(centerX, centerY),
      size.x * 0.25 * pulseScale,
      innerPaint,
    );

    // 중앙 점
    final centerPaint = Paint()
      ..color = isHit ? baseColor : baseColor.withValues(alpha: 0.8);

    canvas.drawCircle(
      Offset(centerX, centerY),
      size.x * 0.1,
      centerPaint,
    );

    // 히트 효과
    if (isHit) {
      final glowPaint = Paint()
        ..color = baseColor.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

      canvas.drawCircle(
        Offset(centerX, centerY),
        size.x * 0.45,
        glowPaint,
      );
    }
  }

  void hit() {
    isHit = true;
  }

  void reset() {
    isHit = false;
  }
}
