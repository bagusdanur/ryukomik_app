class AdminStatsModel {
  final int totalUsers;
  final int premiumUsers;
  final int lifetimePremiumUsers;
  final int expiringSoonUsers;
  final int adminUsers;
  final int activeRecentUsers;
  final int onlineUsers;

  const AdminStatsModel({
    required this.totalUsers,
    required this.premiumUsers,
    required this.lifetimePremiumUsers,
    required this.expiringSoonUsers,
    required this.adminUsers,
    required this.activeRecentUsers,
    required this.onlineUsers,
  });

  int get freeUsers => (totalUsers - premiumUsers).clamp(0, totalUsers);

  factory AdminStatsModel.empty() {
    return const AdminStatsModel(
      totalUsers: 0,
      premiumUsers: 0,
      lifetimePremiumUsers: 0,
      expiringSoonUsers: 0,
      adminUsers: 0,
      activeRecentUsers: 0,
      onlineUsers: 0,
    );
  }

  factory AdminStatsModel.fromMap(Map<dynamic, dynamic> map) {
    return AdminStatsModel(
      totalUsers: _intFromValue(map['total_users']),
      premiumUsers: _intFromValue(map['premium_users']),
      lifetimePremiumUsers: _intFromValue(map['lifetime_premium_users']),
      expiringSoonUsers: _intFromValue(map['expiring_soon_users']),
      adminUsers: _intFromValue(map['admin_users']),
      activeRecentUsers: _intFromValue(map['active_recent_users']),
      onlineUsers: _intFromValue(map['online_users']),
    );
  }
}

int _intFromValue(Object? value) {
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
