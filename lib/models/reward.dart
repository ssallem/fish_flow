/// Reward system models for Laser Escape game
/// TODO: Implement reward distribution and UI integration
library;

import 'package:flutter/material.dart';
import 'item.dart';

/// Types of rewards that can be earned
enum RewardType {
  coins,      // Basic currency for small purchases
  gems,       // Premium currency for special items
  item,       // Specific item reward
  life,       // Extra life
  starBonus,  // Bonus stars
}

/// A single reward item
class Reward {
  final RewardType type;
  final int amount;
  final ItemType? itemType; // Only for item rewards

  const Reward({
    required this.type,
    required this.amount,
    this.itemType,
  });

  String get displayName {
    switch (type) {
      case RewardType.coins:
        return '$amount Coins';
      case RewardType.gems:
        return '$amount Gems';
      case RewardType.item:
        return '${itemType?.displayName ?? 'Item'} x$amount';
      case RewardType.life:
        return '$amount Life';
      case RewardType.starBonus:
        return '$amount Bonus Stars';
    }
  }

  IconData get icon {
    switch (type) {
      case RewardType.coins:
        return Icons.monetization_on;
      case RewardType.gems:
        return Icons.diamond;
      case RewardType.item:
        return itemType?.icon ?? Icons.card_giftcard;
      case RewardType.life:
        return Icons.favorite;
      case RewardType.starBonus:
        return Icons.star;
    }
  }

  Color get color {
    switch (type) {
      case RewardType.coins:
        return const Color(0xFFFFD700);
      case RewardType.gems:
        return const Color(0xFF00D9FF);
      case RewardType.item:
        return itemType?.color ?? Colors.purple;
      case RewardType.life:
        return const Color(0xFFE91E63);
      case RewardType.starBonus:
        return const Color(0xFFFFD700);
    }
  }
}

/// Triggers for earning rewards
enum RewardTrigger {
  stageComplete,       // Complete any stage
  stagePerfect,        // Complete stage with 3 stars
  chapterComplete,     // Complete all 10 stages
  chapterPerfect,      // Complete chapter with 30 stars
  dailyLogin,          // First login each day
  dailyStreak,         // Consecutive daily logins
  watchAd,             // Watch rewarded ad
  achievement,         // Unlock achievement
  firstClear,          // First time clearing a stage
  noHintClear,         // Clear without using hints
  speedClear,          // Clear within time limit
}

/// Configuration for stage completion rewards
class StageRewardConfig {
  /// Base coins for completing a stage
  static int getStageCoins(int chapter, int stage, int stars) {
    final baseCoins = 10 + (chapter - 1) * 5 + (stage - 1) * 2;
    final starMultiplier = stars == 3 ? 2.0 : (stars == 2 ? 1.5 : 1.0);
    return (baseCoins * starMultiplier).round();
  }

  /// Bonus gems for perfect clear (3 stars)
  static int getPerfectGems(int chapter, int stage) {
    if (stage == 10) return 5; // Boss stage bonus
    return 1;
  }

  /// Chapter completion rewards
  static List<Reward> getChapterCompleteRewards(int chapter, int totalStars) {
    final rewards = <Reward>[
      // Base coin reward
      Reward(
        type: RewardType.coins,
        amount: 100 + (chapter - 1) * 50,
      ),
    ];

    // Gem bonus based on stars
    if (totalStars >= 25) {
      rewards.add(Reward(
        type: RewardType.gems,
        amount: totalStars == 30 ? 20 : 10,
      ));
    }

    // Item rewards for chapter milestones
    if (chapter == 1) {
      rewards.add(const Reward(
        type: RewardType.item,
        amount: 2,
        itemType: ItemType.hint,
      ));
    } else if (chapter == 5) {
      rewards.add(const Reward(
        type: RewardType.item,
        amount: 1,
        itemType: ItemType.slowLaser,
      ));
    } else if (chapter == 10) {
      // Final chapter special rewards
      rewards.add(const Reward(
        type: RewardType.gems,
        amount: 50,
      ));
      rewards.add(const Reward(
        type: RewardType.item,
        amount: 3,
        itemType: ItemType.skip,
      ));
    }

    return rewards;
  }
}

/// Daily login reward configuration
class DailyRewardConfig {
  /// Rewards for each day of the week (7-day cycle)
  static List<Reward> getDailyReward(int dayInCycle) {
    switch (dayInCycle) {
      case 1:
        return [const Reward(type: RewardType.coins, amount: 50)];
      case 2:
        return [const Reward(type: RewardType.life, amount: 1)];
      case 3:
        return [const Reward(type: RewardType.coins, amount: 75)];
      case 4:
        return [
          const Reward(type: RewardType.item, amount: 1, itemType: ItemType.hint)
        ];
      case 5:
        return [const Reward(type: RewardType.coins, amount: 100)];
      case 6:
        return [const Reward(type: RewardType.gems, amount: 5)];
      case 7: // Weekly bonus
        return [
          const Reward(type: RewardType.gems, amount: 10),
          const Reward(type: RewardType.item, amount: 1, itemType: ItemType.slowLaser),
          const Reward(type: RewardType.life, amount: 2),
        ];
      default:
        return [const Reward(type: RewardType.coins, amount: 50)];
    }
  }

  /// Streak bonus multiplier
  static double getStreakMultiplier(int streakDays) {
    if (streakDays >= 30) return 2.0;
    if (streakDays >= 14) return 1.5;
    if (streakDays >= 7) return 1.25;
    return 1.0;
  }
}

/// Achievement definitions
class Achievement {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final List<Reward> rewards;
  final bool Function(AchievementProgress) checkUnlocked;

  const Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.rewards,
    required this.checkUnlocked,
  });
}

/// Player's achievement progress data
class AchievementProgress {
  final int totalStagesCleared;
  final int totalStarsEarned;
  final int chaptersCompleted;
  final int perfectStages; // 3-star stages
  final int noHintClears;
  final int totalMoves;
  final int loginStreak;

  const AchievementProgress({
    this.totalStagesCleared = 0,
    this.totalStarsEarned = 0,
    this.chaptersCompleted = 0,
    this.perfectStages = 0,
    this.noHintClears = 0,
    this.totalMoves = 0,
    this.loginStreak = 0,
  });
}

/// Predefined achievements
class Achievements {
  static final List<Achievement> all = [
    // Progression achievements
    Achievement(
      id: 'first_clear',
      name: 'First Steps',
      description: 'Complete your first stage',
      icon: Icons.play_arrow,
      rewards: [const Reward(type: RewardType.coins, amount: 100)],
      checkUnlocked: (p) => p.totalStagesCleared >= 1,
    ),
    Achievement(
      id: 'stage_10',
      name: 'Getting Started',
      description: 'Complete 10 stages',
      icon: Icons.trending_up,
      rewards: [const Reward(type: RewardType.gems, amount: 5)],
      checkUnlocked: (p) => p.totalStagesCleared >= 10,
    ),
    Achievement(
      id: 'stage_50',
      name: 'Halfway There',
      description: 'Complete 50 stages',
      icon: Icons.flash_on,
      rewards: [
        const Reward(type: RewardType.gems, amount: 20),
        const Reward(type: RewardType.item, amount: 2, itemType: ItemType.slowLaser),
      ],
      checkUnlocked: (p) => p.totalStagesCleared >= 50,
    ),
    Achievement(
      id: 'stage_100',
      name: 'Master Escapist',
      description: 'Complete all 100 stages',
      icon: Icons.emoji_events,
      rewards: [
        const Reward(type: RewardType.gems, amount: 100),
        const Reward(type: RewardType.item, amount: 5, itemType: ItemType.skip),
      ],
      checkUnlocked: (p) => p.totalStagesCleared >= 100,
    ),

    // Star achievements
    Achievement(
      id: 'stars_30',
      name: 'Star Collector',
      description: 'Earn 30 stars',
      icon: Icons.star,
      rewards: [const Reward(type: RewardType.coins, amount: 200)],
      checkUnlocked: (p) => p.totalStarsEarned >= 30,
    ),
    Achievement(
      id: 'stars_150',
      name: 'Star Hunter',
      description: 'Earn 150 stars',
      icon: Icons.stars,
      rewards: [const Reward(type: RewardType.gems, amount: 30)],
      checkUnlocked: (p) => p.totalStarsEarned >= 150,
    ),
    Achievement(
      id: 'stars_300',
      name: 'Starlight',
      description: 'Earn all 300 stars',
      icon: Icons.auto_awesome,
      rewards: [
        const Reward(type: RewardType.gems, amount: 200),
        const Reward(type: RewardType.item, amount: 10, itemType: ItemType.hint),
      ],
      checkUnlocked: (p) => p.totalStarsEarned >= 300,
    ),

    // Perfect clear achievements
    Achievement(
      id: 'perfect_10',
      name: 'Perfectionist',
      description: 'Get 3 stars on 10 stages',
      icon: Icons.verified,
      rewards: [const Reward(type: RewardType.gems, amount: 10)],
      checkUnlocked: (p) => p.perfectStages >= 10,
    ),

    // Chapter achievements
    Achievement(
      id: 'chapter_1',
      name: 'Chapter Master',
      description: 'Complete Chapter 1',
      icon: Icons.menu_book,
      rewards: [const Reward(type: RewardType.life, amount: 3)],
      checkUnlocked: (p) => p.chaptersCompleted >= 1,
    ),
    Achievement(
      id: 'chapter_5',
      name: 'Veteran',
      description: 'Complete 5 chapters',
      icon: Icons.military_tech,
      rewards: [const Reward(type: RewardType.gems, amount: 50)],
      checkUnlocked: (p) => p.chaptersCompleted >= 5,
    ),

    // Streak achievements
    Achievement(
      id: 'streak_7',
      name: 'Dedicated',
      description: 'Login 7 days in a row',
      icon: Icons.local_fire_department,
      rewards: [const Reward(type: RewardType.gems, amount: 15)],
      checkUnlocked: (p) => p.loginStreak >= 7,
    ),
    Achievement(
      id: 'streak_30',
      name: 'Committed',
      description: 'Login 30 days in a row',
      icon: Icons.whatshot,
      rewards: [
        const Reward(type: RewardType.gems, amount: 50),
        const Reward(type: RewardType.item, amount: 3, itemType: ItemType.extraLife),
      ],
      checkUnlocked: (p) => p.loginStreak >= 30,
    ),
  ];
}

/*
=== REWARD SYSTEM IMPLEMENTATION GUIDE ===

1. Currency Storage (persistence_service.dart):
   - Add coins and gems fields to GameState
   - Save/load with shared_preferences

2. Reward Distribution (reward_service.dart):
   - Create RewardService class
   - grantStageReward(chapter, stage, stars)
   - grantChapterReward(chapter, totalStars)
   - grantDailyReward()
   - checkAchievements()

3. UI Components:
   - RewardPopup widget (animated coin/gem display)
   - DailyRewardScreen (7-day calendar view)
   - AchievementScreen (list with progress)
   - Currency display in AppBar

4. Integration Points:
   - game_screen.dart: Grant stage rewards in _onLevelComplete
   - chapter_select_screen.dart: Show daily reward popup
   - home_screen.dart: Check/show daily login

5. Shop System (future):
   - ItemShopScreen
   - Purchase items with coins/gems
   - Special bundles and offers

6. Ad Rewards:
   - Rewarded ad: 50 coins or 5 gems
   - Double stage reward option
   - Life refill

Example usage:
```dart
final rewardService = RewardService();

// After stage complete
final rewards = await rewardService.grantStageReward(
  chapter: 1,
  stage: 5,
  stars: 3,
  usedHint: false,
);
showRewardPopup(rewards);

// Daily login
if (await rewardService.canClaimDailyReward()) {
  final dailyRewards = await rewardService.claimDailyReward();
  showDailyRewardPopup(dailyRewards);
}

// Check achievements
final newAchievements = await rewardService.checkNewAchievements();
for (final achievement in newAchievements) {
  showAchievementPopup(achievement);
}
```
*/
