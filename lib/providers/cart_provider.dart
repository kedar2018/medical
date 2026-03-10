import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';

class CartItem {
  CartItem({
    required this.product,
    required this.quantity,
    required this.unitPrice,
  });

  final Product product;
  final int quantity;
  final double unitPrice;

  CartItem copyWith({int? quantity, double? unitPrice}) {
    return CartItem(
      product: product,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }
}

class CartController extends StateNotifier<List<CartItem>> {
  CartController() : super(const []);

  void addProduct(Product product) {
    final existingIndex = state.indexWhere((item) => item.product.id == product.id);
    if (existingIndex != -1) {
      final item = state[existingIndex];
      final updated = item.copyWith(quantity: item.quantity + 1);
      state = [
        ...state.sublist(0, existingIndex),
        updated,
        ...state.sublist(existingIndex + 1),
      ];
      return;
    }
    state = [
      ...state,
      CartItem(
        product: product,
        quantity: 1,
        unitPrice: product.price ?? 0,
      ),
    ];
  }

  void updateQuantity(Product product, int quantity) {
    state = [
      for (final item in state)
        if (item.product.id == product.id)
          item.copyWith(quantity: quantity)
        else
          item
    ];
  }

  void updateUnitPrice(Product product, double price) {
    state = [
      for (final item in state)
        if (item.product.id == product.id)
          item.copyWith(unitPrice: price)
        else
          item
    ];
  }

  void remove(Product product) {
    state = state.where((item) => item.product.id != product.id).toList();
  }

  void clear() {
    state = const [];
  }

  double total() {
    return state.fold(0, (sum, item) => sum + item.unitPrice * item.quantity);
  }
}

final cartProvider = StateNotifierProvider<CartController, List<CartItem>>(
  (ref) => CartController(),
);
