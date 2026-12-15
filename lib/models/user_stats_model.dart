class UserStatsModel {
  final String userId;
  final int xp;
  final int totalChaptersRead;
  final int totalComments;
  final DateTime? updatedAt;

  const UserStatsModel({
    required this.userId,
    required this.xp,
    required this.totalChaptersRead,
    required this.totalComments,
    required this.updatedAt,
  });

  int get level => (xp ~/ 100) + 1;

  int get currentLevelXp => xp % 100;

  int get nextLevelXp => 100;

  String get rankTitle {
    if (level >= 20) return 'Veteran';
    if (level >= 10) return 'Hunter';
    if (level >= 5) return 'Regular';
    return 'Reader';
  }

  factory UserStatsModel.empty(String userId) {
    return UserStatsModel(
      userId: userId,
      xp: 0,
      totalChaptersRead: 0,
      totalComments: 0,
      updatedAt: null,
    );
  }

  factory UserStatsModel.fromMap(Map<dynamic, dynamic> map) {
    return UserStatsModel(
      userId: map['user_id']?.toString() ?? '',
      xp: int.tryParse(map['xp']?.toString() ?? '') ?? 0,
      totalChaptersRead:
          int.tryParse(map['total_chapters_read']?.toString() ?? '') ?? 0,
      totalComments: int.tryParse(map['total_comments']?.toString() ?? '') ?? 0,
      updatedAt: DateTime.tryParse(map['updated_at']?.toString() ?? ''),
    );
  }
}
