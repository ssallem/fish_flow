/// Chapter and difficulty configuration models for Laser Escape game
/// 100 levels = 10 chapters x 10 stages
library;

class ChapterData {
  final int id;
  final String name;
  final String description;
  final int requiredStars; // Stars needed to unlock this chapter
  final DifficultyConfig difficulty;

  const ChapterData({
    required this.id,
    required this.name,
    required this.description,
    required this.requiredStars,
    required this.difficulty,
  });

  /// Total possible stars in a chapter (10 stages x 3 stars)
  static const int maxStarsPerChapter = 30;
}

class DifficultyConfig {
  final int minGridSize;
  final int maxGridSize;
  final int minLasers;
  final int maxLasers;
  final int minMirrors;
  final int maxMirrors;
  final int minWalls;
  final int maxWalls;
  final int minReflections; // Minimum number of reflections in path
  final int maxReflections; // Maximum number of reflections in path
  final double colorMatchRatio; // 0.0 to 1.0 - probability of color-matched targets
  final bool hasSlowLaserStages; // Chapter 8+ has slow laser mechanics

  const DifficultyConfig({
    required this.minGridSize,
    required this.maxGridSize,
    required this.minLasers,
    required this.maxLasers,
    required this.minMirrors,
    required this.maxMirrors,
    required this.minWalls,
    required this.maxWalls,
    required this.minReflections,
    required this.maxReflections,
    required this.colorMatchRatio,
    this.hasSlowLaserStages = false,
  });

  /// Get interpolated value based on stage (1-10)
  int getGridSize(int stage) {
    if (minGridSize == maxGridSize) return minGridSize;
    return minGridSize + ((maxGridSize - minGridSize) * (stage - 1) / 9).round();
  }

  int getLaserCount(int stage) {
    if (minLasers == maxLasers) return minLasers;
    return minLasers + ((maxLasers - minLasers) * (stage - 1) / 9).round();
  }

  int getMirrorCount(int stage) {
    if (minMirrors == maxMirrors) return minMirrors;
    return minMirrors + ((maxMirrors - minMirrors) * (stage - 1) / 9).round();
  }

  int getWallCount(int stage) {
    if (minWalls == maxWalls) return minWalls;
    return minWalls + ((maxWalls - minWalls) * (stage - 1) / 9).round();
  }

  int getReflectionCount(int stage) {
    if (minReflections == maxReflections) return minReflections;
    return minReflections + ((maxReflections - minReflections) * (stage - 1) / 9).round();
  }
}

/// Predefined chapter configurations
class ChapterConfigs {
  static const List<ChapterData> chapters = [
    // Chapter 1: Tutorial - 1 laser (6x6) - 기본 학습
    ChapterData(
      id: 1,
      name: 'First Light',
      description: 'Learn the basics of laser reflection',
      requiredStars: 0,
      difficulty: DifficultyConfig(
        minGridSize: 6,
        maxGridSize: 6,
        minLasers: 1,
        maxLasers: 1,
        minMirrors: 3,
        maxMirrors: 5,
        minWalls: 0,
        maxWalls: 1,
        minReflections: 2,
        maxReflections: 3,
        colorMatchRatio: 0.0,
      ),
    ),

    // Chapter 2: Reflection - 3 lasers (6x6)
    ChapterData(
      id: 2,
      name: 'Reflection',
      description: 'Master mirror rotation',
      requiredStars: 15,
      difficulty: DifficultyConfig(
        minGridSize: 6,
        maxGridSize: 6,
        minLasers: 3,
        maxLasers: 3,
        minMirrors: 5,
        maxMirrors: 7,
        minWalls: 1,
        maxWalls: 3,
        minReflections: 2,
        maxReflections: 3,
        colorMatchRatio: 0.0,
      ),
    ),

    // Chapter 3: Spectrum - 3 lasers (7x7)
    ChapterData(
      id: 3,
      name: 'Spectrum',
      description: 'Discover color matching',
      requiredStars: 30,
      difficulty: DifficultyConfig(
        minGridSize: 7,
        maxGridSize: 7,
        minLasers: 3,
        maxLasers: 3,
        minMirrors: 6,
        maxMirrors: 8,
        minWalls: 2,
        maxWalls: 3,
        minReflections: 2,
        maxReflections: 3,
        colorMatchRatio: 0.3,
      ),
    ),

    // Chapter 4: Expansion - 3 lasers (7x7)
    ChapterData(
      id: 4,
      name: 'Expansion',
      description: 'Navigate larger grids',
      requiredStars: 50,
      difficulty: DifficultyConfig(
        minGridSize: 7,
        maxGridSize: 7,
        minLasers: 3,
        maxLasers: 3,
        minMirrors: 6,
        maxMirrors: 8,
        minWalls: 2,
        maxWalls: 3,
        minReflections: 2,
        maxReflections: 3,
        colorMatchRatio: 0.3,
      ),
    ),

    // Chapter 5: Convergence - 4 lasers (8x8)
    ChapterData(
      id: 5,
      name: 'Convergence',
      description: 'Coordinate multiple lasers',
      requiredStars: 75,
      difficulty: DifficultyConfig(
        minGridSize: 8,
        maxGridSize: 8,
        minLasers: 4,
        maxLasers: 4,
        minMirrors: 8,
        maxMirrors: 10,
        minWalls: 2,
        maxWalls: 4,
        minReflections: 2,
        maxReflections: 3,
        colorMatchRatio: 0.5,
      ),
    ),

    // Chapter 6: Labyrinth - 4 lasers (8x8)
    ChapterData(
      id: 6,
      name: 'Labyrinth',
      description: 'Find your way through',
      requiredStars: 100,
      difficulty: DifficultyConfig(
        minGridSize: 8,
        maxGridSize: 8,
        minLasers: 4,
        maxLasers: 4,
        minMirrors: 9,
        maxMirrors: 11,
        minWalls: 3,
        maxWalls: 5,
        minReflections: 3,
        maxReflections: 4,
        colorMatchRatio: 0.6,
      ),
    ),

    // Chapter 7: Precision - 4 lasers (9x9)
    ChapterData(
      id: 7,
      name: 'Precision',
      description: 'Every angle matters',
      requiredStars: 130,
      difficulty: DifficultyConfig(
        minGridSize: 9,
        maxGridSize: 9,
        minLasers: 4,
        maxLasers: 4,
        minMirrors: 10,
        maxMirrors: 12,
        minWalls: 3,
        maxWalls: 5,
        minReflections: 3,
        maxReflections: 4,
        colorMatchRatio: 0.7,
      ),
    ),

    // Chapter 8: Velocity - 5 lasers + slow mechanics (10x10)
    ChapterData(
      id: 8,
      name: 'Velocity',
      description: 'Time your rotations',
      requiredStars: 165,
      difficulty: DifficultyConfig(
        minGridSize: 10,
        maxGridSize: 10,
        minLasers: 5,
        maxLasers: 5,
        minMirrors: 12,
        maxMirrors: 14,
        minWalls: 4,
        maxWalls: 6,
        minReflections: 4,
        maxReflections: 5,
        colorMatchRatio: 0.8,
        hasSlowLaserStages: true,
      ),
    ),

    // Chapter 9: Mastery - 5 lasers (10x10)
    ChapterData(
      id: 9,
      name: 'Mastery',
      description: 'Prove your skills',
      requiredStars: 200,
      difficulty: DifficultyConfig(
        minGridSize: 10,
        maxGridSize: 10,
        minLasers: 5,
        maxLasers: 5,
        minMirrors: 14,
        maxMirrors: 16,
        minWalls: 5,
        maxWalls: 7,
        minReflections: 4,
        maxReflections: 6,
        colorMatchRatio: 0.9,
      ),
    ),

    // Chapter 10: Finale - 5 lasers (10x10)
    ChapterData(
      id: 10,
      name: 'Finale',
      description: 'The ultimate challenge',
      requiredStars: 240,
      difficulty: DifficultyConfig(
        minGridSize: 10,
        maxGridSize: 10,
        minLasers: 5,
        maxLasers: 5,
        minMirrors: 15,
        maxMirrors: 18,
        minWalls: 6,
        maxWalls: 8,
        minReflections: 5,
        maxReflections: 6,
        colorMatchRatio: 1.0,
        hasSlowLaserStages: true,
      ),
    ),
  ];

  static ChapterData getChapter(int id) {
    return chapters.firstWhere(
      (c) => c.id == id,
      orElse: () => chapters.first,
    );
  }
}
