import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

class GenreList extends StatelessWidget {
  final List<String> genres;

  const GenreList({super.key, required this.genres});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,

      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingXL - 4),

        scrollDirection: Axis.horizontal,

        itemCount: genres.length,

        itemBuilder: (context, index) {
          return Container(
            margin: const EdgeInsets.only(right: AppSizes.paddingS),

            padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingL),

            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,

              borderRadius: BorderRadius.circular(AppSizes.radiusM),

              border: Border.all(color: AppColors.border),
            ),

            child: Center(
              child: Text(
                genres[index],

                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
