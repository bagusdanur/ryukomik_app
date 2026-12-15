class LeaderboardEntryModel {
  final int rank;
  final String userId;
  final String displayName;
  final String username;
  final String avatarUrl;
  final int xp;
  final int totalChaptersRead;
  final int totalComments;
  final DateTime? updatedAt;

  const LeaderboardEntryModel({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.username,
    required this.avatarUrl,
    required this.xp,
    required this.totalChaptersRead,
    required this.totalComments,
    required this.updatedAt,
  });

  int get level => (xp ~/ 100) + 1;

  String get rankTitle {
    if (level >= 20) return 'Veteran';
    if (level >= 10) return 'Hunter';
    if (level >= 5) return 'Regular';
    return 'Reader';
  }

  String get name {
    final value = displayName.trim();
    if (value.isNotEmpty) return value;
    if (username.trim().isNotEmpty) return username.trim();
    return 'Reader';
  }

  String get usernameLabel {
    final value = username.trim();
    if (value.isEmpty) return 'Lv $level $rankTitle';
    return '@$value';
  }

  factory LeaderboardEntryModel.fromMap(Map<dynamic, dynamic> map) {
    return LeaderboardEntryModel(
      rank: int.tryParse(map['rank']?.toString() ?? '') ?? 0,
      userId: map['user_id']?.toString() ?? '',
      displayName: map['display_name']?.toString() ?? '',
      username: map['username']?.toString() ?? '',
      avatarUrl: map['avatar_url']?.toString() ?? '',
      xp: int.tryParse(map['xp']?.toString() ?? '') ?? 0,
      totalChaptersRead:
          int.tryParse(map['total_chapters_read']?.toString() ?? '') ?? 0,
      totalComments: int.tryParse(map['total_comments']?.toString() ?? '') ?? 0,
      updatedAt: DateTime.tryParse(map['updated_at']?.toString() ?? ''),
    );
  }
}
