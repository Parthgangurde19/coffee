import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/menu_item.dart';
import '../models/order.dart' as app;
import '../models/inventory_item.dart';
import '../models/user.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('coffee_app_v4.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return await databaseFactory.openDatabase(filePath, options: OpenDatabaseOptions(version: 2, onCreate: _createDB, onUpgrade: _upgradeDB));
    }
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 2, onCreate: _createDB, onUpgrade: _upgradeDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE menu_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        price REAL NOT NULL,
        iconName TEXT DEFAULT 'coffee',
        isAvailable INTEGER DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        role TEXT DEFAULT 'customer'
      )
    ''');

    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER,
        orderNumber TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        status TEXT DEFAULT 'completed',
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        orderId INTEGER NOT NULL,
        menuItemId INTEGER NOT NULL,
        name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unitPrice REAL NOT NULL,
        FOREIGN KEY (orderId) REFERENCES orders(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE inventory (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        unit TEXT NOT NULL,
        currentStock REAL NOT NULL,
        minStock REAL NOT NULL,
        lastRestocked TEXT
      )
    ''');

    // Seed menu items
    final menuItems = [
      {'name': 'Espresso', 'category': 'Espresso', 'price': 120.0, 'iconName': 'espresso.png'},
      {'name': 'Double Espresso', 'category': 'Espresso', 'price': 160.0, 'iconName': 'double_espresso.png'},
      {'name': 'Americano', 'category': 'Espresso', 'price': 150.0, 'iconName': 'americano.png'},
      {'name': 'Cappuccino', 'category': 'Latte', 'price': 180.0, 'iconName': 'cappuccino.png'},
      {'name': 'Caffè Latte', 'category': 'Latte', 'price': 200.0, 'iconName': 'caffe_latte.png'},
      {'name': 'Caramel Macchiato', 'category': 'Latte', 'price': 230.0, 'iconName': 'caramel_macchiato.png'},
      {'name': 'Cold Brew', 'category': 'Cold', 'price': 190.0, 'iconName': 'cold_brew.png'},
      {'name': 'Iced Mocha', 'category': 'Cold', 'price': 220.0, 'iconName': 'iced_mocha.png'},
      {'name': 'Croissant', 'category': 'Snacks', 'price': 100.0, 'iconName': 'croissant.png'},
      {'name': 'Chocolate Muffin', 'category': 'Snacks', 'price': 120.0, 'iconName': 'chocolate_muffin.png'},
    ];
    for (final item in menuItems) {
      await db.insert('menu_items', {...item, 'isAvailable': 1});
    }

    // Seed inventory
    final inventoryItems = [
      {'name': 'Coffee Beans', 'unit': 'kg', 'currentStock': 25.0, 'minStock': 5.0},
      {'name': 'Milk', 'unit': 'L', 'currentStock': 40.0, 'minStock': 10.0},
      {'name': 'Sugar', 'unit': 'kg', 'currentStock': 15.0, 'minStock': 3.0},
      {'name': 'Cups (Small)', 'unit': 'pcs', 'currentStock': 500.0, 'minStock': 100.0},
      {'name': 'Cups (Large)', 'unit': 'pcs', 'currentStock': 300.0, 'minStock': 80.0},
      {'name': 'Chocolate Syrup', 'unit': 'L', 'currentStock': 8.0, 'minStock': 2.0},
    ];
    for (final item in inventoryItems) {
      await db.insert('inventory', item);
    }

    // Seed admin user
    await db.insert('users', {
      'name': 'Admin',
      'email': 'admin',
      'password': '123456',
      'role': 'admin',
    });

    // Seed default customer user
    await db.insert('users', {
      'name': 'User',
      'email': 'user',
      'password': '123456',
      'role': 'customer',
    });
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE,
          password TEXT NOT NULL,
          role TEXT DEFAULT 'customer'
        )
      ''');
      // Add userId column to existing orders table
      try {
        await db.execute('ALTER TABLE orders ADD COLUMN userId INTEGER');
      } catch (_) {
        // Column may already exist
      }
      // Seed admin if not exists
      final existing = await db.query('users', where: 'email = ?', whereArgs: ['admin']);
      if (existing.isEmpty) {
        await db.insert('users', {
          'name': 'Admin',
          'email': 'admin',
          'password': '123456',
          'role': 'admin',
        });
      }
      // Seed default customer user if not exists
      final existingUser = await db.query('users', where: 'email = ?', whereArgs: ['user']);
      if (existingUser.isEmpty) {
        await db.insert('users', {
          'name': 'User',
          'email': 'user',
          'password': '123456',
          'role': 'customer',
        });
      }
    }
  }

  // ─── Menu Items ───────────────────────────────────────────────
  Future<List<MenuItem>> getMenuItems() async {
    final db = await database;
    final maps = await db.query('menu_items', orderBy: 'category, name');
    return maps.map((m) => MenuItem.fromMap(m)).toList();
  }

  Future<int> insertMenuItem(MenuItem item) async {
    final db = await database;
    return await db.insert('menu_items', item.toMap()..remove('id'));
  }

  Future<int> updateMenuItem(MenuItem item) async {
    final db = await database;
    return await db.update('menu_items', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  Future<int> deleteMenuItem(int id) async {
    final db = await database;
    return await db.delete('menu_items', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Orders ───────────────────────────────────────────────────
  Future<int> insertOrder(app.Order order) async {
    final db = await database;
    final orderId = await db.insert('orders', order.toMap()..remove('id'));
    for (final item in order.items) {
      await db.insert('order_items', item.toMap()
        ..remove('id')
        ..['orderId'] = orderId);
    }
    return orderId;
  }

  Future<List<app.Order>> getOrders({int? limit, int? userId}) async {
    final db = await database;
    String? where;
    List<Object?>? whereArgs;
    if (userId != null) {
      where = 'userId = ?';
      whereArgs = [userId];
    }
    final orderMaps = await db.query('orders', where: where, whereArgs: whereArgs, orderBy: 'createdAt DESC', limit: limit);
    final orders = <app.Order>[];
    for (final oMap in orderMaps) {
      final itemMaps = await db.query('order_items', where: 'orderId = ?', whereArgs: [oMap['id']]);
      final items = itemMaps.map((m) => app.OrderItem.fromMap(m)).toList();
      orders.add(app.Order.fromMap(oMap, items));
    }
    return orders;
  }

  // ─── Users ─────────────────────────────────────────────────────
  Future<int> insertUser(User user) async {
    final db = await database;
    return await db.insert('users', user.toMap()..remove('id'));
  }

  Future<User?> getUser(String email, String password) async {
    final db = await database;
    final maps = await db.query('users', where: 'email = ? AND password = ?', whereArgs: [email, password]);
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  Future<User?> getUserByEmail(String email) async {
    final db = await database;
    final maps = await db.query('users', where: 'email = ?', whereArgs: [email]);
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  // ─── Inventory ────────────────────────────────────────────────
  Future<List<InventoryItem>> getInventoryItems() async {
    final db = await database;
    final maps = await db.query('inventory', orderBy: 'name');
    return maps.map((m) => InventoryItem.fromMap(m)).toList();
  }

  Future<int> updateInventoryItem(InventoryItem item) async {
    final db = await database;
    return await db.update('inventory', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> deductInventory(double coffeeBeansGrams, double milkMl) async {
    final db = await database;
    // Deduct coffee beans (convert grams to kg)
    await db.rawUpdate(
      'UPDATE inventory SET currentStock = MAX(0, currentStock - ?) WHERE name = ?',
      [coffeeBeansGrams / 1000, 'Coffee Beans'],
    );
    // Deduct milk (convert ml to L)
    if (milkMl > 0) {
      await db.rawUpdate(
        'UPDATE inventory SET currentStock = MAX(0, currentStock - ?) WHERE name = ?',
        [milkMl / 1000, 'Milk'],
      );
    }
    // Deduct one cup
    await db.rawUpdate(
      'UPDATE inventory SET currentStock = MAX(0, currentStock - 1) WHERE name = ?',
      ['Cups (Small)'],
    );
  }

  // ─── Reports ──────────────────────────────────────────────────
  Future<double> getRevenueForDateRange(DateTime start, DateTime end) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COALESCE(SUM(totalAmount), 0) as total FROM orders WHERE status = 'completed' AND createdAt >= ? AND createdAt <= ?",
      [start.toIso8601String(), end.toIso8601String()],
    );
    return (result.first['total'] as num).toDouble();
  }

  Future<int> getOrderCountForDateRange(DateTime start, DateTime end) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as cnt FROM orders WHERE status = 'completed' AND createdAt >= ? AND createdAt <= ?",
      [start.toIso8601String(), end.toIso8601String()],
    );
    return (result.first['cnt'] as num).toInt();
  }

  Future<List<Map<String, dynamic>>> getTopSellingItems({int limit = 5}) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT oi.name, SUM(oi.quantity) as totalQty, SUM(oi.quantity * oi.unitPrice) as totalRevenue
      FROM order_items oi
      JOIN orders o ON o.id = oi.orderId
      WHERE o.status = 'completed'
      GROUP BY oi.name
      ORDER BY totalQty DESC
      LIMIT ?
    ''', [limit]);
  }

  Future<List<Map<String, dynamic>>> getDailyRevenue(int days) async {
    final db = await database;
    final start = DateTime.now().subtract(Duration(days: days));
    return await db.rawQuery('''
      SELECT DATE(createdAt) as day, SUM(totalAmount) as revenue, COUNT(*) as orderCount
      FROM orders
      WHERE status = 'completed' AND createdAt >= ?
      GROUP BY DATE(createdAt)
      ORDER BY day ASC
    ''', [start.toIso8601String()]);
  }

  Future<List<Map<String, dynamic>>> getCategoryBreakdown() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT mi.category, SUM(oi.quantity) as totalQty, SUM(oi.quantity * oi.unitPrice) as totalRevenue
      FROM order_items oi
      JOIN menu_items mi ON mi.id = oi.menuItemId
      JOIN orders o ON o.id = oi.orderId
      WHERE o.status = 'completed'
      GROUP BY mi.category
      ORDER BY totalRevenue DESC
    ''');
  }
}
