import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileModel {
  final String id;
  final String email;
  final String displayName;
  final String username;
  final String avatarUrl;
  final String bio;
  final String role;
  final String premiumTier;
  final DateTime? premiumExpiresAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProfileModel({
    required this.id,
    required this.email,
    required this.displayName,
    required this.username,
    required this.avatarUrl,
    required this.bio,
    required this.role,
    required this.premiumTier,
    required this.premiumExpiresAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPremium {
    if (premiumTier != 'premium') return false;
    final expiresAt = premiumExpiresAt;
    return expiresAt == null || expiresAt.isAfter(DateTime.now());
  }

  ProfileModel withPremium(DateTime? expiresAt) => ProfileModel(
    id: id,
    email: email,
    displayName: displayName,
    username: username,
    avatarUrl: avatarUrl,
    bio: bio,
    role: role,
    premiumTier: 'premium',
    premiumExpiresAt: expiresAt,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      displayName: map['display_name']?.toString() ?? '',
      username: map['username']?.toString() ?? '',
      avatarUrl: map['avatar_url']?.toString() ?? '',
      bio: map['bio']?.toString() ?? '',
      role: map['role']?.toString() ?? 'user',
      premiumTier: map['premium_tier']?.toString() ?? 'free',
      premiumExpiresAt: _dateFromValue(map['premium_expires_at']),
      createdAt: _dateFromValue(map['created_at']),
      updatedAt: _dateFromValue(map['updated_at']),
    );
  }

  factory ProfileModel.fromUser(User user) {
    final metadata = user.userMetadata ?? {};
    final displayName =
        metadata['name'] ??
        metadata['full_name'] ??
        user.email?.split('@').first;
    final avatarUrl = metadata['avatar_url'] ?? metadata['picture'];

    return ProfileModel(
      id: user.id,
      email: user.email ?? '',
      displayName: displayName?.toString() ?? '',
      username: '',
      avatarUrl: avatarUrl?.toString() ?? '',
      bio: '',
      role: 'user',
      premiumTier: 'free',
      premiumExpiresAt: null,
      createdAt: DateTime.tryParse(user.createdAt),
      updatedAt: _dateFromValue(user.updatedAt),
    );
  }

  Map<String, dynamic> toUpsertMap() {
    return {
      'id': id,
      'email': email,
      'display_name': displayName,
      'avatar_url': avatarUrl,
    };
  }
}

DateTime? _dateFromValue(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
