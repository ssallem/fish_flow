import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game/laser_game.dart';
import '../game/managers/level_manager.dart';
import '../game/managers/life_manager.dart';
import '../game/managers/item_manager.dart';
import '../game/generators/level_solver.dart';
import '../l10n/app_localizations.dart';
import '../models/item.dart';
import '../models/level.dart';
import '../services/ad_service.dart';
import '../services/persistence_service.dart';
import '../services/sound_service.dart';
import '../utils/constants.dart';
import '../widgets/banner_ad_widget.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  LaserGame? _game;
  bool _isLoadingLevel = true;
  int _hitCount = 0;
  int _totalTargets = 0;
  bool _showCompleteDialog = false;
  bool _showChapterCompleteDialog = false;
  bool _showFailDialog = false;
  bool _showNoLivesDialog = false;
  bool _showTutorial = false;
  int _earnedStars = 0;
  int _chapterTotalStars = 0;
  int _rotationCount = 0;
  bool _slowLaserActive = false;

  // Animation controllers for success dialog
  late AnimationController _successScaleController;
  late AnimationController _pulseController;
  late AnimationController _particleController;
  late Animation<double> _successScaleAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initGame();
    _checkTutorial();
  }

  Future<void> _checkTutorial() async {
    final persistence = PersistenceService();
    final shown = await persistence.getTutorialShown();
    final levelManager = LevelManager();

    // Show tutorial on first stage of first chapter if not shown before
    if (!shown && levelManager.currentChapter == 1 && levelManager.currentStage == 1) {
      setState(() {
        _showTutorial = true;
      });
    }
  }

  void _dismissTutorial() async {
    final persistence = PersistenceService();
    await persistence.setTutorialShown(true);
    setState(() {
      _showTutorial = false;
    });
  }

  void _initAnimations() {
    _successScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _successScaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _successScaleController,
        curve: Curves.elasticOut,
      ),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _successScaleController.dispose();
    _pulseController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  Future<void> _initGame() async {
    setState(() {
      _isLoadingLevel = true;
    });

    final levelManager = LevelManager();

    // Save last played position
    PersistenceService().setLastPlayed(
      levelManager.currentChapter,
      levelManager.currentStage,
    );

    // Generate level asynchronously (doesn't block UI)
    var level = await levelManager.currentLevelAsync;

    // Verify level is solvable
    var solver = LevelSolver(level);
    int regenerateAttempts = 0;

    while (!solver.isSolvable() && regenerateAttempts < 3) {
      regenerateAttempts++;
      levelManager.regenerateCurrentLevel();
      level = await levelManager.currentLevelAsync;
      solver = LevelSolver(level);
    }

    if (!mounted) return;

    setState(() {
      _game = LaserGame(
        currentLevel: level,
        onLevelComplete: _onLevelComplete,
        onLevelFailed: _onLevelFailed,
        onProgressUpdate: _onProgressUpdate,
        onMirrorRotatedCallback: _onMirrorRotated,
      );
      _totalTargets = level.targets.length;
      _rotationCount = 0;
      _slowLaserActive = false;
      _isLoadingLevel = false;
    });

    // Show warning if still not solvable (should never happen with fallback)
    if (!solver.isSolvable()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).warning),
              backgroundColor: Colors.orange,
            ),
          );
        }
      });
    }
  }

  void _onMirrorRotated() {
    setState(() {
      _rotationCount++;
    });
  }

  void _onProgressUpdate(int hit, int total) {
    setState(() {
      _hitCount = hit;
      _totalTargets = total;
    });
  }

  Future<void> _onLevelComplete() async {
    final levelManager = LevelManager();
    final soundService = SoundService();
    final minimumMoves = levelManager.getMinimumMoves(
      levelManager.currentChapter,
      levelManager.currentStage,
    );

    // Calculate stars
    int stars;
    if (_rotationCount <= minimumMoves) {
      stars = 3;
    } else if (_rotationCount <= (minimumMoves * 1.5).ceil()) {
      stars = 2;
    } else {
      stars = 1;
    }

    // ★ PRELOAD NEXT LEVEL IN BACKGROUND (while showing success dialog)
    levelManager.preloadNextLevel();

    // Save progress
    final persistence = PersistenceService();
    await persistence.updateStageCompletion(
      chapter: levelManager.currentChapter,
      stage: levelManager.currentStage,
      stars: stars,
      moves: _rotationCount,
    );

    // Check if this is the last stage of the chapter (Stage 10)
    final isChapterComplete = levelManager.currentStage == 10;

    if (isChapterComplete) {
      // Calculate total stars for this chapter
      final gameState = await persistence.loadGameState();
      _chapterTotalStars = 0;
      for (int s = 1; s <= 10; s++) {
        _chapterTotalStars += gameState.getStars(levelManager.currentChapter, s);
      }
      // Play chapter complete sound
      soundService.playChapterComplete();
      // Preload first stage of next chapter
      if (levelManager.currentChapter < 10) {
        levelManager.preloadLevel(levelManager.currentChapter + 1, 1);
      }
    } else {
      // Play stage complete sound
      soundService.playStageComplete();
    }

    setState(() {
      _earnedStars = stars;
      if (isChapterComplete) {
        _showChapterCompleteDialog = true;
      } else {
        _showCompleteDialog = true;
      }
    });

    // Start success animation
    _successScaleController.forward(from: 0);
  }

  Future<void> _onLevelFailed() async {
    final lifeManager = context.read<LifeManager>();
    await lifeManager.loseLife();

    // Play fail sound
    SoundService().playStageFail();

    setState(() {
      if (lifeManager.hasLives) {
        _showFailDialog = true;
      } else {
        _showNoLivesDialog = true;
      }
    });
  }

  Future<void> _restartLevel({bool deductLife = false}) async {
    if (deductLife) {
      final lifeManager = context.read<LifeManager>();
      if (!lifeManager.hasLives) {
        setState(() {
          _showNoLivesDialog = true;
        });
        return;
      }
      await lifeManager.loseLife();
    }

    setState(() {
      _showCompleteDialog = false;
      _showChapterCompleteDialog = false;
      _showFailDialog = false;
      _showNoLivesDialog = false;
      _hitCount = 0;
      _rotationCount = 0;
      _slowLaserActive = false;
    });
    _game?.restartLevel();
  }

  Future<void> _forceRegenerateLevel({bool deductLife = false}) async {
    if (deductLife) {
      final lifeManager = context.read<LifeManager>();
      if (!lifeManager.hasLives) {
        setState(() {
          _showNoLivesDialog = true;
        });
        return;
      }
      await lifeManager.loseLife();
    }

    // Regenerate with new random seed
    final levelManager = LevelManager();
    levelManager.regenerateCurrentLevel();

    setState(() {
      _showCompleteDialog = false;
      _showChapterCompleteDialog = false;
      _showFailDialog = false;
      _showNoLivesDialog = false;
      _hitCount = 0;
      _rotationCount = 0;
      _slowLaserActive = false;
    });
    await _initGame();
  }

  Future<void> _nextLevel() async {
    final levelManager = LevelManager();
    if (levelManager.hasNextLevel) {
      levelManager.nextStage();
      setState(() {
        _showCompleteDialog = false;
      });
      await _initGame();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _goToLevelSelect() {
    Navigator.of(context).pop();
  }

  Future<void> _goToNextChapter() async {
    final levelManager = LevelManager();
    final nextChapter = levelManager.currentChapter + 1;

    if (nextChapter <= 10) {
      levelManager.setChapterAndStage(nextChapter, 1);
      setState(() {
        _showChapterCompleteDialog = false;
      });
      await _initGame();
    } else {
      // All chapters completed - go back to chapter select
      Navigator.of(context).pop();
    }
  }

  void _stayInChapter() {
    setState(() {
      _showChapterCompleteDialog = false;
    });
    Navigator.of(context).pop();
  }

  void _watchAdForLife() async {
    final adService = AdService();
    final lifeManager = context.read<LifeManager>();

    final success = await adService.showRewardedAd(
      onRewarded: () async {
        await lifeManager.addLife();
      },
      onFailed: () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).adLoadFailed),
              backgroundColor: GameConstants.redLaserColor,
            ),
          );
        }
      },
    );

    if (success && mounted) {
      setState(() {
        _showNoLivesDialog = false;
        _showFailDialog = true;
      });
    }
  }

  void _useSlowLaser() async {
    final itemManager = context.read<ItemManager>();
    if (await itemManager.useItem(ItemType.slowLaser)) {
      SoundService().playItemUse();
      setState(() {
        _slowLaserActive = true;
      });
      // Apply to game - enables realtime mode where mirrors can be rotated during laser flight
      _game?.slowLaserActive = true;
    }
  }

  void _useHint() async {
    if (_game == null) return;

    final itemManager = context.read<ItemManager>();
    final levelManager = LevelManager();
    final solver = LevelSolver(levelManager.currentLevel);

    // First check if level is solvable
    final isSolvable = solver.isSolvable();
    if (!isSolvable) {
      // Level is unsolvable - show error and regenerate
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).levelBugRegenerate),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      // Force regenerate the level with new seed
      _forceRegenerateLevel();
      return;
    }

    if (await itemManager.useItem(ItemType.hint)) {
      SoundService().playItemUse();
      final hint = solver.getHint(_game!.mirrors.map((m) =>
        MirrorData(x: m.gridX, y: m.gridY, type: m.type, rotatable: m.rotatable)
      ).toList());

      if (hint != null) {
        // Highlight the mirror that needs to be rotated
        _game!.highlightMirror(hint.x, hint.y);
      } else {
        // All mirrors are already correct - refund the hint
        await itemManager.addItem(ItemType.hint);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).allMirrorsCorrect),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final levelManager = LevelManager();

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: _goToLevelSelect,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'CH${levelManager.currentChapter} - Stage ${levelManager.currentStage}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF30363D),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${levelManager.currentLevel.width}x${levelManager.currentLevel.height}',
                    style: const TextStyle(
                      color: Color(0xFF58A6FF),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              levelManager.currentLevel.name,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
        actions: [
          // Lives display
          Consumer<LifeManager>(
            builder: (context, lifeManager, _) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.favorite,
                      color: lifeManager.hasLives
                          ? const Color(0xFFE91E63)
                          : Colors.grey,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${lifeManager.lives}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          // New map button (deducts life)
          IconButton(
            icon: const Icon(Icons.shuffle, color: Colors.white),
            onPressed: () => _forceRegenerateLevel(deductLife: true),
            tooltip: AppLocalizations.of(context).newMap,
          ),
          // Restart button (deducts life)
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => _restartLevel(deductLife: true),
            tooltip: AppLocalizations.of(context).restart,
          ),
        ],
      ),
      body: Column(
        children: [
          // Game area
          Expanded(
            child: Stack(
              children: [
                // Game with UI tightly bound
                Center(
                  child: _isLoadingLevel || _game == null
                      ? _buildLoadingIndicator()
                      : LayoutBuilder(
                    builder: (context, constraints) {
                      final gameWidth = _game!.gameSize.x;
                      final gameHeight = _game!.gameSize.y;
                      // Reserve space for UI elements (progress bar + items + hint)
                      const uiHeight = 100.0; // approx height for top and bottom UI
                      final availableWidth = constraints.maxWidth - 24;
                      final availableHeight = constraints.maxHeight - uiHeight;
                      final scaleX = availableWidth / gameWidth;
                      final scaleY = availableHeight / gameHeight;
                      final scale = (scaleX < scaleY ? scaleX : scaleY).clamp(0.5, 1.5);

                      final scaledWidth = gameWidth * scale;
                      final scaledHeight = gameHeight * scale;

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Progress - tight above game
                          Container(
                            width: scaledWidth,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            margin: const EdgeInsets.only(bottom: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF21262D),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Target hits
                                Icon(
                                  Icons.gps_fixed,
                                  color: _hitCount == _totalTargets
                                      ? GameConstants.targetColor
                                      : Colors.white54,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$_hitCount / $_totalTargets',
                                  style: TextStyle(
                                    color: _hitCount == _totalTargets
                                        ? GameConstants.targetColor
                                        : Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                // Divider
                                Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 10),
                                  width: 1,
                                  height: 16,
                                  color: Colors.white24,
                                ),
                                // Moves count
                                const Icon(
                                  Icons.rotate_right,
                                  color: Colors.white54,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$_rotationCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  AppLocalizations.of(context).moves,
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Game area
                          Container(
                            width: scaledWidth,
                            height: scaledHeight,
                            decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFF30363D), width: 2),
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: FittedBox(
                                fit: BoxFit.contain,
                                child: SizedBox(
                                  width: gameWidth,
                                  height: gameHeight,
                                  child: GameWidget(game: _game!),
                                ),
                              ),
                            ),
                          ),

                          // Items bar - tight below game
                          Container(
                            width: scaledWidth,
                            margin: const EdgeInsets.only(top: 6),
                            child: Consumer<ItemManager>(
                              builder: (context, itemManager, _) {
                                return Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _ItemButton(
                                      item: itemManager.getItem(ItemType.slowLaser),
                                      isActive: _slowLaserActive,
                                      onTap: _slowLaserActive ? null : _useSlowLaser,
                                    ),
                                    const SizedBox(width: 12),
                                    _ItemButton(
                                      item: itemManager.getItem(ItemType.hint),
                                      onTap: _useHint,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),

                          // Hint
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              AppLocalizations.of(context).tapToPlay,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

          // Success dialog
          if (_showCompleteDialog) _buildSuccessDialog(),

          // Chapter complete dialog
          if (_showChapterCompleteDialog) _buildChapterCompleteDialog(),

          // Fail dialog
          if (_showFailDialog) _buildFailDialog(),

          // No lives dialog
          if (_showNoLivesDialog) _buildNoLivesDialog(),

          // Tutorial overlay
          if (_showTutorial) _buildTutorialOverlay(),
        ],
      ),
    ),

    // Banner ad at bottom
    const BannerAdWidget(),
  ],
),
    );
  }

  Widget _buildSuccessDialog() {
    final levelManager = LevelManager();
    final stageIcon = _getStageIcon(levelManager.currentStage);
    final size = MediaQuery.of(context).size;

    return Stack(
      children: [
        // Dark overlay with fade
        AnimatedBuilder(
          animation: _successScaleController,
          builder: (context, child) {
            return Container(
              color: Colors.black.withValues(alpha: 0.85 * _successScaleController.value),
            );
          },
        ),

        // Laser beam particles in background
        AnimatedBuilder(
          animation: _particleController,
          builder: (context, child) {
            return CustomPaint(
              size: size,
              painter: _LaserParticlePainter(
                progress: _particleController.value,
                colors: [
                  GameConstants.redLaserColor,
                  GameConstants.blueLaserColor,
                  GameConstants.greenLaserColor,
                  GameConstants.yellowLaserColor,
                  GameConstants.purpleLaserColor,
                ],
              ),
            );
          },
        ),

        // Main dialog
        Center(
          child: AnimatedBuilder(
            animation: Listenable.merge([_successScaleAnimation, _pulseAnimation]),
            builder: (context, child) {
              return Transform.scale(
                scale: _successScaleAnimation.value,
                child: child,
              );
            },
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A2942),
                    Color(0xFF0D1117),
                    Color(0xFF1A2942),
                  ],
                  stops: [0.0, 0.5, 1.0],
                ),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: GameConstants.targetColor.withValues(alpha: 0.6),
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: GameConstants.targetColor.withValues(alpha: 0.4),
                    blurRadius: 50,
                    spreadRadius: 10,
                  ),
                  BoxShadow(
                    color: GameConstants.blueLaserColor.withValues(alpha: 0.2),
                    blurRadius: 80,
                    spreadRadius: 20,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Big pulsing success icon
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _pulseAnimation.value,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            GameConstants.targetColor.withValues(alpha: 0.4),
                            GameConstants.targetColor.withValues(alpha: 0.1),
                            Colors.transparent,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: GameConstants.targetColor.withValues(alpha: 0.5),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Icon(
                        stageIcon,
                        size: 70,
                        color: GameConstants.targetColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Stage number badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    decoration: BoxDecoration(
                      color: GameConstants.targetColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: GameConstants.targetColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      AppLocalizations.of(context).stageComplete(levelManager.currentStage),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: GameConstants.targetColor,
                        letterSpacing: 4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Big COMPLETE text with shadow
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [
                        Colors.white,
                        GameConstants.targetColor,
                        Colors.white,
                      ],
                    ).createShader(bounds),
                    child: Text(
                      AppLocalizations.of(context).complete,
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 4,
                        shadows: [
                          Shadow(
                            color: Colors.black,
                            blurRadius: 10,
                            offset: Offset(2, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Animated stars - bigger and with more effects
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (index) => TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: Duration(milliseconds: 600 + (index * 300)),
                        curve: Curves.elasticOut,
                        builder: (context, value, child) {
                          final isEarned = index < _earnedStars;
                          return Transform.scale(
                            scale: isEarned ? value : 0.6,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Container(
                                decoration: isEarned
                                    ? BoxDecoration(
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFFFD700).withValues(alpha: 0.6),
                                            blurRadius: 20,
                                            spreadRadius: 5,
                                          ),
                                        ],
                                      )
                                    : null,
                                child: Icon(
                                  isEarned ? Icons.star : Icons.star_border,
                                  color: isEarned
                                      ? const Color(0xFFFFD700)
                                      : Colors.white24,
                                  size: 60,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Stats with icon
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.rotate_right,
                          color: Colors.white.withValues(alpha: 0.7),
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$_rotationCount ${AppLocalizations.of(context).moves}',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.white.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Action buttons - bigger and more prominent
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Retry button
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 2,
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: _restartLevel,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.refresh,
                                    color: Colors.white.withValues(alpha: 0.8),
                                    size: 22,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    AppLocalizations.of(context).retry,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.8),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Next Stage button - glowing
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            colors: [
                              GameConstants.targetColor,
                              GameConstants.blueLaserColor,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: GameConstants.targetColor.withValues(alpha: 0.5),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: _nextLevel,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    levelManager.hasNextLevel
                                        ? AppLocalizations.of(context).nextStage
                                        : AppLocalizations.of(context).finish,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    levelManager.hasNextLevel
                                        ? Icons.arrow_forward
                                        : Icons.home,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  IconData _getStageIcon(int stage) {
    const icons = [
      Icons.play_arrow,
      Icons.trending_up,
      Icons.flash_on,
      Icons.whatshot,
      Icons.bolt,
      Icons.diamond,
      Icons.auto_awesome,
      Icons.local_fire_department,
      Icons.military_tech,
      Icons.emoji_events,
    ];
    return icons[(stage - 1) % icons.length];
  }

  Widget _buildChapterCompleteDialog() {
    final levelManager = LevelManager();
    final currentChapter = levelManager.currentChapter;
    final nextChapter = currentChapter + 1;
    final hasNextChapter = nextChapter <= 10;
    final size = MediaQuery.of(context).size;

    return Stack(
      children: [
        // Dark overlay
        AnimatedBuilder(
          animation: _successScaleController,
          builder: (context, child) {
            return Container(
              color: Colors.black.withValues(alpha: 0.9 * _successScaleController.value),
            );
          },
        ),

        // Celebration particles
        AnimatedBuilder(
          animation: _particleController,
          builder: (context, child) {
            return CustomPaint(
              size: size,
              painter: _LaserParticlePainter(
                progress: _particleController.value,
                colors: [
                  GameConstants.redLaserColor,
                  GameConstants.blueLaserColor,
                  GameConstants.greenLaserColor,
                  GameConstants.yellowLaserColor,
                  GameConstants.purpleLaserColor,
                ],
              ),
            );
          },
        ),

        // Main dialog
        Center(
          child: AnimatedBuilder(
            animation: _successScaleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _successScaleAnimation.value,
                child: child,
              );
            },
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF2D1B4E),
                    Color(0xFF1A1A2E),
                    Color(0xFF0D1117),
                  ],
                ),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: GameConstants.purpleLaserColor.withValues(alpha: 0.6),
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: GameConstants.purpleLaserColor.withValues(alpha: 0.4),
                    blurRadius: 50,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Trophy icon with glow
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _pulseAnimation.value,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFFFFD700).withValues(alpha: 0.4),
                            Colors.transparent,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFD700).withValues(alpha: 0.5),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.emoji_events,
                        size: 60,
                        color: Color(0xFFFFD700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Chapter complete text
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: GameConstants.purpleLaserColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      AppLocalizations.of(context).chapterComplete(currentChapter),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: GameConstants.purpleLaserColor,
                        letterSpacing: 3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [
                        Color(0xFFFFD700),
                        Color(0xFFFF8C00),
                        Color(0xFFFFD700),
                      ],
                    ).createShader(bounds),
                    child: Text(
                      AppLocalizations.of(context).complete,
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Chapter stars summary
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          AppLocalizations.of(context).chapterStars,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white54,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star,
                              color: Color(0xFFFFD700),
                              size: 32,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$_chapterTotalStars / 30',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Stage 10 stars
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${AppLocalizations.of(context).stage(10)}: ',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      ...List.generate(
                        3,
                        (index) => Icon(
                          index < _earnedStars ? Icons.star : Icons.star_border,
                          color: index < _earnedStars
                              ? const Color(0xFFFFD700)
                              : Colors.white24,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Next chapter prompt
                  if (hasNextChapter) ...[
                    Text(
                      AppLocalizations.of(context).continueToChapter(nextChapter),
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Action buttons
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Stay button
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 2,
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: _stayInChapter,
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.list,
                                    color: Colors.white.withValues(alpha: 0.8),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppLocalizations.of(context).stages,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.8),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Next chapter button
                      if (hasNextChapter)
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: const LinearGradient(
                              colors: [
                                GameConstants.purpleLaserColor,
                                Color(0xFFFF6B9D),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: GameConstants.purpleLaserColor.withValues(alpha: 0.5),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              onTap: _goToNextChapter,
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      AppLocalizations.of(context).chapter(nextChapter),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFFD700),
                                Color(0xFFFF8C00),
                              ],
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              onTap: _stayInChapter,
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.celebration,
                                      color: Colors.black87,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      AppLocalizations.of(context).allClear,
                                      style: const TextStyle(
                                        color: Colors.black87,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFailDialog() {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF21262D),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF30363D)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.close,
                size: 64,
                color: GameConstants.redLaserColor,
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).failed,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context).failMessage,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _restartLevel,
                style: ElevatedButton.styleFrom(
                  backgroundColor: GameConstants.redLaserColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
                child: Text(AppLocalizations.of(context).tryAgain),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoLivesDialog() {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF21262D),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF30363D)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.favorite_border,
                size: 64,
                color: Color(0xFFE91E63),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).noLivesLeft,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context).watchAdToContinue,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: _goToLevelSelect,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    child: Text(AppLocalizations.of(context).exit),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: _watchAdForLife,
                    icon: const Icon(Icons.play_circle_outline),
                    label: Text(AppLocalizations.of(context).watchAd),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE91E63),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTutorialOverlay() {
    return GestureDetector(
      onTap: _dismissTutorial,
      child: Container(
        color: Colors.black.withValues(alpha: 0.85),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Mirror icon with rotation indicator
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: GameConstants.blueLaserColor.withValues(alpha: 0.5),
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        Icons.change_history,
                        size: 64,
                        color: GameConstants.blueLaserColor,
                      ),
                      Positioned(
                        right: -8,
                        bottom: -8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: GameConstants.targetColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.touch_app,
                            size: 24,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Title
                const Text(
                  'HOW TO PLAY',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 24),

                // Instructions
                _buildTutorialStep(
                  icon: Icons.touch_app,
                  color: GameConstants.targetColor,
                  text: 'Tap mirrors to rotate them',
                ),
                const SizedBox(height: 16),
                _buildTutorialStep(
                  icon: Icons.play_arrow,
                  color: GameConstants.redLaserColor,
                  text: 'Tap laser to fire',
                ),
                const SizedBox(height: 16),
                _buildTutorialStep(
                  icon: Icons.gps_fixed,
                  color: GameConstants.greenLaserColor,
                  text: 'Guide laser to target',
                ),

                const SizedBox(height: 40),

                // Tap to continue
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: GameConstants.blueLaserColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: GameConstants.blueLaserColor.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Text(
                    'TAP TO START',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    final levelManager = LevelManager();
    final chapter = levelManager.currentChapter;
    final stage = levelManager.currentStage;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(32),
          margin: const EdgeInsets.symmetric(horizontal: 40),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1A2942),
                Color(0xFF0D1117),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: GameConstants.targetColor.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: GameConstants.targetColor.withValues(alpha: 0.2),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Chapter/Stage info
              Text(
                'CH$chapter - Stage $stage',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              // Animated loading indicator
              SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    GameConstants.targetColor,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                AppLocalizations.of(context).loading,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context).loadingSubtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTutorialStep({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 16),
        Text(
          text,
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }
}

class _ItemButton extends StatelessWidget {
  final Item item;
  final bool isActive;
  final VoidCallback? onTap;

  const _ItemButton({
    required this.item,
    this.isActive = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasItem = item.count > 0;
    final enabled = hasItem && onTap != null;

    return Material(
      color: isActive
          ? item.color.withValues(alpha: 0.3)
          : (enabled ? const Color(0xFF21262D) : const Color(0xFF161B22)),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive
                  ? item.color
                  : (enabled ? const Color(0xFF30363D) : Colors.transparent),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                item.icon,
                color: isActive
                    ? item.color
                    : (enabled ? item.color : Colors.grey),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                '${item.count}',
                style: TextStyle(
                  color: enabled ? Colors.white : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Laser particle effects for success animation
class _LaserParticlePainter extends CustomPainter {
  final double progress;
  final List<Color> colors;

  _LaserParticlePainter({
    required this.progress,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Draw radiating laser beams
    for (int i = 0; i < 12; i++) {
      final angle = (i / 12) * 3.14159 * 2 + progress * 3.14159 * 2;
      final color = colors[i % colors.length];

      final startRadius = 50.0 + (progress * 20);
      final endRadius = size.width * 0.7;

      final startX = centerX + startRadius * _cos(angle);
      final startY = centerY + startRadius * _sin(angle);
      final endX = centerX + endRadius * _cos(angle);
      final endY = centerY + endRadius * _sin(angle);

      // Glow effect
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.15)
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

      canvas.drawLine(
        Offset(startX, startY),
        Offset(endX, endY),
        glowPaint,
      );

      // Main beam
      final beamPaint = Paint()
        ..color = color.withValues(alpha: 0.3)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(startX, startY),
        Offset(endX, endY),
        beamPaint,
      );
    }

    // Draw floating particles
    for (int i = 0; i < 20; i++) {
      final particleProgress = (progress + i * 0.05) % 1.0;
      final angle = (i / 20) * 3.14159 * 2;
      final radius = 100 + particleProgress * 300;
      final alpha = (1.0 - particleProgress) * 0.6;

      final x = centerX + radius * _cos(angle + progress * 2);
      final y = centerY + radius * _sin(angle + progress * 2);

      final particlePaint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

      canvas.drawCircle(Offset(x, y), 4 * (1 - particleProgress) + 2, particlePaint);
    }
  }

  double _sin(double angle) => _fastSin(angle);
  double _cos(double angle) => _fastSin(angle + 1.5708);

  double _fastSin(double x) {
    // Normalize to -pi to pi
    x = x % 6.28318;
    if (x > 3.14159) x -= 6.28318;
    if (x < -3.14159) x += 6.28318;

    // Taylor series approximation
    final x2 = x * x;
    return x * (1 - x2 / 6 * (1 - x2 / 20 * (1 - x2 / 42)));
  }

  @override
  bool shouldRepaint(_LaserParticlePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
