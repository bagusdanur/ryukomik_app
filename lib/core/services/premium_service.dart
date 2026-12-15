import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_backend_config.dart';
import 'app_backend_service.dart';

class PremiumService {
  static const _api = AppBackendService();
  static String get _scope =>
      Supabase.instance.client.auth.currentUser?.id ?? 'guest';

  static Future<Map<String, dynamic>> status() =>
      _api.request('/premium', auth: true);
  static Future<bool> isPremium() async {
    if (!AppBackendConfig.enabled || _scope == 'guest') return false;
    try {
      return (await status())['active'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> packages() async =>
      List<Map<String, dynamic>>.from(
        (await _api.request('/premium/packages'))['data'] as List,
      );
  static Future<List<Map<String, dynamic>>> requests() async =>
      List<Map<String, dynamic>>.from(
        (await _api.request('/premium/requests', auth: true))['data'] as List,
      );
  static Future<void> submit(String packageId, String proof) async {
    final scope = _scope;
    final prefs = await SharedPreferences.getInstance();
    final key = 'premium_request_$scope';
    var id = prefs.getString(key);
    id ??= _randomUuid();
    await prefs.setString(key, id);
    await _api.request(
      '/premium/requests',
      auth: true,
      expectedUserId: scope,
      body: {'id': id, 'package_id': packageId, 'proof': proof},
    );
    await prefs.remove(key);
  }

  static Future<String> beginLink() async =>
      (await _api.request('/premium/link', auth: true, body: {}))['url']
          as String;
}

String _randomUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
