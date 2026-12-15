import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ryukomik_app/core/services/app_backend_service.dart';
import 'package:ryukomik_app/core/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Map<String, dynamic> item(String id) => {
    'id': id,
    'title': id,
    'message': 'Info',
    'type': 'system',
    'createdAt': '2026-10-01T00:00:00Z',
    'isRead': false,
  };
  AppBackendService api(http.Client transport) => AppBackendService(
    client: transport,
    baseUrl: 'https://example.com/api/app/v1',
    headerProvider: (_) async => {'Content-Type': 'application/json'},
  );
  http.Response json(Map<String, dynamic> data) =>
      http.Response(jsonEncode(data), 200);

  test(
    'notification cache and read state remain isolated by account',
    () async {
      var account = 'user-a';
      var offline = false;
      final transport = MockClient((r) async {
        if (offline) throw http.ClientException('Offline');
        if (r.method == 'POST') return json({'success': true});
        return json({
          'data': [item('private-$account')],
          'unread': 1,
          'next_cursor': null,
          'read_before': '2026-10-01T01:00:00Z',
        });
      });
      final service = NotificationService(
        api: api(transport),
        accountScope: () => account,
        backendEnabled: true,
        subscriptions: () => [],
      );
      expect((await service.getNotifications()).single.id, 'private-user-a');
      offline = true;
      await service.markAsRead('private-user-a');
      expect((await service.getNotifications()).single.isRead, isTrue);
      account = 'user-b';
      await expectLater(
        service.getNotifications(),
        throwsA(isA<http.ClientException>()),
      );
      expect(service.unreadCountNotifier.value, 0);
    },
  );

  test(
    'mark all uses server cutoff and refresh flushes offline reads',
    () async {
      var offline = false;
      final writes = <Map<String, dynamic>>[];
      final transport = MockClient((r) async {
        if (offline) throw http.ClientException('Offline');
        if (r.method == 'POST') {
          if (r.url.path.endsWith('/read-all')) {
            writes.add(jsonDecode(r.body) as Map<String, dynamic>);
          }
          return json({'success': true});
        }
        return json({
          'data': [item('one')],
          'unread': 1,
          'next_cursor': null,
          'read_before': '2026-10-01T01:00:00Z',
        });
      });
      final service = NotificationService(
        api: api(transport),
        accountScope: () => 'user-a',
        backendEnabled: true,
        subscriptions: () => [],
      );
      await service.getNotifications();
      offline = true;
      await service.markAllAsRead();
      expect(writes, isEmpty);
      offline = false;
      await service.getNotifications();
      expect(writes.single['before'], '2026-10-01T01:00:00Z');
      expect(
        (await SharedPreferences.getInstance()).getString(
          'notifications_read_all_user-a',
        ),
        isNull,
      );
    },
  );

  test('backend errors preserve their server message', () async {
    final transport = MockClient(
      (_) async => http.Response('{"error":"Akses admin diperlukan."}', 403),
    );
    await expectLater(
      api(transport).request('/admin/stats', auth: true),
      throwsA(
        isA<AppBackendException>().having((e) => e.status, 'status', 403),
      ),
    );
  });
}
