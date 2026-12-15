import 'dart:convert';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/app_update_config_model.dart';
import '../constants/app_backend_config.dart';
import 'app_backend_service.dart';

class AppUpdateService {
  static const _cacheKey = 'app_update_config_android';
  final SupabaseClient? client;
  const AppUpdateService({this.client});

  SupabaseClient get _client => client ?? Supabase.instance.client;

  Future<AppUpdateStatus> checkForUpdate() async {
    String currentVersion;
    try {
      currentVersion = (await PackageInfo.fromPlatform()).version;
    } catch (_) {
      return const AppUpdateStatus(
        currentVersion: 'Tidak diketahui',
        config: null,
        forceUpdate: false,
      );
    }

    Map<String, dynamic>? response;

    try {
      response = AppBackendConfig.enabled
          ? await const AppBackendService().request('/config')
          : await _client
                .from('app_config')
                .select('minimum_version, latest_version, update_url, message')
                .eq('platform', 'android')
                .maybeSingle()
                .timeout(const Duration(seconds: 10));

      // A successful response replaces (or clears) the last known policy.
      try {
        final prefs = await SharedPreferences.getInstance();
        if (response == null) {
          await prefs.remove(_cacheKey);
        } else {
          await prefs.setString(_cacheKey, jsonEncode(response));
        }
      } catch (_) {
        // Cache failures must not discard a valid server response.
      }
    } catch (_) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final cached = prefs.getString(_cacheKey);
        if (cached != null) {
          response = jsonDecode(cached) as Map<String, dynamic>;
        }
      } catch (_) {
        // First launch or an unreadable cache: preserve offline access.
      }
    }

    if (response == null) {
      return AppUpdateStatus(
        currentVersion: currentVersion,
        config: null,
        forceUpdate: false,
      );
    }

    final config = AppUpdateConfigModel.fromMap(response);
    final forceUpdate =
        _compareVersions(currentVersion, config.minimumVersion) < 0;

    return AppUpdateStatus(
      currentVersion: currentVersion,
      config: config,
      forceUpdate: forceUpdate,
    );
  }

  int _compareVersions(String current, String minimum) {
    final currentParts = _versionParts(current);
    final minimumParts = _versionParts(minimum);
    final length = currentParts.length > minimumParts.length
        ? currentParts.length
        : minimumParts.length;

    for (var index = 0; index < length; index++) {
      final currentValue = index < currentParts.length
          ? currentParts[index]
          : 0;
      final minimumValue = index < minimumParts.length
          ? minimumParts[index]
          : 0;

      if (currentValue != minimumValue) {
        return currentValue.compareTo(minimumValue);
      }
    }

    return 0;
  }

  List<int> _versionParts(String version) {
    final cleaned = version.split('+').first;
    return cleaned
        .split('.')
        .map((part) => int.tryParse(part.trim()) ?? 0)
        .toList(growable: false);
  }
}
