import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class LaserBeam extends PositionComponent {
  List<Vector2> path;  // mutable로 변경
  final Color color;
  double progress = 0;
  bool isComplete = false;

  // 실시간 모드: 경로가 업데이트될 수 있음
  bool realtimeMode = false;

  LaserBeam({
    required this.path,
    required this.color,
    this.realtimeMode = false,
  }) : super(priority: 5);

  // 경로 업데이트 (실시간 모드)
  void updatePath(List<Vector2> newPath) {
    path = newPath;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!isComplete) {
      // Slower laser speed for better visibility
      // Normal mode: 1.5 (was 4.0), Realtime mode: 0.6 (was 1.3)
      final speed = realtimeMode ? 0.6 : 1.5;
      progress += dt * speed;
      if (progress >= 1) {
        progress = 1;
        isComplete = true;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (path.length < 2) return;

    final totalLength = _calculateTotalLength();
    final currentLength = totalLength * progress;

    final beamPaint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    double drawnLength = 0;

    for (int i = 0; i < path.length - 1 && drawnLength < currentLength; i++) {
      final start = path[i];
      final end = path[i + 1];
      final segmentLength = (end - start).length;

      Vector2 actualEnd;
      if (drawnLength + segmentLength <= currentLength) {
        actualEnd = end;
      } else {
        final remainingLength = currentLength - drawnLength;
        final t = remainingLength / segmentLength;
        actualEnd = start + (end - start) * t;
      }

      // 글로우 효과
      canvas.drawLine(
        Offset(start.x, start.y),
        Offset(actualEnd.x, actualEnd.y),
        glowPaint,
      );

      // 메인 빔
      canvas.drawLine(
        Offset(start.x, start.y),
        Offset(actualEnd.x, actualEnd.y),
        beamPaint,
      );

      drawnLength += segmentLength;
    }

    // 빔 끝에 밝은 점
    if (progress > 0) {
      final tipPos = _getPositionAtProgress(progress);
      final tipPaint = Paint()
        ..color = Colors.white
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

      canvas.drawCircle(Offset(tipPos.x, tipPos.y), 6, tipPaint);
    }
  }

  double _calculateTotalLength() {
    double total = 0;
    for (int i = 0; i < path.length - 1; i++) {
      total += (path[i + 1] - path[i]).length;
    }
    return total;
  }

  Vector2 _getPositionAtProgress(double p) {
    final totalLength = _calculateTotalLength();
    final targetLength = totalLength * p;

    double drawnLength = 0;
    for (int i = 0; i < path.length - 1; i++) {
      final start = path[i];
      final end = path[i + 1];
      final segmentLength = (end - start).length;

      if (drawnLength + segmentLength >= targetLength) {
        final remainingLength = targetLength - drawnLength;
        final t = remainingLength / segmentLength;
        return start + (end - start) * t;
      }
      drawnLength += segmentLength;
    }
    return path.last;
  }
}
