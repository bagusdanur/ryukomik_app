import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

class ChapterBottombar extends StatelessWidget {
  final VoidCallback onSettings;
  final VoidCallback onPlay;
  final VoidCallback onMenu;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final bool autoScroll;
  final bool hasPrev;
  final bool hasNext;

  const ChapterBottombar({
    super.key,
    required this.onSettings,
    required this.onPlay,
    required this.onMenu,
    required this.onPrev,
    required this.onNext,
    required this.autoScroll,
    required this.hasPrev,
    required this.hasNext,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.radiusXL - 4),

      child: Container(
        height: 64,

        padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingM),

        decoration: BoxDecoration(
          color: AppColors.background.withValues(alpha: 0.95),

          borderRadius: BorderRadius.circular(AppSizes.radiusXL - 4),

          border: Border.all(color: AppColors.border),
        ),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,

          children: [
            actionIcon(
              icon: Icons.chevron_left_rounded,
              onTap: hasPrev ? onPrev : null,
              active: hasPrev,
            ),

            actionIcon(icon: Icons.tune_rounded, onTap: onSettings),

            actionIcon(
              icon: autoScroll
                  ? Icons.pause_circle_outline_rounded
                  : Icons.play_circle_outline_rounded,
              onTap: onPlay,
              selected: autoScroll,
            ),

            actionIcon(icon: Icons.list_alt_rounded, onTap: onMenu),

            actionIcon(
              icon: Icons.chevron_right_rounded,
              onTap: hasNext ? onNext : null,
              active: hasNext,
            ),
          ],
        ),
      ),
    );
  }

  Widget actionIcon({
    required IconData icon,
    VoidCallback? onTap,
    bool active = true,
    bool selected = false,
  }) {
    return GestureDetector(
      onTap: onTap,

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
        ),
        child: Icon(
          icon,
          size: 28,
          color: selected
              ? AppColors.primary
              : active
              ? AppColors.textPrimary
              : AppColors.textMuted,
        ),
      ),
    );
  }
}
