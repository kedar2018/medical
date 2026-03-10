import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../models/product.dart';
import '../providers/api_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  final _searchController = TextEditingController();
  Future<List<Product>>? _productsFuture;
  bool _submitting = false;
  DateTime? _deliveryDate;

  @override
  void initState() {
    super.initState();
    _productsFuture = _fetchProducts('');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Product>> _fetchProducts(String query) async {
    final api = ref.read(apiProvider);
    final data = await api.getList('/products', query: {
      if (query.isNotEmpty)
        'or': '(name.ilike.*$query*,salt.ilike.*$query*,brand.ilike.*$query*)',
      'limit': '50',
    });
    return data
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  void _search() {
    setState(() {
      _productsFuture = _fetchProducts(_searchController.text.trim());
    });
  }

  Future<void> _submitOrder() async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cart is empty.')),
      );
      return;
    }
    if (_deliveryDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select delivery date.')),
      );
      return;
    }
    setState(() {
      _submitting = true;
    });
    try {
      final session = ref.read(sessionProvider).valueOrNull;
      if (session == null) {
        throw Exception('Session expired. Please login again.');
      }
      final api = ref.read(apiProvider);
      final total = ref.read(cartProvider.notifier).total();
      final order = await api.postJson('/orders', {
        'retailer_id': session.userId,
        'status': 'pending',
        'total_amount': total,
        'delivery_date': DateFormat('yyyy-MM-dd').format(_deliveryDate!),
      });
      final orderIdRaw = order['id'];
      final orderId =
          orderIdRaw is int ? orderIdRaw : int.tryParse(orderIdRaw.toString());
      if (orderId == null) {
        throw Exception(
            'Order create succeeded but id was missing in response.');
      }
      final itemsPayload = cart
          .map(
            (item) => {
              'order_id': orderId,
              'product_id': item.product.id,
              'qty': item.quantity,
              'quantity': item.quantity,
              'price': item.unitPrice,
              'unit_price': item.unitPrice,
            },
          )
          .toList();
      await api.postJsonList('/order_items', itemsPayload);
      if (mounted) {
        ref.read(cartProvider.notifier).clear();
        context
            .go('/orders/$orderId/payment?amount=${total.toStringAsFixed(2)}');
      }
    } catch (e) {
      var message = e.toString();
      if (e is DioException) {
        final data = e.response?.data;
        if (data is Map && data['message'] != null) {
          message = data['message'].toString();
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit: $message')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  Future<void> _pickDeliveryDate() async {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day).add(
      const Duration(days: 1),
    );
    final selected = await showDatePicker(
      context: context,
      initialDate: _deliveryDate ?? tomorrow,
      firstDate: tomorrow,
      lastDate: tomorrow.add(const Duration(days: 365)),
    );
    if (selected != null) {
      setState(() {
        _deliveryDate = selected;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';
    final cart = ref.watch(cartProvider);

    return AppScaffold(
      title: 'Create Order',
      selectedIndex: navIndexForRoute('/cart', role),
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
                    width: 320,
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Search products',
                      ),
                      onSubmitted: (_) => _search(),
                    ),
                  ),
                  FilledButton(
                    onPressed: _search,
                    child: const Text('Search'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickDeliveryDate,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                      _deliveryDate == null
                          ? 'Select delivery date'
                          : 'Delivery: ${DateFormat('yyyy-MM-dd').format(_deliveryDate!)}',
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: _submitting ? null : _submitOrder,
                    child: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Submit Order'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 1100;
                final productsList = FutureBuilder<List<Product>>(
                  future: _productsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }
                    final products = snapshot.data ?? [];
                    if (products.isEmpty) {
                      return const Center(child: Text('No products found.'));
                    }
                    return ListView.separated(
                      itemCount: products.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return ListTile(
                          title: Text(product.name),
                          subtitle: Text(product.brand ?? '-'),
                          trailing: FilledButton.tonal(
                            onPressed: () => ref
                                .read(cartProvider.notifier)
                                .addProduct(product),
                            child: const Text('Add'),
                          ),
                        );
                      },
                    );
                  },
                );

                final cartPanel = Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('Cart',
                                style: Theme.of(context).textTheme.titleMedium),
                            const Spacer(),
                            Text(
                              '\$${ref.read(cartProvider.notifier).total().toStringAsFixed(2)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (cart.isEmpty)
                          const Text('Add products to build the order.')
                        else
                          Expanded(
                            child: ListView.separated(
                              itemCount: cart.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final item = cart[index];
                                return ListTile(
                                  title: Text(item.product.name),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                                Icons.remove_circle_outline),
                                            onPressed: item.quantity > 1
                                                ? () => ref
                                                    .read(cartProvider.notifier)
                                                    .updateQuantity(
                                                      item.product,
                                                      item.quantity - 1,
                                                    )
                                                : null,
                                          ),
                                          Text('Qty: ${item.quantity}'),
                                          IconButton(
                                            icon: const Icon(
                                                Icons.add_circle_outline),
                                            onPressed: () => ref
                                                .read(cartProvider.notifier)
                                                .updateQuantity(
                                                  item.product,
                                                  item.quantity + 1,
                                                ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        'Unit: \$${item.unitPrice.toStringAsFixed(2)}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => ref
                                        .read(cartProvider.notifier)
                                        .remove(item.product),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: productsList),
                      const SizedBox(width: 16),
                      SizedBox(width: 360, child: cartPanel),
                    ],
                  );
                }

                return ListView(
                  children: [
                    SizedBox(height: 420, child: productsList),
                    const SizedBox(height: 16),
                    SizedBox(height: 360, child: cartPanel),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
