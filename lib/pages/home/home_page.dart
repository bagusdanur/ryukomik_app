import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/manga_source.dart';
import '../../core/constants/storage_boxes.dart';
import '../../core/services/api_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/storage/history_storage.dart';
import '../../core/storage/reading_progress_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_navbar.dart';
import '../../models/manga_model.dart';
import '../../models/reading_history_model.dart';
import '../notification/notification_page.dart';

import 'widgets/continue_reading_card.dart';
import 'widgets/manga_card.dart';
import 'widgets/section_title.dart';
import 'widgets/spotlight_banner.dart';

class HomePage extends StatefulWidget {
  final bool isActive;
  final ValueChanged<int>? onSelectTab;

  const HomePage({super.key, this.isActive = true, this.onSelectTab});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<MangaModel> terbaru = [];
  List<MangaModel> populerManga = [];
  List<MangaModel> populerManhwa = [];
  List<MangaModel> populerManhua = [];

  bool loading = true;
  String? errorMessage;
  int activeRequestId = 0;

  @override
  void initState() {
    super.initState();
    fetchData();
    NotificationService.instance.refreshUnreadCount();
  }

  Future<void> fetchData() async {
    final requestId = ++activeRequestId;
    const source = MangaSource.komiku;

    if (!loading || errorMessage != null) {
      setState(() {
        loading = true;
        errorMessage = null;
      });
    }

    try {
      final data = await ApiService.fetchHome(source: source);

      if (!mounted || requestId != activeRequestId) {
        return;
      }
      setState(() {
        terbaru = data['terbaru']!;
        populerManga = data['populerManga']!;
        populerManhwa = data['populerManhwa']!;
        populerManhua = data['populerManhua']!;
        loading = false;
        errorMessage = null;
      });
      _precacheHomeImages();
    } catch (_) {
      if (!mounted || requestId != activeRequestId) {
        return;
      }
      setState(() {
        errorMessage = AppStrings.loadComicsError;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: loading
          ? const AppLoading()
          : errorMessage != null
          ? AppEmptyState(
              title: errorMessage!,
              icon: Icons.cloud_off_outlined,
              onRetry: fetchData,
            )
          : terbaru.isEmpty &&
                populerManga.isEmpty &&
                populerManhwa.isEmpty &&
                populerManhua.isEmpty
          ? const AppEmptyState(
              title: AppStrings.emptyComics,
              icon: Icons.local_library_outlined,
            )
          : SafeArea(
              child: RefreshIndicator(
                color: AppColors.primary,
                backgroundColor: AppColors.surface,
                onRefresh: fetchData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ValueListenableBuilder<int>(
                        valueListenable:
                            NotificationService.instance.unreadCountNotifier,
                        builder: (context, unreadCount, _) {
                          return AppNavbar(
                            onSearch: _openTerbaru,
                            hasNotificationBadge: unreadCount > 0,
                            onNotifications: _openNotifications,
                            onAccount: _openProfile,
                          );
                        },
                      ),

                      SpotlightBanner(
                        items: terbaru,
                        autoPlay: widget.isActive,
                      ),

                      const SizedBox(height: AppSizes.paddingL + 2),

                      ValueListenableBuilder(
                        valueListenable: Hive.box(
                          StorageBoxes.readingHistory,
                        ).listenable(),
                        builder: (context, box, _) {
                          final history = _latestHistoryPerManga(
                            HistoryStorage.getAll(),
                          );
                          if (history.isEmpty) {
                            return const SizedBox.shrink();
                          }

                          return ValueListenableBuilder(
                            valueListenable: Hive.box(
                              StorageBoxes.readingProgress,
                            ).listenable(),
                            builder: (context, progressBox, _) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SectionTitle(
                                    title: 'Lanjut Baca',
                                    onTap: _openLibraryHistory,
                                  ),
                                  SizedBox(
                                    height: 246,
                                    child: ListView.separated(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSizes.paddingXL - 4,
                                      ),
                                      scrollDirection: Axis.horizontal,
                                      itemCount: history.length > 10
                                          ? 10
                                          : history.length,
                                      separatorBuilder: (context, index) {
                                        return const SizedBox(
                                          width: AppSizes.paddingM,
                                        );
                                      },
                                      itemBuilder: (context, index) {
                                        final item = history[index];
                                        final rawProgress =
                                            ReadingProgressStorage.get(
                                              item.chapterSlug,
                                              source: item.source,
                                            );
                                        final progress =
                                            rawProgress?.progress ?? 0.0;
                                        final finished =
                                            rawProgress?.finished == true;

                                        return ContinueReadingCard(
                                          item: item,
                                          progress: progress,
                                          finished: finished,
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: AppSizes.paddingXS),
                                ],
                              );
                            },
                          );
                        },
                      ),

                      _HomeRail(
                        title: "Update Terbaru",
                        items: terbaru,
                        onViewAll: _openTerbaru,
                      ),

                      _HomeRail(title: "Manga", items: populerManga),

                      _HomeRail(title: "Manhwa", items: populerManhwa),

                      _HomeRail(title: "Manhua", items: populerManhua),

                      const SizedBox(height: AppSizes.paddingL + 2),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  void _openTerbaru() {
    widget.onSelectTab?.call(1);
  }

  void _openLibraryHistory() {
    widget.onSelectTab?.call(3);
  }

  void _openProfile() {
    widget.onSelectTab?.call(4);
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationPage()),
    );
  }

  List<ReadingHistoryModel> _latestHistoryPerManga(
    List<ReadingHistoryModel> items,
  ) {
    final grouped = <String, ReadingHistoryModel>{};

    for (final item in items) {
      final key = item.mangaSlug.isNotEmpty ? item.mangaSlug : item.mangaTitle;
      final sourceKey = '${item.source.path}:$key';
      if (key.isEmpty || grouped.containsKey(sourceKey)) continue;
      grouped[sourceKey] = item;
    }

    return grouped.values.toList();
  }

  void _precacheHomeImages() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final urls = <String>{
        ...terbaru.take(3).map((item) => item.image),
        ...populerManga.take(1).map((item) => item.image),
        ...populerManhwa.take(1).map((item) => item.image),
      }.where((url) => url.trim().isNotEmpty).take(5);

      Future<void>.delayed(const Duration(milliseconds: 450), () {
        if (!mounted) return;
        for (final url in urls) {
          unawaited(
            precacheImage(
              CachedNetworkImageProvider(url),
              context,
            ).catchError((_) {}),
          );
        }
      });
    });
  }
}

class _HomeRail extends StatelessWidget {
  final String title;
  final List<MangaModel> items;
  final VoidCallback? onViewAll;

  const _HomeRail({required this.title, required this.items, this.onViewAll});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final spacing = AppSizes.paddingS + 2;
    final availableWidth =
        MediaQuery.sizeOf(context).width -
        (AppSizes.paddingL * 2) -
        (spacing * 2);
    final cardWidth = availableWidth / 2.65;
    final railHeight = cardWidth / 0.44;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title: title, onTap: onViewAll),
        SizedBox(
          height: railHeight,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingL),
            scrollDirection: Axis.horizontal,
            itemExtent: cardWidth + spacing,
            itemCount: items.length,
            itemBuilder: (context, index) {
              return MangaCard(manga: items[index], width: cardWidth);
            },
          ),
        ),
        const SizedBox(height: AppSizes.paddingS + 2),
      ],
    );
  }
}
