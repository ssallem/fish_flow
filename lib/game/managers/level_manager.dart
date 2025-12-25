import '../../models/level.dart';
import '../../utils/constants.dart';

class LevelManager {
  static final LevelManager _instance = LevelManager._internal();
  factory LevelManager() => _instance;
  LevelManager._internal();

  final List<LevelData> _levels = [];
  int _currentLevelIndex = 0;

  void initialize() {
    _levels.clear();
    _levels.addAll(_createLevels());
  }

  List<LevelData> get levels => List.unmodifiable(_levels);
  int get currentLevelIndex => _currentLevelIndex;
  LevelData get currentLevel => _levels[_currentLevelIndex];
  bool get hasNextLevel => _currentLevelIndex < _levels.length - 1;

  void setLevel(int index) {
    if (index >= 0 && index < _levels.length) {
      _currentLevelIndex = index;
    }
  }

  void nextLevel() {
    if (hasNextLevel) {
      _currentLevelIndex++;
    }
  }

  List<LevelData> _createLevels() {
    return [
      // ========== Level 1: Tutorial ==========
      const LevelData(
        id: 1,
        name: 'First Shot',
        width: 6,
        height: 6,
        lasers: [
          LaserData(x: 1, y: 2, direction: Direction.right, color: LaserColor.red),
        ],
        walls: [],
        targets: [
          TargetData(x: 4, y: 2),
        ],
      ),

      // ========== Level 2: Two Shots ==========
      const LevelData(
        id: 2,
        name: 'Double Tap',
        width: 6,
        height: 6,
        lasers: [
          LaserData(x: 1, y: 1, direction: Direction.right, color: LaserColor.red),
          LaserData(x: 1, y: 4, direction: Direction.right, color: LaserColor.green),
        ],
        walls: [],
        targets: [
          TargetData(x: 4, y: 1),
          TargetData(x: 4, y: 4),
        ],
      ),

      // ========== Level 3: First Mirror ==========
      const LevelData(
        id: 3,
        name: 'Reflect',
        width: 6,
        height: 6,
        lasers: [
          LaserData(x: 1, y: 1, direction: Direction.right, color: LaserColor.red),
        ],
        walls: [],
        targets: [
          TargetData(x: 1, y: 4),
        ],
        mirrors: [
          MirrorData(x: 4, y: 1, type: MirrorType.backward),
          MirrorData(x: 4, y: 4, type: MirrorType.forward),
        ],
      ),

      // ========== Level 4: Rotate to Win ==========
      const LevelData(
        id: 4,
        name: 'Rotate',
        width: 6,
        height: 6,
        lasers: [
          LaserData(x: 0, y: 2, direction: Direction.right, color: LaserColor.blue),
        ],
        walls: [
          WallData(x: 4, y: 2),
        ],
        targets: [
          TargetData(x: 5, y: 4),
        ],
        mirrors: [
          MirrorData(x: 3, y: 2, type: MirrorType.forward, rotatable: true),
          MirrorData(x: 3, y: 4, type: MirrorType.backward, rotatable: true),
        ],
      ),

      // ========== Level 5: Order Matters ==========
      const LevelData(
        id: 5,
        name: 'Timing',
        width: 7,
        height: 7,
        lasers: [
          LaserData(x: 0, y: 3, direction: Direction.right, color: LaserColor.red),
          LaserData(x: 6, y: 3, direction: Direction.left, color: LaserColor.green),
        ],
        walls: [],
        targets: [
          TargetData(x: 3, y: 0),
          TargetData(x: 3, y: 6),
        ],
        mirrors: [
          MirrorData(x: 2, y: 3, type: MirrorType.forward, rotatable: false),
          MirrorData(x: 4, y: 3, type: MirrorType.forward, rotatable: false),
        ],
      ),

      // ========== Level 6: Color Match ==========
      const LevelData(
        id: 6,
        name: 'Color Code',
        width: 7,
        height: 7,
        lasers: [
          LaserData(x: 0, y: 1, direction: Direction.right, color: LaserColor.red),
          LaserData(x: 0, y: 5, direction: Direction.right, color: LaserColor.blue),
        ],
        walls: [
          WallData(x: 3, y: 2),
          WallData(x: 3, y: 4),
        ],
        targets: [
          TargetData(x: 6, y: 1, requiredColor: LaserColor.red),
          TargetData(x: 6, y: 5, requiredColor: LaserColor.blue),
        ],
        mirrors: [
          MirrorData(x: 2, y: 1, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 2, y: 5, type: MirrorType.forward, rotatable: true),
          MirrorData(x: 4, y: 3, type: MirrorType.forward, rotatable: true),
        ],
      ),

      // ========== Level 7: Maze ==========
      const LevelData(
        id: 7,
        name: 'Laser Maze',
        width: 7,
        height: 7,
        lasers: [
          LaserData(x: 0, y: 0, direction: Direction.right, color: LaserColor.yellow),
        ],
        walls: [
          WallData(x: 2, y: 0),
          WallData(x: 2, y: 1),
          WallData(x: 4, y: 2),
          WallData(x: 4, y: 3),
          WallData(x: 4, y: 4),
          WallData(x: 2, y: 5),
          WallData(x: 2, y: 6),
        ],
        targets: [
          TargetData(x: 6, y: 6),
        ],
        mirrors: [
          MirrorData(x: 1, y: 0, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 1, y: 4, type: MirrorType.forward, rotatable: true),
          MirrorData(x: 3, y: 4, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 3, y: 6, type: MirrorType.forward, rotatable: false),
        ],
      ),

      // ========== Level 8: Chain Reaction ==========
      const LevelData(
        id: 8,
        name: 'Chain',
        width: 7,
        height: 7,
        lasers: [
          LaserData(x: 0, y: 3, direction: Direction.right, color: LaserColor.purple),
        ],
        walls: [
          WallData(x: 3, y: 1),
          WallData(x: 3, y: 5),
        ],
        targets: [
          TargetData(x: 6, y: 3),
        ],
        mirrors: [
          MirrorData(x: 2, y: 3, type: MirrorType.forward, rotatable: true),
          MirrorData(x: 2, y: 0, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 5, y: 0, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 5, y: 3, type: MirrorType.forward, rotatable: false),
        ],
      ),

      // ========== Level 9: Dangerous Path ==========
      const LevelData(
        id: 9,
        name: 'Danger Zone',
        width: 8,
        height: 8,
        lasers: [
          LaserData(x: 0, y: 0, direction: Direction.down, color: LaserColor.red),
          LaserData(x: 7, y: 7, direction: Direction.up, color: LaserColor.green),
          LaserData(x: 4, y: 3, direction: Direction.right, color: LaserColor.blue),
        ],
        walls: [
          WallData(x: 2, y: 2),
          WallData(x: 5, y: 5),
        ],
        targets: [
          TargetData(x: 0, y: 7),
          TargetData(x: 7, y: 0),
          TargetData(x: 7, y: 3),
        ],
        mirrors: [
          MirrorData(x: 0, y: 4, type: MirrorType.forward, rotatable: true),
          MirrorData(x: 3, y: 7, type: MirrorType.forward, rotatable: true),
          MirrorData(x: 7, y: 4, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 4, y: 0, type: MirrorType.backward, rotatable: true),
        ],
      ),

      // ========== Level 10: Grand Finale ==========
      const LevelData(
        id: 10,
        name: 'Finale',
        width: 8,
        height: 8,
        lasers: [
          LaserData(x: 0, y: 0, direction: Direction.right, color: LaserColor.red),
          LaserData(x: 7, y: 0, direction: Direction.down, color: LaserColor.green),
          LaserData(x: 7, y: 7, direction: Direction.left, color: LaserColor.blue),
          LaserData(x: 0, y: 7, direction: Direction.up, color: LaserColor.yellow),
        ],
        walls: [
          WallData(x: 3, y: 3),
          WallData(x: 4, y: 3),
          WallData(x: 3, y: 4),
          WallData(x: 4, y: 4),
        ],
        targets: [
          TargetData(x: 3, y: 0, requiredColor: LaserColor.red),
          TargetData(x: 7, y: 4, requiredColor: LaserColor.green),
          TargetData(x: 4, y: 7, requiredColor: LaserColor.blue),
          TargetData(x: 0, y: 3, requiredColor: LaserColor.yellow),
        ],
        mirrors: [
          MirrorData(x: 2, y: 0, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 2, y: 2, type: MirrorType.forward, rotatable: true),
          MirrorData(x: 5, y: 2, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 7, y: 2, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 5, y: 5, type: MirrorType.forward, rotatable: true),
          MirrorData(x: 5, y: 7, type: MirrorType.forward, rotatable: true),
          MirrorData(x: 2, y: 5, type: MirrorType.backward, rotatable: true),
          MirrorData(x: 0, y: 5, type: MirrorType.forward, rotatable: true),
        ],
      ),
    ];
  }
}
