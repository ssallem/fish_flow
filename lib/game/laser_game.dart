import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../models/level.dart';
import '../services/sound_service.dart';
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

  // 실시간 레이저 추적
  Laser? _activeLaser;
  LaserBeam? _activeBeam;

  final VoidCallback? onLevelComplete;
  final VoidCallback? onLevelFailed;
  final Function(int, int)? onProgressUpdate;
  final VoidCallback? onMirrorRotatedCallback;

  // Slow laser item effect
  bool slowLaserActive = false;

  // 실시간 모드 레벨 (레이저 이동 중 거울 조작 가능)
  // Active when slow laser item is used OR specific slow-laser levels
  bool get isRealtimeLevel => slowLaserActive || _isSlowLaserLevel();

  bool _isSlowLaserLevel() {
    // Chapters 8+ have slow laser stages (stages 5-10)
    final chapter = (currentLevel.id - 1) ~/ 10 + 1;
    final stage = (currentLevel.id - 1) % 10 + 1;
    return chapter >= 8 && stage >= 5;
  }

  LaserGame({
    required this.currentLevel,
    this.onLevelComplete,
    this.onLevelFailed,
    this.onProgressUpdate,
    this.onMirrorRotatedCallback,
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

    // Play laser fire sound
    SoundService().playLaserFire();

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

    // 레이저 빔 생성 (실시간 모드 여부 전달)
    final beam = LaserBeam(
      path: path.points,
      color: laser.laserColor.color,
      realtimeMode: isRealtimeLevel,
    );
    beams.add(beam);
    add(beam);

    // 실시간 모드면 활성 레이저/빔 추적
    if (isRealtimeLevel) {
      _activeLaser = laser;
      _activeBeam = beam;
    }

    // Result processing (longer delay for slower laser)
    // Normal: 1500ms (was 500ms), Realtime: 4000ms (was 1500ms)
    final delay = isRealtimeLevel ? 4000 : 1500;
    Future.delayed(Duration(milliseconds: delay), () {
      _processLaserResult(laser, beam);
    });
  }

  // 레이저 결과 처리
  void _processLaserResult(Laser laser, LaserBeam beam) {
    final soundService = SoundService();

    // 최종 경로로 재계산
    final path = _calculateLaserPath(
      laser.gridX,
      laser.gridY,
      laser.direction,
      laser.laserColor,
    );

    if (path.hitLaser) {
      soundService.playLaserMiss();
      result = GameResult.failure;
      onLevelFailed?.call();
    } else if (path.hitTarget != null) {
      soundService.playLaserHit();
      path.hitTarget!.hit();
      _updateProgress();
      _checkWinCondition();
    } else {
      // 타겟에 도달 못함
      soundService.playLaserMiss();
      if (lasers.every((l) => l.hasFired)) {
        result = GameResult.failure;
        onLevelFailed?.call();
      }
    }

    _activeLaser = null;
    _activeBeam = null;
    isProcessing = false;
  }

  // 거울 회전 시 호출 (moves count 업데이트 및 실시간 경로 업데이트)
  void onMirrorRotated() {
    // Play mirror rotate sound
    SoundService().playMirrorRotate();

    // 항상 moves count 업데이트
    onMirrorRotatedCallback?.call();

    // 실시간 모드에서만 경로 재계산
    if (!isRealtimeLevel || _activeLaser == null || _activeBeam == null) return;

    // 경로 재계산
    final newPath = _calculateLaserPath(
      _activeLaser!.gridX,
      _activeLaser!.gridY,
      _activeLaser!.direction,
      _activeLaser!.laserColor,
    );

    // 빔 경로 업데이트
    _activeBeam!.updatePath(newPath.points);
  }

  /// Highlight a mirror for hint display
  void highlightMirror(int x, int y) {
    for (final mirror in mirrors) {
      if (mirror.gridX == x && mirror.gridY == y) {
        mirror.startHighlight();
        break;
      }
    }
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
      gx * GameConstants.cellSize + GameConstants.cellSize / 2 + edgePadding,
      gy * GameConstants.cellSize + GameConstants.cellSize / 2 + edgePadding,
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

  // Add padding for edge components to be fully visible
  static const double edgePadding = 8.0;

  Vector2 get gameSize => Vector2(
        currentLevel.width * GameConstants.cellSize + edgePadding * 2,
        currentLevel.height * GameConstants.cellSize + edgePadding * 2,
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
