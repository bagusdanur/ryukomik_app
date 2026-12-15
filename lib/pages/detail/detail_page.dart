import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/constants/manga_source.dart';
import '../../core/constants/storage_boxes.dart';
import '../../core/services/api_service.dart';
import '../../core/services/comment_service.dart';
import '../../core/services/monetag_ad_service.dart';
import '../../core/storage/bookmark_storage.dart';
import '../../core/storage/history_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../models/bookmark_model.dart';
import '../../models/detail_model.dart';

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
  bool adDetailRecorded = false;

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
      if (!adDetailRecorded) {
        adDetailRecorded = true;
        unawaited(MonetagAdService.instance.recordDetailOpened());
      }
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
          : Stack(
              children: [
                CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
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

                          const SizedBox(height: 18),

                          GenreList(genres: detail!.genres),

                          SynopsisSection(synopsis: detail!.synopsis),

                          ChapterList(
                            chapters: detail!.chapters,
                            mangaTitle: detail!.title,
                            mangaSlug: widget.slug,
                            source: widget.source,
                            mangaThumbnail: detail!.thumbnail,
                          ),

                          const SizedBox(height: 120),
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
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChapterPage(
                                slug: lastRead.chapterSlug,
                                source: lastRead.source,
                                mangaTitle: detail!.title,
                                mangaSlug: widget.slug,
                                mangaThumbnail: detail!.thumbnail,
                                chapterTitle: lastRead.chapterTitle,
                              ),
                            ),
                          );
                        },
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
