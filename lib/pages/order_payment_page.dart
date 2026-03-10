import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/order.dart';
import '../providers/api_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class OrderPaymentPage extends ConsumerStatefulWidget {
  const OrderPaymentPage({super.key, this.orderId, this.amount});

  final int? orderId;
  final double? amount;

  @override
  ConsumerState<OrderPaymentPage> createState() => _OrderPaymentPageState();
}

class _OrderPaymentPageState extends ConsumerState<OrderPaymentPage> {
  bool _processing = false;
  Future<Order>? _orderFuture;

  @override
  void initState() {
    super.initState();
    if (widget.orderId != null) {
      _orderFuture = _fetchOrder(widget.orderId!);
    }
  }

  Future<Order> _fetchOrder(int orderId) async {
    final api = ref.read(apiProvider);
    final data = await api.getList('/orders', query: {
      'id': 'eq.$orderId',
      'select': '*',
      'limit': '1',
    });
    if (data.isEmpty) {
      throw Exception('Order not found.');
    }
    return Order.fromJson(data.first as Map<String, dynamic>);
  }

  Future<void> _markCod(Order order) async {
    setState(() => _processing = true);
    try {
      final api = ref.read(apiProvider);
      await api.patchJson('/orders', {
        'payment_method': 'cod',
        'payment_status': 'pending',
      }, query: {
        'id': 'eq.${order.id}',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Order placed with COD. Delivery partner will collect cash.',
          ),
        ),
      );
      context.go('/orders/${order.id}');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to set COD payment: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  Future<void> _startRazorpay(Order order) async {
    setState(() => _processing = true);
    try {
      final api = ref.read(apiProvider);
      await api.patchJson('/orders', {
        'payment_method': 'razorpay',
        'payment_status': 'initiated',
      }, query: {
        'id': 'eq.${order.id}',
      });

      final response = await api.postJson('/payments/razorpay/create-order', {
        'order_id': order.id,
        'amount': order.totalAmount ?? widget.amount ?? 0,
      });
      final checkoutUrl = response['checkout_url']?.toString();
      if (checkoutUrl == null || checkoutUrl.isEmpty) {
        throw Exception('Razorpay checkout URL missing from API response.');
      }
      final uri = Uri.tryParse(checkoutUrl);
      if (uri == null) {
        throw Exception('Invalid Razorpay checkout URL.');
      }
      final launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      if (!launched) {
        throw Exception('Could not open Razorpay checkout.');
      }
    } on DioException catch (e) {
      final backendMessage =
          (e.response?.data is Map && e.response?.data['message'] != null)
              ? e.response?.data['message'].toString()
              : e.toString();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Razorpay init failed: $backendMessage')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Razorpay init failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';
    if (widget.orderId == null) {
      return AppScaffold(
        title: 'Payment',
        selectedIndex: navIndexForRoute('/orders', role),
        child: const Center(child: Text('Invalid order id.')),
      );
    }

    return AppScaffold(
      title: 'Order Payment',
      selectedIndex: navIndexForRoute('/orders', role),
      child: FutureBuilder<Order>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final order = snapshot.data;
          if (order == null) {
            return const Center(child: Text('Order not found.'));
          }
          return ListView(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Order #${order.id}',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(
                        'Payable amount: \$${(order.totalAmount ?? widget.amount ?? 0).toStringAsFixed(2)}',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Select payment method',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.local_shipping_outlined),
                  title: const Text('Cash on Delivery (COD)'),
                  subtitle: const Text('Delivery partner will collect cash.'),
                  trailing: FilledButton.tonal(
                    onPressed: _processing ? null : () => _markCod(order),
                    child: const Text('Choose COD'),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Pay with Razorpay'),
                  subtitle: const Text('Proceed to Razorpay secure checkout.'),
                  trailing: FilledButton(
                    onPressed: _processing ? null : () => _startRazorpay(order),
                    child: const Text('Pay Now'),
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
