import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../models/level.dart';
import '../utils/constants.dart';
import 'components/laser.dart';
import 'components/laser_beam.dart';
import 'components/mirror.dart';
import 'components/wall.dart';
import 'components/target.dart';
import 'components/grid.dart';

enum GameResult { none, success, failure }

class LaserGame extends FlameGame {
  late LevelData currentLevel;
  final List<Laser> lasers = [];
  final List<Mirror> mirrors = [];
  final List<Wall> walls = [];
  final List<Target> targets = [];
  final List<LaserBeam> beams = [];

  bool isProcessing = false;
  GameResult result = GameResult.none;

  final VoidCallback? onLevelComplete;
  final VoidCallback? onLevelFailed;
  final Function(int, int)? onProgressUpdate;

  LaserGame({
    required this.currentLevel,
    this.onLevelComplete,
    this.onLevelFailed,
    this.onProgressUpdate,
  });

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await _loadLevel();
  }

  @override
  Color backgroundColor() => const Color(0xFF0D1117);

  Future<void> _loadLevel() async {
    lasers.clear();
    mirrors.clear();
    walls.clear();
    targets.clear();
    beams.clear();
    result = GameResult.none;
    isProcessing = false;

    add(GameGrid(
      gridWidth: currentLevel.width,
      gridHeight: currentLevel.height,
    ));

    for (final targetData in currentLevel.targets) {
      final target = Target(
        gridX: targetData.x,
        gridY: targetData.y,
        requiredColor: targetData.requiredColor,
      );
      targets.add(target);
      add(target);
    }

    for (final wallData in currentLevel.walls) {
      final wall = Wall(gridX: wallData.x, gridY: wallData.y);
      walls.add(wall);
      add(wall);
    }

    for (final mirrorData in currentLevel.mirrors) {
      final mirror = Mirror(
        gridX: mirrorData.x,
        gridY: mirrorData.y,
        type: mirrorData.type,
        rotatable: mirrorData.rotatable,
      );
      mirrors.add(mirror);
      add(mirror);
    }

    for (final laserData in currentLevel.lasers) {
      final laser = Laser(
        gridX: laserData.x,
        gridY: laserData.y,
        direction: laserData.direction,
        laserColor: laserData.color,
      );
      lasers.add(laser);
      add(laser);
    }

    _updateProgress();
  }

  void _updateProgress() {
    final hitCount = targets.where((t) => t.isHit).length;
    onProgressUpdate?.call(hitCount, targets.length);
  }

  void fireLaser(Laser laser) {
    if (isProcessing || laser.hasFired) return;

    isProcessing = true;
    laser.hasFired = true;
    laser.isActive = true;

    // 레이저 경로 계산
    final path = _calculateLaserPath(
      laser.gridX,
      laser.gridY,
      laser.direction,
      laser.laserColor,
    );

    // 레이저 빔 생성
    final beam = LaserBeam(
      path: path.points,
      color: laser.laserColor.color,
    );
    beams.add(beam);
    add(beam);

    // 결과 처리
    Future.delayed(const Duration(milliseconds: 500), () {
      if (path.hitLaser) {
        // 다른 레이저에 맞음 - 실패!
        result = GameResult.failure;
        onLevelFailed?.call();
      } else if (path.hitTarget != null) {
        // 타겟에 맞음
        path.hitTarget!.hit();
        _updateProgress();
        _checkWinCondition();
      }

      isProcessing = false;
    });
  }

  void _checkWinCondition() {
    // 모든 타겟이 맞았는지 확인
    final allTargetsHit = targets.every((t) => t.isHit);
    // 모든 레이저가 발사되었는지 확인
    final allLasersFired = lasers.every((l) => l.hasFired);

    if (allTargetsHit) {
      result = GameResult.success;
      onLevelComplete?.call();
    } else if (allLasersFired && !allTargetsHit) {
      // 모든 레이저 발사했는데 타겟이 남아있으면 실패
      result = GameResult.failure;
      onLevelFailed?.call();
    }
  }

  _LaserPath _calculateLaserPath(int startX, int startY, Direction direction, LaserColor color) {
    final List<Vector2> points = [];
    int x = startX;
    int y = startY;
    Direction currentDir = direction;

    // 시작점 추가
    points.add(_gridToCenter(x, y));

    Target? hitTarget;
    bool hitLaser = false;
    int maxIterations = 100; // 무한 루프 방지

    while (maxIterations > 0) {
      maxIterations--;

      final (dx, dy) = currentDir.delta;
      x += dx;
      y += dy;

      // 격자 범위 체크
      if (x < 0 || x >= currentLevel.width || y < 0 || y >= currentLevel.height) {
        points.add(_gridToCenter(x, y));
        break;
      }

      points.add(_gridToCenter(x, y));

      // 벽 충돌 체크
      if (_isWall(x, y)) {
        break;
      }

      // 다른 레이저 충돌 체크
      final hitOtherLaser = lasers.where((l) =>
          l.gridX == x && l.gridY == y && !l.hasFired).firstOrNull;
      if (hitOtherLaser != null) {
        hitLaser = true;
        break;
      }

      // 타겟 체크
      final target = _getTarget(x, y);
      if (target != null) {
        // 색상 체크
        if (target.requiredColor == null || target.requiredColor == color) {
          hitTarget = target;
        }
        break;
      }

      // 거울 체크
      final mirror = _getMirror(x, y);
      if (mirror != null) {
        currentDir = mirror.reflect(currentDir);
      }
    }

    return _LaserPath(
      points: points,
      hitTarget: hitTarget,
      hitLaser: hitLaser,
    );
  }

  Vector2 _gridToCenter(int gx, int gy) {
    return Vector2(
      gx * GameConstants.cellSize + GameConstants.cellSize / 2,
      gy * GameConstants.cellSize + GameConstants.cellSize / 2,
    );
  }

  bool _isWall(int x, int y) {
    return walls.any((w) => w.gridX == x && w.gridY == y);
  }

  Target? _getTarget(int x, int y) {
    return targets.where((t) => t.gridX == x && t.gridY == y).firstOrNull;
  }

  Mirror? _getMirror(int x, int y) {
    return mirrors.where((m) => m.gridX == x && m.gridY == y).firstOrNull;
  }

  void restartLevel() {
    removeAll(children);
    _loadLevel();
  }

  Vector2 get gameSize => Vector2(
        currentLevel.width * GameConstants.cellSize,
        currentLevel.height * GameConstants.cellSize,
      );
}

class _LaserPath {
  final List<Vector2> points;
  final Target? hitTarget;
  final bool hitLaser;

  _LaserPath({
    required this.points,
    this.hitTarget,
    this.hitLaser = false,
  });
}
