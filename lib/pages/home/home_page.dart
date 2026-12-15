import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/manga_source.dart';
import '../../core/constants/storage_boxes.dart';
import '../../core/services/api_service.dart';
import '../../core/services/demo_preview_data.dart';
import '../../core/services/notification_service.dart';
import '../../core/storage/history_storage.dart';
import '../../core/storage/reading_progress_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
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
  final MangaSource source;
  final ValueChanged<int>? onSelectTab;
  final VoidCallback? onOpenSourcePicker;

  const HomePage({
    super.key,
    this.isActive = true,
    this.source = MangaSource.defaultSource,
    this.onSelectTab,
    this.onOpenSourcePicker,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<MangaModel> terbaru = [];
  List<MangaModel> populerManga = [];
  List<MangaModel> populerManhwa = [];
  List<MangaModel> populerManhua = [];

  bool loading = true;
  bool usingPreview = false;
  String? errorMessage;
  int activeRequestId = 0;

  @override
  void initState() {
    super.initState();
    fetchData();
    NotificationService.instance.refreshUnreadCount();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source) {
      fetchData();
    }
  }

  Future<void> fetchData() async {
    final requestId = ++activeRequestId;
    final source = widget.source;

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
        usingPreview = false;
        errorMessage = null;
      });
      _precacheHomeImages();
    } catch (_) {
      if (!mounted || requestId != activeRequestId) {
        return;
      }
      final preview = DemoPreviewData.homeData(source: source);
      setState(() {
        terbaru = preview['terbaru']!;
        populerManga = preview['populerManga']!;
        populerManhwa = preview['populerManhwa']!;
        populerManhua = preview['populerManhua']!;
        usingPreview = true;
        errorMessage = null;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: loading
            ? const _HomeLoadingSkeleton()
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
            : RefreshIndicator(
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
                            activeSource: widget.source,
                            onOpenSourcePicker: widget.onOpenSourcePicker,
                            onSearch: _openTerbaru,
                            hasNotificationBadge: unreadCount > 0,
                            onNotifications: _openNotifications,
                            onAccount: _openProfile,
                          );
                        },
                      ),

                      if (usingPreview) _PreviewNoticeBar(onRetry: fetchData),

                      SpotlightBanner(
                        items: terbaru,
                        autoPlay: widget.isActive,
                      ),

                      const SizedBox(height: AppSizes.paddingM),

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
                                    actionLabel: 'Riwayat',
                                    onTap: _openLibraryHistory,
                                  ),
                                  SizedBox(
                                    height: 112,
                                    child: ListView.separated(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSizes.pagePadding,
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
                                  const SizedBox(height: AppSizes.paddingS),
                                ],
                              );
                            },
                          );
                        },
                      ),

                      _HomeRail(
                        title: 'Update Terbaru',
                        items: terbaru,
                        onViewAll: _openTerbaru,
                      ),

                      _HomeRail(title: 'Manga Populer', items: populerManga),

                      _HomeRail(title: 'Manhwa Populer', items: populerManhwa),

                      _HomeRail(title: 'Manhua Populer', items: populerManhua),

                      const SizedBox(height: AppSizes.paddingXL),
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
      }.where(
        (url) => url.trim().isNotEmpty && !DemoPreviewData.isPreviewImage(url),
      ).take(5);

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

class _PreviewNoticeBar extends StatelessWidget {
  final VoidCallback onRetry;

  const _PreviewNoticeBar({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        0,
        AppSizes.pagePadding,
        AppSizes.paddingM,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.visibility_outlined,
              color: AppColors.primary,
              size: 18,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Mode Preview aktif · Server sedang gangguan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onRetry,
              child: const Text(
                'Coba Lagi',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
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

    const spacing = AppSizes.paddingM;
    final availableWidth =
        MediaQuery.sizeOf(context).width -
        (AppSizes.pagePadding * 2) -
        (spacing * 2);
    final cardWidth = availableWidth / 2.65;
    final coverHeight = cardWidth / 0.68;
    final railHeight = coverHeight + 66;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title: title, onTap: onViewAll),
        SizedBox(
          height: railHeight,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.pagePadding,
            ),
            scrollDirection: Axis.horizontal,
            itemExtent: cardWidth + spacing,
            itemCount: items.length,
            itemBuilder: (context, index) {
              return MangaCard(manga: items[index], width: cardWidth);
            },
          ),
        ),
        const SizedBox(height: AppSizes.paddingS),
      ],
    );
  }
}

class _HomeLoadingSkeleton extends StatelessWidget {
  const _HomeLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surfaceElevated,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _box(width: 132, height: 38, radius: AppSizes.radiusM),
                const Spacer(),
                _box(width: 38, height: 38, radius: AppSizes.radiusM),
                const SizedBox(width: 8),
                _box(width: 38, height: 38, radius: AppSizes.radiusM),
                const SizedBox(width: 8),
                _box(width: 38, height: 38, radius: AppSizes.radiusM),
              ],
            ),
            const SizedBox(height: 16),
            _box(width: double.infinity, height: 316, radius: 20),
            const SizedBox(height: 24),
            _box(width: 140, height: 20, radius: 6),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _box(height: 185, radius: AppSizes.comicCardRadius)),
                const SizedBox(width: 12),
                Expanded(child: _box(height: 185, radius: AppSizes.comicCardRadius)),
                const SizedBox(width: 12),
                Expanded(child: _box(height: 185, radius: AppSizes.comicCardRadius)),
              ],
            ),
            const SizedBox(height: 24),
            _box(width: 120, height: 20, radius: 6),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _box(height: 185, radius: AppSizes.comicCardRadius)),
                const SizedBox(width: 12),
                Expanded(child: _box(height: 185, radius: AppSizes.comicCardRadius)),
                const SizedBox(width: 12),
                Expanded(child: _box(height: 185, radius: AppSizes.comicCardRadius)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _box({double? width, required double height, required double radius}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
