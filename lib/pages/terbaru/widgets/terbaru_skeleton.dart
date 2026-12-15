import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_colors.dart';

class TerbaruSkeleton extends StatelessWidget {
  const TerbaruSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),

      itemCount: 12,

      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,

        crossAxisSpacing: 10,
        mainAxisSpacing: 14,

        childAspectRatio: 0.56,
      ),

      itemBuilder: (context, index) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Expanded(
              child: Shimmer.fromColors(
                baseColor: AppColors.surface,

                highlightColor: AppColors.surfaceAlt,

                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            Shimmer.fromColors(
              baseColor: AppColors.surface,

              highlightColor: AppColors.surfaceAlt,

              child: Container(
                height: 12,
                width: double.infinity,

                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),

            const SizedBox(height: 6),

            Shimmer.fromColors(
              baseColor: AppColors.surface,

              highlightColor: AppColors.surfaceAlt,

              child: Container(
                height: 10,
                width: 60,

                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
