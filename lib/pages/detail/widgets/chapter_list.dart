import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/manga_source.dart';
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
  bool newestFirst = true;
  String query = '';
  Timer? _debounce;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = query.trim().toLowerCase();
    final filtered = normalizedQuery.isEmpty
        ? widget.chapters
        : widget.chapters
              .where(
                (chapter) =>
                    chapter.title.toLowerCase().contains(normalizedQuery),
              )
              .toList(growable: false);

    final displayChapters = newestFirst
        ? filtered.reversed.toList(growable: false)
        : filtered;
    final listHeight = math.min(displayChapters.length * 86.0, 460.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.paddingXL - 4,
        AppSizes.paddingS,
        AppSizes.paddingXL - 4,
        0,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Chapters",
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${displayChapters.length}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSizes.paddingM + 2),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: _onQueryChanged,
                  decoration: InputDecoration(
                    hintText: AppStrings.searchHint,
                    hintStyle: const TextStyle(color: AppColors.textMuted),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.textMuted,
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: AppSizes.paddingM + 2,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusM),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusM),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusM),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.paddingM),
              _squareAction(
                icon: newestFirst
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                onTap: () {
                  setState(() {
                    newestFirst = !newestFirst;
                  });
                },
              ),
            ],
          ),

          const SizedBox(height: AppSizes.paddingL + 2),

          if (displayChapters.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSizes.paddingL + 2),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSizes.radiusL - 2),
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
          else
            SizedBox(
              height: listHeight,
              child: ListView.builder(
                padding: EdgeInsets.zero,
                physics: const BouncingScrollPhysics(),
                itemExtent: 78,
                itemCount: displayChapters.length,
                itemBuilder: (context, index) {
                  final chapter = displayChapters[index];
                  return _chapterTile(chapter);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _chapterTile(ChapterModel chapter) {
    return GestureDetector(
      onTap: () {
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
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSizes.paddingS + 2),
        padding: const EdgeInsets.all(AppSizes.paddingM),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusL - 2),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppSizes.radiusM),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: AppColors.primary,
                size: 26,
              ),
            ),
            const SizedBox(width: AppSizes.paddingM + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chapter.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    chapter.date,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSizes.paddingS + 2),
            const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
          ],
        ),
      ),
    );
  }

  Widget _squareAction({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textSecondary),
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
      });
    });
  }
}
