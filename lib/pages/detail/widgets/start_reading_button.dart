import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

class StartReadingButton extends StatelessWidget {
  final String chapter;
  final String title;
  final VoidCallback? onTap;

  const StartReadingButton({
    super.key,
    required this.chapter,
    this.title = 'Baca Terakhir',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 64,

        padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingL),

        decoration: BoxDecoration(
          color: onTap == null ? AppColors.surface : AppColors.primary,

          borderRadius: BorderRadius.circular(AppSizes.radiusL),
          border: Border.all(
            color: onTap == null ? AppColors.border : AppColors.primary,
          ),
        ),

        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,

              decoration: BoxDecoration(
                color: AppColors.textPrimary.withValues(
                  alpha: onTap == null ? 0.08 : 0.16,
                ),

                shape: BoxShape.circle,
              ),

              child: const Icon(
                Icons.play_arrow_rounded,

                color: AppColors.textPrimary,
                size: 26,
              ),
            ),

            const SizedBox(width: AppSizes.paddingM),

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    title,

                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,

                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    chapter,

                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      color: AppColors.textSecondary,

                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right_rounded,

              size: 28,
              color: AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}
