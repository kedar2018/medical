class OrderItem {
  final int id;
  final int orderId;
  final int productId;
  final int quantity;
  final double? unitPrice;

  OrderItem({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.quantity,
    this.unitPrice,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final qtyValue = json['quantity'] ?? json['qty'];
    final priceValue = json['unit_price'] ?? json['price'];
    return OrderItem(
      id: json['id'] as int,
      orderId: json['order_id'] as int,
      productId: json['product_id'] as int,
      quantity: (qtyValue as num?)?.toInt() ?? 0,
      unitPrice: (priceValue as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'order_id': orderId,
      'product_id': productId,
      'quantity': quantity,
      'unit_price': unitPrice,
    };
  }
}
