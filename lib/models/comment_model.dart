class CommentModel {
  final String id;
  final String? parentId;
  final String userId;
  final String targetSlug;
  final String targetType;
  final String content;
  final String displayName;
  final String username;
  final String avatarUrl;
  final int authorLevel;
  final String authorRankTitle;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CommentModel({
    required this.id,
    required this.parentId,
    required this.userId,
    required this.targetSlug,
    required this.targetType,
    required this.content,
    required this.displayName,
    required this.username,
    required this.avatarUrl,
    required this.authorLevel,
    required this.authorRankTitle,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CommentModel.fromMap(Map<dynamic, dynamic> map) {
    return CommentModel(
      id: map['id']?.toString() ?? '',
      parentId: _nullableString(map['parent_id']),
      userId: map['user_id']?.toString() ?? '',
      targetSlug: map['target_slug']?.toString() ?? '',
      targetType: map['target_type']?.toString() ?? 'komik',
      content: map['content']?.toString() ?? '',
      displayName: map['author_display_name']?.toString() ?? '',
      username: map['author_username']?.toString() ?? '',
      avatarUrl: map['author_avatar_url']?.toString() ?? '',
      authorLevel: int.tryParse(map['author_level']?.toString() ?? '') ?? 1,
      authorRankTitle: map['author_rank_title']?.toString() ?? 'Reader',
      createdAt: _dateFromValue(map['created_at']),
      updatedAt: _dateFromValue(map['updated_at']),
    );
  }
}

String? _nullableString(Object? value) {
  final normalized = value?.toString().trim();
  if (normalized == null || normalized.isEmpty) return null;
  return normalized;
}

DateTime _dateFromValue(Object? value) {
  return DateTime.tryParse(value?.toString() ?? '')?.toLocal() ??
      DateTime.fromMillisecondsSinceEpoch(0);
}
