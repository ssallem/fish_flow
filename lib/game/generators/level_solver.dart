/// Level solver and validator for verifying puzzle solvability
library;
import '../../models/level.dart';
import '../../utils/constants.dart';

class LevelSolver {
  final LevelData level;

  LevelSolver(this.level);

  /// Check if level is solvable (fast - returns on first solution found)
  bool isSolvable() {
    final rotatableMirrors = level.mirrors
        .where((m) => m.rotatable)
        .toList();

    if (rotatableMirrors.isEmpty) {
      return _checkSolution(level.mirrors);
    }

    // Try all 2^n combinations - return early on first solution
    final n = rotatableMirrors.length;
    final totalCombinations = 1 << n;

    for (int combo = 0; combo < totalCombinations; combo++) {
      final testMirrors = <MirrorData>[];

      for (int i = 0; i < level.mirrors.length; i++) {
        final mirror = level.mirrors[i];
        if (mirror.rotatable) {
          final mirrorIndex = rotatableMirrors.indexOf(mirror);
          final shouldRotate = (combo >> mirrorIndex) & 1 == 1;
          final newType = shouldRotate ? mirror.type.rotated : mirror.type;

          testMirrors.add(MirrorData(
            x: mirror.x,
            y: mirror.y,
            type: newType,
            rotatable: mirror.rotatable,
          ));
        } else {
          testMirrors.add(mirror);
        }
      }

      // Return immediately when solution found
      if (_checkSolution(testMirrors)) {
        return true;
      }
    }

    return false;
  }

  /// Find minimum moves needed to solve
  int? getMinimumMoves() {
    final solution = findSolution();
    return solution?.moves;
  }

  /// Find a solution (returns mirror configuration and moves)
  SolutionResult? findSolution() {
    final rotatableMirrors = level.mirrors
        .where((m) => m.rotatable)
        .toList();

    if (rotatableMirrors.isEmpty) {
      // No rotatable mirrors, check if current state solves
      if (_checkSolution(level.mirrors)) {
        return SolutionResult(
          mirrorTypes: {for (var m in level.mirrors) '${m.x},${m.y}': m.type},
          moves: 0,
        );
      }
      return null;
    }

    // Try all 2^n combinations of mirror orientations
    final n = rotatableMirrors.length;
    final totalCombinations = 1 << n; // 2^n

    int? bestMoves;
    Map<String, MirrorType>? bestConfig;

    for (int combo = 0; combo < totalCombinations; combo++) {
      // Create mirror configuration for this combination
      final testMirrors = <MirrorData>[];
      int moves = 0;

      for (int i = 0; i < level.mirrors.length; i++) {
        final mirror = level.mirrors[i];
        if (mirror.rotatable) {
          final mirrorIndex = rotatableMirrors.indexOf(mirror);
          final shouldRotate = (combo >> mirrorIndex) & 1 == 1;
          final newType = shouldRotate ? mirror.type.rotated : mirror.type;

          if (shouldRotate) moves++;

          testMirrors.add(MirrorData(
            x: mirror.x,
            y: mirror.y,
            type: newType,
            rotatable: mirror.rotatable,
          ));
        } else {
          testMirrors.add(mirror);
        }
      }

      // Check if this configuration solves the puzzle
      if (_checkSolution(testMirrors)) {
        if (bestMoves == null || moves < bestMoves) {
          bestMoves = moves;
          bestConfig = {for (var m in testMirrors) '${m.x},${m.y}': m.type};
        }
      }
    }

    if (bestConfig != null) {
      return SolutionResult(
        mirrorTypes: bestConfig,
        moves: bestMoves!,
      );
    }

    return null;
  }

  /// Check if current mirror configuration solves the puzzle
  bool _checkSolution(List<MirrorData> mirrors) {
    final hitTargets = <String>{};
    bool hitLaser = false;
    final firedLasers = <String>{};

    // Simulate each laser
    for (final laser in level.lasers) {
      final result = _simulateLaser(
        startX: laser.x,
        startY: laser.y,
        direction: laser.direction,
        color: laser.color,
        mirrors: mirrors,
        firedLasers: firedLasers,
      );

      if (result.hitLaser) {
        hitLaser = true;
        break;
      }

      if (result.hitTarget != null) {
        hitTargets.add(result.hitTarget!);
      }

      firedLasers.add('${laser.x},${laser.y}');
    }

    if (hitLaser) return false;

    // Check all targets are hit
    for (final target in level.targets) {
      final targetKey = '${target.x},${target.y}';
      if (!hitTargets.contains(targetKey)) {
        return false;
      }
    }

    return true;
  }

  /// Simulate a single laser path
  _LaserResult _simulateLaser({
    required int startX,
    required int startY,
    required Direction direction,
    required LaserColor color,
    required List<MirrorData> mirrors,
    required Set<String> firedLasers,
  }) {
    int x = startX;
    int y = startY;
    Direction currentDir = direction;
    int maxIterations = 100;

    while (maxIterations > 0) {
      maxIterations--;

      final (dx, dy) = currentDir.delta;
      x += dx;
      y += dy;

      // Check bounds
      if (x < 0 || x >= level.width || y < 0 || y >= level.height) {
        return _LaserResult();
      }

      final posKey = '$x,$y';

      // Check wall collision
      if (level.walls.any((w) => w.x == x && w.y == y)) {
        return _LaserResult();
      }

      // Check laser collision (unfired lasers)
      if (level.lasers.any((l) =>
          l.x == x && l.y == y && !firedLasers.contains('${l.x},${l.y}'))) {
        return _LaserResult(hitLaser: true);
      }

      // Check target
      final target = level.targets.where((t) => t.x == x && t.y == y).firstOrNull;
      if (target != null) {
        // Check color match
        if (target.requiredColor == null || target.requiredColor == color) {
          return _LaserResult(hitTarget: posKey);
        }
        // Wrong color - stops but doesn't count as hit
        return _LaserResult();
      }

      // Check mirror
      final mirror = mirrors.where((m) => m.x == x && m.y == y).firstOrNull;
      if (mirror != null) {
        currentDir = mirror.type.reflect(currentDir);
      }
    }

    // Max iterations reached (infinite loop)
    return _LaserResult();
  }

  /// Get hint: which mirror should be rotated
  MirrorHint? getHint(List<MirrorData> currentMirrors) {
    final solution = findSolution();
    if (solution == null) return null;

    // Find first mirror that needs rotation
    for (final mirror in currentMirrors) {
      if (!mirror.rotatable) continue;

      final key = '${mirror.x},${mirror.y}';
      final solutionType = solution.mirrorTypes[key];

      if (solutionType != null && solutionType != mirror.type) {
        return MirrorHint(
          x: mirror.x,
          y: mirror.y,
          correctType: solutionType,
        );
      }
    }

    return null;
  }
}

/// Result of solving a level
class SolutionResult {
  final Map<String, MirrorType> mirrorTypes;
  final int moves;

  SolutionResult({
    required this.mirrorTypes,
    required this.moves,
  });
}

/// Hint for a single mirror
class MirrorHint {
  final int x;
  final int y;
  final MirrorType correctType;

  MirrorHint({
    required this.x,
    required this.y,
    required this.correctType,
  });
}

/// Internal result class for laser simulation
class _LaserResult {
  final String? hitTarget;
  final bool hitLaser;

  _LaserResult({
    this.hitTarget,
    this.hitLaser = false,
  });
}
