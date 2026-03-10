import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/product.dart';
import '../providers/api_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  final _searchController = TextEditingController();
  Future<List<Product>>? _future;

  @override
  void initState() {
    super.initState();
    _future = _fetchProducts('');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Product>> _fetchProducts(String query) async {
    final api = ref.read(apiProvider);
    final data = await api.getList(
      '/products',
      query: {
        if (query.isNotEmpty)
          'or':
              '(name.ilike.*$query*,salt.ilike.*$query*,brand.ilike.*$query*)',
        'limit': '50',
      },
    );
    return data
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  void _runSearch() {
    setState(() {
      _future = _fetchProducts(_searchController.text.trim());
    });
  }

  Future<void> _deleteProduct(Product product) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('This will delete "${product.name}".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    try {
      final api = ref.read(apiProvider);
      await api.deleteJson('/products', query: {'id': 'eq.${product.id}'});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product deleted.')),
      );
      _runSearch();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete product: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';

    return AppScaffold(
      title: 'Products',
      selectedIndex: navIndexForRoute('/products', role),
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
                  SizedBox(
                    width: 360,
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Search by name, salt, brand',
                      ),
                      onSubmitted: (_) => _runSearch(),
                    ),
                  ),
                  FilledButton(
                    onPressed: _runSearch,
                    child: const Text('Search'),
                  ),
                  if (role == 'wholesaler')
                    FilledButton.tonal(
                      onPressed: () => context.go('/products/new'),
                      child: const Text('Add Product'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _EmptyState(
                    title: 'Could not load products',
                    subtitle: snapshot.error.toString(),
                  );
                }
                final products = snapshot.data ?? [];
                if (products.isEmpty) {
                  return const _EmptyState(
                    title: 'No products found',
                    subtitle: 'Try a different search or create a new item.',
                  );
                }
                return Card(
                  child: SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Name')),
                          DataColumn(label: Text('Salt')),
                          DataColumn(label: Text('Brand')),
                          DataColumn(label: Text('Category')),
                          DataColumn(label: Text('Price')),
                          DataColumn(label: Text('Rx?')),
                          DataColumn(label: Text('Actions')),
                        ],
                        rows: [
                          for (final product in products)
                            DataRow(
                              cells: [
                                DataCell(Text(product.name)),
                                DataCell(Text(product.salt ?? '-')),
                                DataCell(Text(product.brand ?? '-')),
                                DataCell(Text(product.category ?? '-')),
                                DataCell(
                                  Text(
                                    product.price == null
                                        ? '-'
                                        : '\$${product.price!.toStringAsFixed(2)}',
                                  ),
                                ),
                                DataCell(Text(
                                    product.rxRequired == true ? 'Yes' : 'No')),
                                DataCell(
                                  role == 'wholesaler'
                                      ? Wrap(
                                          spacing: 8,
                                          children: [
                                            TextButton(
                                              onPressed: () => context.go(
                                                  '/products/${product.id}/edit'),
                                              child: const Text('Edit'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  _deleteProduct(product),
                                              child: const Text('Delete'),
                                            ),
                                          ],
                                        )
                                      : const Text('-'),
                                ),
                              ],
                            )
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle),
        ],
      ),
    );
  }
}
