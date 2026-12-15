import 'package:shared_preferences/shared_preferences.dart';

import '../constants/manga_source.dart';

class SourceSettingsStorage {
  static const String _sourceKey = 'active_manga_source';
  static const String _hideAdultKey = 'hide_adult_sources';
  static const String _adultConfirmedKey = 'adult_source_confirmed';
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

  static Future<bool> getHideAdult() async {
    final prefs = await _prefs;
    return prefs.getBool(_hideAdultKey) ?? false;
  }

  static Future<void> setHideAdult(bool hide) async {
    final prefs = await _prefs;
    await prefs.setBool(_hideAdultKey, hide);
  }

  static Future<bool> isAdultConfirmed() async {
    final prefs = await _prefs;
    return prefs.getBool(_adultConfirmedKey) ?? false;
  }

  static Future<void> setAdultConfirmed(bool confirmed) async {
    final prefs = await _prefs;
    await prefs.setBool(_adultConfirmedKey, confirmed);
  }
}
