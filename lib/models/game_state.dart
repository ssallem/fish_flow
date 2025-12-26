/// Game state and progress tracking models
library;
import 'dart:convert';

class GameState {
  final int lives;
  final DateTime? lastLifeRegenTime;
  final Map<int, ChapterProgress> chapterProgress;
  final Map<String, int> items;
  final int totalStars;
  final int completedLevels;

  const GameState({
    this.lives = 3,
    this.lastLifeRegenTime,
    this.chapterProgress = const {},
    this.items = const {},
    this.totalStars = 0,
    this.completedLevels = 0,
  });

  GameState copyWith({
    int? lives,
    DateTime? lastLifeRegenTime,
    Map<int, ChapterProgress>? chapterProgress,
    Map<String, int>? items,
    int? totalStars,
    int? completedLevels,
  }) {
    return GameState(
      lives: lives ?? this.lives,
      lastLifeRegenTime: lastLifeRegenTime ?? this.lastLifeRegenTime,
      chapterProgress: chapterProgress ?? this.chapterProgress,
      items: items ?? this.items,
      totalStars: totalStars ?? this.totalStars,
      completedLevels: completedLevels ?? this.completedLevels,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lives': lives,
      'lastLifeRegenTime': lastLifeRegenTime?.toIso8601String(),
      'chapterProgress': chapterProgress.map(
        (key, value) => MapEntry(key.toString(), value.toJson()),
      ),
      'items': items,
      'totalStars': totalStars,
      'completedLevels': completedLevels,
    };
  }

  factory GameState.fromJson(Map<String, dynamic> json) {
    return GameState(
      lives: json['lives'] ?? 3,
      lastLifeRegenTime: json['lastLifeRegenTime'] != null
          ? DateTime.parse(json['lastLifeRegenTime'])
          : null,
      chapterProgress: (json['chapterProgress'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(
              int.parse(key),
              ChapterProgress.fromJson(value),
            ),
          ) ??
          {},
      items: Map<String, int>.from(json['items'] ?? {}),
      totalStars: json['totalStars'] ?? 0,
      completedLevels: json['completedLevels'] ?? 0,
    );
  }

  String encode() => jsonEncode(toJson());

  static GameState decode(String source) {
    return GameState.fromJson(jsonDecode(source));
  }

  /// Calculate total stars from chapter progress
  int calculateTotalStars() {
    int total = 0;
    for (final chapter in chapterProgress.values) {
      for (final stage in chapter.stages.values) {
        total += stage.stars;
      }
    }
    return total;
  }

  /// Get stars for a specific stage
  int getStars(int chapter, int stage) {
    return chapterProgress[chapter]?.stages[stage]?.stars ?? 0;
  }

  /// Check if a stage is completed
  bool isStageCompleted(int chapter, int stage) {
    return chapterProgress[chapter]?.stages[stage]?.isCompleted ?? false;
  }

  /// Check if a chapter is unlocked (requires previous chapter to be FULLY completed - all 10 stages)
  bool isChapterUnlocked(int chapterId) {
    // Chapter 1 is always unlocked
    if (chapterId <= 1) return true;

    // For chapters 2-10, check if previous chapter is fully completed (all 10 stages)
    final prevChapterId = chapterId - 1;

    // Previous chapter must exist in progress
    if (!chapterProgress.containsKey(prevChapterId)) {
      return false;
    }

    final prevChapter = chapterProgress[prevChapterId]!;

    // Count actually completed stages
    int completedCount = 0;
    for (final stage in prevChapter.stages.values) {
      if (stage.isCompleted == true) {
        completedCount++;
      }
    }

    // Must complete ALL 10 stages to unlock next chapter
    return completedCount >= 10;
  }

  /// Check if a chapter is fully completed (all 10 stages done)
  bool isChapterCompleted(int chapterId) {
    final chapter = chapterProgress[chapterId];
    if (chapter == null) return false;
    return chapter.completedStages >= 10;
  }

  /// Get the furthest unlocked stage in a chapter
  int getFurthestStage(int chapter) {
    final progress = chapterProgress[chapter];
    if (progress == null) return 1;

    int furthest = 1;
    for (int i = 1; i <= 10; i++) {
      if (progress.stages[i]?.isCompleted ?? false) {
        furthest = i + 1;
      }
    }
    return furthest.clamp(1, 10);
  }
}

class ChapterProgress {
  final bool isUnlocked;
  final Map<int, StageProgress> stages;

  const ChapterProgress({
    this.isUnlocked = false,
    this.stages = const {},
  });

  ChapterProgress copyWith({
    bool? isUnlocked,
    Map<int, StageProgress>? stages,
  }) {
    return ChapterProgress(
      isUnlocked: isUnlocked ?? this.isUnlocked,
      stages: stages ?? this.stages,
    );
  }

  int get totalStars {
    int total = 0;
    for (final stage in stages.values) {
      total += stage.stars;
    }
    return total;
  }

  int get completedStages {
    return stages.values.where((s) => s.isCompleted).length;
  }

  Map<String, dynamic> toJson() {
    return {
      'isUnlocked': isUnlocked,
      'stages': stages.map(
        (key, value) => MapEntry(key.toString(), value.toJson()),
      ),
    };
  }

  factory ChapterProgress.fromJson(Map<String, dynamic> json) {
    return ChapterProgress(
      isUnlocked: json['isUnlocked'] ?? false,
      stages: (json['stages'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(
              int.parse(key),
              StageProgress.fromJson(value),
            ),
          ) ??
          {},
    );
  }
}

class StageProgress {
  final bool isCompleted;
  final int stars; // 0-3
  final int bestMoves; // Best rotation count
  final DateTime? completedAt;

  const StageProgress({
    this.isCompleted = false,
    this.stars = 0,
    this.bestMoves = 0,
    this.completedAt,
  });

  StageProgress copyWith({
    bool? isCompleted,
    int? stars,
    int? bestMoves,
    DateTime? completedAt,
  }) {
    return StageProgress(
      isCompleted: isCompleted ?? this.isCompleted,
      stars: stars ?? this.stars,
      bestMoves: bestMoves ?? this.bestMoves,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isCompleted': isCompleted,
      'stars': stars,
      'bestMoves': bestMoves,
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  factory StageProgress.fromJson(Map<String, dynamic> json) {
    return StageProgress(
      isCompleted: json['isCompleted'] ?? false,
      stars: json['stars'] ?? 0,
      bestMoves: json['bestMoves'] ?? 0,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
    );
  }
}
