import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/profile_model.dart';
import '../constants/app_backend_config.dart';
import 'premium_service.dart';

class ProfileService {
  const ProfileService();

  SupabaseClient get _client => Supabase.instance.client;

  Future<ProfileModel?> getCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    return getProfile(user.id);
  }

  Future<ProfileModel?> getProfile(String userId) async {
    final response = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (response == null) return null;
    final profile = ProfileModel.fromMap(response);
    if (AppBackendConfig.enabled && userId == _client.auth.currentUser?.id) {
      try {
        final status = await PremiumService.status();
        if (status['active'] == true) {
          final expires = DateTime.tryParse(
            status['expires_at']?.toString() ?? '',
          );
          if (profile.isPremium && profile.premiumExpiresAt == null) {
            return profile;
          }
          final existing = profile.isPremium ? profile.premiumExpiresAt : null;
          return profile.withPremium(
            existing != null && expires != null && existing.isAfter(expires)
                ? existing
                : expires,
          );
        }
      } catch (_) {
        /* Preserve existing premium when the new API is unavailable. */
      }
    }
    return profile;
  }

  Future<ProfileModel?> ensureCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final existing = await getProfile(user.id);
    if (existing != null) return existing;

    final fallback = ProfileModel.fromUser(user);
    final response = await _client
        .from('profiles')
        .upsert(fallback.toUpsertMap())
        .select()
        .maybeSingle();

    if (response == null) return fallback;
    return ProfileModel.fromMap(response);
  }

  Future<bool> isUsernameAvailable(String username) async {
    final value = username.trim();
    if (value.isEmpty) return true;

    final response = await _client.rpc<bool>(
      'is_username_available',
      params: {'check_username': value},
    );

    return response;
  }

  Future<ProfileModel> updateCurrentProfile({
    String? displayName,
    String? username,
    String? bio,
    String? avatarUrl,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('User belum login.');
    }

    final updates = <String, dynamic>{};

    if (displayName != null) updates['display_name'] = displayName.trim();
    if (username != null) {
      final value = username.trim().toLowerCase();
      updates['username'] = value.isEmpty ? null : value;
    }
    if (bio != null) updates['bio'] = bio.trim();
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl.trim();

    if (updates.isEmpty) {
      final profile = await ensureCurrentProfile();
      if (profile == null) {
        throw const AuthException('Profile tidak ditemukan.');
      }
      return profile;
    }

    final Map<String, dynamic>? response;
    try {
      response = await _client
          .from('profiles')
          .update(updates)
          .eq('id', user.id)
          .select()
          .maybeSingle();
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const AuthException('Username sudah dipakai.');
      }
      rethrow;
    }

    if (response == null) {
      final profile = await ensureCurrentProfile();
      if (profile == null) {
        throw const AuthException('Profile tidak ditemukan.');
      }
      return profile;
    }

    return ProfileModel.fromMap(response);
  }
}
