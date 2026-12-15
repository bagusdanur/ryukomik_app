import 'package:shared_preferences/shared_preferences.dart';

class ReaderSettings {
  final bool continuousMode;
  final bool highQuality;
  final double autoScrollSpeed;

  const ReaderSettings({
    required this.continuousMode,
    required this.highQuality,
    required this.autoScrollSpeed,
  });
}

class ReaderSettingsStorage {
  static const String _continuousModeKey = 'reader_continuous_mode';
  static const String _highQualityKey = 'reader_high_quality';
  static const String _autoScrollSpeedKey = 'reader_auto_scroll_speed';
  static final Future<SharedPreferences> _prefs =
      SharedPreferences.getInstance();

  static Future<ReaderSettings> getSettings() async {
    final prefs = await _prefs;

    return ReaderSettings(
      continuousMode: prefs.getBool(_continuousModeKey) ?? true,
      highQuality: prefs.getBool(_highQualityKey) ?? true,
      autoScrollSpeed: prefs.getDouble(_autoScrollSpeedKey) ?? 1.0,
    );
  }

  static Future<void> setContinuousMode(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_continuousModeKey, value);
  }

  static Future<void> setHighQuality(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_highQualityKey, value);
  }

  static Future<void> setAutoScrollSpeed(double value) async {
    final prefs = await _prefs;
    await prefs.setDouble(_autoScrollSpeedKey, value);
  }
}
