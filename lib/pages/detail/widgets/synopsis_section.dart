import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

class SynopsisSection extends StatefulWidget {
  final String synopsis;

  const SynopsisSection({super.key, required this.synopsis});

  @override
  State<SynopsisSection> createState() => _SynopsisSectionState();
}

class _SynopsisSectionState extends State<SynopsisSection> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.paddingXL - 4,
        vertical: AppSizes.paddingS + 2,
      ),

      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSizes.paddingL),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusL),
          border: Border.all(color: AppColors.border),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Synopsis',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: AppSizes.paddingS + 2),

            Text(
              widget.synopsis,

              maxLines: expanded ? null : 4,

              overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,

              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.55,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: AppSizes.paddingS + 2),

            GestureDetector(
              onTap: () {
                setState(() {
                  expanded = !expanded;
                });
              },

              child: Text(
                expanded ? "Show Less" : "Read More",

                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
