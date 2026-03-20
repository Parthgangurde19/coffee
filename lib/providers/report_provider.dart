import 'package:flutter/foundation.dart';
import '../db/database_helper.dart';

class ReportProvider with ChangeNotifier {
  double _todayRevenue = 0;
  int _todayOrders = 0;
  double _weekRevenue = 0;
  double _monthRevenue = 0;
  List<Map<String, dynamic>> _topItems = [];
  List<Map<String, dynamic>> _dailyRevenue = [];
  List<Map<String, dynamic>> _categoryBreakdown = [];
  bool _isLoading = false;

  double get todayRevenue => _todayRevenue;
  int get todayOrders => _todayOrders;
  double get weekRevenue => _weekRevenue;
  double get monthRevenue => _monthRevenue;
  List<Map<String, dynamic>> get topItems => _topItems;
  List<Map<String, dynamic>> get dailyRevenue => _dailyRevenue;
  List<Map<String, dynamic>> get categoryBreakdown => _categoryBreakdown;
  bool get isLoading => _isLoading;

  Future<void> loadReports() async {
    _isLoading = true;
    notifyListeners();

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    final weekStart = todayStart.subtract(const Duration(days: 7));
    final monthStart = DateTime(now.year, now.month, 1);

    final db = DatabaseHelper.instance;

    _todayRevenue = await db.getRevenueForDateRange(todayStart, todayEnd);
    _todayOrders = await db.getOrderCountForDateRange(todayStart, todayEnd);
    _weekRevenue = await db.getRevenueForDateRange(weekStart, todayEnd);
    _monthRevenue = await db.getRevenueForDateRange(monthStart, todayEnd);
    _topItems = await db.getTopSellingItems();
    _dailyRevenue = await db.getDailyRevenue(7);
    _categoryBreakdown = await db.getCategoryBreakdown();

    _isLoading = false;
    notifyListeners();
  }
}
