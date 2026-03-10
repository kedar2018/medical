import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'models/session.dart';
import 'pages/cart_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/inventory_edit_page.dart';
import 'pages/inventory_page.dart';
import 'pages/login_page.dart';
import 'pages/order_detail_page.dart';
import 'pages/order_payment_page.dart';
import 'pages/orders_page.dart';
import 'pages/product_edit_page.dart';
import 'pages/products_page.dart';
import 'pages/register_page.dart';
import 'pages/users_page.dart';
import 'providers/session_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = RouterNotifier(ref);
  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: notifier,
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardPage(),
      ),
      GoRoute(
        path: '/products',
        builder: (context, state) => const ProductsPage(),
      ),
      GoRoute(
        path: '/products/new',
        builder: (context, state) => const ProductEditPage(),
      ),
      GoRoute(
        path: '/products/:id/edit',
        builder: (context, state) => ProductEditPage(
          productId: int.tryParse(state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/users',
        builder: (context, state) => const UsersPage(),
      ),
      GoRoute(
        path: '/inventory',
        builder: (context, state) => const InventoryPage(),
      ),
      GoRoute(
        path: '/inventory/new',
        builder: (context, state) => const InventoryEditPage(),
      ),
      GoRoute(
        path: '/inventory/:id/edit',
        builder: (context, state) => InventoryEditPage(
          inventoryId: int.tryParse(state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/orders',
        builder: (context, state) => const OrdersPage(),
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (context, state) => OrderDetailPage(
          orderId: int.tryParse(state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/orders/:id/payment',
        builder: (context, state) => OrderPaymentPage(
          orderId: int.tryParse(state.pathParameters['id'] ?? ''),
          amount: double.tryParse(state.uri.queryParameters['amount'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/cart',
        builder: (context, state) => const CartPage(),
      ),
      GoRoute(
        path: '/',
        redirect: (context, state) => '/dashboard',
      ),
    ],
    redirect: (context, state) {
      final session = ref.read(sessionProvider).valueOrNull;
      final loggingIn = state.matchedLocation == '/login';
      final registering = state.matchedLocation == '/register';
      if (session == null) {
        return (loggingIn || registering) ? null : '/login';
      }
      if (loggingIn || registering) {
        return session.role == 'delivery' ? '/orders' : '/dashboard';
      }
      final role = session.role;
      final path = state.matchedLocation;
      if (role == 'delivery' &&
          !path.startsWith('/orders') &&
          path != '/orders') {
        return '/orders';
      }
      if (path.endsWith('/payment') && role != 'retailer') {
        return '/orders';
      }
      if (path.startsWith('/users') && role != 'wholesaler') {
        return '/dashboard';
      }
      if (path.startsWith('/inventory') && role != 'wholesaler') {
        return '/dashboard';
      }
      if (path.startsWith('/cart') && role != 'retailer') {
        return '/dashboard';
      }
      if (path.startsWith('/products/new') && role != 'wholesaler') {
        return '/products';
      }
      if (path.contains('/edit') &&
          path.startsWith('/products') &&
          role != 'wholesaler') {
        return '/products';
      }
      if (path == '/dashboard' && role == 'delivery') {
        return '/orders';
      }
      return null;
    },
  );
});

class RouterNotifier extends ChangeNotifier {
  RouterNotifier(this.ref) {
    ref.listen<AsyncValue<UserSession?>>(sessionProvider, (_, __) {
      notifyListeners();
    });
  }

  final Ref ref;
}
