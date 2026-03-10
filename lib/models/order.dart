class Order {
  final int id;
  final int retailerId;
  final String status;
  final double? totalAmount;
  final DateTime? createdAt;
  final DateTime? deliveryDate;
  final String? paymentMethod;
  final String? paymentStatus;

  Order({
    required this.id,
    required this.retailerId,
    required this.status,
    this.totalAmount,
    this.createdAt,
    this.deliveryDate,
    this.paymentMethod,
    this.paymentStatus,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final created = json['created_at'];
    final delivery = json['delivery_date'];
    final idRaw = json['id'];
    final retailerIdRaw = json['retailer_id'];
    final statusRaw = json['status'];
    final totalRaw = json['total_amount'];
    return Order(
      id: idRaw is int ? idRaw : int.tryParse(idRaw?.toString() ?? '') ?? 0,
      retailerId: retailerIdRaw is int
          ? retailerIdRaw
          : int.tryParse(retailerIdRaw?.toString() ?? '') ?? 0,
      status: statusRaw?.toString() ?? 'pending',
      totalAmount: totalRaw is num ? totalRaw.toDouble() : null,
      createdAt: created != null ? DateTime.tryParse(created as String) : null,
      deliveryDate:
          delivery != null ? DateTime.tryParse(delivery as String) : null,
      paymentMethod: json['payment_method'] as String?,
      paymentStatus: json['payment_status'] as String?,
    );
  }
}
