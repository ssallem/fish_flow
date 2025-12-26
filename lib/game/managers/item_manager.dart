/// Item manager for tracking player items
library;
import 'package:flutter/foundation.dart';
import '../../models/item.dart';
import '../../services/persistence_service.dart';

class ItemManager extends ChangeNotifier {
  final Map<ItemType, int> _items = {};
  bool _initialized = false;

  bool get isInitialized => _initialized;

  /// Get count for specific item type
  int getCount(ItemType type) => _items[type] ?? 0;

  /// Check if player has item
  bool hasItem(ItemType type) => getCount(type) > 0;

  /// Get all items with counts
  Map<ItemType, int> get allItems => Map.unmodifiable(_items);

  /// Initialize from persistence
  Future<void> initialize() async {
    if (_initialized) return;

    final persistence = PersistenceService();
    final items = await persistence.getAllItems();

    // If first launch, give starter pack
    final isFirstLaunch = await persistence.isFirstLaunch();
    if (isFirstLaunch) {
      for (final entry in DefaultItems.starterPack.entries) {
        _items[entry.key] = entry.value;
        await persistence.setItemCount(entry.key, entry.value);
      }
      await persistence.setFirstLaunchComplete();
    } else {
      _items.addAll(items);
    }

    _initialized = true;
    notifyListeners();
  }

  /// Add item (from ad reward or purchase)
  Future<void> addItem(ItemType type, [int count = 1]) async {
    _items[type] = (_items[type] ?? 0) + count;

    final persistence = PersistenceService();
    await persistence.setItemCount(type, _items[type]!);

    notifyListeners();
  }

  /// Use an item
  Future<bool> useItem(ItemType type) async {
    if (!hasItem(type)) return false;

    _items[type] = _items[type]! - 1;

    final persistence = PersistenceService();
    await persistence.setItemCount(type, _items[type]!);

    notifyListeners();
    return true;
  }

  /// Get item as Item object (for UI)
  Item getItem(ItemType type) {
    return Item(
      type: type,
      count: getCount(type),
    );
  }

  /// Get all items as list (for UI)
  List<Item> getAllItemsList() {
    return ItemType.values.map((type) => getItem(type)).toList();
  }
}
