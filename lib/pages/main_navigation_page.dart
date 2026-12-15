import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/manga_source.dart';
import '../core/services/presence_service.dart';
import '../core/services/notification_service.dart';
import '../core/storage/source_settings_storage.dart';
import '../core/theme/app_colors.dart';
import 'home/home_page.dart';
import 'library/library_page.dart';
import 'profile/profile_page.dart';
import 'ranking/ranking_page.dart';
import 'terbaru/terbaru_page.dart';

class MainNavigationPage extends StatefulWidget {
  final int initialIndex;

  const MainNavigationPage({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage>
    with WidgetsBindingObserver {
  StreamSubscription<AuthState>? authSubscription;
  late int currentIndex;
  late final Set<int> loadedTabs;
  MangaSource activeSource = MangaSource.defaultSource;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((
      _,
    ) {
      unawaited(NotificationService.instance.refreshUnreadCount());
    });

    currentIndex = widget.initialIndex;
    loadedTabs = {currentIndex};
    _loadSourceSetting();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      PresenceService.instance.start();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    authSubscription?.cancel();
    PresenceService.instance.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(NotificationService.instance.refreshUnreadCount());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: List.generate(5, (index) {
          final active = currentIndex == index;
          final loaded = loadedTabs.contains(index);

          return Offstage(
            offstage: !active,
            child: TickerMode(
              enabled: active,
              child: RepaintBoundary(
                child: loaded ? _buildPage(index) : const SizedBox.shrink(),
              ),
            ),
          );
        }),
      ),

      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: currentIndex,
          animationDuration: const Duration(milliseconds: 180),
          onDestinationSelected: (index) {
            _selectTab(index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Jelajah',
            ),
            NavigationDestination(
              icon: Icon(Icons.military_tech_outlined),
              selectedIcon: Icon(Icons.military_tech_rounded),
              label: 'Peringkat',
            ),
            NavigationDestination(
              icon: Icon(Icons.local_library_outlined),
              selectedIcon: Icon(Icons.local_library_rounded),
              label: 'Pustaka',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }

  void _selectTab(int index) {
    if (index == currentIndex && loadedTabs.contains(index)) return;

    setState(() {
      currentIndex = index;
      loadedTabs.add(index);
    });
  }

  Widget _buildPage(int index) {
    return switch (index) {
      0 => HomePage(isActive: currentIndex == 0, onSelectTab: _selectTab),
      1 => TerbaruPage(onSelectTab: _selectTab, source: activeSource),
      2 => const RankingPage(),
      3 => const LibraryPage(),
      4 => ProfilePage(source: activeSource, onSourceChanged: _changeSource),
      _ => HomePage(isActive: currentIndex == 0, onSelectTab: _selectTab),
    };
  }

  void _changeSource(MangaSource source) {
    if (source == activeSource) return;

    setState(() {
      activeSource = source;
    });
    SourceSettingsStorage.setSource(source);
  }

  Future<void> _loadSourceSetting() async {
    final source = await SourceSettingsStorage.getSource();
    if (!mounted || source == activeSource) return;

    setState(() {
      activeSource = source;
    });
  }
}
