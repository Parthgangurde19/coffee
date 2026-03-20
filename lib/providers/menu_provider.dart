import 'package:flutter/foundation.dart';
import '../db/database_helper.dart';
import '../models/menu_item.dart';

class MenuProvider with ChangeNotifier {
  List<MenuItem> _items = [];
  bool _isLoading = false;

  List<MenuItem> get items => _items;
  List<MenuItem> get availableItems => _items.where((i) => i.isAvailable).toList();
  bool get isLoading => _isLoading;

  List<String> get categories =>
      _items.map((i) => i.category).toSet().toList()..sort();

  Future<void> loadItems() async {
    _isLoading = true;
    notifyListeners();
    _items = await DatabaseHelper.instance.getMenuItems();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addItem(MenuItem item) async {
    await DatabaseHelper.instance.insertMenuItem(item);
    await loadItems();
  }

  Future<void> updateItem(MenuItem item) async {
    await DatabaseHelper.instance.updateMenuItem(item);
    await loadItems();
  }

  Future<void> deleteItem(int id) async {
    await DatabaseHelper.instance.deleteMenuItem(id);
    await loadItems();
  }

  Future<void> toggleAvailability(MenuItem item) async {
    final updated = item.copyWith(isAvailable: !item.isAvailable);
    await DatabaseHelper.instance.updateMenuItem(updated);
    await loadItems();
  }
}
