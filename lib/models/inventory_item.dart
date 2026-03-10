import 'product.dart';

class InventoryItem {
  final int id;
  final int productId;
  final int quantity;
  final DateTime? expiryDate;
  final double? unitPrice;
  final Product? product;

  InventoryItem({
    required this.id,
    required this.productId,
    required this.quantity,
    this.expiryDate,
    this.unitPrice,
    this.product,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    final expiry = json['expiry_date'];
    return InventoryItem(
      id: json['id'] as int,
      productId: json['product_id'] as int,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      expiryDate: expiry != null ? DateTime.tryParse(expiry as String) : null,
      unitPrice: (json['unit_price'] as num?)?.toDouble(),
      product: json['products'] != null
          ? Product.fromJson(json['products'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'product_id': productId,
      'quantity': quantity,
      'expiry_date': expiryDate?.toIso8601String(),
      'unit_price': unitPrice,
    };
  }
}
