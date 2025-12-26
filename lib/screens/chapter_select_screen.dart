import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game/managers/level_manager.dart';
import '../game/managers/life_manager.dart';
import '../l10n/app_localizations.dart';
import '../models/chapter.dart';
import '../services/persistence_service.dart';
import '../utils/constants.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/laser_background.dart';
import 'level_select_screen.dart';

class ChapterSelectScreen extends StatefulWidget {
  const ChapterSelectScreen({super.key});

  @override
  State<ChapterSelectScreen> createState() => _ChapterSelectScreenState();
}

class _ChapterSelectScreenState extends State<ChapterSelectScreen> {
  int _totalStars = 0;
  Map<int, int> _chapterStars = {}; // Stars per chapter
  Map<int, bool> _chapterUnlocked = {}; // Unlock status per chapter
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final persistence = PersistenceService();
    final gameState = await persistence.loadGameState();

    // Calculate total stars and unlock status from actual game state
    int total = 0;
    final chapterStars = <int, int>{};
    final chapterUnlocked = <int, bool>{};

    for (int ch = 1; ch <= 10; ch++) {
      int chStars = 0;
      for (int st = 1; st <= 10; st++) {
        chStars += gameState.getStars(ch, st);
      }
      chapterStars[ch] = chStars;
      total += chStars;
      // Use sequential unlock logic
      chapterUnlocked[ch] = gameState.isChapterUnlocked(ch);
    }

    setState(() {
      _totalStars = total;
      _chapterStars = chapterStars;
      _chapterUnlocked = chapterUnlocked;
      _isLoading = false;
    });

    // ★ PRELOAD: Preload first stage of first few unlocked chapters
    final levelManager = LevelManager();
    for (int ch = 1; ch <= 10; ch++) {
      if (chapterUnlocked[ch] == true) {
        levelManager.preloadLevel(ch, 1);
        if (ch >= 2) break; // Only preload first 2 unlocked chapters
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final chapters = ChapterConfigs.chapters;

    return Scaffold(
      body: LaserBackground(
        intensity: 0.6,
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
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            AppLocalizations.of(context).chapters,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 2,
                            ),
                          ),
                          if (GameConstants.devMode) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'DEV',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Total stars display
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF21262D),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.5),
                        ),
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
                            _isLoading ? '...' : '$_totalStars',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Lives display
              Consumer<LifeManager>(
                builder: (context, lifeManager, _) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        LifeManager.maxLives,
                        (index) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Icon(
                            index < lifeManager.lives
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: index < lifeManager.lives
                                ? const Color(0xFFE91E63)
                                : Colors.white.withValues(alpha: 0.3),
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Chapter grid
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.2,
                    ),
                    itemCount: chapters.length,
                    itemBuilder: (context, index) {
                      final chapter = chapters[index];
                      // Dev mode unlocks all chapters
                      final isUnlocked = GameConstants.devMode ||
                          (_chapterUnlocked[chapter.id] ?? (chapter.id == 1));
                      final earnedStars = _chapterStars[chapter.id] ?? 0;

                      return _ChapterCard(
                        chapter: chapter,
                        isUnlocked: isUnlocked,
                        earnedStars: earnedStars,
                        onTap: isUnlocked
                            ? () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => LevelSelectScreen(
                                      chapterId: chapter.id,
                                    ),
                                  ),
                                ).then((_) {
                                  // Refresh when returning
                                  _loadProgress();
                                });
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

class _ChapterCard extends StatelessWidget {
  final ChapterData chapter;
  final bool isUnlocked;
  final int earnedStars;
  final VoidCallback? onTap;

  const _ChapterCard({
    required this.chapter,
    required this.isUnlocked,
    required this.earnedStars,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = [
      GameConstants.redLaserColor,
      GameConstants.greenLaserColor,
      GameConstants.blueLaserColor,
      GameConstants.yellowLaserColor,
      GameConstants.purpleLaserColor,
    ];
    final color = colors[(chapter.id - 1) % colors.length];

    return Material(
      color: isUnlocked ? const Color(0xFF21262D) : const Color(0xFF161B22),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isUnlocked
                  ? color.withValues(alpha: 0.5)
                  : const Color(0xFF30363D),
              width: isUnlocked ? 2 : 1,
            ),
          ),
          child: Stack(
            children: [
              // Background decoration
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: CustomPaint(
                    painter: _ChapterBackgroundPainter(
                      chapterId: chapter.id,
                      color: color,
                      isUnlocked: isUnlocked,
                    ),
                  ),
                ),
              ),

              // Lock overlay
              if (!isUnlocked)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.black.withValues(alpha: 0.5),
                    ),
                  ),
                ),

              // Content
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Chapter number
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'CH ${chapter.id}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isUnlocked
                                ? color
                                : Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        if (!isUnlocked)
                          Icon(
                            Icons.lock,
                            color: Colors.white.withValues(alpha: 0.5),
                            size: 20,
                          ),
                      ],
                    ),
                    const Spacer(),

                    // Chapter name
                    Text(
                      chapter.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isUnlocked
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Description or unlock requirement
                    Text(
                      isUnlocked
                          ? chapter.description
                          : AppLocalizations.of(context).clearAllStages(chapter.id - 1),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),

                    // Stars progress (3 stars = 30/30, 2 stars = 20+, 1 star = 10+)
                    Row(
                      children: [
                        ...List.generate(
                          3,
                          (index) {
                            // Star thresholds: 10, 20, 30
                            final threshold = (index + 1) * 10;
                            final isFilled = earnedStars >= threshold;
                            return Padding(
                              padding: const EdgeInsets.only(right: 2),
                              child: Icon(
                                isFilled ? Icons.star : Icons.star_border,
                                color: const Color(0xFFFFD700).withValues(
                                  alpha: isUnlocked ? 1.0 : 0.3,
                                ),
                                size: 16,
                              ),
                            );
                          },
                        ),
                        const Spacer(),
                        Text(
                          '$earnedStars/30',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(
                              alpha: isUnlocked ? 0.7 : 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom painter for chapter card backgrounds
class _ChapterBackgroundPainter extends CustomPainter {
  final int chapterId;
  final Color color;
  final bool isUnlocked;

  _ChapterBackgroundPainter({
    required this.chapterId,
    required this.color,
    required this.isUnlocked,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.15 : 0.05)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.08 : 0.03);

    switch (chapterId) {
      case 1: // First Light - single laser beam
        _drawLaserBeam(canvas, size, paint);
        break;
      case 2: // Reflection - mirror pattern
        _drawMirrorPattern(canvas, size, paint);
        break;
      case 3: // Spectrum - color rays
        _drawSpectrumRays(canvas, size, paint);
        break;
      case 4: // Expansion - grid pattern
        _drawGridPattern(canvas, size, paint);
        break;
      case 5: // Convergence - converging lines
        _drawConvergingLines(canvas, size, paint);
        break;
      case 6: // Labyrinth - maze pattern
        _drawMazePattern(canvas, size, paint);
        break;
      case 7: // Precision - target crosshair
        _drawTargetCrosshair(canvas, size, paint, fillPaint);
        break;
      case 8: // Velocity - speed lines
        _drawSpeedLines(canvas, size, paint);
        break;
      case 9: // Mastery - star pattern
        _drawStarPattern(canvas, size, paint, fillPaint);
        break;
      case 10: // Finale - complex pattern
        _drawFinalePattern(canvas, size, paint);
        break;
    }
  }

  void _drawLaserBeam(Canvas canvas, Size size, Paint paint) {
    final beamPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.3 : 0.1)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    // Diagonal laser beam
    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.3),
      Offset(size.width * 0.9, size.height * 0.7),
      beamPaint,
    );

    // Glow effect
    final glowPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.1 : 0.03)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.3),
      Offset(size.width * 0.9, size.height * 0.7),
      glowPaint,
    );
  }

  void _drawMirrorPattern(Canvas canvas, Size size, Paint paint) {
    final beamPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.25 : 0.08)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // First beam
    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.2),
      Offset(size.width * 0.5, size.height * 0.5),
      beamPaint,
    );
    // Reflected beam
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.5),
      Offset(size.width * 0.9, size.height * 0.3),
      beamPaint,
    );

    // Mirror
    final mirrorPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.4 : 0.15)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.45, size.height * 0.55),
      Offset(size.width * 0.55, size.height * 0.45),
      mirrorPaint,
    );
  }

  void _drawSpectrumRays(Canvas canvas, Size size, Paint paint) {
    final colors = [
      Colors.red,
      Colors.orange,
      Colors.yellow,
      Colors.green,
      Colors.blue,
    ];

    for (int i = 0; i < 5; i++) {
      final rayPaint = Paint()
        ..color = colors[i].withValues(alpha: isUnlocked ? 0.2 : 0.06)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;

      final startY = size.height * (0.2 + i * 0.12);
      canvas.drawLine(
        Offset(size.width * 0.1, startY),
        Offset(size.width * 0.9, size.height * 0.5),
        rayPaint,
      );
    }
  }

  void _drawGridPattern(Canvas canvas, Size size, Paint paint) {
    final gridPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.15 : 0.05)
      ..strokeWidth = 1;

    for (int i = 1; i < 4; i++) {
      canvas.drawLine(
        Offset(size.width * i / 4, size.height * 0.2),
        Offset(size.width * i / 4, size.height * 0.8),
        gridPaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.2, size.height * (0.2 + i * 0.2)),
        Offset(size.width * 0.8, size.height * (0.2 + i * 0.2)),
        gridPaint,
      );
    }
  }

  void _drawConvergingLines(Canvas canvas, Size size, Paint paint) {
    final linePaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.2 : 0.07)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width * 0.7, size.height * 0.5);

    for (int i = 0; i < 5; i++) {
      final startY = size.height * (0.1 + i * 0.2);
      canvas.drawLine(
        Offset(size.width * 0.1, startY),
        center,
        linePaint,
      );
    }

    final circlePaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.25 : 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, 15, circlePaint);
  }

  void _drawMazePattern(Canvas canvas, Size size, Paint paint) {
    final mazePaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.2 : 0.07)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(size.width * 0.2, size.height * 0.2);
    path.lineTo(size.width * 0.2, size.height * 0.6);
    path.lineTo(size.width * 0.5, size.height * 0.6);
    path.lineTo(size.width * 0.5, size.height * 0.3);
    path.lineTo(size.width * 0.8, size.height * 0.3);
    path.lineTo(size.width * 0.8, size.height * 0.8);
    canvas.drawPath(path, mazePaint);

    final path2 = Path();
    path2.moveTo(size.width * 0.35, size.height * 0.2);
    path2.lineTo(size.width * 0.35, size.height * 0.45);
    path2.lineTo(size.width * 0.65, size.height * 0.45);
    path2.lineTo(size.width * 0.65, size.height * 0.7);
    canvas.drawPath(path2, mazePaint);
  }

  void _drawTargetCrosshair(Canvas canvas, Size size, Paint paint, Paint fillPaint) {
    final center = Offset(size.width * 0.65, size.height * 0.45);

    final circlePaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.2 : 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(center, 30, circlePaint);
    canvas.drawCircle(center, 20, circlePaint);
    canvas.drawCircle(center, 10, circlePaint);

    final linePaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.25 : 0.08)
      ..strokeWidth = 1.5;

    canvas.drawLine(
      Offset(center.dx - 40, center.dy),
      Offset(center.dx + 40, center.dy),
      linePaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 40),
      Offset(center.dx, center.dy + 40),
      linePaint,
    );
  }

  void _drawSpeedLines(Canvas canvas, Size size, Paint paint) {
    final linePaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.2 : 0.07)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 6; i++) {
      final y = size.height * (0.15 + i * 0.14);
      final startX = size.width * (0.1 + (i % 3) * 0.1);
      final endX = size.width * (0.6 + (i % 2) * 0.2);
      canvas.drawLine(Offset(startX, y), Offset(endX, y), linePaint);
    }

    final arrowPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.3 : 0.1)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.75, size.height * 0.5),
      Offset(size.width * 0.85, size.height * 0.4),
      arrowPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.75, size.height * 0.5),
      Offset(size.width * 0.85, size.height * 0.6),
      arrowPaint,
    );
  }

  void _drawStarPattern(Canvas canvas, Size size, Paint paint, Paint fillPaint) {
    final center = Offset(size.width * 0.65, size.height * 0.4);
    final starPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.25 : 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final path = Path();
    const points = 5;
    const outerRadius = 35.0;
    const innerRadius = 15.0;

    for (int i = 0; i < points * 2; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = (i * 3.14159 / points) - 3.14159 / 2;
      final x = center.dx + radius * _cos(angle);
      final y = center.dy + radius * _sin(angle);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, starPaint);

    final dotPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.3 : 0.1);
    canvas.drawCircle(Offset(center.dx - 25, center.dy + 30), 4, dotPaint);
    canvas.drawCircle(Offset(center.dx, center.dy + 35), 4, dotPaint);
    canvas.drawCircle(Offset(center.dx + 25, center.dy + 30), 4, dotPaint);
  }

  void _drawFinalePattern(Canvas canvas, Size size, Paint paint) {
    final linePaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.15 : 0.05)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.2),
      Offset(size.width * 0.9, size.height * 0.8),
      linePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.9, size.height * 0.2),
      Offset(size.width * 0.1, size.height * 0.8),
      linePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.1),
      Offset(size.width * 0.5, size.height * 0.9),
      linePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.5),
      Offset(size.width * 0.9, size.height * 0.5),
      linePaint,
    );

    final circlePaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.2 : 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.5),
      25,
      circlePaint,
    );

    final dotPaint = Paint()
      ..color = color.withValues(alpha: isUnlocked ? 0.25 : 0.08);
    canvas.drawCircle(Offset(size.width * 0.2, size.height * 0.3), 5, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.3), 5, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.2, size.height * 0.7), 5, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.7), 5, dotPaint);
  }

  double _cos(double angle) => math.cos(angle);
  double _sin(double angle) => math.sin(angle);

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
