import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      // Home Screen
      'appTitle': 'LASER',
      'appSubtitle': 'ESCAPE',
      'stagesChapters': '100 Stages \u2022 10 Chapters',
      'byDeveloper': 'by FirstNode',
      'continueGame': 'CONTINUE',
      'chapterStage': 'CH {chapter} - Stage {stage}',
      'selectChapter': 'SELECT CHAPTER',
      'play': 'PLAY',

      // Chapter Select
      'chapters': 'CHAPTERS',
      'starsRequired': '{stars} stars required',
      'locked': 'LOCKED',

      // Level Select
      'chapter': 'CHAPTER {id}',
      'stage': 'Stage {id}',
      'stageAd': 'AD',
      'freeStages': 'Stage 1-3 are free!',
      'unlockStage': 'UNLOCK STAGE {stage}',
      'watchAdToUnlock': 'Watch a short video to unlock this stage',
      'cancel': 'Cancel',
      'watchAd': 'Watch Ad',

      // Game Screen
      'moves': 'moves',
      'newMap': 'New Map (-1 Life)',
      'restart': 'Restart (-1 Life)',
      'tapToPlay': 'Tap laser to fire \u2022 Tap mirror to rotate',

      // Success Dialog
      'stageComplete': 'STAGE {stage}',
      'complete': 'COMPLETE!',
      'retry': 'Retry',
      'nextStage': 'Next Stage',
      'finish': 'Finish',

      // Chapter Complete Dialog
      'chapterComplete': 'CHAPTER {chapter}',
      'chapterStars': 'Chapter Stars',
      'continueToChapter': 'Continue to Chapter {chapter}?',
      'stages': 'Stages',
      'allClear': 'All Clear!',

      // Fail Dialog
      'failed': 'Failed!',
      'failMessage': 'Laser hit another emitter or missed target',
      'tryAgain': 'Try Again',

      // No Lives Dialog
      'noLivesLeft': 'No Lives Left!',
      'watchAdToContinue': 'Watch an ad to continue playing',
      'exit': 'Exit',

      // Items
      'slowLaser': 'Slow',
      'hint': 'Hint',
      'extraLife': 'Life',
      'skip': 'Skip',

      // Misc
      'warning': 'Warning',
      'loading': 'Generating level...',
      'loadingSubtitle': 'Creating puzzle...',
      'levelBugRegenerate': 'This level has a bug. Regenerating...',
      'allMirrorsCorrect': 'All mirrors are correct! Hint refunded.',
      'adLoadFailed': 'Failed to load ad. Please try again.',

      // Chapter unlock
      'clearAllStages': 'Clear all stages in CH {chapter}',
    },
    'ko': {
      // Home Screen
      'appTitle': 'LASER',
      'appSubtitle': 'ESCAPE',
      'stagesChapters': '100 스테이지 \u2022 10 챕터',
      'byDeveloper': 'by FirstNode',
      'continueGame': '계속하기',
      'chapterStage': 'CH {chapter} - 스테이지 {stage}',
      'selectChapter': '챕터 선택',
      'play': '시작',

      // Chapter Select
      'chapters': '챕터',
      'starsRequired': '별 {stars}개 필요',
      'locked': '잠김',

      // Level Select
      'chapter': '챕터 {id}',
      'stage': '스테이지 {id}',
      'stageAd': '광고',
      'freeStages': '스테이지 1-3은 무료!',
      'unlockStage': '스테이지 {stage} 해금',
      'watchAdToUnlock': '짧은 영상을 시청하고 이 스테이지를 해금하세요',
      'cancel': '취소',
      'watchAd': '광고 보기',

      // Game Screen
      'moves': '회전',
      'newMap': '새 맵 (-1 생명)',
      'restart': '재시작 (-1 생명)',
      'tapToPlay': '레이저 탭하여 발사 \u2022 거울 탭하여 회전',

      // Success Dialog
      'stageComplete': '스테이지 {stage}',
      'complete': '클리어!',
      'retry': '다시하기',
      'nextStage': '다음',
      'finish': '완료',

      // Chapter Complete Dialog
      'chapterComplete': '챕터 {chapter}',
      'chapterStars': '챕터 별',
      'continueToChapter': '챕터 {chapter}로 이동할까요?',
      'stages': '스테이지',
      'allClear': '전체 클리어!',

      // Fail Dialog
      'failed': '실패!',
      'failMessage': '레이저가 다른 발사기에 맞았거나 목표를 벗어났습니다',
      'tryAgain': '다시 시도',

      // No Lives Dialog
      'noLivesLeft': '생명이 없습니다!',
      'watchAdToContinue': '광고를 시청하고 계속 플레이하세요',
      'exit': '나가기',

      // Items
      'slowLaser': '슬로우',
      'hint': '힌트',
      'extraLife': '생명',
      'skip': '건너뛰기',

      // Misc
      'warning': '경고',
      'loading': '레벨 생성 중...',
      'loadingSubtitle': '퍼즐을 만들고 있습니다...',
      'levelBugRegenerate': '레벨에 문제가 있습니다. 재생성 중...',
      'allMirrorsCorrect': '모든 거울이 정답입니다! 힌트가 반환되었습니다.',
      'adLoadFailed': '광고 로드에 실패했습니다. 다시 시도해주세요.',

      // Chapter unlock
      'clearAllStages': 'CH {chapter}의 모든 스테이지를 클리어하세요',
    },
  };

  String get appTitle => _localizedValues[locale.languageCode]!['appTitle']!;
  String get appSubtitle => _localizedValues[locale.languageCode]!['appSubtitle']!;
  String get stagesChapters => _localizedValues[locale.languageCode]!['stagesChapters']!;
  String get byDeveloper => _localizedValues[locale.languageCode]!['byDeveloper']!;
  String get continueGame => _localizedValues[locale.languageCode]!['continueGame']!;
  String chapterStage(int chapter, int stage) =>
      _localizedValues[locale.languageCode]!['chapterStage']!
          .replaceAll('{chapter}', chapter.toString())
          .replaceAll('{stage}', stage.toString());
  String get selectChapter => _localizedValues[locale.languageCode]!['selectChapter']!;
  String get play => _localizedValues[locale.languageCode]!['play']!;

  String get chapters => _localizedValues[locale.languageCode]!['chapters']!;
  String starsRequired(int stars) =>
      _localizedValues[locale.languageCode]!['starsRequired']!
          .replaceAll('{stars}', stars.toString());
  String get locked => _localizedValues[locale.languageCode]!['locked']!;

  String chapter(int id) =>
      _localizedValues[locale.languageCode]!['chapter']!
          .replaceAll('{id}', id.toString());
  String stage(int id) =>
      _localizedValues[locale.languageCode]!['stage']!
          .replaceAll('{id}', id.toString());
  String get stageAd => _localizedValues[locale.languageCode]!['stageAd']!;
  String get freeStages => _localizedValues[locale.languageCode]!['freeStages']!;
  String unlockStage(int stage) =>
      _localizedValues[locale.languageCode]!['unlockStage']!
          .replaceAll('{stage}', stage.toString());
  String get watchAdToUnlock => _localizedValues[locale.languageCode]!['watchAdToUnlock']!;
  String get cancel => _localizedValues[locale.languageCode]!['cancel']!;
  String get watchAd => _localizedValues[locale.languageCode]!['watchAd']!;

  String get moves => _localizedValues[locale.languageCode]!['moves']!;
  String get newMap => _localizedValues[locale.languageCode]!['newMap']!;
  String get restart => _localizedValues[locale.languageCode]!['restart']!;
  String get tapToPlay => _localizedValues[locale.languageCode]!['tapToPlay']!;

  String stageComplete(int stage) =>
      _localizedValues[locale.languageCode]!['stageComplete']!
          .replaceAll('{stage}', stage.toString());
  String get complete => _localizedValues[locale.languageCode]!['complete']!;
  String get retry => _localizedValues[locale.languageCode]!['retry']!;
  String get nextStage => _localizedValues[locale.languageCode]!['nextStage']!;
  String get finish => _localizedValues[locale.languageCode]!['finish']!;

  String chapterComplete(int chapter) =>
      _localizedValues[locale.languageCode]!['chapterComplete']!
          .replaceAll('{chapter}', chapter.toString());
  String get chapterStars => _localizedValues[locale.languageCode]!['chapterStars']!;
  String continueToChapter(int chapter) =>
      _localizedValues[locale.languageCode]!['continueToChapter']!
          .replaceAll('{chapter}', chapter.toString());
  String get stages => _localizedValues[locale.languageCode]!['stages']!;
  String get allClear => _localizedValues[locale.languageCode]!['allClear']!;

  String get failed => _localizedValues[locale.languageCode]!['failed']!;
  String get failMessage => _localizedValues[locale.languageCode]!['failMessage']!;
  String get tryAgain => _localizedValues[locale.languageCode]!['tryAgain']!;

  String get noLivesLeft => _localizedValues[locale.languageCode]!['noLivesLeft']!;
  String get watchAdToContinue => _localizedValues[locale.languageCode]!['watchAdToContinue']!;
  String get exit => _localizedValues[locale.languageCode]!['exit']!;

  String get slowLaser => _localizedValues[locale.languageCode]!['slowLaser']!;
  String get hint => _localizedValues[locale.languageCode]!['hint']!;
  String get extraLife => _localizedValues[locale.languageCode]!['extraLife']!;
  String get skip => _localizedValues[locale.languageCode]!['skip']!;

  String get warning => _localizedValues[locale.languageCode]!['warning']!;
  String get loading => _localizedValues[locale.languageCode]!['loading']!;
  String get loadingSubtitle => _localizedValues[locale.languageCode]!['loadingSubtitle']!;
  String get levelBugRegenerate => _localizedValues[locale.languageCode]!['levelBugRegenerate']!;
  String get allMirrorsCorrect => _localizedValues[locale.languageCode]!['allMirrorsCorrect']!;
  String get adLoadFailed => _localizedValues[locale.languageCode]!['adLoadFailed']!;

  String clearAllStages(int chapter) =>
      _localizedValues[locale.languageCode]!['clearAllStages']!
          .replaceAll('{chapter}', chapter.toString());
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'ko'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
