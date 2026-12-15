import 'package:country_flags/country_flags.dart';
import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../theme/app_colors.dart';

class MangaOriginBadge extends StatelessWidget {
  final String origin;
  final String genre;
  final bool showBackground;

  const MangaOriginBadge({
    super.key,
    required this.origin,
    required this.genre,
    this.showBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    final countryCode = _resolveCountryCode();
    if (countryCode.isEmpty) return const SizedBox.shrink();

    if (!showBackground) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: CountryFlag.fromCountryCode(
          countryCode,
          theme: const ImageTheme(
            width: 28,
            height: 20,
            shape: RoundedRectangle(3),
          ),
        ),
      );
    }

    return Container(
      width: 30,
      height: 24,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppSizes.radiusS),
        border: Border.all(color: AppColors.border),
      ),
      child: CountryFlag.fromCountryCode(
        countryCode,
        theme: const ImageTheme(
          width: 24,
          height: 16,
          shape: RoundedRectangle(2),
        ),
      ),
    );
  }

  String _resolveCountryCode() {
    final value = '$origin $genre'.toLowerCase();

    if (value.contains('manhwa') ||
        value.contains('korea') ||
        value.contains('korean')) {
      return 'KR';
    }

    if (value.contains('manhua') ||
        value.contains('china') ||
        value.contains('cina') ||
        value.contains('chinese')) {
      return 'CN';
    }

    if (value.contains('manga') ||
        value.contains('japan') ||
        value.contains('jepang') ||
        value.contains('japanese')) {
      return 'JP';
    }

    return '';
  }
}
