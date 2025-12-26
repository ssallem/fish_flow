/// Item types and definitions for Laser Escape game
library;
import 'package:flutter/material.dart';

enum ItemType {
  slowLaser,
  extraLife,
  hint,
  skip,
}

extension ItemTypeExtension on ItemType {
  String get displayName {
    switch (this) {
      case ItemType.slowLaser:
        return 'Slow Laser';
      case ItemType.extraLife:
        return 'Extra Life';
      case ItemType.hint:
        return 'Hint';
      case ItemType.skip:
        return 'Skip';
    }
  }

  String get description {
    switch (this) {
      case ItemType.slowLaser:
        return 'Slows laser speed, allowing mirror rotation during flight';
      case ItemType.extraLife:
        return 'Adds one extra life';
      case ItemType.hint:
        return 'Shows the correct orientation for one mirror';
      case ItemType.skip:
        return 'Skip current stage (earns 0 stars)';
    }
  }

  IconData get icon {
    switch (this) {
      case ItemType.slowLaser:
        return Icons.slow_motion_video;
      case ItemType.extraLife:
        return Icons.favorite;
      case ItemType.hint:
        return Icons.lightbulb_outline;
      case ItemType.skip:
        return Icons.skip_next;
    }
  }

  Color get color {
    switch (this) {
      case ItemType.slowLaser:
        return const Color(0xFF2196F3); // Blue
      case ItemType.extraLife:
        return const Color(0xFFE91E63); // Pink
      case ItemType.hint:
        return const Color(0xFFFFEB3B); // Yellow
      case ItemType.skip:
        return const Color(0xFF9E9E9E); // Grey
    }
  }

  /// Key used for storage
  String get key => toString().split('.').last;

  /// Parse from storage key
  static ItemType? fromKey(String key) {
    switch (key) {
      case 'slowLaser':
        return ItemType.slowLaser;
      case 'extraLife':
        return ItemType.extraLife;
      case 'hint':
        return ItemType.hint;
      case 'skip':
        return ItemType.skip;
      default:
        return null;
    }
  }
}

/// Item data class for UI display
class Item {
  final ItemType type;
  final int count;

  const Item({
    required this.type,
    this.count = 0,
  });

  Item copyWith({
    ItemType? type,
    int? count,
  }) {
    return Item(
      type: type ?? this.type,
      count: count ?? this.count,
    );
  }

  String get displayName => type.displayName;
  String get description => type.description;
  IconData get icon => type.icon;
  Color get color => type.color;
}

/// Default starting items for new players
class DefaultItems {
  static const Map<ItemType, int> starterPack = {
    ItemType.slowLaser: 2,
    ItemType.extraLife: 1,
    ItemType.hint: 3,
    ItemType.skip: 1,
  };
}
