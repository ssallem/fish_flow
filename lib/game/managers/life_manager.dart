/// Life manager for tracking player lives
library;
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../services/persistence_service.dart';

class LifeManager extends ChangeNotifier {
  static const int maxLives = 5;
  static const int initialLives = 3;
  static const Duration regenInterval = Duration(minutes: 30);

  int _lives = initialLives;
  DateTime? _lastLifeLostTime;
  Timer? _regenTimer;
  bool _initialized = false;

  int get lives => _lives;
  bool get hasLives => _lives > 0;
  bool get isFull => _lives >= maxLives;
  bool get isInitialized => _initialized;

  /// Time until next life regeneration
  Duration? get timeUntilNextLife {
    if (_lives >= maxLives || _lastLifeLostTime == null) return null;

    final nextRegenTime = _lastLifeLostTime!.add(regenInterval);
    final remaining = nextRegenTime.difference(DateTime.now());

    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Initialize from persistence
  Future<void> initialize() async {
    if (_initialized) return;

    final persistence = PersistenceService();
    _lives = await persistence.getLives();
    _lastLifeLostTime = await persistence.getLastLifeRegenTime();

    // Check for pending regenerations
    await _checkPendingRegeneration();

    // Start regen timer if not full
    _startRegenTimer();

    _initialized = true;
    notifyListeners();
  }

  /// Lose a life
  Future<void> loseLife() async {
    if (_lives > 0) {
      _lives--;
      _lastLifeLostTime = DateTime.now();

      final persistence = PersistenceService();
      await persistence.setLives(_lives);
      await persistence.setLastLifeRegenTime(_lastLifeLostTime!);

      _startRegenTimer();
      notifyListeners();
    }
  }

  /// Add a life (from ad reward or purchase)
  Future<void> addLife([int count = 1]) async {
    final newLives = (_lives + count).clamp(0, maxLives);
    if (newLives != _lives) {
      _lives = newLives;

      final persistence = PersistenceService();
      await persistence.setLives(_lives);

      if (_lives >= maxLives) {
        _regenTimer?.cancel();
        _regenTimer = null;
      }

      notifyListeners();
    }
  }

  /// Refill all lives (ad reward or purchase)
  Future<void> refillLives() async {
    _lives = maxLives;
    _regenTimer?.cancel();
    _regenTimer = null;

    final persistence = PersistenceService();
    await persistence.setLives(_lives);

    notifyListeners();
  }

  /// Check and apply pending regenerations (for time passed while app was closed)
  Future<void> _checkPendingRegeneration() async {
    if (_lives >= maxLives || _lastLifeLostTime == null) return;

    final now = DateTime.now();
    final elapsed = now.difference(_lastLifeLostTime!);
    final livesToAdd = elapsed.inMinutes ~/ regenInterval.inMinutes;

    if (livesToAdd > 0) {
      final newLives = (_lives + livesToAdd).clamp(0, maxLives);
      if (newLives != _lives) {
        _lives = newLives;

        // Update last regen time
        _lastLifeLostTime = _lastLifeLostTime!.add(
          Duration(minutes: livesToAdd * regenInterval.inMinutes),
        );

        final persistence = PersistenceService();
        await persistence.setLives(_lives);
        await persistence.setLastLifeRegenTime(_lastLifeLostTime!);
      }
    }
  }

  /// Start the regeneration timer
  void _startRegenTimer() {
    _regenTimer?.cancel();

    if (_lives >= maxLives) return;

    final remaining = timeUntilNextLife;
    if (remaining == null) return;

    _regenTimer = Timer(remaining, () async {
      await addLife();
      if (_lives < maxLives) {
        _lastLifeLostTime = DateTime.now();
        final persistence = PersistenceService();
        await persistence.setLastLifeRegenTime(_lastLifeLostTime!);
        _startRegenTimer();
      }
    });
  }

  @override
  void dispose() {
    _regenTimer?.cancel();
    super.dispose();
  }
}
