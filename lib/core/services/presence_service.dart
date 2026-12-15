import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PresenceService with WidgetsBindingObserver {
  PresenceService._();

  static final PresenceService instance = PresenceService._();

  final Duration heartbeatInterval = const Duration(seconds: 30);

  Timer? _timer;
  StreamSubscription<AuthState>? _authSubscription;
  String? _appVersion;
  bool _started = false;
  bool _observerAttached = false;

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    if (!_observerAttached) {
      WidgetsBinding.instance.addObserver(this);
      _observerAttached = true;
    }

    _authSubscription = _client.auth.onAuthStateChange.listen((event) {
      if (event.session == null) {
        _stopTimer();
        return;
      }
      _startTimer();
    });

    if (_client.auth.currentUser != null) {
      _startTimer();
    }
  }

  void stop() {
    _started = false;
    _stopTimer();
    _authSubscription?.cancel();
    _authSubscription = null;

    if (_observerAttached) {
      WidgetsBinding.instance.removeObserver(this);
      _observerAttached = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_started) return;

    if (state == AppLifecycleState.resumed) {
      _startTimer();
      return;
    }

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _stopTimer();
    }
  }

  void _startTimer() {
    _stopTimer();
    unawaited(_sendHeartbeat());
    _timer = Timer.periodic(heartbeatInterval, (_) {
      unawaited(_sendHeartbeat());
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _sendHeartbeat() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    try {
      final version = await _versionLabel();
      await _client.from('user_presence').upsert({
        'user_id': user.id,
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
        'app_version': version,
        'platform': _platformLabel(),
      }, onConflict: 'user_id');
    } catch (_) {
      // Presence is best-effort; app usage should never fail because of it.
    }
  }

  Future<String> _versionLabel() async {
    final cached = _appVersion;
    if (cached != null) return cached;

    final info = await PackageInfo.fromPlatform();
    final value = '${info.version}+${info.buildNumber}';
    _appVersion = value;
    return value;
  }

  String _platformLabel() {
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      TargetPlatform.fuchsia => 'fuchsia',
    };
  }
}
