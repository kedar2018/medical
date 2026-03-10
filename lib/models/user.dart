class User {
  final int id;
  final String email;
  final String role;
  final bool approved;
  final String? name;
  final String? shopName;
  final String? passwordHash;

  User({
    required this.id,
    required this.email,
    required this.role,
    required this.approved,
    required this.name,
    required this.shopName,
    required this.passwordHash,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    final rawRole =
        (json['role'] as String? ?? 'retailer').trim().toLowerCase();
    return User(
      id: json['id'] as int,
      email: json['email'] as String? ?? '',
      role: rawRole,
      approved: json['approved'] as bool? ?? false,
      name: json['name'] as String?,
      shopName: json['shop_name'] as String?,
      passwordHash: json['password_hash'] as String?,
    );
  }
}
