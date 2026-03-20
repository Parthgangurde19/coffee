import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/menu_provider.dart';
import '../models/menu_item.dart' as app;

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<MenuProvider>().loadItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    final menuProvider = context.watch<MenuProvider>();

    return Scaffold(
      body: menuProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : menuProvider.items.isEmpty
              ? const Center(child: Text('No menu items yet'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: menuProvider.items.length,
                  itemBuilder: (context, index) {
                    final item = menuProvider.items[index];
                    return _MenuItemCard(item: item);
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showItemDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Item'),
      ),
    );
  }

  void _showItemDialog(BuildContext context, {app.MenuItem? item}) {
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final priceCtrl = TextEditingController(text: item?.price.toStringAsFixed(0) ?? '');
    String category = item?.category ?? 'Espresso';
    final categories = ['Espresso', 'Latte', 'Cold', 'Snacks', 'Other'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(item == null ? 'Add Menu Item' : 'Edit Menu Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.coffee_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: categories.contains(category) ? category : 'Other',
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category_rounded),
                  ),
                  items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setDialogState(() => category = v!),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Price (₹)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.currency_rupee_rounded),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final price = double.tryParse(priceCtrl.text) ?? 0;
                if (name.isEmpty || price <= 0) return;

                final menuItem = app.MenuItem(
                  id: item?.id,
                  name: name,
                  category: category,
                  price: price,
                  iconName: category == 'Snacks' ? 'bakery_dining' : 'coffee',
                  isAvailable: item?.isAvailable ?? true,
                );

                if (item == null) {
                  context.read<MenuProvider>().addItem(menuItem);
                } else {
                  context.read<MenuProvider>().updateItem(menuItem);
                }
                Navigator.pop(ctx);
              },
              child: Text(item == null ? 'Add' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  final app.MenuItem item;

  const _MenuItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: item.isAvailable
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerHighest,
          backgroundImage: item.iconName.endsWith('.png') ? AssetImage('assets/images/${item.iconName}') : null,
          child: item.iconName.endsWith('.png') ? null : Icon(
            item.iconName == 'bakery_dining' ? Icons.bakery_dining : Icons.coffee_rounded,
            color: item.isAvailable
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurface.withAlpha(100),
          ),
        ),
        title: Text(
          item.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: item.isAvailable ? null : TextDecoration.lineThrough,
            color: item.isAvailable ? null : colorScheme.onSurface.withAlpha(100),
          ),
        ),
        subtitle: Text(
          '${item.category} • ₹${item.price.toStringAsFixed(0)}',
          style: TextStyle(
            color: item.isAvailable ? colorScheme.primary : colorScheme.onSurface.withAlpha(80),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                item.isAvailable ? Icons.toggle_on : Icons.toggle_off_outlined,
                color: item.isAvailable ? Colors.green : Colors.grey,
                size: 32,
              ),
              onPressed: () => context.read<MenuProvider>().toggleAvailability(item),
              tooltip: item.isAvailable ? 'Mark Unavailable' : 'Mark Available',
            ),
            PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'edit') {
                  final state = context.findAncestorStateOfType<_MenuScreenState>();
                  state?._showItemDialog(context, item: item);
                } else if (action == 'delete') {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Item'),
                      content: Text('Delete "${item.name}" from the menu?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: Colors.red),
                          onPressed: () {
                            context.read<MenuProvider>().deleteItem(item.id!);
                            Navigator.pop(ctx);
                          },
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                }
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit), title: Text('Edit'))),
                const PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete, color: Colors.red), title: Text('Delete', style: TextStyle(color: Colors.red)))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
