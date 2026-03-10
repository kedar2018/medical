import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/order.dart';
import '../models/order_item.dart';
import '../models/product.dart';
import '../providers/api_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class OrderDetailPage extends ConsumerStatefulWidget {
  const OrderDetailPage({super.key, this.orderId});

  final int? orderId;

  @override
  ConsumerState<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends ConsumerState<OrderDetailPage> {
  Future<_OrderDetailData>? _future;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _future = _fetchDetails();
  }

  Future<_OrderDetailData> _fetchDetails() async {
    final api = ref.read(apiProvider);
    final orderRaw = await api.getList('/orders', query: {
      'id': 'eq.${widget.orderId}',
      'select': '*',
      'limit': '1',
    });
    if (orderRaw.isEmpty) {
      throw Exception('Order not found.');
    }
    final order = Order.fromJson(orderRaw.first as Map<String, dynamic>);
    final itemsRaw = await api.getList('/order_items', query: {
      'order_id': 'eq.${widget.orderId}',
      'select': '*',
    });
    final items = itemsRaw
        .map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
        .toList();
    final productIds = items.map((e) => e.productId).toSet().toList();
    final products = <int, Product>{};
    if (productIds.isNotEmpty) {
      final ids = productIds.join(',');
      final productsRaw = await api.getList('/products', query: {
        'id': 'in.($ids)',
        'select': '*',
      });
      for (final raw in productsRaw) {
        final product = Product.fromJson(raw as Map<String, dynamic>);
        products[product.id] = product;
      }
    }
    return _OrderDetailData(order: order, items: items, products: products);
  }

  Future<void> _updateStatus(String status) async {
    setState(() {
      _saving = true;
    });
    try {
      final api = ref.read(apiProvider);
      await api.patchJson('/orders', {'status': status},
          query: {'id': 'eq.${widget.orderId}'});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order marked $status.')),
        );
        setState(() {
          _future = _fetchDetails();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';
    if (widget.orderId == null) {
      return AppScaffold(
        title: 'Order',
        selectedIndex: navIndexForRoute('/orders', role),
        child: const Center(child: Text('Invalid order ID.')),
      );
    }

    return AppScaffold(
      title: 'Order #${widget.orderId ?? ''}',
      selectedIndex: navIndexForRoute('/orders', role),
      child: FutureBuilder<_OrderDetailData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final data = snapshot.data;
          if (data == null || data.items.isEmpty) {
            return const Center(child: Text('No items found for this order.'));
          }
          final dateFormat = DateFormat('yyyy-MM-dd');
          final total = data.items.fold<double>(
            0,
            (sum, item) => sum + (item.unitPrice ?? 0) * item.quantity,
          );
          return ListView(
            children: [
              Card(
                child: ListTile(
                  title: Text('Status: ${data.order.status}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        data.order.deliveryDate == null
                            ? 'Delivery date not set'
                            : 'Delivery date: ${dateFormat.format(data.order.deliveryDate!)}',
                      ),
                      Text(
                        data.order.paymentMethod == null
                            ? 'Payment not selected'
                            : 'Payment: ${data.order.paymentMethod} (${data.order.paymentStatus ?? 'pending'})',
                      ),
                      if (role == 'delivery' &&
                          data.order.paymentMethod == 'cod')
                        const Text('Collect cash on delivery from retailer.'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (role == 'wholesaler')
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonal(
                          onPressed:
                              _saving ? null : () => _updateStatus('accepted'),
                          child: const Text('Accept'),
                        ),
                        FilledButton.tonal(
                          onPressed: _saving
                              ? null
                              : () => _updateStatus('dispatched'),
                          child: const Text('Dispatch'),
                        ),
                        FilledButton.tonal(
                          onPressed:
                              _saving ? null : () => _updateStatus('delivered'),
                          child: const Text('Deliver'),
                        ),
                        FilledButton.tonal(
                          onPressed:
                              _saving ? null : () => _updateStatus('cancelled'),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (role == 'delivery')
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: FilledButton.tonal(
                      onPressed:
                          _saving ? null : () => _updateStatus('delivered'),
                      child: const Text('Mark as Delivered'),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('Order Items',
                      style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  Text(
                    '${data.items.length} items • \$${total.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final item in data.items)
                Card(
                  child: ListTile(
                    title: Text(
                      data.products[item.productId]?.name ??
                          'Product ${item.productId}',
                    ),
                    subtitle: Text('Qty: ${item.quantity}'),
                    trailing: Text(
                      '\$${item.unitPrice?.toStringAsFixed(2) ?? '0.00'}',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _OrderDetailData {
  _OrderDetailData(
      {required this.order, required this.items, required this.products});

  final Order order;
  final List<OrderItem> items;
  final Map<int, Product> products;
}
