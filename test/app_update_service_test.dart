import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ryukomik_app/core/services/app_update_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const cacheKey = 'app_update_config_android';
  final config = {
    'minimum_version': '1.0.2',
    'latest_version': '1.0.2',
    'update_url': 'https://example.com/update',
    'message': 'Update dibutuhkan.',
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Ryukomik',
      packageName: 'app.ryukomik',
      version: '1.0.1',
      buildNumber: '2',
      buildSignature: '',
    );
  });

  SupabaseClient client(http.Client transport) => SupabaseClient(
    'https://example.supabase.co',
    'test-key',
    httpClient: transport,
  );

  test('offline check keeps the last known force update policy', () async {
    final transport = MockClient(
      (request) async => http.Response(
        jsonEncode([config]),
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      ),
    );
    final online = await AppUpdateService(
      client: client(transport),
    ).checkForUpdate();
    expect(online.forceUpdate, isTrue);
    expect(
      (await SharedPreferences.getInstance()).getString(cacheKey),
      isNotNull,
    );

    final offline = MockClient(
      (_) async => throw http.ClientException('Offline'),
    );
    final status = await AppUpdateService(
      client: client(offline),
    ).checkForUpdate();
    expect(status.forceUpdate, isTrue);
    expect(status.config?.minimumVersion, '1.0.2');
  });

  test('successful empty config clears an old cached policy', () async {
    SharedPreferences.setMockInitialValues({cacheKey: jsonEncode(config)});
    final transport = MockClient(
      (request) async => http.Response(
        '[]',
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      ),
    );
    final status = await AppUpdateService(
      client: client(transport),
    ).checkForUpdate();
    expect(status.forceUpdate, isFalse);
    expect((await SharedPreferences.getInstance()).getString(cacheKey), isNull);
  });

  test('offline first launch and broken cache do not crash', () async {
    SharedPreferences.setMockInitialValues({cacheKey: 'broken json'});
    final transport = MockClient(
      (_) async => throw http.ClientException('Offline'),
    );
    final status = await AppUpdateService(
      client: client(transport),
    ).checkForUpdate();
    expect(status.forceUpdate, isFalse);
    expect(status.currentVersion, '1.0.1');
  });
}
