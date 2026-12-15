import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/admin_stats_model.dart';
import '../../models/admin_user_model.dart';

class AdminService {
  const AdminService();

  SupabaseClient get _client => Supabase.instance.client;

  Future<AdminStatsModel> getStats() async {
    final response = await _client.rpc<List<dynamic>>('admin_get_stats');
    if (response.isEmpty) return AdminStatsModel.empty();
    return AdminStatsModel.fromMap(response.first as Map<dynamic, dynamic>);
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
