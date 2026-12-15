import 'package:shared_preferences/shared_preferences.dart';

import '../constants/manga_source.dart';

class SourceSettingsStorage {
  static const String _sourceKey = 'active_manga_source';
  static final Future<SharedPreferences> _prefs =
      SharedPreferences.getInstance();

  const SourceSettingsStorage._();

  static Future<MangaSource> getSource() async {
    final prefs = await _prefs;
    return MangaSource.fromValue(prefs.getString(_sourceKey));
  }

  static Future<void> setSource(MangaSource source) async {
    final prefs = await _prefs;
    await prefs.setString(_sourceKey, source.path);
  }
}
