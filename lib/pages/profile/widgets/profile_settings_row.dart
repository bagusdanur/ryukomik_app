import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/premium_badge.dart';

class ProfileSettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;
  final bool vip;
  final VoidCallback? onTap;

  const ProfileSettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.value,
    this.vip = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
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
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.visible,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (vip) ...[
                    const SizedBox(width: AppSizes.paddingS),
                    const PremiumBadge(),
                  ],
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: AppSizes.paddingS),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.34,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 18,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
