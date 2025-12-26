import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../models/level.dart';
import '../../models/chapter.dart';
import '../generators/level_generator.dart';
import '../generators/level_solver.dart';

/// Parameters for level generation in isolate
class _LevelGenerationParams {
  final int chapter;
  final int stage;
  final DifficultyConfig difficulty;
  final int seed;

  _LevelGenerationParams({
    required this.chapter,
    required this.stage,
    required this.difficulty,
    required this.seed,
  });
}

/// Result from level generation
class _LevelGenerationResult {
  final LevelData level;
  final int minimumMoves;

  _LevelGenerationResult({
    required this.level,
    required this.minimumMoves,
  });
}

/// Generate level in isolate (top-level function for compute)
_LevelGenerationResult _generateLevelIsolate(_LevelGenerationParams params) {
  LevelData level;
  LevelSolver solver;
  int attempts = 0;

  do {
    final generator = LevelGenerator(
      chapter: params.chapter,
      stage: params.stage,
      difficulty: params.difficulty,
      seed: params.seed + attempts * 100,
    );
    level = generator.generate();
    solver = LevelSolver(level);
    attempts++;
  } while (!solver.isSolvable() && attempts < 3);

  // Reuse the same solver instance for minimum moves
  final minMoves = solver.getMinimumMoves() ?? level.mirrors.length;

  return _LevelGenerationResult(
    level: level,
    minimumMoves: minMoves,
  );
}

class LevelManager {
  static final LevelManager _instance = LevelManager._internal();
  factory LevelManager() => _instance;
  LevelManager._internal();

  // Chapter system
  int _currentChapter = 1;
  int _currentStage = 1;

  // Level cache (generated on demand)
  final Map<String, LevelData> _levelCache = {};
  final Map<String, int> _minimumMovesCache = {};

  // Async generation tracking
  final Map<String, Future<_LevelGenerationResult>> _pendingGenerations = {};

  // Legacy support
  int _currentLevelIndex = 0;

  void initialize() {
    _levelCache.clear();
    _minimumMovesCache.clear();
    _pendingGenerations.clear();
    _currentChapter = 1;
    _currentStage = 1;
    _currentLevelIndex = 0;
  }

  // ==================== Preloading System ====================

  /// Preload next level in background (call after stage complete)
  void preloadNextLevel() {
    final nextChapter = _currentStage < 10 ? _currentChapter : _currentChapter + 1;
    final nextStage = _currentStage < 10 ? _currentStage + 1 : 1;

    if (nextChapter <= 10) {
      // Start preloading in background (fire and forget)
      getLevelDataAsync(nextChapter, nextStage);
    }
  }

  /// Preload specific level in background
  void preloadLevel(int chapter, int stage) {
    if (chapter >= 1 && chapter <= 10 && stage >= 1 && stage <= 10) {
      getLevelDataAsync(chapter, stage);
    }
  }

  /// Check if level is already cached
  bool isLevelCached(int chapter, int stage) {
    final key = '${chapter}_$stage';
    return _levelCache.containsKey(key);
  }

  /// Check if level is being generated
  bool isLevelGenerating(int chapter, int stage) {
    final key = '${chapter}_$stage';
    return _pendingGenerations.containsKey(key);
  }

  // ==================== Chapter System ====================

  /// Get all chapters
  List<ChapterData> get chapters => ChapterConfigs.chapters;

  /// Get current chapter
  int get currentChapter => _currentChapter;

  /// Get current stage
  int get currentStage => _currentStage;

  /// Get chapter data
  ChapterData getChapter(int id) => ChapterConfigs.getChapter(id);

  /// Set current chapter and stage
  void setChapterAndStage(int chapter, int stage) {
    _currentChapter = chapter.clamp(1, 10);
    _currentStage = stage.clamp(1, 10);
    _currentLevelIndex = (_currentChapter - 1) * 10 + (_currentStage - 1);
    // Don't clear cache - keep preloaded levels!
  }

  /// Go to next stage
  bool nextStage() {
    if (_currentStage < 10) {
      _currentStage++;
      _currentLevelIndex++;
      return true;
    } else if (_currentChapter < 10) {
      _currentChapter++;
      _currentStage = 1;
      _currentLevelIndex++;
      return true;
    }
    return false;
  }

  /// Get level data for chapter and stage (async - use for UI)
  Future<LevelData> getLevelDataAsync(int chapter, int stage) async {
    final key = '${chapter}_$stage';

    // Return from cache if available
    if (_levelCache.containsKey(key)) {
      return _levelCache[key]!;
    }

    // Wait for pending generation if exists
    if (_pendingGenerations.containsKey(key)) {
      final result = await _pendingGenerations[key]!;
      return result.level;
    }

    // Start new generation in isolate
    final chapterData = ChapterConfigs.getChapter(chapter);
    final random = Random();
    final randomSeed = DateTime.now().millisecondsSinceEpoch + random.nextInt(100000);

    final params = _LevelGenerationParams(
      chapter: chapter,
      stage: stage,
      difficulty: chapterData.difficulty,
      seed: randomSeed,
    );

    // Use compute to run in separate isolate
    final future = compute(_generateLevelIsolate, params);
    _pendingGenerations[key] = future;

    try {
      final result = await future;
      _levelCache[key] = result.level;
      _minimumMovesCache[key] = result.minimumMoves;
      return result.level;
    } finally {
      _pendingGenerations.remove(key);
    }
  }

  /// Get level data for chapter and stage (sync - for backward compatibility)
  /// Warning: This blocks the UI thread for complex levels
  LevelData getLevelData(int chapter, int stage) {
    final key = '${chapter}_$stage';

    if (!_levelCache.containsKey(key)) {
      final chapterData = ChapterConfigs.getChapter(chapter);

      // Generate random seed for unique level each time
      final random = Random();
      final randomSeed = DateTime.now().millisecondsSinceEpoch + random.nextInt(100000);

      // Generate and validate level with random seed
      LevelData level;
      LevelSolver solver;
      int attempts = 0;

      do {
        final generator = LevelGenerator(
          chapter: chapter,
          stage: stage,
          difficulty: chapterData.difficulty,
          seed: randomSeed + attempts * 100,
        );
        level = generator.generate();
        solver = LevelSolver(level);
        attempts++;
      } while (!solver.isSolvable() && attempts < 3);

      _levelCache[key] = level;

      // Reuse solver for minimum moves calculation
      final minMoves = solver.getMinimumMoves() ?? 0;
      _minimumMovesCache[key] = minMoves;
    }

    return _levelCache[key]!;
  }

  /// Force regenerate current level with new random seed
  void regenerateCurrentLevel() {
    final key = '${_currentChapter}_$_currentStage';
    _levelCache.remove(key);
    _minimumMovesCache.remove(key);
  }

  /// Get minimum moves for current level (for star calculation)
  int getMinimumMoves(int chapter, int stage) {
    final key = '${chapter}_$stage';
    if (!_minimumMovesCache.containsKey(key)) {
      // Ensure level is generated first
      getLevelData(chapter, stage);
    }
    return _minimumMovesCache[key] ?? 0;
  }

  /// Check if chapter is slow laser chapter
  bool isSlowLaserChapter(int chapter) {
    final chapterData = ChapterConfigs.getChapter(chapter);
    return chapterData.difficulty.hasSlowLaserStages;
  }

  // ==================== Legacy API (backward compatibility) ====================

  /// Get all levels (legacy - returns first 10 levels)
  List<LevelData> get levels {
    return List.generate(10, (i) => getLevelData(1, i + 1));
  }

  /// Current level index (legacy)
  int get currentLevelIndex => _currentLevelIndex;

  /// Current level (legacy + new)
  LevelData get currentLevel => getLevelData(_currentChapter, _currentStage);

  /// Current level async (preferred for UI)
  Future<LevelData> get currentLevelAsync => getLevelDataAsync(_currentChapter, _currentStage);

  /// Has next level (legacy)
  bool get hasNextLevel => _currentChapter < 10 || _currentStage < 10;

  /// Set level by index (legacy)
  void setLevel(int index) {
    if (index >= 0 && index < 100) {
      _currentChapter = (index ~/ 10) + 1;
      _currentStage = (index % 10) + 1;
      _currentLevelIndex = index;
    }
  }

  /// Next level (legacy)
  void nextLevel() {
    nextStage();
  }

  // ==================== Utility ====================

  /// Clear cache (for memory management)
  void clearCache() {
    _levelCache.clear();
    _minimumMovesCache.clear();
  }

  /// Preload levels for a chapter
  Future<void> preloadChapter(int chapter) async {
    for (int stage = 1; stage <= 10; stage++) {
      getLevelData(chapter, stage);
    }
  }
}
