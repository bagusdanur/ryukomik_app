import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_sizes.dart';
import '../core/constants/manga_source.dart';
import '../core/services/presence_service.dart';
import '../core/services/notification_service.dart';
import '../core/storage/source_settings_storage.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/source_selector.dart';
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
      backgroundColor: AppColors.background,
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
      bottomNavigationBar: _RyukomikBottomBar(
        currentIndex: currentIndex,
        onSelect: _selectTab,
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
      0 => HomePage(
        isActive: currentIndex == 0,
        source: activeSource,
        onSelectTab: _selectTab,
        onOpenSourcePicker: _openSourcePicker,
      ),
      1 => TerbaruPage(
        onSelectTab: _selectTab,
        source: activeSource,
        onOpenSourcePicker: _openSourcePicker,
      ),
      2 => const RankingPage(),
      3 => const LibraryPage(),
      4 => ProfilePage(
        source: activeSource,
        onSourceChanged: _changeSource,
        onOpenSourcePicker: _openSourcePicker,
      ),
      _ => HomePage(
        isActive: currentIndex == 0,
        source: activeSource,
        onSelectTab: _selectTab,
        onOpenSourcePicker: _openSourcePicker,
      ),
    };
  }

  void _openSourcePicker() {
    showSourcePickerSheet(
      context,
      currentSource: activeSource,
      onSelected: _changeSource,
      onRequireLogin: () => _selectTab(4),
    );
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
    final hideAdult = await SourceSettingsStorage.getHideAdult();
    final resolved = hideAdult && source.isAdult
        ? MangaSource.defaultSource
        : source;
    if (!mounted || resolved == activeSource) return;

    setState(() {
      activeSource = resolved;
    });
  }
}

class _RyukomikBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const _RyukomikBottomBar({
    required this.currentIndex,
    required this.onSelect,
  });

  static const List<_BottomNavItem> _items = [
    _BottomNavItem(
      label: 'Beranda',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    _BottomNavItem(
      label: 'Jelajah',
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
    ),
    _BottomNavItem(
      label: 'Peringkat',
      icon: Icons.military_tech_outlined,
      activeIcon: Icons.military_tech_rounded,
    ),
    _BottomNavItem(
      label: 'Pustaka',
      icon: Icons.local_library_outlined,
      activeIcon: Icons.local_library_rounded,
    ),
    _BottomNavItem(
      label: 'Profil',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final active = index == currentIndex;

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: active ? 20 : 0,
                        height: 2,
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusPill,
                          ),
                        ),
                      ),
                      Icon(
                        active ? item.activeIcon : item.icon,
                        size: 22,
                        color: active ? AppColors.primary : AppColors.textMuted,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: active
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                          fontSize: 10.5,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _BottomNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}
