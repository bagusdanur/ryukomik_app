import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../models/reading_history_model.dart';
import '../../chapter/chapter_page.dart';

class ContinueReadingCard extends StatelessWidget {
  final ReadingHistoryModel item;
  final double progress;
  final bool finished;

  const ContinueReadingCard({
    super.key,
    required this.item,
    this.progress = 0,
    this.finished = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openChapter(context),
      child: SizedBox(
        width: 188,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusL),
              child: SizedBox(
                width: 188,
                height: 158,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppCachedImage(
                      imageUrl: item.thumbnail,
                      fit: BoxFit.cover,
                      memCacheWidth: 420,
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.readerBlack.withValues(alpha: 0.82),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: AppSizes.paddingM,
                      right: AppSizes.paddingM,
                      bottom: AppSizes.paddingM,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            finished ? 'Selesai' : _chapterLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: AppSizes.paddingS),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: _progress,
                              minHeight: 4,
                              backgroundColor: AppColors.textPrimary.withValues(
                                alpha: 0.22,
                              ),
                              valueColor: const AlwaysStoppedAnimation(
                                AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSizes.paddingS),
                          const Text(
                            'Continue',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSizes.paddingM),
            SizedBox(
              height: 42,
              child: Text(
                item.mangaTitle.isEmpty ? 'Komik' : item.mangaTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  height: 1.24,
                ),
              ),
            ),
            const SizedBox(height: AppSizes.paddingXS),
            Text(
              _timeLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  double get _progress {
    if (progress <= 0) return 0.04;
    return progress.clamp(0.0, 1.0);
  }

  String get _chapterLabel {
    final value = item.chapterTitle.trim();
    if (value.isEmpty) return 'Chapter';

    final match = RegExp(
      r'(?:chapter|chap|ch\.?)\s*([0-9]+(?:\.[0-9]+)?)',
      caseSensitive: false,
    ).firstMatch(value);

    if (match != null) {
      return 'Chapter ${match.group(1)}';
    }

    return value.length > 16 ? value.substring(0, 16).trim() : value;
  }

  String get _timeLabel {
    final difference = DateTime.now().difference(item.updatedAt);

    if (difference.inMinutes < 1) return 'Baru saja';
    if (difference.inHours < 1) return '${difference.inMinutes} menit lalu';
    if (difference.inDays < 1) return '${difference.inHours} jam lalu';
    if (difference.inDays < 7) return '${difference.inDays} hari lalu';
    return '${difference.inDays ~/ 7} minggu lalu';
  }

  void _openChapter(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChapterPage(
          slug: item.chapterSlug,
          source: item.source,
          mangaTitle: item.mangaTitle,
          mangaSlug: item.mangaSlug,
          mangaThumbnail: item.thumbnail,
          chapterTitle: item.chapterTitle,
        ),
      ),
    );
  }
}
