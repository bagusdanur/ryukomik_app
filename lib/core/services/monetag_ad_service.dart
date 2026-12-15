import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'profile_service.dart';

class MonetagAdService {
  static final MonetagAdService instance = MonetagAdService._();

  static const int _chapterInterval = 3;
  static const int _detailInterval = 5;
  static const String _chapterCounterKey = 'monetag_chapter_open_count';
  static const String _detailCounterKey = 'monetag_detail_open_count';
  static final Uri _directLink = Uri.parse('https://omg10.com/4/10352759');

  MonetagAdService._();

  Future<void> recordChapterOpened() async {
    await _recordOpened(_chapterCounterKey, _chapterInterval);
  }

  Future<void> recordDetailOpened() async {
    await _recordOpened(_detailCounterKey, _detailInterval);
  }

  Future<void> _recordOpened(String counterKey, int interval) async {
    try {
      if ((await const ProfileService().getCurrentProfile())?.isPremium == true) return;
    } catch (_) { /* Reading remains available when profile lookup fails. */ }
    final prefs = await SharedPreferences.getInstance();
    final nextCount = (prefs.getInt(counterKey) ?? 0) + 1;
    await prefs.setInt(counterKey, nextCount);

    if (nextCount % interval != 0) return;

    try {
      await launchUrl(_directLink, mode: LaunchMode.externalApplication);
    } catch (error) {
      debugPrint('Error opening Monetag direct link: $error');
    }
  }
}
