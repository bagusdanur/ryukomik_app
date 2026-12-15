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
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(AppSizes.radiusXL - 2),
        border: Border.all(color: AppColors.borderStrong),
        boxShadow: [
          BoxShadow(
            color: AppColors.readerBlack.withValues(alpha: 0.6),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _actionButton(
              icon: Icons.chevron_left_rounded,
              label: 'Prev',
              onTap: hasPrev ? onPrev : null,
              active: hasPrev,
            ),
          ),
          Expanded(
            child: _actionButton(
              icon: Icons.tune_rounded,
              label: 'Setelan',
              onTap: onSettings,
            ),
          ),
          Expanded(
            child: _actionButton(
              icon: autoScroll
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              label: autoScroll ? 'Jeda' : 'Auto',
              onTap: onPlay,
              selected: autoScroll,
            ),
          ),
          Expanded(
            child: _actionButton(
              icon: Icons.format_list_bulleted_rounded,
              label: 'Chapter',
              onTap: onMenu,
            ),
          ),
          Expanded(
            child: _actionButton(
              icon: Icons.chevron_right_rounded,
              label: 'Next',
              onTap: hasNext ? onNext : null,
              active: hasNext,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    bool active = true,
    bool selected = false,
  }) {
    final color = selected
        ? AppColors.primary
        : active
        ? AppColors.textPrimary
        : AppColors.textMuted.withValues(alpha: 0.45);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusL),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.5)
                : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected
                    ? AppColors.textPrimary
                    : active
                    ? AppColors.textSecondary
                    : AppColors.textMuted.withValues(alpha: 0.45),
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
