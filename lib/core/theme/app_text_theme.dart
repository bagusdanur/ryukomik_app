import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTextTheme {
  static const TextTheme darkTextTheme = TextTheme(
    displayLarge: TextStyle(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w900,
      letterSpacing: -0.6,
    ),
    displayMedium: TextStyle(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.4,
    ),
    displaySmall: TextStyle(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
    ),
    headlineLarge: TextStyle(
      color: AppColors.textPrimary,
      fontSize: 28,
      fontWeight: FontWeight.w900,
      letterSpacing: -0.4,
      height: 1.15,
    ),
    headlineMedium: TextStyle(
      color: AppColors.textPrimary,
      fontSize: 24,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
      height: 1.2,
    ),
    headlineSmall: TextStyle(
      color: AppColors.textPrimary,
      fontSize: 20,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.2,
      height: 1.22,
    ),
    titleLarge: TextStyle(
      color: AppColors.textPrimary,
      fontSize: 18,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.1,
    ),
    titleMedium: TextStyle(
      color: AppColors.textPrimary,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    ),
    titleSmall: TextStyle(
      color: AppColors.textSecondary,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(
      color: AppColors.textPrimary,
      fontSize: 15,
      height: 1.45,
    ),
    bodyMedium: TextStyle(
      color: AppColors.textSecondary,
      fontSize: 13.5,
      height: 1.45,
    ),
    bodySmall: TextStyle(
      color: AppColors.textMuted,
      fontSize: 12,
      height: 1.35,
    ),
    labelLarge: TextStyle(
      color: AppColors.textPrimary,
      fontSize: 13,
      fontWeight: FontWeight.w700,
    ),
    labelMedium: TextStyle(
      color: AppColors.textSecondary,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
    labelSmall: TextStyle(
      color: AppColors.textMuted,
      fontSize: 11,
      fontWeight: FontWeight.w600,
    ),
  );
}
