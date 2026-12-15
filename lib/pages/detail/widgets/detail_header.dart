import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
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
      height: 365,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppCachedImage(
            imageUrl: detail.thumbnail,
            fit: BoxFit.cover,
            memCacheWidth: 900,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.32, 0.72, 1.0],
                colors: [
                  AppColors.readerBlack.withValues(alpha: 0.45),
                  AppColors.background.withValues(alpha: 0.56),
                  AppColors.background.withValues(alpha: 0.94),
                  AppColors.background,
                ],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding,
                AppSizes.paddingM,
                AppSizes.pagePadding,
                AppSizes.paddingS,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showTopActions)
                    Row(
                      children: [
                        circleButton(
                          Icons.arrow_back_rounded,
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
                        const SizedBox(width: 10),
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
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radiusPill,
                                    ),
                                    border: Border.all(
                                      color: AppColors.background,
                                      width: 1.8,
                                    ),
                                  ),
                                  child: Text(
                                    commentCount > 99
                                        ? '99+'
                                        : '$commentCount',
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
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            AppSizes.comicCardRadius,
                          ),
                          border: Border.all(
                            color: AppColors.textPrimary.withValues(
                              alpha: 0.14,
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.readerBlack.withValues(
                                alpha: 0.5,
                              ),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: AppCachedImage(
                          imageUrl: detail.thumbnail,
                          width: 118,
                          height: 170,
                          fit: BoxFit.cover,
                          borderRadius: BorderRadius.circular(
                            AppSizes.comicCardRadius,
                          ),
                          memCacheWidth: 320,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              detail.title,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                height: 1.18,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                infoChip(detail.type, accent: true),
                                infoChip(detail.status),
                                infoChip('${detail.chapters.length} Chapter'),
                              ],
                            ),
                            if (detail.info.trim().isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                detail.info,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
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
        ),
        child: Icon(
          icon,
          size: 20,
          color: active ? AppColors.primary : AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget infoChip(String text, {bool accent = false}) {
    if (text.trim().isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent ? AppColors.primarySoft : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(
          color: accent
              ? AppColors.primary.withValues(alpha: 0.55)
              : AppColors.border,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: accent ? AppColors.primary : AppColors.textPrimary,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
