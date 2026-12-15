import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/manga_source.dart';
import '../../../core/constants/storage_boxes.dart';
import '../../../core/storage/history_storage.dart';
import '../../../core/storage/reading_progress_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/detail_model.dart';
import '../../chapter/chapter_page.dart';

class ChapterList extends StatefulWidget {
  final List<ChapterModel> chapters;
  final String mangaTitle;
  final String mangaSlug;
  final MangaSource source;
  final String mangaThumbnail;

  const ChapterList({
    super.key,
    required this.chapters,
    required this.mangaTitle,
    required this.mangaSlug,
    this.source = MangaSource.defaultSource,
    required this.mangaThumbnail,
  });

  @override
  State<ChapterList> createState() => _ChapterListState();
}

class _ChapterListState extends State<ChapterList> {
  static const int _pageSize = 30;
  bool newestFirst = true;
  int visibleLimit = _pageSize;
  String query = '';
  Timer? _debounce;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _openChapter(ChapterModel chapter) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChapterPage(
          slug: chapter.slug,
          source: widget.source,
          mangaTitle: widget.mangaTitle,
          mangaSlug: widget.mangaSlug,
          mangaThumbnail: widget.mangaThumbnail,
          chapterTitle: chapter.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderedNewest = _chaptersNewestFirst(widget.chapters);
    final firstChapter = orderedNewest.isEmpty ? null : orderedNewest.last;
    final latestChapter = orderedNewest.isEmpty ? null : orderedNewest.first;

    final baseOrder = newestFirst
        ? orderedNewest
        : orderedNewest.reversed.toList(growable: false);
    final normalizedQuery = query.trim().toLowerCase();
    final displayChapters = normalizedQuery.isEmpty
        ? baseOrder
        : baseOrder
              .where(
                (chapter) =>
                    chapter.title.toLowerCase().contains(normalizedQuery),
              )
              .toList(growable: false);
    final shownChapters = displayChapters.length > visibleLimit
        ? displayChapters.take(visibleLimit).toList(growable: false)
        : displayChapters;
    final remaining = displayChapters.length - shownChapters.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        AppSizes.paddingS,
        AppSizes.pagePadding,
        0,
      ),
      child: ValueListenableBuilder(
        valueListenable: Hive.box(StorageBoxes.readingHistory).listenable(),
        builder: (context, historyBox, _) {
          final historyItems = HistoryStorage.getAll()
              .where((item) => item.source == widget.source)
              .toList(growable: false);
          final readSlugs = historyItems.map((e) => e.chapterSlug).toSet();
          final latestReadSlug = HistoryStorage.getLatestForManga(
            widget.slugOrFallback,
            source: widget.source,
          )?.chapterSlug;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 3.5,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'Daftar Chapter',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      '${displayChapters.length} Ch',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              if (widget.chapters.length >= 2 &&
                  firstChapter != null &&
                  latestChapter != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _QuickJumpChip(
                        icon: Icons.first_page_rounded,
                        label: 'Ch. Pertama',
                        subtitle: firstChapter.title,
                        onTap: () => _openChapter(firstChapter),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickJumpChip(
                        icon: Icons.last_page_rounded,
                        label: 'Ch. Terbaru',
                        subtitle: latestChapter.title,
                        accent: true,
                        onTap: () => _openChapter(latestChapter),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: AppSizes.paddingM),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onQueryChanged,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Cari nomor chapter...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textMuted,
                          size: 20,
                        ),
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    query = '';
                                    visibleLimit = _pageSize;
                                  });
                                },
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                ),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: AppColors.textMuted,
                                  size: 18,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() {
                        newestFirst = !newestFirst;
                      });
                    },
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppSizes.radiusM),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            newestFirst
                                ? Icons.south_rounded
                                : Icons.north_rounded,
                            color: AppColors.primary,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            newestFirst ? 'Baru' : 'Lama',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSizes.paddingM),

              if (shownChapters.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSizes.paddingL),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radiusL),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    widget.chapters.isEmpty
                        ? 'Chapter belum tersedia.'
                        : 'Chapter tidak ditemukan.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                )
              else ...[
                ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: shownChapters.length,
                  itemBuilder: (context, index) {
                    final chapter = shownChapters[index];
                    final isLatest = chapter.slug == latestReadSlug;
                    final isRead = readSlugs.contains(chapter.slug);
                    final progress = ReadingProgressStorage.get(
                      chapter.slug,
                      source: widget.source,
                    );
                    return _chapterTile(
                      chapter,
                      isLatest: isLatest,
                      isRead: isRead,
                      finished: progress?.finished == true,
                    );
                  },
                ),
                if (remaining > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              visibleLimit += _pageSize;
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusM,
                              ),
                            ),
                          ),
                          child: Text(
                            'Muat Lebih Banyak ($remaining lagi)',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _chapterTile(
    ChapterModel chapter, {
    required bool isLatest,
    required bool isRead,
    required bool finished,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openChapter(chapter),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isLatest ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
          border: Border.all(
            color: isLatest
                ? AppColors.primary.withValues(alpha: 0.6)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isLatest
                    ? AppColors.primary
                    : isRead
                    ? AppColors.surfaceAlt
                    : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppSizes.radiusS + 2),
              ),
              child: Icon(
                finished
                    ? Icons.check_rounded
                    : isLatest
                    ? Icons.play_arrow_rounded
                    : Icons.menu_book_rounded,
                color: isLatest
                    ? AppColors.textPrimary
                    : finished
                    ? AppColors.success
                    : isRead
                    ? AppColors.textMuted
                    : AppColors.primary,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          chapter.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isRead && !isLatest
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      if (isLatest) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusPill,
                            ),
                          ),
                          child: const Text(
                            'Terakhir',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    chapter.date,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: isLatest ? AppColors.primary : AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      if (query == value) return;
      setState(() {
        query = value;
        visibleLimit = _pageSize;
      });
    });
  }

  List<ChapterModel> _chaptersNewestFirst(List<ChapterModel> raw) {
    if (raw.length < 2) return raw;
    final firstNum = _extractChapterNum(raw.first.title);
    final lastNum = _extractChapterNum(raw.last.title);
    if (firstNum != null && lastNum != null && firstNum < lastNum) {
      return raw.reversed.toList(growable: false);
    }
    return raw;
  }

  double? _extractChapterNum(String title) {
    final match = RegExp(
      r'(?:chapter|chap|ch\.?)\s*([0-9]+(?:\.[0-9]+)?)',
      caseSensitive: false,
    ).firstMatch(title);
    if (match != null) return double.tryParse(match.group(1)!);
    final fallback = RegExp(r'([0-9]+(?:\.[0-9]+)?)').firstMatch(title);
    return fallback == null ? null : double.tryParse(fallback.group(1)!);
  }
}

extension on ChapterList {
  String get slugOrFallback => mangaSlug.isNotEmpty ? mangaSlug : mangaTitle;
}

class _QuickJumpChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final bool accent;
  final VoidCallback onTap;

  const _QuickJumpChip({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.accent = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: accent ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          border: Border.all(
            color: accent
                ? AppColors.primary.withValues(alpha: 0.45)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: accent ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: accent
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
