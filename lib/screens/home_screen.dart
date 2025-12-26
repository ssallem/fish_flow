import 'package:flutter/material.dart';
import '../game/managers/level_manager.dart';
import '../l10n/app_localizations.dart';
import '../services/persistence_service.dart';
import '../widgets/laser_background.dart';
import 'chapter_select_screen.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _lastChapter = 1;
  int _lastStage = 1;
  bool _hasProgress = false;

  @override
  void initState() {
    super.initState();
    _loadLastPlayed();
  }

  Future<void> _loadLastPlayed() async {
    final persistence = PersistenceService();
    final chapter = await persistence.getLastChapter();
    final stage = await persistence.getLastStage();

    setState(() {
      _lastChapter = chapter;
      _lastStage = stage;
      _hasProgress = chapter > 1 || stage > 1;
    });
  }

  void _continueGame() {
    final levelManager = LevelManager();
    levelManager.setChapterAndStage(_lastChapter, _lastStage);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const GameScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LaserBackground(
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Laser icon
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFF0040).withValues(alpha: 0.3),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.flashlight_on,
                      size: 60,
                      color: Color(0xFFFF0040),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Title
                Text(
                  AppLocalizations.of(context).appTitle,
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 8,
                  ),
                ),
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Color(0xFFFF0040),
                      Color(0xFF00D9FF),
                    ],
                  ).createShader(bounds),
                  child: Text(
                    AppLocalizations.of(context).appSubtitle,
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 8,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppLocalizations.of(context).stagesChapters,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withValues(alpha: 0.6),
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppLocalizations.of(context).byDeveloper,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.blueGrey.withValues(alpha: 0.6),
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 60),

                // Continue button (only show if has progress)
                if (_hasProgress) ...[
                  GestureDetector(
                    onTap: _continueGame,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 48,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF00D9FF),
                            Color(0xFF00AAFF),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00D9FF).withValues(alpha: 0.4),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            AppLocalizations.of(context).continueGame,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppLocalizations.of(context).chapterStage(_lastChapter, _lastStage),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Play button
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const ChapterSelectScreen(),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 48,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _hasProgress
                            ? [
                                const Color(0xFF30363D),
                                const Color(0xFF21262D),
                              ]
                            : [
                                const Color(0xFFFF0040),
                                const Color(0xFFFF4060),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      border: _hasProgress
                          ? Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            )
                          : null,
                      boxShadow: _hasProgress
                          ? null
                          : [
                              BoxShadow(
                                color: const Color(0xFFFF0040).withValues(alpha: 0.4),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                    ),
                    child: Text(
                      _hasProgress
                          ? AppLocalizations.of(context).selectChapter
                          : AppLocalizations.of(context).play,
                      style: TextStyle(
                        fontSize: _hasProgress ? 16 : 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 4,
                      ),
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
}
