import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../laser_game.dart';

class Laser extends PositionComponent with TapCallbacks, HasGameReference<LaserGame> {
  final int gridX;
  final int gridY;
  final Direction direction;
  final LaserColor laserColor;
  bool hasFired = false;
  bool isActive = false;

  Laser({
    required this.gridX,
    required this.gridY,
    required this.direction,
    this.laserColor = LaserColor.red,
  }) : super(
          size: Vector2.all(GameConstants.cellSize - 4),
          priority: 10,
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
  void render(Canvas canvas) {
    final centerX = size.x / 2;
    final centerY = size.y / 2;

    // 발사기 본체 (원)
    final bodyPaint = Paint()
      ..color = hasFired
          ? laserColor.color.withValues(alpha: 0.5)
          : laserColor.color;

    canvas.drawCircle(
      Offset(centerX, centerY),
      size.x * 0.35,
      bodyPaint,
    );

    // 외곽선
    final outlinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(
      Offset(centerX, centerY),
      size.x * 0.35,
      outlinePaint,
    );

    // 방향 표시 (삼각형)
    canvas.save();
    canvas.translate(centerX, centerY);
    canvas.rotate(direction.angle);

    final arrowPaint = Paint()..color = Colors.white;
    final arrowPath = Path()
      ..moveTo(size.x * 0.25, 0)
      ..lineTo(size.x * 0.05, -size.y * 0.12)
      ..lineTo(size.x * 0.05, size.y * 0.12)
      ..close();

    canvas.drawPath(arrowPath, arrowPaint);
    canvas.restore();

    // 활성화 효과 (글로우)
    if (isActive) {
      final glowPaint = Paint()
        ..color = laserColor.color.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawCircle(
        Offset(centerX, centerY),
        size.x * 0.45,
        glowPaint,
      );
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!hasFired && !game.isProcessing) {
      game.fireLaser(this);
    }
  }

  void reset() {
    hasFired = false;
    isActive = false;
  }
}
