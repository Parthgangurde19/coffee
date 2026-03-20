import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/report_provider.dart';
import '../providers/inventory_provider.dart';
import '../providers/order_provider.dart';
import 'package:intl/intl.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<ReportProvider>().loadReports();
      context.read<InventoryProvider>().loadItems();
      context.read<OrderProvider>().loadOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0);
    final report = context.watch<ReportProvider>();
    final inventory = context.watch<InventoryProvider>();
    final orders = context.watch<OrderProvider>();

    return RefreshIndicator(
      onRefresh: () async {
        await report.loadReports();
        await inventory.loadItems();
        await orders.loadOrders();
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Greeting
          Text(
            '☕ Good ${_greeting()}!',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            "Here's your coffee shop summary",
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                ),
          ),
          const SizedBox(height: 24),

          // Revenue Cards
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: "Today's Revenue",
                  value: currencyFormat.format(report.todayRevenue),
                  icon: Icons.monetization_on_rounded,
                  gradient: const [Color(0xFFD4A574), Color(0xFFB8860B)],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: "Today's Orders",
                  value: report.todayOrders.toString(),
                  icon: Icons.receipt_long_rounded,
                  gradient: const [Color(0xFF8B6F47), Color(0xFF6B4226)],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'This Week',
                  value: currencyFormat.format(report.weekRevenue),
                  icon: Icons.date_range_rounded,
                  gradient: const [Color(0xFF5C4033), Color(0xFF3E2723)],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'This Month',
                  value: currencyFormat.format(report.monthRevenue),
                  icon: Icons.calendar_month_rounded,
                  gradient: const [Color(0xFF4E342E), Color(0xFF2C1A12)],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Low Stock Alert
          if (inventory.lowStockItems.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade900.withAlpha(60),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.red.shade700.withAlpha(100)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.red.shade300, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Low Stock Alert',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade300,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...inventory.lowStockItems.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.circle, size: 6, color: Colors.redAccent),
                            const SizedBox(width: 8),
                            Text(
                              '${item.name}: ${item.currentStock.toStringAsFixed(1)} ${item.unit} remaining',
                              style: TextStyle(color: Colors.red.shade200),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 28),
          ],

          // Recent Orders
          Text(
            'Recent Orders',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          if (orders.orders.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(80),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.coffee_rounded, size: 48, color: Theme.of(context).colorScheme.onSurface.withAlpha(80)),
                    const SizedBox(height: 8),
                    Text(
                      'No orders yet. Start by placing an order!',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withAlpha(128)),
                    ),
                  ],
                ),
              ),
            )
          else
            ...orders.orders.take(5).map((order) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(Icons.receipt, color: Theme.of(context).colorScheme.onPrimaryContainer, size: 20),
                    ),
                    title: Text(order.orderNumber, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(
                      '${order.items.length} items • ${DateFormat('MMM dd, hh:mm a').format(order.createdAt)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Text(
                      currencyFormat.format(order.totalAmount),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final List<Color> gradient;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: gradient.last.withAlpha(80), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white.withAlpha(200), size: 28),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.white.withAlpha(180)),
          ),
        ],
      ),
    );
  }
}
