/// Level generator for procedurally creating solvable puzzles
library;
import 'dart:math';
import '../../models/level.dart';
import '../../models/chapter.dart';
import '../../utils/constants.dart';
import 'level_solver.dart';

class LevelGenerator {
  final int chapter;
  final int stage;
  final DifficultyConfig difficulty;
  final int _seed;

  LevelGenerator({
    required this.chapter,
    required this.stage,
    required this.difficulty,
    int? seed,
  }) : _seed = seed ?? (chapter * 1000 + stage + 42);

  /// Generate a complete level with validation
  LevelData generate() {
    // Try generating with validation (fewer attempts, faster)
    for (int attempt = 0; attempt < 8; attempt++) {
      final level = _generateLevel(attempt);

      // Validate the level is solvable
      if (LevelSolver(level).isSolvable()) {
        return level;
      }
    }

    // Fallback: generate simpler level without decoys
    for (int attempt = 8; attempt < 12; attempt++) {
      final level = _generateLevel(attempt, skipDecoys: true);
      if (LevelSolver(level).isSolvable()) {
        return level;
      }
    }

    // Last resort: create a minimal guaranteed solvable level
    return _createMinimalSolvableLevel();
  }

  /// Create a minimal level that is guaranteed to be solvable
  LevelData _createMinimalSolvableLevel() {
    final gridSize = difficulty.getGridSize(stage);

    // Simple level: one laser, one mirror, one target
    // Laser shoots right, mirror reflects down, target below mirror
    final lasers = <LaserData>[
      LaserData(
        x: 0,
        y: gridSize ~/ 2,
        direction: Direction.right,
        color: LaserColor.red,
      ),
    ];

    final mirrors = <MirrorData>[
      MirrorData(
        x: gridSize ~/ 2,
        y: gridSize ~/ 2,
        type: MirrorType.backward, // Solution requires forward
        rotatable: true,
      ),
    ];

    final targets = <TargetData>[
      TargetData(
        x: gridSize ~/ 2,
        y: 0,
        requiredColor: null,
      ),
    ];

    return LevelData(
      id: (chapter - 1) * 10 + stage,
      name: 'Stage $stage',
      width: gridSize,
      height: gridSize,
      lasers: lasers,
      walls: [],
      targets: targets,
      mirrors: mirrors,
    );
  }

  /// Internal level generation
  LevelData _generateLevel(int attemptOffset, {bool skipDecoys = false}) {
    // Use attempt offset to vary random choices on retries
    // Use larger offset multiplier to ensure more varied sequences
    final random = Random(_seed + attemptOffset * 1000 + 7);

    final gridSize = difficulty.getGridSize(stage);
    final laserCount = difficulty.getLaserCount(stage);
    final wallCount = difficulty.getWallCount(stage);

    // Track occupied cells (only key positions for path generation)
    final occupied = <String>{};
    // Track ALL path cells (for decoy mirror avoidance)
    final allPathCells = <String>{};

    // Step 1: Generate laser-target pairs with paths
    final lasers = <LaserData>[];
    final targets = <TargetData>[];
    final mirrors = <MirrorData>[];
    final solutionMirrors = <_MirrorState>[];

    // Try different edge preferences based on attempt to spread lasers
    final edgePreference = attemptOffset % 4; // 0=top, 1=right, 2=bottom, 3=left

    for (int i = 0; i < laserCount; i++) {
      final color = _getColor(i);
      final useColorMatch = random.nextDouble() < difficulty.colorMatchRatio;

      // Try multiple times with decreasing reflection requirements
      _PathResult? path;
      // More retries for later lasers (they have less space)
      final maxRetries = 3 + i;
      for (int reflectionTry = 0; reflectionTry < maxRetries && path == null; reflectionTry++) {
        path = _generatePathWithRandom(
          gridSize: gridSize,
          occupied: occupied,
          color: color,
          useColorMatch: useColorMatch,
          existingMirrors: solutionMirrors,
          random: random,
          maxReflectionReduction: reflectionTry, // Allow simpler paths on retry
          edgePreference: (edgePreference + i) % 4, // Rotate edge preference per laser
        );
      }

      if (path != null) {
        lasers.add(path.laser);
        targets.add(path.target);
        solutionMirrors.addAll(path.mirrors);

        // Only mark key positions as occupied (laser, target, mirrors)
        // This allows laser paths to cross each other
        occupied.add('${path.laser.x},${path.laser.y}');
        occupied.add('${path.target.x},${path.target.y}');
        for (final m in path.mirrors) {
          occupied.add('${m.x},${m.y}');
        }
        // Track path cells separately for decoy mirror avoidance
        allPathCells.addAll(path.pathCells);
      }
    }

    // Convert solution mirrors to MirrorData (randomize initial orientation)
    // Ensure at least one mirror needs rotation (no 0-move solutions)
    final wrongMirrorIndex = solutionMirrors.isNotEmpty
        ? random.nextInt(solutionMirrors.length)
        : -1;

    for (int i = 0; i < solutionMirrors.length; i++) {
      final m = solutionMirrors[i];
      MirrorType startType;

      if (i == wrongMirrorIndex) {
        // This mirror MUST start wrong (guarantees minimum 1 move)
        startType = m.solutionType.rotated;
      } else {
        // 50% chance to start in wrong orientation
        startType = random.nextBool() ? m.solutionType : m.solutionType.rotated;
      }

      mirrors.add(MirrorData(
        x: m.x,
        y: m.y,
        type: startType,
        rotatable: true,
      ));
    }

    // Step 2: Add walls (not blocking solution paths)
    final walls = _generateWallsWithRandom(
      gridSize: gridSize,
      wallCount: wallCount,
      occupied: occupied,
      lasers: lasers,
      targets: targets,
      mirrors: mirrors,
      random: random,
    );

    // Step 3: Add extra mirrors as decoys based on difficulty
    // Skip decoys if validation failed multiple times
    if (!skipDecoys) {
      final decoyCount = (chapter <= 2) ? 0
          : (chapter <= 4) ? random.nextInt(2)
          : (chapter <= 6) ? 1 + random.nextInt(2)
          : (chapter <= 8) ? 2 + random.nextInt(2)
          : 3 + random.nextInt(3);

      if (decoyCount > 0) {
        // Combine occupied and path cells for decoy placement
        final decoyOccupied = <String>{...occupied, ...allPathCells};
        _addDecoyMirrorsWithRandom(
          gridSize: gridSize,
          occupied: decoyOccupied,
          mirrors: mirrors,
          count: decoyCount,
          random: random,
        );
      }
    }

    // CRITICAL: Ensure lasers and targets count match
    if (lasers.length != targets.length) {
      if (attemptOffset < 10) {
        return _generateLevel(attemptOffset + 1, skipDecoys: skipDecoys);
      }
    }

    // Ensure we have enough lasers
    final minLasers = attemptOffset < 5
        ? laserCount  // First 5 attempts: require exact count
        : max(1, laserCount - 1);  // After 5: accept 1 less

    if (lasers.length < minLasers && attemptOffset < 12) {
      return _generateLevel(attemptOffset + 1, skipDecoys: true);
    }

    // If still not enough, accept what we have (minimum 1)
    if (lasers.isEmpty && attemptOffset < 15) {
      return _generateLevel(attemptOffset + 1, skipDecoys: true);
    }

    // Final safety: trim to match if mismatched
    if (lasers.length != targets.length) {
      final minCount = lasers.length < targets.length ? lasers.length : targets.length;
      while (lasers.length > minCount) {
        lasers.removeLast();
      }
      while (targets.length > minCount) {
        targets.removeLast();
      }
    }

    return LevelData(
      id: (chapter - 1) * 10 + stage,
      name: 'Stage $stage',
      width: gridSize,
      height: gridSize,
      lasers: lasers,
      walls: walls,
      targets: targets,
      mirrors: mirrors,
    );
  }

  /// Get direction pointing inward from edge position
  Direction _getInwardDirection(_Position pos, int gridSize) {
    if (pos.y == 0) return Direction.down;
    if (pos.y == gridSize - 1) return Direction.up;
    if (pos.x == 0) return Direction.right;
    return Direction.left;
  }

  /// Get mirror type for turning in a direction
  MirrorType _getMirrorTypeForTurn(Direction incoming, bool turnClockwise) {
    // forward (/) reflects: right→up, left→down, up→right, down→left
    // backward (\) reflects: right→down, left→up, up→left, down→right

    switch (incoming) {
      case Direction.right:
        return turnClockwise ? MirrorType.backward : MirrorType.forward;
      case Direction.left:
        return turnClockwise ? MirrorType.forward : MirrorType.backward;
      case Direction.up:
        return turnClockwise ? MirrorType.forward : MirrorType.backward;
      case Direction.down:
        return turnClockwise ? MirrorType.backward : MirrorType.forward;
    }
  }

  /// Get color based on index
  LaserColor _getColor(int index) {
    const colors = [
      LaserColor.red,
      LaserColor.green,
      LaserColor.blue,
      LaserColor.yellow,
      LaserColor.purple,
    ];
    return colors[index % colors.length];
  }

  /// Generate path with explicit Random
  _PathResult? _generatePathWithRandom({
    required int gridSize,
    required Set<String> occupied,
    required LaserColor color,
    required bool useColorMatch,
    required List<_MirrorState> existingMirrors,
    required Random random,
    int maxReflectionReduction = 0,
    int edgePreference = -1, // -1 = random, 0=top, 1=right, 2=bottom, 3=left
  }) {
    for (int attempt = 0; attempt < 40; attempt++) {
      // Use edge preference for first attempts, then fall back to any edge
      final currentEdgePref = attempt < 15 ? edgePreference : -1;
      final laserPos = _pickEdgePositionWithRandom(gridSize, occupied, random, currentEdgePref);
      if (laserPos == null) continue;

      final laserDir = _getInwardDirection(laserPos, gridSize);
      // Reduce reflections on retry to increase success rate
      final baseReflections = difficulty.getReflectionCount(stage);
      final attemptReduction = attempt ~/ 15; // Extra reduction every 15 attempts
      final reflections = max(1, baseReflections - maxReflectionReduction - attemptReduction);

      final pathMirrors = <_MirrorState>[];
      final pathCells = <String>[]; // Track ALL cells along the path
      var currentX = laserPos.x;
      var currentY = laserPos.y;
      var currentDir = laserDir;

      bool pathValid = true;

      for (int r = 0; r < reflections && pathValid; r++) {
        // Shorter steps for more reliable path generation
        // Keep steps compact to leave room for multiple lasers
        final minSteps = 1;
        final maxSteps = max(2, gridSize ~/ 4);
        final steps = minSteps + random.nextInt(maxSteps - minSteps + 1);

        for (int s = 0; s < steps; s++) {
          final (dx, dy) = currentDir.delta;
          currentX += dx;
          currentY += dy;

          if (currentX < 0 || currentX >= gridSize ||
              currentY < 0 || currentY >= gridSize) {
            pathValid = false;
            break;
          }

          if (occupied.contains('$currentX,$currentY')) {
            pathValid = false;
            break;
          }

          // Track this cell as part of the path
          pathCells.add('$currentX,$currentY');
        }

        if (!pathValid) break;

        if (r < reflections - 1) {
          final mirrorType = _getMirrorTypeForTurn(currentDir, random.nextBool());
          final newDir = mirrorType.reflect(currentDir);

          if (occupied.contains('$currentX,$currentY')) {
            pathValid = false;
            break;
          }

          final existingMirror = existingMirrors.where(
            (m) => m.x == currentX && m.y == currentY
          ).firstOrNull;

          if (existingMirror != null) {
            if (existingMirror.solutionType == mirrorType) {
              currentDir = newDir;
              continue;
            } else {
              pathValid = false;
              break;
            }
          }

          pathMirrors.add(_MirrorState(
            x: currentX,
            y: currentY,
            solutionType: mirrorType,
          ));
          currentDir = newDir;
        }
      }

      if (!pathValid) continue;

      final (dx, dy) = currentDir.delta;
      final targetX = currentX + dx;
      final targetY = currentY + dy;

      if (targetX < 0 || targetX >= gridSize ||
          targetY < 0 || targetY >= gridSize) {
        continue;
      }

      if (occupied.contains('$targetX,$targetY')) {
        continue;
      }

      return _PathResult(
        laser: LaserData(
          x: laserPos.x,
          y: laserPos.y,
          direction: laserDir,
          color: color,
        ),
        target: TargetData(
          x: targetX,
          y: targetY,
          requiredColor: useColorMatch ? color : null,
        ),
        mirrors: pathMirrors,
        pathCells: pathCells,
      );
    }

    return null;
  }

  /// Pick edge position with explicit Random
  /// edgePreference: -1 = any edge, 0=top, 1=right, 2=bottom, 3=left
  _Position? _pickEdgePositionWithRandom(int gridSize, Set<String> occupied, Random random, [int edgePreference = -1]) {
    final positions = <_Position>[];

    // Top edge (y=0)
    if (edgePreference == -1 || edgePreference == 0) {
      for (int x = 0; x < gridSize; x++) {
        if (!occupied.contains('$x,0')) {
          positions.add(_Position(x, 0));
        }
      }
    }

    // Bottom edge (y=gridSize-1)
    if (edgePreference == -1 || edgePreference == 2) {
      for (int x = 0; x < gridSize; x++) {
        if (!occupied.contains('$x,${gridSize - 1}')) {
          positions.add(_Position(x, gridSize - 1));
        }
      }
    }

    // Left edge (x=0)
    if (edgePreference == -1 || edgePreference == 3) {
      for (int y = 1; y < gridSize - 1; y++) {
        if (!occupied.contains('0,$y')) {
          positions.add(_Position(0, y));
        }
      }
    }

    // Right edge (x=gridSize-1)
    if (edgePreference == -1 || edgePreference == 1) {
      for (int y = 1; y < gridSize - 1; y++) {
        if (!occupied.contains('${gridSize - 1},$y')) {
          positions.add(_Position(gridSize - 1, y));
        }
      }
    }

    if (positions.isEmpty) return null;
    return positions[random.nextInt(positions.length)];
  }

  /// Generate walls with explicit Random
  List<WallData> _generateWallsWithRandom({
    required int gridSize,
    required int wallCount,
    required Set<String> occupied,
    required List<LaserData> lasers,
    required List<TargetData> targets,
    required List<MirrorData> mirrors,
    required Random random,
  }) {
    final walls = <WallData>[];
    final wallOccupied = Set<String>.from(occupied);

    for (int i = 0; i < wallCount; i++) {
      for (int attempt = 0; attempt < 15; attempt++) {
        final x = 1 + random.nextInt(gridSize - 2);
        final y = 1 + random.nextInt(gridSize - 2);

        if (wallOccupied.contains('$x,$y')) continue;

        bool tooClose = false;
        for (final laser in lasers) {
          if ((laser.x - x).abs() <= 1 && (laser.y - y).abs() <= 1) {
            tooClose = true;
            break;
          }
        }
        for (final target in targets) {
          if ((target.x - x).abs() <= 1 && (target.y - y).abs() <= 1) {
            tooClose = true;
            break;
          }
        }

        if (tooClose) continue;

        walls.add(WallData(x: x, y: y));
        wallOccupied.add('$x,$y');
        break;
      }
    }

    return walls;
  }

  /// Add decoy mirrors with explicit Random
  void _addDecoyMirrorsWithRandom({
    required int gridSize,
    required Set<String> occupied,
    required List<MirrorData> mirrors,
    required int count,
    required Random random,
  }) {
    for (int i = 0; i < count; i++) {
      for (int attempt = 0; attempt < 20; attempt++) {
        final x = random.nextInt(gridSize);
        final y = random.nextInt(gridSize);

        if (occupied.contains('$x,$y')) continue;

        mirrors.add(MirrorData(
          x: x,
          y: y,
          type: random.nextBool() ? MirrorType.forward : MirrorType.backward,
          rotatable: true,
        ));
        occupied.add('$x,$y');
        break;
      }
    }
  }
}

/// Internal helper classes
class _Position {
  final int x;
  final int y;
  _Position(this.x, this.y);
}

class _MirrorState {
  final int x;
  final int y;
  final MirrorType solutionType;

  _MirrorState({
    required this.x,
    required this.y,
    required this.solutionType,
  });
}

class _PathResult {
  final LaserData laser;
  final TargetData target;
  final List<_MirrorState> mirrors;
  final List<String> pathCells; // All cells along the laser path

  _PathResult({
    required this.laser,
    required this.target,
    required this.mirrors,
    required this.pathCells,
  });
}
