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
        horizontal: AppSizes.paddingM + 2,
        vertical: AppSizes.paddingM,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(AppSizes.radiusS + 2),
            ),
            child: Icon(icon, color: AppColors.textPrimary, size: 19),
          ),
          const SizedBox(width: AppSizes.paddingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.paddingS),
          if (locked)
            InkWell(
              onTap: onChanged == null ? null : () => onChanged!(true),
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              child: const PremiumBadge(),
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
