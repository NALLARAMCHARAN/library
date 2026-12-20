import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF0B2545);
  static const teal = Color(0xFF13808B);
  static const softBlue = Color(0xFFE3F0FA);
  static const bg = Color(0xFFF5F7FA);
  static const success = Color(0xFF2E9E5B);
  static const warning = Color(0xFFF08A24);
  static const error = Color(0xFFD64545);
  static const grey = Color(0xFF6B7A90);
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.navy,
      secondary: AppColors.teal,
      surface: Colors.white,
      error: AppColors.error,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bg,
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      brightness: Brightness.dark,
    ).copyWith(secondary: AppColors.teal);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0E1621),
    );
  }
}
