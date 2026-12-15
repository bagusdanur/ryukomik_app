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
    final percent = (_progress * 100).round();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openChapter(context),
      child: Container(
        width: 262,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusL),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusM - 2),
              child: SizedBox(
                width: 68,
                height: 92,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppCachedImage(
                      imageUrl: item.thumbnail,
                      fit: BoxFit.cover,
                      memCacheWidth: 220,
                    ),
                    Positioned(
                      right: 5,
                      bottom: 5,
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.readerBlack.withValues(
                                alpha: 0.45,
                              ),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: AppColors.textPrimary,
                          size: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.mangaTitle.isEmpty ? 'Komik' : item.mangaTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_chapterLabel · $_timeLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            finished ? 'Selesai dibaca' : 'Lanjutkan',
                            style: TextStyle(
                              color: finished
                                  ? AppColors.success
                                  : AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            finished ? '100%' : '$percent%',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusPill,
                        ),
                        child: LinearProgressIndicator(
                          value: finished ? 1.0 : _progress,
                          minHeight: 4,
                          backgroundColor: AppColors.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation(
                            finished ? AppColors.success : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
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
