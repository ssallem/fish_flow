import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../laser_game.dart';

class GameGrid extends PositionComponent {
  final int gridWidth;
  final int gridHeight;

  GameGrid({
    required this.gridWidth,
    required this.gridHeight,
  }) : super(
          size: Vector2(
            gridWidth * GameConstants.cellSize,
            gridHeight * GameConstants.cellSize,
          ),
          position: Vector2(LaserGame.edgePadding, LaserGame.edgePadding),
          priority: -10,
        );

  @override
  void render(Canvas canvas) {
    // 배경
    final bgPaint = Paint()..color = GameConstants.gridBackgroundColor;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), bgPaint);

    // 그리드 라인
    final linePaint = Paint()
      ..color = GameConstants.gridLineColor
      ..strokeWidth = 1;

    for (int x = 0; x <= gridWidth; x++) {
      canvas.drawLine(
        Offset(x * GameConstants.cellSize, 0),
        Offset(x * GameConstants.cellSize, size.y),
        linePaint,
      );
    }

    for (int y = 0; y <= gridHeight; y++) {
      canvas.drawLine(
        Offset(0, y * GameConstants.cellSize),
        Offset(size.x, y * GameConstants.cellSize),
        linePaint,
      );
    }
  }
}
