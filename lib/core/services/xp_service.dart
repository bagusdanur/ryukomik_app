import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_stats_model.dart';

class XpService {
  const XpService();

  static const int chapterReadXp = 10;
  static const int commentXp = 5;
  static const int replyXp = 3;

  SupabaseClient get _client => Supabase.instance.client;

  Future<UserStatsModel?> getCurrentUserStats() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    return _ensureStats(user.id);
  }

  Future<UserStatsModel?> awardChapterRead({
    required String chapterSlug,
    required String mangaSlug,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null || chapterSlug.trim().isEmpty) return null;

    try {
      await _client.from('user_read_chapters').insert({
        'user_id': user.id,
        'chapter_slug': chapterSlug,
        'manga_slug': mangaSlug,
      });
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        return getCurrentUserStats();
      }
      rethrow;
    }

    return _addXp(
      user.id,
      xp: chapterReadXp,
      chapterDelta: 1,
      commentDelta: 0,
    );
  }

  Future<UserStatsModel?> awardComment({required bool isReply}) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    return _addXp(
      user.id,
      xp: isReply ? replyXp : commentXp,
      chapterDelta: 0,
      commentDelta: 1,
    );
  }

  Future<UserStatsModel> _ensureStats(String userId) async {
    final existing = await _client
        .from('user_stats')
        .select()
        .eq('user_id', userId)
        .maybeSingle();

    if (existing != null) return UserStatsModel.fromMap(existing);

    final row = await _client
        .from('user_stats')
        .insert({'user_id': userId})
        .select()
        .single();

    return UserStatsModel.fromMap(row);
  }

  Future<UserStatsModel> _addXp(
    String userId, {
    required int xp,
    required int chapterDelta,
    required int commentDelta,
  }) async {
    final current = await _ensureStats(userId);
    final row = await _client
        .from('user_stats')
        .update({
          'xp': current.xp + xp,
          'total_chapters_read': current.totalChaptersRead + chapterDelta,
          'total_comments': current.totalComments + commentDelta,
        })
        .eq('user_id', userId)
        .select()
        .single();

    return UserStatsModel.fromMap(row);
  }
}
