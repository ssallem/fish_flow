import 'dart:ui';

class GameConstants {
  // Dev mode - set to true to unlock all chapters (disable for production)
  static const bool devMode = true;

  // Grid settings
  static const int defaultGridWidth = 7;
  static const int defaultGridHeight = 7;
  static const double cellSize = 52.0; // Larger cells for better visibility
  static const double cellPadding = 1.5;

  // Animation
  static const double laserSpeed = 400.0; // Slower laser (was 800.0)
  static const double laserAnimationDuration = 0.15; // Slower per cell (was 0.08)
  static const double mirrorRotationDuration = 0.25; // Slightly slower rotation

  // Colors
  static const Color gridBackgroundColor = Color(0xFF1A1A2E);
  static const Color gridLineColor = Color(0xFF16213E);
  static const Color wallColor = Color(0xFF4A4A4A);
  static const Color targetColor = Color(0xFF00D9FF);

  // Laser colors
  static const Color redLaserColor = Color(0xFFFF0040);
  static const Color greenLaserColor = Color(0xFF00FF88);
  static const Color blueLaserColor = Color(0xFF00AAFF);
  static const Color yellowLaserColor = Color(0xFFFFDD00);
  static const Color purpleLaserColor = Color(0xFFAA00FF);
}

enum Direction {
  up,
  down,
  left,
  right;

  Direction get opposite {
    switch (this) {
      case Direction.up:
        return Direction.down;
      case Direction.down:
        return Direction.up;
      case Direction.left:
        return Direction.right;
      case Direction.right:
        return Direction.left;
    }
  }

  Direction get clockwise {
    switch (this) {
      case Direction.up:
        return Direction.right;
      case Direction.right:
        return Direction.down;
      case Direction.down:
        return Direction.left;
      case Direction.left:
        return Direction.up;
    }
  }

  Direction get counterClockwise {
    switch (this) {
      case Direction.up:
        return Direction.left;
      case Direction.left:
        return Direction.down;
      case Direction.down:
        return Direction.right;
      case Direction.right:
        return Direction.up;
    }
  }

  (int, int) get delta {
    switch (this) {
      case Direction.up:
        return (0, -1);
      case Direction.down:
        return (0, 1);
      case Direction.left:
        return (-1, 0);
      case Direction.right:
        return (1, 0);
    }
  }

  double get angle {
    switch (this) {
      case Direction.right:
        return 0;
      case Direction.down:
        return 1.5708; // 90 degrees
      case Direction.left:
        return 3.1416; // 180 degrees
      case Direction.up:
        return -1.5708; // -90 degrees
    }
  }
}

enum LaserColor {
  red,
  green,
  blue,
  yellow,
  purple;

  Color get color {
    switch (this) {
      case LaserColor.red:
        return GameConstants.redLaserColor;
      case LaserColor.green:
        return GameConstants.greenLaserColor;
      case LaserColor.blue:
        return GameConstants.blueLaserColor;
      case LaserColor.yellow:
        return GameConstants.yellowLaserColor;
      case LaserColor.purple:
        return GameConstants.purpleLaserColor;
    }
  }
}

// 거울 타입: / 또는 \
enum MirrorType {
  forward,  // / - 위에서 오면 오른쪽, 왼쪽에서 오면 위
  backward; // \ - 위에서 오면 왼쪽, 오른쪽에서 오면 위

  Direction reflect(Direction incoming) {
    switch (this) {
      case MirrorType.forward: // /
        switch (incoming) {
          case Direction.right:
            return Direction.up;
          case Direction.left:
            return Direction.down;
          case Direction.up:
            return Direction.right;
          case Direction.down:
            return Direction.left;
        }
      case MirrorType.backward: // \
        switch (incoming) {
          case Direction.right:
            return Direction.down;
          case Direction.left:
            return Direction.up;
          case Direction.up:
            return Direction.left;
          case Direction.down:
            return Direction.right;
        }
    }
  }

  MirrorType get rotated {
    switch (this) {
      case MirrorType.forward:
        return MirrorType.backward;
      case MirrorType.backward:
        return MirrorType.forward;
    }
  }
}
