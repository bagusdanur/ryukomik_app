import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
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
    final listHeight = math.min(displayChapters.length * 72.0, 480.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        AppSizes.paddingS,
        AppSizes.pagePadding,
        0,
      ),
      child: Column(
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                  decoration: const InputDecoration(
                    hintText: 'Cari nomor chapter...',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.paddingS + 2),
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

          const SizedBox(height: AppSizes.paddingM + 2),

          if (displayChapters.isEmpty)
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
          else
            SizedBox(
              height: listHeight,
              child: ListView.builder(
                padding: EdgeInsets.zero,
                physics: const BouncingScrollPhysics(),
                itemExtent: 70,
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
        margin: const EdgeInsets.only(bottom: AppSizes.paddingS),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppSizes.radiusM - 2),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chapter.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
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
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _squareAction({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 20),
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
