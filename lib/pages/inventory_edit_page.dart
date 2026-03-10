import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/inventory_item.dart';
import '../models/product.dart';
import '../providers/api_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class InventoryEditPage extends ConsumerStatefulWidget {
  const InventoryEditPage({super.key, this.inventoryId});

  final int? inventoryId;

  @override
  ConsumerState<InventoryEditPage> createState() => _InventoryEditPageState();
}

class _InventoryEditPageState extends ConsumerState<InventoryEditPage> {
  int? _productId;
  final _quantityController = TextEditingController();
  final _expiryController = TextEditingController();
  final _priceController = TextEditingController();
  bool _loading = false;
  String? _error;
  Future<List<Product>>? _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = _fetchProducts();
    if (widget.inventoryId != null) {
      _loadInventory();
    }
  }

  Future<List<Product>> _fetchProducts() async {
    final api = ref.read(apiProvider);
    final data = await api.getList('/products', query: {
      'limit': '50',
      'select': '*',
    });
    return data
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _loadInventory() async {
    setState(() {
      _loading = true;
    });
    try {
      final api = ref.read(apiProvider);
      final data = await api.getList('/inventory_items', query: {
        'id': 'eq.${widget.inventoryId}',
        'select': '*',
      });
      if (data.isNotEmpty) {
        final item = InventoryItem.fromJson(data.first as Map<String, dynamic>);
        _productId = item.productId;
        _quantityController.text = item.quantity.toString();
        _expiryController.text = item.expiryDate?.toIso8601String().split('T').first ?? '';
        _priceController.text = item.unitPrice?.toString() ?? '';
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _save() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiProvider);
      final payload = {
        'product_id': _productId,
        'quantity': int.tryParse(_quantityController.text.trim()) ?? 0,
        'expiry_date': _expiryController.text.isEmpty
            ? null
            : DateTime.tryParse(_expiryController.text.trim())?.toIso8601String(),
        'unit_price': double.tryParse(_priceController.text.trim()),
      };
      if (widget.inventoryId == null) {
        await api.postJson('/inventory_items', payload);
      } else {
        await api.patchJson(
          '/inventory_items',
          payload,
          query: {'id': 'eq.${widget.inventoryId}'},
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Inventory saved.')),
        );
        context.go('/inventory');
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _expiryController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';

    return AppScaffold(
      title: widget.inventoryId == null ? 'Add Inventory' : 'Edit Inventory',
      selectedIndex: navIndexForRoute('/inventory', role),
      child: ListView(
        children: [
          if (_error != null) ...[
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  FutureBuilder<List<Product>>(
                    future: _productsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const LinearProgressIndicator();
                      }
                      final items = snapshot.data ?? [];
                      return DropdownButtonFormField<int>(
                        value: _productId,
                        decoration: const InputDecoration(
                          labelText: 'Product',
                        ),
                        items: [
                          for (final product in items)
                            DropdownMenuItem(
                              value: product.id,
                              child: Text(product.name),
                            ),
                        ],
                        onChanged: (value) => setState(() => _productId = value),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _quantityController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _expiryController,
                    decoration: const InputDecoration(
                      labelText: 'Expiry date (YYYY-MM-DD)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Unit price',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _loading ? null : _save,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save Inventory'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
