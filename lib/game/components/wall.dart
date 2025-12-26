import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../laser_game.dart';

class Wall extends PositionComponent {
  final int gridX;
  final int gridY;

  Wall({
    required this.gridX,
    required this.gridY,
  }) : super(
          size: Vector2.all(GameConstants.cellSize - 2),
          priority: 5,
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
    final paint = Paint()..color = GameConstants.wallColor;

    // 벽 본체
    final rect = Rect.fromCenter(
      center: Offset(size.x / 2, size.y / 2),
      width: size.x * 0.9,
      height: size.y * 0.9,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      paint,
    );

    // 하이라이트
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.x * 0.1, size.y * 0.1, size.x * 0.35, size.y * 0.2),
        const Radius.circular(2),
      ),
      highlightPaint,
    );

    // 그림자
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.x * 0.15, size.y * 0.7, size.x * 0.7, size.y * 0.15),
        const Radius.circular(2),
      ),
      shadowPaint,
    );
  }
}
