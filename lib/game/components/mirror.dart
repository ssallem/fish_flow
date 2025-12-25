import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../laser_game.dart';

class Mirror extends PositionComponent with TapCallbacks, HasGameReference<LaserGame> {
  final int gridX;
  final int gridY;
  MirrorType type;
  final bool rotatable;
  double rotationAngle = 0;

  Mirror({
    required this.gridX,
    required this.gridY,
    required this.type,
    this.rotatable = true,
  }) : super(
          size: Vector2.all(GameConstants.cellSize - 4),
          priority: 8,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    position = Vector2(
      gridX * GameConstants.cellSize + GameConstants.cellSize / 2,
      gridY * GameConstants.cellSize + GameConstants.cellSize / 2,
    );
    anchor = Anchor.center;
    rotationAngle = type == MirrorType.forward ? -math.pi / 4 : math.pi / 4;
  }

  @override
  void render(Canvas canvas) {
    final centerX = size.x / 2;
    final centerY = size.y / 2;

    // 거울 배경 (회전 가능하면 파란색, 아니면 회색)
    if (rotatable) {
      final bgPaint = Paint()
        ..color = const Color(0xFF2196F3).withValues(alpha: 0.2);
      canvas.drawCircle(Offset(centerX, centerY), size.x * 0.4, bgPaint);
    }

    canvas.save();
    canvas.translate(centerX, centerY);
    canvas.rotate(rotationAngle);

    // 거울 본체
    final mirrorPaint = Paint()
      ..color = rotatable ? const Color(0xFF64B5F6) : const Color(0xFF9E9E9E)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(-size.x * 0.3, 0),
      Offset(size.x * 0.3, 0),
      mirrorPaint,
    );

    // 거울 광택 효과
    final shinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(-size.x * 0.2, -2),
      Offset(size.x * 0.2, -2),
      shinePaint,
    );

    canvas.restore();

    // 회전 가능 표시
    if (rotatable) {
      final indicatorPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;

      canvas.drawArc(
        Rect.fromCircle(center: Offset(centerX, centerY), radius: size.x * 0.35),
        0,
        math.pi * 1.5,
        false,
        indicatorPaint,
      );

      // 회전 화살표
      final arrowPaint = Paint()..color = Colors.white.withValues(alpha: 0.5);
      final arrowPath = Path()
        ..moveTo(centerX + size.x * 0.35, centerY - 3)
        ..lineTo(centerX + size.x * 0.35 + 5, centerY)
        ..lineTo(centerX + size.x * 0.35, centerY + 3)
        ..close();
      canvas.drawPath(arrowPath, arrowPaint);
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (rotatable && !game.isProcessing) {
      rotate();
    }
  }

  void rotate() {
    type = type.rotated;
    rotationAngle = type == MirrorType.forward ? -math.pi / 4 : math.pi / 4;
  }

  Direction reflect(Direction incoming) {
    return type.reflect(incoming);
  }
}
