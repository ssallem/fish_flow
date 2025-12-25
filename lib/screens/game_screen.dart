import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../game/laser_game.dart';
import '../game/managers/level_manager.dart';
import '../utils/constants.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late LaserGame _game;
  int _hitCount = 0;
  int _totalTargets = 0;
  bool _showCompleteDialog = false;
  bool _showFailDialog = false;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  void _initGame() {
    final levelManager = LevelManager();
    _game = LaserGame(
      currentLevel: levelManager.currentLevel,
      onLevelComplete: _onLevelComplete,
      onLevelFailed: _onLevelFailed,
      onProgressUpdate: _onProgressUpdate,
    );
    _totalTargets = levelManager.currentLevel.targets.length;
  }

  void _onProgressUpdate(int hit, int total) {
    setState(() {
      _hitCount = hit;
      _totalTargets = total;
    });
  }

  void _onLevelComplete() {
    setState(() {
      _showCompleteDialog = true;
    });
  }

  void _onLevelFailed() {
    setState(() {
      _showFailDialog = true;
    });
  }

  void _restartLevel() {
    setState(() {
      _showCompleteDialog = false;
      _showFailDialog = false;
      _hitCount = 0;
    });
    _game.restartLevel();
  }

  void _nextLevel() {
    final levelManager = LevelManager();
    if (levelManager.hasNextLevel) {
      levelManager.nextLevel();
      setState(() {
        _showCompleteDialog = false;
        _initGame();
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  void _goToLevelSelect() {
    Navigator.of(context).pop();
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
        title: Text(
          'Level ${levelManager.currentLevel.id}: ${levelManager.currentLevel.name}',
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _restartLevel,
          ),
        ],
      ),
      body: Stack(
        children: [
          // Game
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 진행 상황
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF21262D),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.gps_fixed,
                        color: _hitCount == _totalTargets
                            ? GameConstants.targetColor
                            : Colors.white54,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$_hitCount / $_totalTargets',
                        style: TextStyle(
                          color: _hitCount == _totalTargets
                              ? GameConstants.targetColor
                              : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // 게임 영역
                Container(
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
                    child: SizedBox(
                      width: _game.gameSize.x,
                      height: _game.gameSize.y,
                      child: GameWidget(game: _game),
                    ),
                  ),
                ),

                // 힌트
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Tap laser to fire • Tap mirror to rotate',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 성공 다이얼로그
          if (_showCompleteDialog) _buildDialog(
            icon: Icons.check_circle,
            iconColor: GameConstants.targetColor,
            title: 'Level Complete!',
            subtitle: 'All targets hit!',
            buttons: [
              _DialogButton(
                text: 'Retry',
                color: Colors.grey,
                onPressed: _restartLevel,
              ),
              _DialogButton(
                text: levelManager.hasNextLevel ? 'Next Level' : 'Finish',
                color: GameConstants.targetColor,
                onPressed: _nextLevel,
              ),
            ],
          ),

          // 실패 다이얼로그
          if (_showFailDialog) _buildDialog(
            icon: Icons.close,
            iconColor: GameConstants.redLaserColor,
            title: 'Failed!',
            subtitle: 'Laser hit another emitter or missed target',
            buttons: [
              _DialogButton(
                text: 'Try Again',
                color: GameConstants.redLaserColor,
                onPressed: _restartLevel,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDialog({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required List<_DialogButton> buttons,
  }) {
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
              Icon(icon, size: 64, color: iconColor),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: buttons.map((btn) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: ElevatedButton(
                    onPressed: btn.onPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: btn.color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    child: Text(btn.text),
                  ),
                )).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogButton {
  final String text;
  final Color color;
  final VoidCallback onPressed;

  _DialogButton({
    required this.text,
    required this.color,
    required this.onPressed,
  });
}
