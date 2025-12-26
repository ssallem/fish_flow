import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../game/managers/level_manager.dart';

class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  bool _initialized = false;
  bool get isInitialized => _initialized;

  // Check if ads are supported on this platform
  static bool get isSupported => !kIsWeb;

  // Production Ad Unit IDs
  static const String _rewardedAdId = 'ca-app-pub-3690499739296873/6627253918';
  static const String _bannerAdId = 'ca-app-pub-3690499739296873/7118386112';

  // Test Ad Unit IDs (for development)
  static const String _testRewardedAdId = 'ca-app-pub-3940256099942544/5224354917';
  static const String _testBannerAdId = 'ca-app-pub-3940256099942544/6300978111';

  // Use test ads in debug mode
  static String get rewardedAdUnitId => kDebugMode ? _testRewardedAdId : _rewardedAdId;
  static String get bannerAdUnitId => kDebugMode ? _testBannerAdId : _bannerAdId;

  // Ad instances
  RewardedAd? _rewardedAd;
  bool _isLoadingRewardedAd = false;

  /// Initialize the ad service
  Future<void> initialize() async {
    if (_initialized) return;

    if (!isSupported) {
      _initialized = true;
      debugPrint('AdService: Ads not supported on this platform (web)');
      return;
    }

    await MobileAds.instance.initialize();
    _initialized = true;
    debugPrint('AdService initialized');

    // Pre-load rewarded ad
    await loadRewardedAd();
  }

  /// Load a rewarded ad
  Future<void> loadRewardedAd() async {
    if (!isSupported) return;
    if (_isLoadingRewardedAd || _rewardedAd != null) return;

    _isLoadingRewardedAd = true;
    debugPrint('Loading rewarded ad...');

    await RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('Rewarded ad loaded');
          _rewardedAd = ad;
          _isLoadingRewardedAd = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded ad failed to load: ${error.message}');
          _rewardedAd = null;
          _isLoadingRewardedAd = false;
        },
      ),
    );
  }

  /// Show a rewarded ad
  /// Returns true if ad was shown and reward granted
  Future<bool> showRewardedAd({
    required VoidCallback onRewarded,
    VoidCallback? onFailed,
  }) async {
    // On web, just grant the reward without showing ad
    if (!isSupported) {
      debugPrint('Ads not supported - granting reward directly');
      onRewarded();
      return true;
    }

    if (_rewardedAd == null) {
      debugPrint('Rewarded ad not ready');
      // Try to load ad
      await loadRewardedAd();

      // Wait a bit and check again
      await Future.delayed(const Duration(seconds: 2));

      if (_rewardedAd == null) {
        onFailed?.call();
        return false;
      }
    }

    bool rewarded = false;

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('Rewarded ad dismissed');
        ad.dispose();
        _rewardedAd = null;
        // Pre-load next ad
        loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded ad failed to show: ${error.message}');
        ad.dispose();
        _rewardedAd = null;
        loadRewardedAd();
      },
    );

    // ★ PRELOAD: While ad is showing, preload next level in background
    LevelManager().preloadNextLevel();

    await _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        debugPrint('User earned reward: ${reward.amount} ${reward.type}');
        rewarded = true;
        onRewarded();
      },
    );

    _rewardedAd = null;
    return rewarded;
  }

  /// Check if rewarded ad is ready
  bool get isRewardedAdReady => _rewardedAd != null;

  /// Create a banner ad
  BannerAd createBannerAd({
    required void Function(Ad) onAdLoaded,
    required void Function(Ad, LoadAdError) onAdFailedToLoad,
  }) {
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: onAdLoaded,
        onAdFailedToLoad: onAdFailedToLoad,
      ),
    );
  }

  /// Dispose ads
  void dispose() {
    _rewardedAd?.dispose();
    _rewardedAd = null;
  }
}
