import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/product.dart';
import '../providers/api_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class ProductEditPage extends ConsumerStatefulWidget {
  const ProductEditPage({super.key, this.productId});

  final int? productId;

  @override
  ConsumerState<ProductEditPage> createState() => _ProductEditPageState();
}

class _ProductEditPageState extends ConsumerState<ProductEditPage> {
  final _nameController = TextEditingController();
  final _saltController = TextEditingController();
  final _brandController = TextEditingController();
  final _categoryController = TextEditingController();
  final _priceController = TextEditingController();
  bool _rxRequired = false;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.productId != null) {
      _loadProduct();
    }
  }

  Future<void> _loadProduct() async {
    setState(() {
      _loading = true;
    });
    try {
      final api = ref.read(apiProvider);
      final data = await api.getList(
        '/products',
        query: {
          'id': 'eq.${widget.productId}',
          'select': '*',
        },
      );
      if (data.isNotEmpty) {
        final product = Product.fromJson(data.first as Map<String, dynamic>);
        _nameController.text = product.name;
        _saltController.text = product.salt ?? '';
        _brandController.text = product.brand ?? '';
        _categoryController.text = product.category ?? '';
        _priceController.text = product.price?.toString() ?? '';
        _rxRequired = product.rxRequired ?? false;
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
        'name': _nameController.text.trim(),
        'salt': _saltController.text.trim(),
        'brand': _brandController.text.trim(),
        'category': _categoryController.text.trim(),
        'rx_required': _rxRequired,
        'price': double.tryParse(_priceController.text.trim()),
      };
      if (widget.productId == null) {
        await api.postJson('/products', payload);
      } else {
        await api.patchJson(
          '/products',
          payload,
          query: {'id': 'eq.${widget.productId}'},
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product saved successfully.')),
        );
        context.go('/products');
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
    _nameController.dispose();
    _saltController.dispose();
    _brandController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';

    return AppScaffold(
      title: widget.productId == null ? 'Add Product' : 'Edit Product',
      selectedIndex: navIndexForRoute('/products', role),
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
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _saltController,
                    decoration: const InputDecoration(
                      labelText: 'Salt',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _brandController,
                    decoration: const InputDecoration(
                      labelText: 'Brand',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _categoryController,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _priceController,
                    decoration: const InputDecoration(
                      labelText: 'Price',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: _rxRequired,
                    onChanged: (value) => setState(() => _rxRequired = value),
                    title: const Text('Rx required'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loading ? null : _save,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save Product'),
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
