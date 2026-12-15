import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

class NoAdsBadge extends StatelessWidget {
  final double size;

  const NoAdsBadge({super.key, this.size = 190});

  @override
  Widget build(BuildContext context) {
    final cardSize = size * 0.81;
    final ringSize = size * 0.94;

    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: cardSize,
              height: cardSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                border: Border.all(color: AppColors.border, width: 2),
              ),
              child: Icon(
                Icons.cloud_sync_rounded,
                color: AppColors.textPrimary,
                size: size * 0.36,
              ),
            ),
            Transform.rotate(
              angle: -0.78,
              child: Container(
                width: size,
                height: size * 0.09,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Container(
              width: ringSize,
              height: ringSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusXL + 8),
                border: Border.all(
                  color: AppColors.primary,
                  width: size * 0.07,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
