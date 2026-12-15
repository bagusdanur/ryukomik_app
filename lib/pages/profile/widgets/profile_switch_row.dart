import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/premium_badge.dart';

class ProfileSwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool locked;
  final ValueChanged<bool>? onChanged;

  const ProfileSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    this.locked = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.paddingXS,
        vertical: AppSizes.paddingS + 4,
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textPrimary, size: 24),
          const SizedBox(width: AppSizes.paddingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.visible,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (locked) ...[
                      const SizedBox(width: AppSizes.paddingS),
                      const PremiumBadge(),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (locked)
            InkWell(
              onTap: onChanged == null ? null : () => onChanged!(true),
              borderRadius: BorderRadius.circular(999),
              child: const PremiumPill(),
            )
          else
            Switch(
              value: value,
              activeThumbColor: AppColors.textPrimary,
              activeTrackColor: AppColors.primary,
              inactiveThumbColor: AppColors.textMuted,
              inactiveTrackColor: AppColors.surfaceAlt,
              onChanged: onChanged,
            ),
        ],
      ),
    );
  }
}
