import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_component_theme.dart';
import 'app_text_theme.dart';

class AppTheme {
  static final ThemeData darkTheme = ThemeData(
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: AppColors.background,
    cardColor: AppColors.surface,
    dividerColor: AppColors.border,
    fontFamily: 'Roboto',
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.textPrimary,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: AppColors.textPrimary,
      secondary: AppColors.secondary,
      onSecondary: AppColors.background,
      surface: AppColors.surface,
      onSurfaceVariant: AppColors.textSecondary,
      onSurface: AppColors.textPrimary,
      outline: AppColors.border,
      error: AppColors.primary,
    ),
    useMaterial3: true,
    textTheme: AppTextTheme.darkTextTheme,
    appBarTheme: AppComponentTheme.appBarTheme,
    cardTheme: AppComponentTheme.cardTheme,
    bottomNavigationBarTheme: AppComponentTheme.bottomNavigationBarTheme,
    navigationBarTheme: AppComponentTheme.navigationBarTheme,
    inputDecorationTheme: AppComponentTheme.inputDecorationTheme,
    elevatedButtonTheme: AppComponentTheme.elevatedButtonTheme,
    filledButtonTheme: AppComponentTheme.filledButtonTheme,
    iconButtonTheme: AppComponentTheme.iconButtonTheme,
    chipTheme: AppComponentTheme.chipTheme,
    dividerTheme: AppComponentTheme.dividerTheme,
    bottomSheetTheme: AppComponentTheme.bottomSheetTheme,
    snackBarTheme: AppComponentTheme.snackBarTheme,
  );
}
