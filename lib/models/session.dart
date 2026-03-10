class UserSession {
  final int userId;
  final String role;
  final String name;
  final String shopName;

  UserSession({
    required this.userId,
    required this.role,
    required this.name,
    required this.shopName,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'role': role,
      'name': name,
      'shopName': shopName,
    };
  }

  factory UserSession.fromJson(Map<String, dynamic> json) {
    final rawRole =
        (json['role'] as String? ?? 'retailer').trim().toLowerCase();
    return UserSession(
      userId: json['userId'] as int,
      role: rawRole,
      name: json['name'] as String? ?? '',
      shopName: json['shopName'] as String? ?? '',
    );
  }
}
