import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/leaderboard_entry_model.dart';

class LeaderboardService {
  const LeaderboardService();

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<LeaderboardEntryModel>> getLeaderboard({int limit = 50}) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('User belum login.');
    }

    final rows = await _client.rpc(
      'get_leaderboard',
      params: {'limit_count': limit},
    );

    return (rows as List<dynamic>)
        .whereType<Map<dynamic, dynamic>>()
        .map(LeaderboardEntryModel.fromMap)
        .toList();
  }
}
