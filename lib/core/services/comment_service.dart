import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/comment_model.dart';
import 'profile_service.dart';
import 'xp_service.dart';

class CommentService {
  const CommentService();

  static const String _commentColumns =
      'id,parent_id,user_id,target_slug,target_type,content,author_display_name,'
      'author_username,author_avatar_url,author_level,author_rank_title,'
      'created_at,updated_at';
  static const String _commentColumnsWithoutBadge =
      'id,parent_id,user_id,target_slug,target_type,content,author_display_name,'
      'author_username,author_avatar_url,created_at,updated_at';
  static const String _baseCommentColumns =
      'id,user_id,target_slug,target_type,content,author_display_name,author_username,'
      'author_avatar_url,created_at,updated_at';
  static const String _baseCommentColumnsWithBadge =
      'id,user_id,target_slug,target_type,content,author_display_name,author_username,'
      'author_avatar_url,author_level,author_rank_title,created_at,updated_at';

  SupabaseClient get _client => Supabase.instance.client;
  ProfileService get _profileService => const ProfileService();
  XpService get _xpService => const XpService();

  User? get currentUser => _client.auth.currentUser;

  Future<int> countComments({
    required String targetSlug,
    required String targetType,
  }) async {
    final rows = await _countCommentRows(
      targetSlug: targetSlug,
      targetType: targetType,
    );

    return rows.length;
  }

  Future<List<CommentModel>> fetchComments({
    required String targetSlug,
    required String targetType,
  }) async {
    final rows = await _fetchRows(
      targetSlug,
      targetType: targetType,
      includeReplies: true,
    );

    return rows
        .whereType<Map>()
        .map((row) => CommentModel.fromMap(row))
        .toList();
  }

  Future<List<dynamic>> _fetchRows(
    String targetSlug, {
    required String targetType,
    required bool includeReplies,
  }) async {
    try {
      var query = _client
          .from('comments')
          .select(includeReplies ? _commentColumns : _baseCommentColumns);

      query = query.eq('target_slug', targetSlug).eq('target_type', targetType);

      return await query.order('created_at', ascending: false).limit(100);
    } on PostgrestException catch (error) {
      if (includeReplies && _isMissingLevelBadgeError(error)) {
        var query = _client
            .from('comments')
            .select(_commentColumnsWithoutBadge);

        query = query.eq('target_slug', targetSlug).eq('target_type', targetType);

        return query.order('created_at', ascending: false).limit(100);
      }

      if (!includeReplies || !_isMissingParentIdError(error)) rethrow;

      return _fetchRows(
        targetSlug,
        targetType: targetType,
        includeReplies: false,
      );
    }
  }

  Future<CommentModel> addComment({
    required String targetSlug,
    required String targetType,
    required String content,
    String? parentId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Login dulu untuk menulis komentar.');
    }

    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      throw const AuthException('Komentar tidak boleh kosong.');
    }

    if (trimmed.length > 500) {
      throw const AuthException('Komentar maksimal 500 karakter.');
    }

    final profile = await _profileService.ensureCurrentProfile();
    final stats = await _xpService.getCurrentUserStats();
    final fallbackName = user.email?.split('@').first ?? 'User';

    final payload = <String, dynamic>{
      'user_id': user.id,
      'target_slug': targetSlug,
      'target_type': targetType,
      'content': trimmed,
      'author_display_name': profile?.displayName.trim().isNotEmpty == true
          ? profile!.displayName.trim()
          : fallbackName,
      'author_username': profile?.username.trim() ?? '',
      'author_avatar_url': profile?.avatarUrl.trim() ?? '',
      'author_level': stats?.level ?? 1,
      'author_rank_title': stats?.rankTitle ?? 'Reader',
    };

    if (parentId != null) {
      payload['parent_id'] = parentId;
    }

    final row = await _insertCommentRow(payload, parentId: parentId);

    try {
      await _xpService.awardComment(isReply: parentId != null);
    } catch (_) {
      // Comment should still succeed even if XP could not be awarded.
    }

    return CommentModel.fromMap(row);
  }

  Future<Map<dynamic, dynamic>> _insertCommentRow(
    Map<String, dynamic> payload, {
    required String? parentId,
  }) async {
    try {
      final selectColumns = parentId == null
          ? _baseCommentColumnsWithBadge
          : _commentColumns;

      return await _client
          .from('comments')
          .insert(payload)
          .select(selectColumns)
          .single();
    } on PostgrestException catch (error) {
      if (!_isMissingLevelBadgeError(error)) rethrow;

      final fallbackPayload = Map<String, dynamic>.from(payload)
        ..remove('author_level')
        ..remove('author_rank_title');

      return _client
          .from('comments')
          .insert(fallbackPayload)
          .select(
            parentId == null ? _baseCommentColumns : _commentColumnsWithoutBadge,
          )
          .single();
    }
  }

  Future<void> deleteComment(String id) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Login dulu untuk menghapus komentar.');
    }

    await _client.from('comments').delete().eq('id', id).eq('user_id', user.id);
  }

  Future<CommentModel> updateComment({
    required String id,
    required String content,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Login dulu untuk mengedit komentar.');
    }

    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      throw const AuthException('Komentar tidak boleh kosong.');
    }

    if (trimmed.length > 500) {
      throw const AuthException('Komentar maksimal 500 karakter.');
    }

    final row = await _updateCommentRow(id: id, content: trimmed);

    return CommentModel.fromMap(row);
  }

  Future<Map<dynamic, dynamic>> _updateCommentRow({
    required String id,
    required String content,
    bool includeReplies = true,
  }) async {
    try {
      return await _client
          .from('comments')
          .update({
            'content': content,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id)
          .eq('user_id', _client.auth.currentUser!.id)
          .select(includeReplies ? _commentColumns : _baseCommentColumns)
          .single();
    } on PostgrestException catch (error) {
      if (includeReplies && _isMissingLevelBadgeError(error)) {
        return _updateCommentRow(
          id: id,
          content: content,
          includeReplies: false,
        );
      }

      if (!includeReplies || !_isMissingParentIdError(error)) rethrow;

      return _updateCommentRow(
        id: id,
        content: content,
        includeReplies: false,
      );
    }
  }
}

Future<List<dynamic>> _countCommentRows({
  required String targetSlug,
  required String targetType,
}) async {
  return Supabase.instance.client
      .from('comments')
      .select('id')
      .eq('target_slug', targetSlug)
      .eq('target_type', targetType);
}

bool _isMissingParentIdError(PostgrestException error) {
  final message = error.message.toLowerCase();
  final details = error.details?.toString().toLowerCase() ?? '';
  return message.contains('parent_id') || details.contains('parent_id');
}

bool _isMissingLevelBadgeError(PostgrestException error) {
  final message = error.message.toLowerCase();
  final details = error.details?.toString().toLowerCase() ?? '';
  return message.contains('author_level') ||
      message.contains('author_rank_title') ||
      details.contains('author_level') ||
      details.contains('author_rank_title');
}
