/// Persistence service for saving and loading game state
library;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_state.dart';
import '../models/item.dart';

class PersistenceService {
  static final PersistenceService _instance = PersistenceService._internal();
  factory PersistenceService() => _instance;
  PersistenceService._internal();

  SharedPreferences? _prefs;

  // Storage keys
  static const String _keyGameState = 'game_state';
  static const String _keyLives = 'lives';
  static const String _keyTotalStars = 'total_stars';
  static const String _keyLastLifeRegen = 'last_life_regen';
  static const String _keyFirstLaunch = 'first_launch';
  static const String _keyLastChapter = 'last_chapter';
  static const String _keyLastStage = 'last_stage';
  static const String _keyTutorialShown = 'tutorial_shown';

  /// Initialize the service
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Check if preferences are initialized
  bool get isInitialized => _prefs != null;

  /// Load complete game state
  Future<GameState> loadGameState() async {
    await _ensureInitialized();

    final stateJson = _prefs!.getString(_keyGameState);
    if (stateJson != null) {
      try {
        return GameState.decode(stateJson);
      } catch (e) {
        // If parsing fails, return default state
        return const GameState();
      }
    }
    return const GameState();
  }

  /// Save complete game state
  Future<void> saveGameState(GameState state) async {
    await _ensureInitialized();
    await _prefs!.setString(_keyGameState, state.encode());
  }

  /// Quick access to lives (for frequent updates)
  Future<int> getLives() async {
    await _ensureInitialized();
    return _prefs!.getInt(_keyLives) ?? 3;
  }

  Future<void> setLives(int lives) async {
    await _ensureInitialized();
    await _prefs!.setInt(_keyLives, lives);
  }

  /// Quick access to total stars
  Future<int> getTotalStars() async {
    await _ensureInitialized();
    return _prefs!.getInt(_keyTotalStars) ?? 0;
  }

  Future<void> setTotalStars(int stars) async {
    await _ensureInitialized();
    await _prefs!.setInt(_keyTotalStars, stars);
  }

  /// Get last life regeneration time
  Future<DateTime?> getLastLifeRegenTime() async {
    await _ensureInitialized();
    final timestamp = _prefs!.getString(_keyLastLifeRegen);
    if (timestamp != null) {
      return DateTime.parse(timestamp);
    }
    return null;
  }

  Future<void> setLastLifeRegenTime(DateTime time) async {
    await _ensureInitialized();
    await _prefs!.setString(_keyLastLifeRegen, time.toIso8601String());
  }

  /// Check if this is first launch
  Future<bool> isFirstLaunch() async {
    await _ensureInitialized();
    return _prefs!.getBool(_keyFirstLaunch) ?? true;
  }

  Future<void> setFirstLaunchComplete() async {
    await _ensureInitialized();
    await _prefs!.setBool(_keyFirstLaunch, false);
  }

  /// Check if tutorial has been shown
  Future<bool> getTutorialShown() async {
    await _ensureInitialized();
    return _prefs!.getBool(_keyTutorialShown) ?? false;
  }

  Future<void> setTutorialShown(bool shown) async {
    await _ensureInitialized();
    await _prefs!.setBool(_keyTutorialShown, shown);
  }

  /// Get last played chapter
  Future<int> getLastChapter() async {
    await _ensureInitialized();
    return _prefs!.getInt(_keyLastChapter) ?? 1;
  }

  /// Get last played stage
  Future<int> getLastStage() async {
    await _ensureInitialized();
    return _prefs!.getInt(_keyLastStage) ?? 1;
  }

  /// Save last played position
  Future<void> setLastPlayed(int chapter, int stage) async {
    await _ensureInitialized();
    await _prefs!.setInt(_keyLastChapter, chapter);
    await _prefs!.setInt(_keyLastStage, stage);
  }

  /// Get/set stage stars
  String _stageKey(int chapter, int stage) => 'chapter_${chapter}_stage_${stage}_stars';

  Future<int> getStageStars(int chapter, int stage) async {
    await _ensureInitialized();
    return _prefs!.getInt(_stageKey(chapter, stage)) ?? 0;
  }

  Future<void> setStageStars(int chapter, int stage, int stars) async {
    await _ensureInitialized();
    await _prefs!.setInt(_stageKey(chapter, stage), stars);
  }

  /// Get/set item counts
  String _itemKey(ItemType type) => 'item_${type.key}';

  Future<int> getItemCount(ItemType type) async {
    await _ensureInitialized();
    return _prefs!.getInt(_itemKey(type)) ?? 0;
  }

  Future<void> setItemCount(ItemType type, int count) async {
    await _ensureInitialized();
    await _prefs!.setInt(_itemKey(type), count);
  }

  /// Get all item counts
  Future<Map<ItemType, int>> getAllItems() async {
    await _ensureInitialized();
    final items = <ItemType, int>{};
    for (final type in ItemType.values) {
      items[type] = await getItemCount(type);
    }
    return items;
  }

  /// Clear all data (for debugging/reset)
  Future<void> clearAll() async {
    await _ensureInitialized();
    await _prefs!.clear();
  }

  /// Ensure preferences are initialized
  Future<void> _ensureInitialized() async {
    if (_prefs == null) {
      await initialize();
    }
  }

  /// Update stage completion and recalculate total stars
  Future<void> updateStageCompletion({
    required int chapter,
    required int stage,
    required int stars,
    required int moves,
  }) async {
    await _ensureInitialized();

    // Load current state
    var state = await loadGameState();

    // Get or create chapter progress
    final chapterProgress = state.chapterProgress[chapter] ??
        const ChapterProgress(isUnlocked: true);

    // Get or create stage progress
    final existingStage = chapterProgress.stages[stage];
    final newStageProgress = StageProgress(
      isCompleted: true,
      stars: stars > (existingStage?.stars ?? 0) ? stars : existingStage?.stars ?? stars,
      bestMoves: existingStage == null || moves < existingStage.bestMoves
          ? moves
          : existingStage.bestMoves,
      completedAt: DateTime.now(),
    );

    // Update stages map
    final updatedStages = Map<int, StageProgress>.from(chapterProgress.stages);
    updatedStages[stage] = newStageProgress;

    // Update chapter progress map
    final updatedChapterProgress = Map<int, ChapterProgress>.from(state.chapterProgress);
    updatedChapterProgress[chapter] = chapterProgress.copyWith(
      isUnlocked: true,
      stages: updatedStages,
    );

    // Create updated state
    state = state.copyWith(
      chapterProgress: updatedChapterProgress,
      completedLevels: state.completedLevels + (existingStage?.isCompleted == true ? 0 : 1),
    );

    // Recalculate total stars
    final totalStars = state.calculateTotalStars();
    state = state.copyWith(totalStars: totalStars);

    // Save everything
    await saveGameState(state);
    await setTotalStars(totalStars);
    await setStageStars(chapter, stage, newStageProgress.stars);
  }
}
