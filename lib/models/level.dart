import '../utils/constants.dart';

class LaserData {
  final int x;
  final int y;
  final Direction direction;
  final LaserColor color;

  const LaserData({
    required this.x,
    required this.y,
    required this.direction,
    this.color = LaserColor.red,
  });

  factory LaserData.fromJson(Map<String, dynamic> json) {
    return LaserData(
      x: json['x'] as int,
      y: json['y'] as int,
      direction: Direction.values.byName(json['direction'] as String),
      color: json['color'] != null
          ? LaserColor.values.byName(json['color'] as String)
          : LaserColor.red,
    );
  }
}

class WallData {
  final int x;
  final int y;

  const WallData({required this.x, required this.y});

  factory WallData.fromJson(Map<String, dynamic> json) {
    return WallData(
      x: json['x'] as int,
      y: json['y'] as int,
    );
  }
}

class TargetData {
  final int x;
  final int y;
  final LaserColor? requiredColor; // null이면 아무 색이나 OK

  const TargetData({
    required this.x,
    required this.y,
    this.requiredColor,
  });

  factory TargetData.fromJson(Map<String, dynamic> json) {
    return TargetData(
      x: json['x'] as int,
      y: json['y'] as int,
      requiredColor: json['requiredColor'] != null
          ? LaserColor.values.byName(json['requiredColor'] as String)
          : null,
    );
  }
}

class MirrorData {
  final int x;
  final int y;
  final MirrorType type;
  final bool rotatable; // 플레이어가 회전 가능한지

  const MirrorData({
    required this.x,
    required this.y,
    required this.type,
    this.rotatable = true,
  });

  factory MirrorData.fromJson(Map<String, dynamic> json) {
    return MirrorData(
      x: json['x'] as int,
      y: json['y'] as int,
      type: MirrorType.values.byName(json['type'] as String),
      rotatable: json['rotatable'] as bool? ?? true,
    );
  }
}

class LevelData {
  final int id;
  final String name;
  final int width;
  final int height;
  final List<LaserData> lasers;
  final List<WallData> walls;
  final List<TargetData> targets;
  final List<MirrorData> mirrors;

  const LevelData({
    required this.id,
    required this.name,
    required this.width,
    required this.height,
    required this.lasers,
    required this.walls,
    required this.targets,
    this.mirrors = const [],
  });

  factory LevelData.fromJson(Map<String, dynamic> json) {
    return LevelData(
      id: json['id'] as int,
      name: json['name'] as String,
      width: json['width'] as int,
      height: json['height'] as int,
      lasers: (json['lasers'] as List)
          .map((e) => LaserData.fromJson(e as Map<String, dynamic>))
          .toList(),
      walls: (json['walls'] as List)
          .map((e) => WallData.fromJson(e as Map<String, dynamic>))
          .toList(),
      targets: (json['targets'] as List)
          .map((e) => TargetData.fromJson(e as Map<String, dynamic>))
          .toList(),
      mirrors: json['mirrors'] != null
          ? (json['mirrors'] as List)
              .map((e) => MirrorData.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
    );
  }
}
