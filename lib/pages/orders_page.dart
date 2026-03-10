import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/order.dart';
import '../providers/api_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  Future<List<Order>>? _future;

  @override
  void initState() {
    super.initState();
    _future = _fetchOrders();
  }

  Future<List<Order>> _fetchOrders() async {
    final api = ref.read(apiProvider);
    final session = ref.read(sessionProvider).valueOrNull;
    final query = <String, dynamic>{'order': 'created_at.desc'};
    if (session?.role == 'retailer') {
      query['retailer_id'] = 'eq.${session?.userId}';
    }
    final data = await api.getList('/orders', query: query);
    return data
        .map((item) => Order.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';

    return AppScaffold(
      title: 'Orders',
      selectedIndex: navIndexForRoute('/orders', role),
      child: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final orders = snapshot.data ?? [];
          if (orders.isEmpty) {
            return const Center(child: Text('No orders found.'));
          }
          final formatter = DateFormat('yyyy-MM-dd');
          return ListView.separated(
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final order = orders[index];
              return Card(
                child: ListTile(
                  title: Text('Order #${order.id}'),
                  subtitle: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          order.status,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                      Text(
                        order.createdAt != null
                            ? formatter.format(order.createdAt!)
                            : 'Unknown date',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      if (order.deliveryDate != null)
                        Text(
                          'Delivery: ${formatter.format(order.deliveryDate!)}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                        ),
                      if (order.paymentMethod != null &&
                          order.paymentMethod!.isNotEmpty)
                        Text(
                          'Payment: ${order.paymentMethod} (${order.paymentStatus ?? 'pending'})',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                        ),
                    ],
                  ),
                  trailing: Text(
                      '\$${order.totalAmount?.toStringAsFixed(2) ?? '0.00'}'),
                  onTap: () => context.go('/orders/${order.id}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
