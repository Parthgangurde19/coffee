class OrderItem {
  final int? id;
  final int? orderId;
  final int menuItemId;
  final String name;
  final int quantity;
  final double unitPrice;

  double get subtotal => quantity * unitPrice;

  OrderItem({
    this.id,
    this.orderId,
    required this.menuItemId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'orderId': orderId,
      'menuItemId': menuItemId,
      'name': name,
      'quantity': quantity,
      'unitPrice': unitPrice,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: map['id'] as int?,
      orderId: map['orderId'] as int?,
      menuItemId: map['menuItemId'] as int,
      name: map['name'] as String,
      quantity: map['quantity'] as int,
      unitPrice: (map['unitPrice'] as num).toDouble(),
    );
  }

  OrderItem copyWith({int? quantity}) {
    return OrderItem(
      id: id,
      orderId: orderId,
      menuItemId: menuItemId,
      name: name,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice,
    );
  }
}

class Order {
  final int? id;
  final int? userId;
  final String orderNumber;
  final List<OrderItem> items;
  final double totalAmount;
  final String status; // 'completed', 'cancelled'
  final DateTime createdAt;

  Order({
    this.id,
    this.userId,
    required this.orderNumber,
    required this.items,
    required this.totalAmount,
    this.status = 'completed',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'orderNumber': orderNumber,
      'totalAmount': totalAmount,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Order.fromMap(Map<String, dynamic> map, List<OrderItem> items) {
    return Order(
      id: map['id'] as int?,
      userId: map['userId'] as int?,
      orderNumber: map['orderNumber'] as String,
      items: items,
      totalAmount: (map['totalAmount'] as num).toDouble(),
      status: map['status'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
