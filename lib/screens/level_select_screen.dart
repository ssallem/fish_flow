import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../game/managers/level_manager.dart';
import '../l10n/app_localizations.dart';
import '../models/chapter.dart';
import '../services/persistence_service.dart';
import '../services/ad_service.dart';
import '../utils/constants.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/laser_background.dart';
import 'game_screen.dart';

class LevelSelectScreen extends StatefulWidget {
  final int chapterId;

  const LevelSelectScreen({
    super.key,
    this.chapterId = 1,
  });

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  final Map<int, int> _stageStars = {};
  final Set<int> _adUnlockedStages = {}; // Stages unlocked by watching ads
  int _furthestStage = 1;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final persistence = PersistenceService();
    final gameState = await persistence.loadGameState();

    // Load stars for each stage
    for (int stage = 1; stage <= 10; stage++) {
      _stageStars[stage] = gameState.getStars(widget.chapterId, stage);
    }

    // Determine furthest unlocked stage
    _furthestStage = gameState.getFurthestStage(widget.chapterId);

    setState(() {
      _isLoading = false;
    });

    // ★ PRELOAD: Start preloading first few unlocked stages in background
    final levelManager = LevelManager();
    for (int stage = 1; stage <= math.min(_furthestStage + 1, 3); stage++) {
      levelManager.preloadLevel(widget.chapterId, stage);
    }
  }

  void _startStage(int stage) async {
    final levelManager = LevelManager();

    // Show loading dialog while generating level
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A2942), Color(0xFF0D1117)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: GameConstants.targetColor.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'CH${widget.chapterId} - Stage $stage',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 50,
                  height: 50,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      GameConstants.targetColor,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppLocalizations.of(context).loading,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Generate level in background
    levelManager.setChapterAndStage(widget.chapterId, stage);
    await levelManager.getLevelDataAsync(widget.chapterId, stage);

    // Close loading dialog
    if (mounted) Navigator.of(context).pop();

    // Navigate to game screen
    if (mounted) {
      Navigator.of(context)
          .push(
        MaterialPageRoute(
          builder: (context) => const GameScreen(),
        ),
      )
          .then((_) {
        // Refresh when returning
        _loadProgress();
      });
    }
  }

  void _showAdUnlockDialog(int stage) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1A2942),
                Color(0xFF0D1117),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: GameConstants.yellowLaserColor.withValues(alpha: 0.5),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: GameConstants.yellowLaserColor.withValues(alpha: 0.3),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Lock icon with glow
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      GameConstants.yellowLaserColor.withValues(alpha: 0.3),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.lock_open,
                  size: 45,
                  color: GameConstants.yellowLaserColor,
                ),
              ),
              const SizedBox(height: 20),

              Text(
                AppLocalizations.of(context).unlockStage(stage),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),

              Text(
                AppLocalizations.of(context).watchAdToUnlock,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: GameConstants.greenLaserColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: GameConstants.greenLaserColor,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AppLocalizations.of(context).freeStages,
                      style: const TextStyle(
                        fontSize: 12,
                        color: GameConstants.greenLaserColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Cancel button
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          child: Text(
                            AppLocalizations.of(context).cancel,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Watch Ad button
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        colors: [
                          GameConstants.yellowLaserColor,
                          Color(0xFFFF8800),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: GameConstants.yellowLaserColor.withValues(alpha: 0.4),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () async {
                          Navigator.of(context).pop();
                          await _watchAdAndUnlock(stage);
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.play_circle_filled,
                                color: Colors.black87,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppLocalizations.of(context).watchAd,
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
    );
  }

  Future<void> _watchAdAndUnlock(int stage) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          color: GameConstants.yellowLaserColor,
        ),
      ),
    );

    // Watch the ad
    final adService = AdService();
    bool adCompleted = false;
    final success = await adService.showRewardedAd(
      onRewarded: () {
        adCompleted = true;
      },
    );

    // Close loading
    if (mounted) Navigator.of(context).pop();

    if (success) {
      setState(() {
        _adUnlockedStages.add(stage);
      });
      // Start the stage
      _startStage(stage);
    } else {
      // Show error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).adLoadFailed),
            backgroundColor: GameConstants.redLaserColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final levelManager = LevelManager();
    final chapter = ChapterConfigs.getChapter(widget.chapterId);

    return Scaffold(
      body: LaserBackground(
        intensity: 0.5,
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            AppLocalizations.of(context).chapter(widget.chapterId),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white54,
                              letterSpacing: 2,
                            ),
                          ),
                          Text(
                            chapter.name.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Chapter stars
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF21262D),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star,
                            color: Color(0xFFFFD700),
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${_stageStars.values.fold(0, (a, b) => a + b)}/30',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Stage grid
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFFFF0040),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.9,
                          ),
                          itemCount: 10,
                          itemBuilder: (context, index) {
                            final stage = index + 1;
                            final stars = _stageStars[stage] ?? 0;
                            final isUnlocked = stage <= _furthestStage;
                            final isCompleted = stars > 0;

                            // Stage 1-3 are free, Stage 4+ needs ad if not completed
                            final needsAdUnlock = stage > 3 &&
                                !isCompleted &&
                                !_adUnlockedStages.contains(stage);

                            return _StageButton(
                              chapterId: widget.chapterId,
                              stageNumber: stage,
                              stars: stars,
                              isUnlocked: isUnlocked,
                              isCompleted: isCompleted,
                              needsAdUnlock: needsAdUnlock,
                              onTap: isUnlocked
                                  ? () {
                                      if (needsAdUnlock) {
                                        _showAdUnlockDialog(stage);
                                      } else {
                                        _startStage(stage);
                                      }
                                    }
                                  : null,
                            );
                          },
                        ),
                      ),
              ),

              // Banner ad
              const BannerAdWidget(),
            ],
          ),
        ),
      ),
    );
  }
}

class _StageButton extends StatelessWidget {
  final int chapterId;
  final int stageNumber;
  final int stars;
  final bool isUnlocked;
  final bool isCompleted;
  final bool needsAdUnlock;
  final VoidCallback? onTap;

  const _StageButton({
    required this.chapterId,
    required this.stageNumber,
    required this.stars,
    required this.isUnlocked,
    required this.isCompleted,
    this.needsAdUnlock = false,
    this.onTap,
  });

  // Different icons for each stage
  static const List<IconData> stageIcons = [
    Icons.play_arrow,        // Stage 1: Start
    Icons.trending_up,       // Stage 2: Progress
    Icons.flash_on,          // Stage 3: Lightning
    Icons.whatshot,          // Stage 4: Fire
    Icons.bolt,              // Stage 5: Bolt
    Icons.diamond,           // Stage 6: Diamond
    Icons.auto_awesome,      // Stage 7: Sparkle
    Icons.local_fire_department, // Stage 8: Flame
    Icons.military_tech,     // Stage 9: Medal
    Icons.emoji_events,      // Stage 10: Trophy
  ];

  @override
  Widget build(BuildContext context) {
    final colors = [
      GameConstants.redLaserColor,
      GameConstants.greenLaserColor,
      GameConstants.blueLaserColor,
      GameConstants.yellowLaserColor,
      GameConstants.purpleLaserColor,
    ];
    final color = colors[(stageNumber - 1) % colors.length];
    final icon = stageIcons[(stageNumber - 1) % stageIcons.length];

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isUnlocked
                  ? (isCompleted
                      ? color.withValues(alpha: 0.7)
                      : const Color(0xFF30363D))
                  : const Color(0xFF21262D),
              width: isCompleted ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(
            children: [
              // Background pattern
              Positioned.fill(
                child: CustomPaint(
                  painter: _StageBackgroundPainter(
                    stageNumber: stageNumber,
                    color: color,
                    isUnlocked: isUnlocked,
                    isCompleted: isCompleted,
                  ),
                ),
              ),
              // Lock overlay
              if (!isUnlocked)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.black.withValues(alpha: 0.4),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.lock,
                        color: Colors.white.withValues(alpha: 0.3),
                        size: 28,
                      ),
                    ),
                  ),
                ),

              // Content
              if (isUnlocked)
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Stage icon
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isCompleted
                            ? color.withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.1),
                        border: Border.all(
                          color: isCompleted
                              ? color.withValues(alpha: 0.5)
                              : Colors.white.withValues(alpha: 0.2),
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        icon,
                        color: isCompleted ? color : Colors.white70,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Stage number
                    Text(
                      AppLocalizations.of(context).stage(stageNumber),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isCompleted
                            ? color
                            : Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Stars or Ad indicator
                    if (needsAdUnlock)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: GameConstants.yellowLaserColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: GameConstants.yellowLaserColor.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.play_circle_outline,
                              color: GameConstants.yellowLaserColor,
                              size: 12,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              AppLocalizations.of(context).stageAd,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: GameConstants.yellowLaserColor,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          3,
                          (index) => Icon(
                            index < stars ? Icons.star : Icons.star_border,
                            color: index < stars
                                ? const Color(0xFFFFD700)
                                : Colors.white.withValues(alpha: 0.3),
                            size: 14,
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
    );
  }
}

// Stage background painter with unique patterns for each stage
class _StageBackgroundPainter extends CustomPainter {
  final int stageNumber;
  final Color color;
  final bool isUnlocked;
  final bool isCompleted;

  _StageBackgroundPainter({
    required this.stageNumber,
    required this.color,
    required this.isUnlocked,
    required this.isCompleted,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = isUnlocked ? const Color(0xFF21262D) : const Color(0xFF161B22);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    if (!isUnlocked) return;

    final opacity = isCompleted ? 0.25 : 0.12;
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: opacity * 0.5)
      ..style = PaintingStyle.fill;

    switch (stageNumber) {
      case 1:
        _drawSingleBeam(canvas, size, paint);
        break;
      case 2:
        _drawDoubleBeam(canvas, size, paint);
        break;
      case 3:
        _drawTripleBeam(canvas, size, paint);
        break;
      case 4:
        _drawReflection(canvas, size, paint);
        break;
      case 5:
        _drawCrossBeams(canvas, size, paint);
        break;
      case 6:
        _drawDiamond(canvas, size, paint, fillPaint);
        break;
      case 7:
        _drawStarburst(canvas, size, paint);
        break;
      case 8:
        _drawSpiral(canvas, size, paint);
        break;
      case 9:
        _drawConvergent(canvas, size, paint);
        break;
      case 10:
        _drawCrown(canvas, size, paint, fillPaint);
        break;
    }
  }

  void _drawSingleBeam(Canvas canvas, Size size, Paint paint) {
    final path = Path()
      ..moveTo(0, size.height * 0.7)
      ..lineTo(size.width, size.height * 0.3);
    canvas.drawPath(path, paint);
  }

  void _drawDoubleBeam(Canvas canvas, Size size, Paint paint) {
    canvas.drawLine(
      Offset(0, size.height * 0.3),
      Offset(size.width, size.height * 0.5),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.7),
      Offset(size.width, size.height * 0.5),
      paint,
    );
  }

  void _drawTripleBeam(Canvas canvas, Size size, Paint paint) {
    canvas.drawLine(
      Offset(0, size.height * 0.2),
      Offset(size.width * 0.5, size.height * 0.5),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width * 0.5, size.height * 0.5),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.8),
      Offset(size.width * 0.5, size.height * 0.5),
      paint,
    );
  }

  void _drawReflection(Canvas canvas, Size size, Paint paint) {
    // Incoming beam
    canvas.drawLine(
      Offset(0, size.height * 0.3),
      Offset(size.width * 0.5, size.height * 0.5),
      paint,
    );
    // Reflected beam
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.5),
      Offset(size.width, size.height * 0.3),
      paint,
    );
    // Mirror line
    paint.strokeWidth = 3;
    canvas.drawLine(
      Offset(size.width * 0.35, size.height * 0.35),
      Offset(size.width * 0.65, size.height * 0.65),
      paint,
    );
  }

  void _drawCrossBeams(Canvas canvas, Size size, Paint paint) {
    canvas.drawLine(
      Offset(0, 0),
      Offset(size.width, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(0, size.height),
      paint,
    );
  }

  void _drawDiamond(Canvas canvas, Size size, Paint paint, Paint fillPaint) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.3;

    final path = Path()
      ..moveTo(cx, cy - r)
      ..lineTo(cx + r, cy)
      ..lineTo(cx, cy + r)
      ..lineTo(cx - r, cy)
      ..close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, paint);
  }

  void _drawStarburst(Canvas canvas, Size size, Paint paint) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.4;

    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      canvas.drawLine(
        Offset(cx, cy),
        Offset(cx + r * math.cos(angle), cy + r * math.sin(angle)),
        paint,
      );
    }
  }

  void _drawSpiral(Canvas canvas, Size size, Paint paint) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final path = Path();

    for (double t = 0; t < 4 * math.pi; t += 0.1) {
      final r = t * 3;
      final x = cx + r * math.cos(t);
      final y = cy + r * math.sin(t);
      if (t == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  void _drawConvergent(Canvas canvas, Size size, Paint paint) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Beams from corners to center
    canvas.drawLine(Offset(0, 0), Offset(cx, cy), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(cx, cy), paint);
    canvas.drawLine(Offset(0, size.height), Offset(cx, cy), paint);
    canvas.drawLine(Offset(size.width, size.height), Offset(cx, cy), paint);

    // Center glow circle
    paint.style = PaintingStyle.fill;
    paint.color = paint.color.withValues(alpha: 0.3);
    canvas.drawCircle(Offset(cx, cy), 8, paint);
  }

  void _drawCrown(Canvas canvas, Size size, Paint paint, Paint fillPaint) {
    final cx = size.width / 2;
    final baseY = size.height * 0.7;
    final topY = size.height * 0.25;
    final w = size.width * 0.35;

    final path = Path()
      ..moveTo(cx - w, baseY)
      ..lineTo(cx - w * 0.7, topY + 15)
      ..lineTo(cx - w * 0.35, baseY - 10)
      ..lineTo(cx, topY)
      ..lineTo(cx + w * 0.35, baseY - 10)
      ..lineTo(cx + w * 0.7, topY + 15)
      ..lineTo(cx + w, baseY)
      ..close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
