import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/supabase_config.dart';
import 'core/constants/storage_boxes.dart';
import 'core/services/app_image_cache.dart';
import 'core/services/app_update_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_loading.dart';
import 'core/widgets/app_error_state.dart';
import 'models/app_update_config_model.dart';
import 'pages/auth/onboarding_login_page.dart';
import 'pages/main_navigation_page.dart';
import 'pages/update/force_update_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CachedNetworkImageProvider.defaultCacheManager = AppImageCache.coverManager;
  PaintingBinding.instance.imageCache.maximumSize = 220;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 120 << 20;
  final bootstrap = _bootstrapApp();
  runApp(MyApp(bootstrap: bootstrap, retryBootstrap: _bootstrapApp));
}

Future<void> _bootstrapApp() async {
  await Future.wait([
    Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    ),
    Hive.initFlutter(),
  ]);

  await Future.wait([
    Hive.openBox(StorageBoxes.readingHistory),
    Hive.openBox(StorageBoxes.bookmarks),
    Hive.openBox(StorageBoxes.readingProgress),
    Hive.openBox(StorageBoxes.apiCache),
  ]);
}

class MyApp extends StatefulWidget {
  final Future<void> bootstrap;
  final Future<void> Function()? retryBootstrap;
  final Future<AppUpdateStatus> Function()? checkForUpdate;
  final AppUpdateStatus? initialUpdateStatus;

  const MyApp({
    super.key,
    required this.bootstrap,
    this.initialUpdateStatus,
    this.retryBootstrap,
    this.checkForUpdate,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  AppUpdateStatus? updateStatus;
  bool updateCheckStarted = false;
  bool _checkingUpdate = false;
  late Future<void> bootstrap;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    bootstrap = widget.bootstrap;
    updateStatus = widget.initialUpdateStatus;
    updateCheckStarted = widget.initialUpdateStatus != null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        updateCheckStarted &&
        widget.initialUpdateStatus == null) {
      _runUpdateCheck();
    }
  }

  void _startUpdateCheck() {
    if (updateCheckStarted) return;
    updateCheckStarted = true;
    _runUpdateCheck();
  }

  void _runUpdateCheck() {
    if (_checkingUpdate) return;
    _checkingUpdate = true;

    unawaited(
      (widget.checkForUpdate ?? const AppUpdateService().checkForUpdate)()
          .then((status) {
            if (!mounted) return;
            setState(() {
              updateStatus = status;
            });
          })
          .catchError((Object error, StackTrace stack) {
            debugPrint('Update check failed: $error');
          })
          .whenComplete(() {
            _checkingUpdate = false;
          }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: FutureBuilder<void>(
        future: bootstrap,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.hasError) {
            return Scaffold(
              body: AppErrorState(
                title: 'Aplikasi gagal disiapkan.',
                message:
                    'Periksa koneksi dan ruang penyimpanan, lalu coba lagi.',
                onRetry: widget.retryBootstrap == null
                    ? null
                    : () {
                        setState(() {
                          bootstrap = Future<void>.sync(widget.retryBootstrap!);
                        });
                      },
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.done) {
            _startUpdateCheck();

            final status = updateStatus;
            if (status?.forceUpdate == true) {
              return ForceUpdatePage(status: status!);
            }

            return const _AuthGate();
          }
          return const Scaffold(
            body: AppLoading(message: 'Menyiapkan aplikasi...'),
          );
        },
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;

    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? auth.currentSession;
        final user = session?.user ?? auth.currentUser;

        if (user == null) {
          return const OnboardingLoginPage();
        }

        return const MainNavigationPage();
      },
    );
  }
}
