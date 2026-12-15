import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/manga_source.dart';
import '../../core/services/api_service.dart';
import '../../core/services/comment_service.dart';
import '../../core/services/xp_service.dart';
import '../../core/storage/history_storage.dart';
import '../../core/storage/reading_progress_storage.dart';
import '../../core/storage/reader_settings_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../models/chapter_reader_model.dart';
import '../../models/reading_progress_model.dart';
import '../../models/reading_history_model.dart';

import 'widgets/chapter_image.dart';
import 'widgets/chapter_topbar.dart';
import 'widgets/chapter_bottombar.dart';
import 'widgets/reader_settings_sheet.dart';
import '../detail/widgets/comments_section.dart';

class ChapterPage extends StatefulWidget {
  final String slug;
  final MangaSource source;
  final String mangaTitle;
  final String mangaSlug;
  final String mangaThumbnail;
  final String chapterTitle;

  const ChapterPage({
    super.key,
    required this.slug,
    this.source = MangaSource.defaultSource,
    this.mangaTitle = '',
    this.mangaSlug = '',
    this.mangaThumbnail = '',
    this.chapterTitle = '',
  });

  @override
  State<ChapterPage> createState() => _ChapterPageState();
}

class _ChapterPageState extends State<ChapterPage> {
  final XpService xpService = const XpService();
  final CommentService commentService = const CommentService();
  ChapterReaderModel? chapter;

  bool loading = true;
  int commentCount = 0;
  String? errorMessage;

  bool showUI = true;
  bool autoScroll = false;
  bool highQuality = true;
  bool continuousMode = true;
  double autoScrollSpeed = 1.0;

  Timer? autoScrollTimer;
  Timer? progressSaveTimer;
  DateTime _lastProgressUiUpdate = DateTime.fromMillisecondsSinceEpoch(0);
  int _lastProgressPercent = -1;
  final ScrollController scrollController = ScrollController();
  final PageController pageController = PageController();
  int currentPage = 0;
  double readerProgress = 0;
  ReadingProgressModel? savedProgress;
  bool restoringProgress = false;
  final Set<String> _precachedChapterImages = <String>{};
  int _lastChapterPrecacheIndex = -1;
  static const String _doujindesuImageProxyBase =
      'https://cdn.kanimenia778.workers.dev/?url=';

  @override
  void initState() {
    super.initState();

    scrollController.addListener(updateScrollProgress);
    loadReaderSettings();
    fetchChapter();
  }

  Future<void> loadReaderSettings() async {
    final settings = await ReaderSettingsStorage.getSettings();
    if (!mounted) return;

    setState(() {
      continuousMode = settings.continuousMode;
      highQuality = settings.highQuality;
      autoScrollSpeed = settings.autoScrollSpeed;
    });
  }

  void updateScrollProgress() {
    if (!scrollController.hasClients) return;
    final maxExtent = scrollController.position.maxScrollExtent;
    final progress =
        (maxExtent <= 0 ? 0.0 : scrollController.offset / maxExtent).clamp(
          0.0,
          1.0,
        );
    final progressPercent = (progress * 100).round();
    final now = DateTime.now();
    final shouldRefreshUi =
        progressPercent != _lastProgressPercent &&
        now.difference(_lastProgressUiUpdate).inMilliseconds >= 80;

    if (shouldRefreshUi) {
      _lastProgressUiUpdate = now;
      _lastProgressPercent = progressPercent;
      setState(() {
        readerProgress = progress;
      });
    } else {
      readerProgress = progress;
    }
    if (chapter != null && chapter!.images.isNotEmpty) {
      final index = (progress * (chapter!.images.length - 1)).floor();
      _precacheChapterImagesFrom(index);
    }
    _scheduleProgressSave();
  }

  Future<void> fetchChapter() async {
    setState(() {
      loading = true;
    });

    try {
      final data = await ApiService.fetchChapter(
        widget.slug,
        source: widget.source,
      );

      if (!mounted) return;
      setState(() {
        chapter = data;
        errorMessage = null;
        loading = false;
        savedProgress = ReadingProgressStorage.get(
          widget.slug,
          source: widget.source,
        );
      });
      unawaited(_saveReadingHistory(data));
      unawaited(_awardReadXp());
      unawaited(_loadCommentCount());
      final progress = savedProgress;
      final startIndex = progress == null
          ? 0
          : progress.continuousMode
          ? (progress.progress * (data.images.length - 1)).floor()
          : progress.pageIndex;
      _precacheChapterImagesFrom(startIndex);
      _restoreProgress();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Chapter gagal dimuat.';
        loading = false;
      });
    }
  }

  void openSettings() {
    showModalBottomSheet(
      context: context,

      backgroundColor: Colors.transparent,
      isScrollControlled: true,

      builder: (_) => ReaderSettingsSheet(
        autoScrollSpeed: autoScrollSpeed,
        continuousMode: continuousMode,
        highQuality: highQuality,
        onSpeedChanged: (value) {
          setState(() {
            autoScrollSpeed = value;
          });
          ReaderSettingsStorage.setAutoScrollSpeed(value);
          if (autoScroll) {
            startAutoScroll();
          }
        },
        onModeChanged: (value) {
          setState(() {
            continuousMode = value;
            currentPage = 0;
            readerProgress = 0;
          });
          ReaderSettingsStorage.setContinuousMode(value);
          _lastChapterPrecacheIndex = -1;
          _precacheChapterImagesFrom(0);
          _scheduleProgressSave();
          stopAutoScroll();
        },
        onQualityChanged: (value) {
          setState(() {
            highQuality = value;
          });
          ReaderSettingsStorage.setHighQuality(value);
          _precachedChapterImages.clear();
          _lastChapterPrecacheIndex = -1;
          _precacheChapterImagesFrom(currentPage);
        },
      ),
    );
  }

  void toggleAutoScroll() {
    setState(() {
      autoScroll = !autoScroll;
    });

    if (autoScroll) {
      startAutoScroll();
    } else {
      autoScrollTimer?.cancel();
    }
  }

  void startAutoScroll() {
    autoScrollTimer?.cancel();

    if (continuousMode) {
      autoScrollTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
        if (!scrollController.hasClients) return;

        final nextOffset = scrollController.offset + (autoScrollSpeed * 1.8);
        if (nextOffset >= scrollController.position.maxScrollExtent) {
          stopAutoScroll();
          return;
        }

        scrollController.jumpTo(nextOffset);
      });
      return;
    }

    final interval = Duration(
      milliseconds: (2600 / autoScrollSpeed).round().clamp(850, 5200).toInt(),
    );

    autoScrollTimer = Timer.periodic(interval, (_) {
      if (!pageController.hasClients || chapter == null) return;
      final lastPage = chapter!.images.length - 1;
      if (currentPage >= lastPage) {
        stopAutoScroll();
        return;
      }

      pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  void stopAutoScroll() {
    autoScrollTimer?.cancel();
    if (!mounted) return;
    setState(() {
      autoScroll = false;
    });
  }

  void openPrevChapter() {
    if (chapter == null || chapter!.prev.isEmpty) {
      return;
    }

    Navigator.pushReplacement(
      context,

      MaterialPageRoute(
        builder: (_) => ChapterPage(
          slug: chapter!.prev,
          source: widget.source,
          mangaTitle: widget.mangaTitle,
          mangaSlug: widget.mangaSlug,
          mangaThumbnail: widget.mangaThumbnail,
        ),
      ),
    );
  }

  void openNextChapter() {
    if (chapter == null || chapter!.next.isEmpty) {
      return;
    }

    Navigator.pushReplacement(
      context,

      MaterialPageRoute(
        builder: (_) => ChapterPage(
          slug: chapter!.next,
          source: widget.source,
          mangaTitle: widget.mangaTitle,
          mangaSlug: widget.mangaSlug,
          mangaThumbnail: widget.mangaThumbnail,
        ),
      ),
    );
  }

  void handleReaderTap(TapUpDetails details) {
    final height = MediaQuery.of(context).size.height;
    final tapY = details.globalPosition.dy;

    if (tapY >= height * 0.75) {
      advanceReader();
      return;
    }

    setState(() {
      showUI = !showUI;
    });
  }

  void advanceReader() {
    if (chapter == null || chapter!.images.isEmpty) return;

    if (continuousMode) {
      if (!scrollController.hasClients) return;
      final viewport = scrollController.position.viewportDimension;
      final maxExtent = scrollController.position.maxScrollExtent;
      final nextOffset = (scrollController.offset + viewport * 0.42).clamp(
        0.0,
        maxExtent,
      );

      scrollController.animateTo(
        nextOffset,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
      return;
    }

    if (!pageController.hasClients) return;
    final lastPage = chapter!.images.length - 1;
    if (currentPage >= lastPage) return;

    pageController.nextPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  double get effectiveProgress {
    if (chapter == null || chapter!.images.isEmpty) return 0;
    if (continuousMode) return readerProgress;
    if (chapter!.images.length == 1) return 1;
    return currentPage / (chapter!.images.length - 1);
  }

  String get progressLabel {
    if (chapter == null || chapter!.images.isEmpty) return '';
    if (!continuousMode) return '${currentPage + 1}/${chapter!.images.length}';
    return '${(effectiveProgress * 100).round()}%';
  }

  Future<void> _saveReadingHistory(ChapterReaderModel data) async {
    await HistoryStorage.save(
      ReadingHistoryModel(
        mangaTitle: widget.mangaTitle,
        mangaSlug: widget.mangaSlug,
        source: widget.source,
        thumbnail: widget.mangaThumbnail,
        chapterTitle: data.title.isNotEmpty ? data.title : widget.chapterTitle,
        chapterSlug: widget.slug,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> _awardReadXp() async {
    try {
      await xpService.awardChapterRead(
        chapterSlug: widget.slug,
        mangaSlug: widget.mangaSlug,
      );
    } catch (_) {
      // XP is nice-to-have; reading should never fail because stats failed.
    }
  }

  Future<void> _loadCommentCount() async {
    try {
      final count = await commentService.countComments(
        targetSlug: widget.slug,
        targetType: 'chapter',
      );
      if (!mounted) return;
      setState(() {
        commentCount = count;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        commentCount = 0;
      });
    }
  }

  String _chapterImageUrl(String url) {
    final normalized = ApiEndpoints.normalizeImageUrl(url);
    if (normalized.isEmpty ||
        ApiEndpoints.isBackendUrl(normalized) ||
        widget.source != MangaSource.doujindesu) {
      return normalized;
    }

    if (normalized.startsWith(_doujindesuImageProxyBase)) {
      return normalized;
    }

    return '$_doujindesuImageProxyBase${Uri.encodeComponent(normalized)}';
  }

  void _showCommentsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final height = MediaQuery.sizeOf(context).height * 0.88;

        return Container(
          height: height,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusXL),
            ),
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                ),
              ),
              Expanded(
                child: CommentsSection(
                  targetSlug: widget.slug,
                  targetType: 'chapter',
                  onCommentCountChanged: (count) {
                    if (!mounted) return;
                    setState(() {
                      commentCount = count;
                    });
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _restoreProgress() {
    final progress = savedProgress;
    if (progress == null || chapter == null || chapter!.images.isEmpty) return;

    restoringProgress = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || chapter == null) return;

      if (continuousMode) {
        if (!scrollController.hasClients) {
          restoringProgress = false;
          return;
        }

        final maxExtent = scrollController.position.maxScrollExtent;
        if (maxExtent <= 0) {
          restoringProgress = false;
          return;
        }

        final offset = maxExtent * progress.progress.clamp(0.0, 1.0);
        scrollController.jumpTo(offset.clamp(0.0, maxExtent));
        setState(() {
          readerProgress = progress.progress.clamp(0.0, 1.0);
        });
        restoringProgress = false;
        return;
      }

      if (!pageController.hasClients) {
        restoringProgress = false;
        return;
      }

      final page = progress.pageIndex.clamp(0, chapter!.images.length - 1);
      pageController.jumpToPage(page);
      setState(() {
        currentPage = page;
        readerProgress = effectiveProgress;
      });
      restoringProgress = false;
    });
  }

  void _scheduleProgressSave() {
    if (restoringProgress || chapter == null) return;

    progressSaveTimer?.cancel();
    progressSaveTimer = Timer(const Duration(milliseconds: 500), _saveProgress);
  }

  Future<void> _saveProgress() async {
    if (chapter == null || chapter!.images.isEmpty) return;

    await ReadingProgressStorage.save(
      ReadingProgressModel(
        chapterSlug: widget.slug,
        source: widget.source,
        progress: effectiveProgress,
        pageIndex: currentPage,
        continuousMode: continuousMode,
        finished: effectiveProgress >= 0.95,
        updatedAt: DateTime.now(),
      ),
    );
  }

  void _precacheChapterImagesFrom(int index) {
    final data = chapter;
    if (!mounted || data == null || data.images.isEmpty) return;

    final start = index.clamp(0, data.images.length - 1).toInt();
    if (start == _lastChapterPrecacheIndex) return;
    _lastChapterPrecacheIndex = start;

    const preloadCount = 2;
    final end = (start + preloadCount).clamp(0, data.images.length);
    final urls = data.images
        .sublist(start, end)
        .where((url) => url.trim().isNotEmpty)
        .map(_chapterImageUrl)
        .where(_precachedChapterImages.add)
        .toList(growable: false);

    if (urls.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final url in urls) {
        final headers = ApiEndpoints.imageHeadersFor(url);
        unawaited(
          precacheImage(
            CachedNetworkImageProvider(
              url,
              maxWidth: highQuality ? null : 900,
              headers: headers.isEmpty ? null : headers,
            ),
            context,
          ).catchError((_) {}),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.readerBlack,

      body: loading
          ? const AppLoading()
          : errorMessage != null
          ? AppEmptyState(
              title: errorMessage!,
              icon: Icons.broken_image_outlined,
              onRetry: fetchChapter,
            )
          : Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: handleReaderTap,

                  child: continuousMode
                      ? ListView.builder(
                          controller: scrollController,
                          padding: EdgeInsets.zero,
                          cacheExtent: 350,

                          itemCount: chapter!.images.length,

                          itemBuilder: (context, index) {
                            return ChapterImage(
                              image: _chapterImageUrl(chapter!.images[index]),
                              highQuality: highQuality,
                              pageNumber: index + 1,
                            );
                          },
                        )
                      : PageView.builder(
                          controller: pageController,
                          scrollDirection: Axis.vertical,
                          onPageChanged: (index) {
                            setState(() {
                              currentPage = index;
                              readerProgress = effectiveProgress;
                            });
                            _precacheChapterImagesFrom(index);
                            _scheduleProgressSave();
                          },
                          itemCount: chapter!.images.length,
                          itemBuilder: (context, index) {
                            return InteractiveViewer(
                              minScale: 1,
                              maxScale: 3,
                              child: Center(
                                child: SingleChildScrollView(
                                  child: ChapterImage(
                                    image: _chapterImageUrl(
                                      chapter!.images[index],
                                    ),
                                    highQuality: highQuality,
                                    pageNumber: index + 1,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),

                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    ignoring: !showUI,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: showUI ? 1 : 0,
                      child: ChapterTopbar(
                        title: chapter!.title,
                        subtitle: widget.mangaTitle,
                        onComments: _showCommentsSheet,
                        commentCount: commentCount,
                      ),
                    ),
                  ),
                ),

                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    ignoring: !showUI,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: showUI ? 1 : 0,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              AppColors.readerBlack.withValues(alpha: 0.92),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSizes.pagePadding,
                              AppSizes.paddingM,
                              AppSizes.pagePadding,
                              AppSizes.paddingM,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ReaderProgress(
                                  value: effectiveProgress,
                                  label: progressLabel,
                                  modeLabel: continuousMode
                                      ? 'Scroll'
                                      : 'Halaman',
                                ),
                                const SizedBox(height: 10),
                                ChapterBottombar(
                                  onSettings: openSettings,
                                  autoScroll: autoScroll,
                                  hasPrev: chapter!.prev.isNotEmpty,
                                  hasNext: chapter!.next.isNotEmpty,
                                  onPrev: openPrevChapter,
                                  onNext: openNextChapter,
                                  onPlay: toggleAutoScroll,
                                  onMenu: () => Navigator.pop(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    _saveProgress();
    autoScrollTimer?.cancel();
    progressSaveTimer?.cancel();
    scrollController.removeListener(updateScrollProgress);
    scrollController.dispose();
    pageController.dispose();
    super.dispose();
  }
}

class _ReaderProgress extends StatelessWidget {
  final double value;
  final String label;
  final String modeLabel;

  const _ReaderProgress({
    required this.value,
    required this.label,
    required this.modeLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            ),
            child: Text(
              modeLabel,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              child: LinearProgressIndicator(
                value: value.clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: AppColors.surfaceElevated,
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
