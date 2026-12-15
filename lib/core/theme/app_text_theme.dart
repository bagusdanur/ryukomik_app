import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTextTheme {
  static const TextTheme darkTextTheme = TextTheme(
    displayLarge: TextStyle(color: AppColors.textPrimary),
    displayMedium: TextStyle(color: AppColors.textPrimary),
    displaySmall: TextStyle(color: AppColors.textPrimary),
    headlineLarge: TextStyle(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w800,
    ),
    headlineMedium: TextStyle(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w800,
    ),
    headlineSmall: TextStyle(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w700,
    ),
    titleLarge: TextStyle(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w800,
    ),
    titleMedium: TextStyle(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w700,
    ),
    titleSmall: TextStyle(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(color: AppColors.textPrimary),
    bodyMedium: TextStyle(color: AppColors.textSecondary),
    bodySmall: TextStyle(color: AppColors.textMuted),
    labelLarge: TextStyle(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w700,
    ),
    labelMedium: TextStyle(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w600,
    ),
    labelSmall: TextStyle(
      color: AppColors.textMuted,
      fontWeight: FontWeight.w600,
    ),
  );
}
