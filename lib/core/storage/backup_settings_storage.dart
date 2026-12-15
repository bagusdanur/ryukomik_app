import 'package:shared_preferences/shared_preferences.dart';

class BackupSettingsStorage {
  static const String _autoBackupEnabledKey = 'auto_backup_enabled';
  static const String _lastAutoBackupAtKey = 'last_auto_backup_at';
  static const String _autoBackupIntervalHoursKey =
      'auto_backup_interval_hours';
  static const Duration defaultAutoBackupInterval = Duration(days: 7);
  static const List<Duration> autoBackupIntervals = [
    Duration(days: 7),
    Duration(days: 3),
    Duration(days: 1),
    Duration(hours: 6),
  ];

  const BackupSettingsStorage._();

  static Future<bool> getAutoBackupEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_autoBackupEnabledKey) ?? true;
  }

  static Future<void> setAutoBackupEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoBackupEnabledKey, value);
  }

  static Future<Duration> getAutoBackupInterval() async {
    final prefs = await SharedPreferences.getInstance();
    final hours = prefs.getInt(_autoBackupIntervalHoursKey);
    final interval = Duration(hours: hours ?? defaultAutoBackupInterval.inHours);
    if (_isAllowedInterval(interval)) return interval;
    return defaultAutoBackupInterval;
  }

  static Future<void> setAutoBackupInterval(Duration value) async {
    final prefs = await SharedPreferences.getInstance();
    final interval = _isAllowedInterval(value)
        ? value
        : defaultAutoBackupInterval;
    await prefs.setInt(_autoBackupIntervalHoursKey, interval.inHours);
  }

  static Future<DateTime?> getLastAutoBackupAt() async {
    final prefs = await SharedPreferences.getInstance();
    final rawValue = prefs.getString(_lastAutoBackupAtKey);
    if (rawValue == null || rawValue.isEmpty) return null;
    return DateTime.tryParse(rawValue);
  }

  static Future<void> setLastAutoBackupAt(DateTime value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastAutoBackupAtKey, value.toIso8601String());
  }

  static Future<bool> isAutoBackupDue({DateTime? now}) async {
    final lastBackupAt = await getLastAutoBackupAt();
    if (lastBackupAt == null) return true;

    final interval = await getAutoBackupInterval();
    final currentTime = now ?? DateTime.now();
    return currentTime.difference(lastBackupAt) >= interval;
  }

  static bool _isAllowedInterval(Duration value) {
    return autoBackupIntervals.any((interval) => interval == value);
  }
}
