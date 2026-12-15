import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_backend_config.dart';
import '../../models/app_notification_model.dart';
import 'app_backend_service.dart';
import '../storage/bookmark_storage.dart';

class NotificationService {
  static final instance = NotificationService();
  final AppBackendService _api;
  final String Function()? accountScope;
  final bool? backendEnabled;
  final List<Map<String, dynamic>> Function()? subscriptions;
  final unreadCountNotifier = ValueNotifier<int>(0);
  String? nextCursor;
  String? readBefore;
  bool usingCache = false;
  String _lastScope = '';
  NotificationService({
    AppBackendService api = const AppBackendService(),
    this.accountScope,
    this.backendEnabled,
    this.subscriptions,
  }) : _api = api;
  bool get _enabled => backendEnabled ?? AppBackendConfig.enabled;
  String get _scope =>
      accountScope?.call() ??
      Supabase.instance.client.auth.currentUser?.id ??
      'guest';
  String _key(String kind, String scope) => 'notifications_${kind}_$scope';

  Future<List<AppNotificationModel>> getNotifications({String? before}) async {
    final scope = _scope;
    if (_lastScope != scope) {
      _lastScope = scope;
      unreadCountNotifier.value = 0;
      nextCursor = null;
      readBefore = null;
    }
    final prefs = await SharedPreferences.getInstance();
    try {
      if (!_enabled) {
        nextCursor = null;
        usingCache = false;
        return _legacyAnnouncements(prefs, scope);
      }
      if (scope != 'guest') {
        await _syncReads(prefs, scope);
        final items =
            subscriptions?.call() ??
            BookmarkStorage.getAll()
                .take(500)
                .map(
                  (b) => <String, dynamic>{
                    'source': b.source.path,
                    'slug': b.slug,
                  },
                )
                .toList();
        try {
          await _api.request(
            '/notifications/subscriptions',
            auth: true,
            expectedUserId: scope,
            body: {'data': items},
          );
        } catch (_) {
          /* Subscription sync is retried independently of the inbox. */
        }
      }
      final localReads = (prefs.getStringList(_key('reads', scope)) ?? [])
          .toSet();
      final result = await _api.request(
        '/notifications?limit=30${before == null ? '' : '&before=${Uri.encodeQueryComponent(before)}'}${scope == 'guest' ? '&read_ids=${Uri.encodeQueryComponent(jsonEncode(localReads.toList().reversed.take(100).toList()))}' : ''}',
        expectedUserId: scope,
      );
      if (_scope != scope) {
        throw const AppBackendException('Akun berubah. Muat ulang notifikasi.');
      }
      final rows = List<Map<String, dynamic>>.from(result['data'] as List);
      final items = rows.map((row) {
        final item = AppNotificationModel.fromMap(row);
        return item.copyWith(
          isRead: item.isRead || localReads.contains(item.id),
        );
      }).toList();
      nextCursor = result['next_cursor'] as String?;
      readBefore = result['read_before'] as String?;
      usingCache = false;
      final serverUnread = (result['unread'] as num?)?.toInt() ?? 0;
      unreadCountNotifier.value = serverUnread;
      if (before == null) {
        await prefs.setString(
          _key('cache', scope),
          jsonEncode(items.map((e) => e.toMap()).toList()),
        );
      } else {
        final cached = prefs.getString(_key('cache', scope));
        final previous = cached == null
            ? <dynamic>[]
            : jsonDecode(cached) as List;
        final ids = previous.map((e) => e['id']).toSet();
        await prefs.setString(
          _key('cache', scope),
          jsonEncode(
            [
              ...previous,
              ...items.where((e) => !ids.contains(e.id)).map((e) => e.toMap()),
            ].take(100).toList(),
          ),
        );
      }
      return items;
    } catch (_) {
      if (_scope != scope || before != null) rethrow;
      final cache = prefs.getString(_key('cache', scope));
      if (cache == null) rethrow;
      final localReads = (prefs.getStringList(_key('reads', scope)) ?? [])
          .toSet();
      final items = (jsonDecode(cache) as List).map((row) {
        final item = AppNotificationModel.fromMap(row as Map);
        return item.copyWith(
          isRead: item.isRead || localReads.contains(item.id),
        );
      }).toList();
      usingCache = true;
      nextCursor = null;
      unreadCountNotifier.value = items.where((e) => !e.isRead).length;
      return items;
    }
  }

  Future<List<AppNotificationModel>> _legacyAnnouncements(
    SharedPreferences prefs,
    String scope,
  ) async {
    final rows = await Supabase.instance.client
        .from('announcements')
        .select()
        .order('created_at', ascending: false)
        .limit(30)
        .timeout(const Duration(seconds: 10));
    final reads = (prefs.getStringList(_key('reads', scope)) ?? []).toSet();
    final items = rows
        .map(
          (row) => AppNotificationModel(
            id: 'announcement_${row['id']}',
            title: row['title']?.toString() ?? 'Pengumuman',
            message:
                row['message']?.toString() ?? row['content']?.toString() ?? '',
            type: NotificationType.announcement,
            createdAt:
                DateTime.tryParse(row['created_at']?.toString() ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
            isRead: reads.contains('announcement_${row['id']}'),
          ),
        )
        .toList();
    if (_scope != scope) throw const AppBackendException('Akun berubah.');
    unreadCountNotifier.value = items.where((e) => !e.isRead).length;
    await prefs.setString(
      _key('cache', scope),
      jsonEncode(items.map((e) => e.toMap()).toList()),
    );
    return items;
  }

  Future<void> _syncReads(SharedPreferences prefs, String scope) async {
    final pending = prefs.getStringList(_key('pending', scope)) ?? [];
    for (var i = 0; i < pending.length; i += 100) {
      if (_scope != scope) throw const AppBackendException('Akun berubah.');
      await _api.request(
        '/notifications/read',
        auth: true,
        expectedUserId: scope,
        body: {'ids': pending.skip(i).take(100).toList()},
      );
    }
    final cutoff = prefs.getString(_key('read_all', scope));
    if (cutoff != null) {
      await _api.request(
        '/notifications/read-all',
        auth: true,
        expectedUserId: scope,
        body: {'before': cutoff},
      );
    }
    final remaining = (prefs.getStringList(_key('pending', scope)) ?? [])
        .where((id) => !pending.contains(id))
        .toList();
    await prefs.setStringList(_key('pending', scope), remaining);
    if (prefs.getString(_key('read_all', scope)) == cutoff) {
      await prefs.remove(_key('read_all', scope));
    }
  }

  Future<void> markAsRead(String id) async => _mark([id]);
  Future<void> _mark(List<String> ids) async {
    final scope = _scope;
    final prefs = await SharedPreferences.getInstance();
    final reads = (prefs.getStringList(_key('reads', scope)) ?? []).toSet()
      ..addAll(ids);
    await prefs.setStringList(_key('reads', scope), reads.toList());
    if (scope != 'guest' && _enabled) {
      final pending =
          (prefs.getStringList(_key('pending', scope)) ?? []).toSet()
            ..addAll(ids);
      await prefs.setStringList(_key('pending', scope), pending.toList());
      try {
        await _syncReads(prefs, scope);
      } catch (_) {
        /* Retry at next refresh. */
      }
    }
  }

  Future<void> markAllAsRead() async {
    final scope = _scope;
    final prefs = await SharedPreferences.getInstance();
    final cache = prefs.getString(_key('cache', scope));
    final ids = cache == null
        ? <String>[]
        : (jsonDecode(cache) as List).map((e) => e['id'] as String).toList();
    if (scope != 'guest' && _enabled && readBefore != null) {
      await prefs.setString(_key('read_all', scope), readBefore!);
    }
    await _mark(ids);
    unreadCountNotifier.value = 0;
  }

  Future<void> refreshUnreadCount() async {
    try {
      await getNotifications();
    } catch (_) {
      /* NotificationPage exposes retry. */
    }
  }

  Future<void> clearReadNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key('reads', _scope));
    await refreshUnreadCount();
  }
}
