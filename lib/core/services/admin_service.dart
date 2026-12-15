import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/admin_stats_model.dart';
import '../../models/admin_user_model.dart';
import '../../models/app_update_config_model.dart';

class AdminService {
  const AdminService();

  SupabaseClient get _client => Supabase.instance.client;

  Future<AdminStatsModel> getStats() async {
    final response = await _client.rpc<List<dynamic>>('admin_get_stats');
    if (response.isEmpty) return AdminStatsModel.empty();
    return AdminStatsModel.fromMap(response.first as Map<dynamic, dynamic>);
  }

  Future<AppUpdateConfigModel?> getAppConfig({
    String platform = 'android',
  }) async {
    final row = await _client
        .from('app_config')
        .select('minimum_version, latest_version, update_url, message')
        .eq('platform', platform)
        .maybeSingle();

    if (row == null) return null;
    return AppUpdateConfigModel.fromMap(row);
  }

  Future<AppUpdateConfigModel> updateAppConfig({
    String platform = 'android',
    required String minimumVersion,
    required String latestVersion,
    required String updateUrl,
    required String message,
  }) async {
    final response = await _client.rpc<List<dynamic>>(
      'admin_update_app_config',
      params: {
        'target_platform': platform,
        'new_minimum_version': minimumVersion.trim(),
        'new_latest_version': latestVersion.trim(),
        'new_update_url': updateUrl.trim(),
        'new_message': message.trim(),
      },
    );

    if (response.isEmpty) {
      throw const PostgrestException(
        message: 'Konfigurasi update gagal disimpan.',
      );
    }

    return AppUpdateConfigModel.fromMap(
      Map<String, dynamic>.from(response.first as Map),
    );
  }

  Future<List<AdminUserModel>> searchUsers(String query) async {
    final response = await _client.rpc<List<dynamic>>(
      'admin_search_profiles',
      params: {'search_query': query.trim()},
    );

    return response
        .map((item) => AdminUserModel.fromMap(item as Map<dynamic, dynamic>))
        .toList();
  }

  Future<AdminUserModel> activatePremium({
    required String userId,
    required int days,
    bool lifetime = false,
  }) async {
    final response = await _client.rpc<List<dynamic>>(
      'admin_set_user_premium',
      params: {
        'target_user_id': userId,
        'premium_days': days,
        'make_lifetime': lifetime,
      },
    );

    return _singleUser(response);
  }

  Future<AdminUserModel> revokePremium(String userId) async {
    final response = await _client.rpc<List<dynamic>>(
      'admin_revoke_user_premium',
      params: {'target_user_id': userId},
    );

    return _singleUser(response);
  }
}

AdminUserModel _singleUser(List<dynamic> response) {
  if (response.isEmpty) {
    throw const AuthException('User tidak ditemukan.');
  }

  return AdminUserModel.fromMap(response.first as Map<dynamic, dynamic>);
}
