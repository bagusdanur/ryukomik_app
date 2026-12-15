class AdminUserModel {
  final String id;
  final String email;
  final String displayName;
  final String username;
  final String avatarUrl;
  final String role;
  final String premiumTier;
  final DateTime? premiumExpiresAt;
  final DateTime? updatedAt;

  const AdminUserModel({
    required this.id,
    required this.email,
    required this.displayName,
    required this.username,
    required this.avatarUrl,
    required this.role,
    required this.premiumTier,
    required this.premiumExpiresAt,
    required this.updatedAt,
  });

  bool get isPremium {
    if (premiumTier != 'premium') return false;
    final expiresAt = premiumExpiresAt;
    return expiresAt == null || expiresAt.isAfter(DateTime.now());
  }

  factory AdminUserModel.fromMap(Map<dynamic, dynamic> map) {
    return AdminUserModel(
      id: map['id']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      displayName: map['display_name']?.toString() ?? '',
      username: map['username']?.toString() ?? '',
      avatarUrl: map['avatar_url']?.toString() ?? '',
      role: map['role']?.toString() ?? 'user',
      premiumTier: map['premium_tier']?.toString() ?? 'free',
      premiumExpiresAt: _dateFromValue(map['premium_expires_at']),
      updatedAt: _dateFromValue(map['updated_at']),
    );
  }
}

DateTime? _dateFromValue(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
