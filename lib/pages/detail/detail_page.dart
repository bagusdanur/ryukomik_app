import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/constants/manga_source.dart';
import '../../core/constants/storage_boxes.dart';
import '../../core/services/api_service.dart';
import '../../core/services/comment_service.dart';
import '../../core/storage/bookmark_storage.dart';
import '../../core/storage/history_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../models/bookmark_model.dart';
import '../../models/detail_model.dart';
import '../../models/reading_history_model.dart';

import 'widgets/detail_header.dart';
import 'widgets/genre_list.dart';
import 'widgets/synopsis_section.dart';
import 'widgets/chapter_list.dart';
import 'widgets/start_reading_button.dart';
import 'widgets/comments_section.dart';
import '../chapter/chapter_page.dart';

class DetailPage extends StatefulWidget {
  final String slug;
  final MangaSource source;

  const DetailPage({
    super.key,
    required this.slug,
    this.source = MangaSource.defaultSource,
  });

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final CommentService commentService = const CommentService();
  DetailModel? detail;

  bool loading = true;
  int commentCount = 0;
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    fetchData();
  }

  Future<void> fetchData() async {
    try {
      final data = await ApiService.fetchDetail(
        widget.slug,
        source: widget.source,
      );

      if (!mounted) return;
      setState(() {
        detail = data;
        loading = false;
      });
      _loadCommentCount();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Detail komik gagal dimuat.';
        loading = false;
      });
    }
  }

  Future<void> _loadCommentCount() async {
    try {
      final count = await commentService.countComments(
        targetSlug: widget.slug,
        targetType: 'komik',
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

  void _openChapter({
    required String chapterSlug,
    required String chapterTitle,
    MangaSource? source,
  }) {
    final current = detail;
    if (current == null || chapterSlug.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChapterPage(
          slug: chapterSlug,
          source: source ?? widget.source,
          mangaTitle: current.title,
          mangaSlug: widget.slug,
          mangaThumbnail: current.thumbnail,
          chapterTitle: chapterTitle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: loading
          ? const AppLoading(message: 'Memuat detail komik...')
          : errorMessage != null
          ? AppEmptyState(
              title: errorMessage!,
              icon: Icons.cloud_off_outlined,
              onRetry: fetchData,
            )
          : Stack(
              children: [
                CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ValueListenableBuilder(
                            valueListenable: Hive.box(
                              StorageBoxes.bookmarks,
                            ).listenable(),
                            builder: (context, box, _) {
                              final bookmarked = BookmarkStorage.contains(
                                widget.slug,
                                source: widget.source,
                              );

                              return DetailHeader(
                                detail: detail!,
                                bookmarked: bookmarked,
                                onBookmark: () => _toggleBookmark(detail!),
                                onComments: _showCommentsSheet,
                                commentCount: commentCount,
                                showTopActions: false,
                              );
                            },
                          ),

                          const SizedBox(height: 14),

                          ValueListenableBuilder(
                            valueListenable: Hive.box(
                              StorageBoxes.readingHistory,
                            ).listenable(),
                            builder: (context, historyBox, _) {
                              final lastRead = HistoryStorage.getLatestForManga(
                                widget.slug,
                                source: widget.source,
                              );

                              return ValueListenableBuilder(
                                valueListenable: Hive.box(
                                  StorageBoxes.bookmarks,
                                ).listenable(),
                                builder: (context, bookmarkBox, _) {
                                  final bookmarked = BookmarkStorage.contains(
                                    widget.slug,
                                    source: widget.source,
                                  );

                                  return _DetailQuickActionBar(
                                    detail: detail!,
                                    lastRead: lastRead,
                                    bookmarked: bookmarked,
                                    commentCount: commentCount,
                                    chapterLabelBuilder: _chapterLabel,
                                    onPrimaryTap: () {
                                      if (lastRead != null) {
                                        _openChapter(
                                          chapterSlug: lastRead.chapterSlug,
                                          chapterTitle: lastRead.chapterTitle,
                                          source: lastRead.source,
                                        );
                                        return;
                                      }
                                      final first = detail!.firstChapter;
                                      if (first != null) {
                                        _openChapter(
                                          chapterSlug: first.slug,
                                          chapterTitle: first.title,
                                        );
                                      }
                                    },
                                    onBookmarkTap: () =>
                                        _toggleBookmark(detail!),
                                    onCommentsTap: _showCommentsSheet,
                                  );
                                },
                              );
                            },
                          ),

                          const SizedBox(height: 16),

                          GenreList(genres: detail!.genres),

                          SynopsisSection(synopsis: detail!.synopsis),

                          ChapterList(
                            chapters: detail!.chapters,
                            mangaTitle: detail!.title,
                            mangaSlug: widget.slug,
                            source: widget.source,
                            mangaThumbnail: detail!.thumbnail,
                          ),

                          const SizedBox(height: 112),
                        ],
                      ),
                    ),
                  ],
                ),

                ValueListenableBuilder(
                  valueListenable: Hive.box(
                    StorageBoxes.bookmarks,
                  ).listenable(),
                  builder: (context, box, _) {
                    final bookmarked = BookmarkStorage.contains(
                      widget.slug,
                      source: widget.source,
                    );

                    return Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: _StickyTopActions(
                        bookmarked: bookmarked,
                        commentCount: commentCount,
                        onBack: () => Navigator.pop(context),
                        onBookmark: () => _toggleBookmark(detail!),
                        onComments: _showCommentsSheet,
                      ),
                    );
                  },
                ),

                ValueListenableBuilder(
                  valueListenable: Hive.box(
                    StorageBoxes.readingHistory,
                  ).listenable(),
                  builder: (context, box, _) {
                    final lastRead = HistoryStorage.getLatestForManga(
                      widget.slug,
                      source: widget.source,
                    );

                    if (lastRead == null) return const SizedBox.shrink();

                    return Positioned(
                      bottom: AppSizes.paddingL,
                      left: AppSizes.pagePadding,
                      right: AppSizes.pagePadding,
                      child: StartReadingButton(
                        title: 'Lanjut Baca',
                        chapter: _chapterLabel(lastRead.chapterTitle),
                        onTap: () => _openChapter(
                          chapterSlug: lastRead.chapterSlug,
                          chapterTitle: lastRead.chapterTitle,
                          source: lastRead.source,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }

  Future<void> _toggleBookmark(DetailModel item) async {
    await BookmarkStorage.toggle(
      BookmarkModel(
        title: item.title,
        slug: widget.slug,
        source: widget.source,
        thumbnail: item.thumbnail,
        type: item.type,
        status: item.status,
        chapterCount: item.chapters.length,
        updatedAt: DateTime.now(),
      ),
    );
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
                  targetType: 'komik',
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

  String _chapterLabel(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Chapter terakhir';

    final match = RegExp(
      r'(?:chapter|chap|ch\.?)\s*([0-9]+(?:\.[0-9]+)?)',
      caseSensitive: false,
    ).firstMatch(trimmed);

    if (match != null) {
      return 'Chapter ${match.group(1)}';
    }

    return trimmed.length > 16 ? trimmed.substring(0, 16).trim() : trimmed;
  }
}

class _DetailQuickActionBar extends StatelessWidget {
  final DetailModel detail;
  final ReadingHistoryModel? lastRead;
  final bool bookmarked;
  final int commentCount;
  final String Function(String) chapterLabelBuilder;
  final VoidCallback onPrimaryTap;
  final VoidCallback onBookmarkTap;
  final VoidCallback onCommentsTap;

  const _DetailQuickActionBar({
    required this.detail,
    required this.lastRead,
    required this.bookmarked,
    required this.commentCount,
    required this.chapterLabelBuilder,
    required this.onPrimaryTap,
    required this.onBookmarkTap,
    required this.onCommentsTap,
  });

  @override
  Widget build(BuildContext context) {
    final firstChapter = detail.firstChapter;
    final hasChapters = firstChapter != null;
    final hasHistory = lastRead != null;
    final buttonTitle = hasHistory ? 'Lanjut Baca' : 'Mulai Baca';
    final buttonSub = hasHistory
        ? chapterLabelBuilder(lastRead!.chapterTitle)
        : hasChapters
        ? chapterLabelBuilder(firstChapter.title)
        : 'Belum ada chapter';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: hasChapters || hasHistory ? onPrimaryTap : null,
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: hasChapters || hasHistory
                      ? const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryDark],
                        )
                      : null,
                  color: hasChapters || hasHistory ? null : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
                  boxShadow: hasChapters || hasHistory
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.textPrimary.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            buttonTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            buttonSub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textPrimary.withValues(
                                alpha: 0.82,
                              ),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _ActionPillButton(
            icon: bookmarked
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            label: bookmarked ? 'Tersimpan' : 'Simpan',
            active: bookmarked,
            onTap: onBookmarkTap,
          ),
          const SizedBox(width: 8),
          _ActionPillButton(
            icon: Icons.chat_bubble_outline_rounded,
            label: commentCount > 0 ? '$commentCount' : 'Komen',
            onTap: onCommentsTap,
          ),
        ],
      ),
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ActionPillButton({
    required this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
          border: Border.all(
            color: active
                ? AppColors.primary.withValues(alpha: 0.65)
                : AppColors.border,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? AppColors.primary : AppColors.textPrimary,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: active ? AppColors.primary : AppColors.textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StickyTopActions extends StatelessWidget {
  final bool bookmarked;
  final int commentCount;
  final VoidCallback onBack;
  final VoidCallback onBookmark;
  final VoidCallback onComments;

  const _StickyTopActions({
    required this.bookmarked,
    required this.commentCount,
    required this.onBack,
    required this.onBookmark,
    required this.onComments,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.pagePadding,
          AppSizes.paddingM,
          AppSizes.pagePadding,
          0,
        ),
        child: Row(
          children: [
            _circleButton(Icons.arrow_back_rounded, onBack),
            const Spacer(),
            _circleButton(
              bookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              onBookmark,
              active: bookmarked,
            ),
            const SizedBox(width: 10),
            Stack(
              clipBehavior: Clip.none,
              children: [
                _circleButton(Icons.chat_bubble_outline_rounded, onComments),
                if (commentCount > 0)
                  Positioned(
                    right: -2,
                    top: -3,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusPill,
                        ),
                        border: Border.all(
                          color: AppColors.background,
                          width: 1.8,
                        ),
                      ),
                      child: Text(
                        commentCount > 99 ? '99+' : '$commentCount',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleButton(
    IconData icon,
    VoidCallback onTap, {
    bool active = false,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: active
              ? AppColors.primarySoft.withValues(alpha: 0.94)
              : AppColors.readerBlack.withValues(alpha: 0.62),
          shape: BoxShape.circle,
          border: Border.all(
            color: active
                ? AppColors.primary.withValues(alpha: 0.65)
                : AppColors.textPrimary.withValues(alpha: 0.14),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.readerBlack.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: 20,
          color: active ? AppColors.primary : AppColors.textPrimary,
        ),
      ),
    );
  }
}
