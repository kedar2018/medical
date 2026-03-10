import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/inventory_item.dart';
import '../providers/api_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});

  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  bool _lowStockOnly = false;
  int _nearExpiryDays = 30;
  Future<List<InventoryItem>>? _future;

  @override
  void initState() {
    super.initState();
    _future = _fetchInventory();
  }

  Future<List<InventoryItem>> _fetchInventory() async {
    final api = ref.read(apiProvider);
    final data = await api.getList(
      '/inventory_items',
      query: {
        'select': '*,products(*)',
        'order': 'expiry_date.asc',
      },
    );
    return data
        .map((item) => InventoryItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  void _applyFilters() {
    setState(() {
      _future = _fetchInventory();
    });
  }

  List<InventoryItem> _filter(List<InventoryItem> items) {
    final now = DateTime.now();
    return items.where((item) {
      if (_lowStockOnly && item.quantity >= 10) {
        return false;
      }
      if (item.expiryDate != null) {
        final days = item.expiryDate!.difference(now).inDays;
        if (days > _nearExpiryDays) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';

    return AppScaffold(
      title: 'Inventory',
      selectedIndex: navIndexForRoute('/inventory', role),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(
                    label: const Text('Low stock (<10)'),
                    selected: _lowStockOnly,
                    onSelected: (value) => setState(() => _lowStockOnly = value),
                  ),
                  SizedBox(
                    width: 200,
                    child: TextField(
                      decoration: const InputDecoration(
                        labelText: 'Near expiry (days)',
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        final parsed = int.tryParse(value);
                        if (parsed != null) {
                          _nearExpiryDays = parsed;
                        }
                      },
                    ),
                  ),
                  FilledButton(
                    onPressed: _applyFilters,
                    child: const Text('Refresh'),
                  ),
                  FilledButton.tonal(
                    onPressed: () => context.go('/inventory/new'),
                    child: const Text('Add Inventory'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<InventoryItem>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                final items = _filter(snapshot.data ?? []);
                if (items.isEmpty) {
                  return const Center(
                    child: Text('No inventory items match the filters.'),
                  );
                }
                final formatter = DateFormat('yyyy-MM-dd');
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final expiryLabel = item.expiryDate != null
                        ? formatter.format(item.expiryDate!)
                        : '-';
                    return Card(
                      child: ListTile(
                        title: Text(item.product?.name ?? 'Product ${item.productId}'),
                        subtitle: Text('Qty: ${item.quantity} • Exp: $expiryLabel'),
                        trailing: TextButton(
                          onPressed: () => context.go('/inventory/${item.id}/edit'),
                          child: const Text('Edit'),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
