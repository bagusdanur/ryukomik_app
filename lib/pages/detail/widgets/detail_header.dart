import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../models/detail_model.dart';

class DetailHeader extends StatelessWidget {
  final DetailModel detail;
  final bool bookmarked;
  final VoidCallback? onBookmark;
  final VoidCallback? onComments;
  final int commentCount;
  final bool showTopActions;

  const DetailHeader({
    super.key,
    required this.detail,
    this.bookmarked = false,
    this.onBookmark,
    this.onComments,
    this.commentCount = 0,
    this.showTopActions = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 470,

      child: Stack(
        fit: StackFit.expand,

        children: [
          AppCachedImage(
            imageUrl: detail.thumbnail,
            fit: BoxFit.cover,
            memCacheWidth: 900,
          ),

          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.readerBlack.withValues(alpha: 0.38),
                  AppColors.background.withValues(alpha: 0.98),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  if (showTopActions)
                    Row(
                      children: [
                        circleButton(
                          Icons.arrow_back,
                          () => Navigator.pop(context),
                        ),
                        const Spacer(),
                        circleButton(
                          bookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          onBookmark,
                          active: bookmarked,
                        ),
                        const SizedBox(width: 12),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            circleButton(
                              Icons.chat_bubble_outline_rounded,
                              onComments,
                            ),
                            if (commentCount > 0)
                              Positioned(
                                right: -2,
                                top: -3,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 18,
                                    minHeight: 18,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: AppColors.background,
                                      width: 2,
                                    ),
                                  ),
                                  child: Text(
                                    commentCount > 99
                                        ? '99+'
                                        : '$commentCount',
                                    style: const TextStyle(
                                      color: AppColors.background,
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

                  const Spacer(),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      AppCachedImage(
                        imageUrl: detail.thumbnail,
                        width: 120,
                        height: 170,
                        fit: BoxFit.cover,
                        borderRadius: BorderRadius.circular(14),
                        memCacheWidth: 300,
                      ),

                      const SizedBox(width: 18),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text(
                              detail.title,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,

                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 22,

                                fontWeight: FontWeight.w800,
                                height: 1.16,
                              ),
                            ),

                            const SizedBox(height: 14),

                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                infoChip(detail.type),
                                infoChip(detail.status),
                                infoChip('${detail.chapters.length} Chapters'),
                              ],
                            ),

                            const SizedBox(height: 10),

                            Text(
                              detail.info,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget circleButton(
    IconData icon,
    VoidCallback? onTap, {
    bool active = false,
  }) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        width: 44,
        height: 44,

        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : AppColors.background,
          shape: BoxShape.circle,
        ),

        child: Icon(
          icon,
          size: 22,
          color: active ? AppColors.primary : AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget infoChip(String text) {
    if (text.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
