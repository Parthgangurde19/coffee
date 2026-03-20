import 'package:flutter/foundation.dart';
import '../db/database_helper.dart';
import '../models/order.dart';
import '../models/menu_item.dart';

class OrderProvider with ChangeNotifier {
  List<OrderItem> _cart = [];
  List<Order> _orders = [];
  bool _isLoading = false;
  int _orderCounter = 0;

  List<OrderItem> get cart => _cart;
  List<Order> get orders => _orders;
  bool get isLoading => _isLoading;

  double get cartTotal => _cart.fold(0, (sum, item) => sum + item.subtotal);
  int get cartItemCount => _cart.fold(0, (sum, item) => sum + item.quantity);

  void addToCart(MenuItem menuItem) {
    final existingIndex = _cart.indexWhere((i) => i.menuItemId == menuItem.id);
    if (existingIndex >= 0) {
      _cart[existingIndex] = _cart[existingIndex].copyWith(
        quantity: _cart[existingIndex].quantity + 1,
      );
    } else {
      _cart.add(OrderItem(
        menuItemId: menuItem.id!,
        name: menuItem.name,
        quantity: 1,
        unitPrice: menuItem.price,
      ));
    }
    notifyListeners();
  }

  void removeFromCart(int menuItemId) {
    _cart.removeWhere((i) => i.menuItemId == menuItemId);
    notifyListeners();
  }

  void updateCartItemQty(int menuItemId, int qty) {
    if (qty <= 0) {
      removeFromCart(menuItemId);
      return;
    }
    final idx = _cart.indexWhere((i) => i.menuItemId == menuItemId);
    if (idx >= 0) {
      _cart[idx] = _cart[idx].copyWith(quantity: qty);
      notifyListeners();
    }
  }

  void clearCart() {
    _cart = [];
    notifyListeners();
  }

  Future<Order> placeOrder({int? userId}) async {
    _orderCounter++;
    final now = DateTime.now();
    final orderNumber =
        'ORD-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${_orderCounter.toString().padLeft(4, '0')}';

    final order = Order(
      userId: userId,
      orderNumber: orderNumber,
      items: List.from(_cart),
      totalAmount: cartTotal,
      status: 'completed',
      createdAt: now,
    );

    await DatabaseHelper.instance.insertOrder(order);

    // Deduct inventory per coffee item (rough estimate per drink)
    final coffeeItemCount = _cart
        .where((i) => !['Croissant', 'Chocolate Muffin'].contains(i.name))
        .fold(0, (sum, i) => sum + i.quantity);
    if (coffeeItemCount > 0) {
      await DatabaseHelper.instance.deductInventory(
        coffeeItemCount * 18.0, // 18g beans per drink
        coffeeItemCount * 150.0, // 150ml milk per drink
      );
    }

    _cart = [];
    await loadOrders();
    return order;
  }

  Future<void> loadOrders({int? userId}) async {
    _isLoading = true;
    notifyListeners();
    _orders = await DatabaseHelper.instance.getOrders(userId: userId);
    // Update counter based on existing orders count
    _orderCounter = _orders.length;
    _isLoading = false;
    notifyListeners();
  }
}
