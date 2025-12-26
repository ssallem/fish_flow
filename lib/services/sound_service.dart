/// Sound service for game audio effects
library;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum SoundType {
  // 게임플레이
  mirrorRotate,    // 거울 회전
  laserFire,       // 레이저 발사
  laserHit,        // 레이저가 타겟에 맞음
  laserMiss,       // 레이저가 벽에 부딪힘

  // 결과
  stageComplete,   // 스테이지 완료
  stageFail,       // 스테이지 실패
  chapterComplete, // 챕터 완료

  // UI
  buttonTap,       // 버튼 탭
  starEarned,      // 별 획득
  itemUse,         // 아이템 사용
}

class SoundService {
  static final SoundService _instance = SoundService._internal();
  factory SoundService() => _instance;
  SoundService._internal();

  final Map<SoundType, AudioPlayer> _players = {};
  bool _initialized = false;
  bool _soundEnabled = true;
  double _volume = 1.0;

  // 사운드 파일 매핑
  static const Map<SoundType, String> _soundFiles = {
    SoundType.mirrorRotate: 'audio/mirror_rotate.mp3',
    SoundType.laserFire: 'audio/laser_fire.mp3',
    SoundType.laserHit: 'audio/laser_hit.mp3',
    SoundType.laserMiss: 'audio/laser_miss.mp3',
    SoundType.stageComplete: 'audio/stage_complete.mp3',
    SoundType.stageFail: 'audio/stage_fail.mp3',
    SoundType.chapterComplete: 'audio/chapter_complete.mp3',
    SoundType.buttonTap: 'audio/button_tap.mp3',
    SoundType.starEarned: 'audio/star_earned.mp3',
    SoundType.itemUse: 'audio/item_use.mp3',
  };

  bool get soundEnabled => _soundEnabled;
  double get volume => _volume;

  /// 서비스 초기화
  Future<void> initialize() async {
    if (_initialized) return;

    // 웹에서는 사운드 비활성화 (호환성 문제)
    if (kIsWeb) {
      _initialized = true;
      return;
    }

    try {
      // 각 사운드 타입별로 플레이어 생성
      for (final type in SoundType.values) {
        final player = AudioPlayer();
        player.setReleaseMode(ReleaseMode.stop);
        _players[type] = player;
      }
      _initialized = true;
    } catch (e) {
      debugPrint('SoundService 초기화 실패: $e');
    }
  }

  /// 사운드 재생
  Future<void> play(SoundType type) async {
    if (!_initialized || !_soundEnabled || kIsWeb) return;

    try {
      final player = _players[type];
      final soundFile = _soundFiles[type];

      if (player != null && soundFile != null) {
        await player.stop();
        await player.setVolume(_volume);
        await player.play(AssetSource(soundFile));
      }
    } catch (e) {
      // 사운드 파일이 없어도 게임은 계속 진행
      debugPrint('사운드 재생 실패 ($type): $e');
    }
  }

  /// 사운드 활성화/비활성화
  void setSoundEnabled(bool enabled) {
    _soundEnabled = enabled;
    if (!enabled) {
      stopAll();
    }
  }

  /// 볼륨 설정 (0.0 ~ 1.0)
  void setVolume(double volume) {
    _volume = volume.clamp(0.0, 1.0);
    for (final player in _players.values) {
      player.setVolume(_volume);
    }
  }

  /// 모든 사운드 정지
  Future<void> stopAll() async {
    for (final player in _players.values) {
      await player.stop();
    }
  }

  /// 리소스 해제
  Future<void> dispose() async {
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
    _initialized = false;
  }

  // 편의 메서드들
  void playMirrorRotate() => play(SoundType.mirrorRotate);
  void playLaserFire() => play(SoundType.laserFire);
  void playLaserHit() => play(SoundType.laserHit);
  void playLaserMiss() => play(SoundType.laserMiss);
  void playStageComplete() => play(SoundType.stageComplete);
  void playStageFail() => play(SoundType.stageFail);
  void playChapterComplete() => play(SoundType.chapterComplete);
  void playButtonTap() => play(SoundType.buttonTap);
  void playStarEarned() => play(SoundType.starEarned);
  void playItemUse() => play(SoundType.itemUse);
}
