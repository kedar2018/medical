class Product {
  final int id;
  final String name;
  final String? salt;
  final String? brand;
  final String? category;
  final bool? rxRequired;
  final double? price;

  Product({
    required this.id,
    required this.name,
    this.salt,
    this.brand,
    this.category,
    this.rxRequired,
    this.price,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final priceValue = json['price'] ?? json['unit_price'];
    return Product(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      salt: json['salt'] as String?,
      brand: json['brand'] as String?,
      category: json['category'] as String?,
      rxRequired: json['rx_required'] as bool?,
      price: priceValue is num ? priceValue.toDouble() : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'salt': salt,
      'brand': brand,
      'category': category,
      'rx_required': rxRequired,
      'price': price,
    };
  }
}
