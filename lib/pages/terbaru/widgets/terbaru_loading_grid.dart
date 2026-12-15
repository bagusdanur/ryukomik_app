import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

class TerbaruLoadingGrid extends StatelessWidget {
  const TerbaruLoadingGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingL),

      sliver: SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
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

                        borderRadius: BorderRadius.circular(
                          AppSizes.comicCardRadius,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: AppSizes.paddingS),

                Shimmer.fromColors(
                  baseColor: AppColors.surface,

                  highlightColor: AppColors.surfaceAlt,

                  child: Container(
                    height: 12,
                    width: double.infinity,

                    decoration: BoxDecoration(
                      color: AppColors.surface,

                      borderRadius: BorderRadius.circular(AppSizes.radiusS / 2),
                    ),
                  ),
                ),

                const SizedBox(height: AppSizes.paddingXS + 2),

                Shimmer.fromColors(
                  baseColor: AppColors.surface,

                  highlightColor: AppColors.surfaceAlt,

                  child: Container(
                    height: 10,
                    width: 60,

                    decoration: BoxDecoration(
                      color: AppColors.surface,

                      borderRadius: BorderRadius.circular(AppSizes.radiusS / 2),
                    ),
                  ),
                ),
              ],
            );
          },
          childCount: 12,
          addAutomaticKeepAlives: false,
        ),

        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,

          crossAxisSpacing: AppSizes.paddingS + 2,
          mainAxisSpacing: AppSizes.paddingM + 2,

          childAspectRatio: 0.56,
        ),
      ),
    );
  }
}
