import 'package:flutter/material.dart';

/// Brand palette: Egyptian blue (primary), stone blue (secondary)
/// and a small touch of scarlet red (accent / destructive actions).
class AppColors {
  static const egyptianBlue = Color(0xFF1034A6);
  static const egyptianBlueDark = Color(0xFF0A1C5C);
  static const stoneBlue = Color(0xFF6B8BA4);
  static const stoneBlueLight = Color(0xFFDCE5EE);
  static const scarlet = Color(0xFFE8261A);
  static const background = Color(0xFFF3F6FA);
  static const surface = Colors.white;
  static const textDark = Color(0xFF14213D);
  static const textMuted = Color(0xFF6B7A90);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [egyptianBlue, Color(0xFF2E4FB8), stoneBlue],
  );
}

class AppTheme {
  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.egyptianBlue,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.egyptianBlue,
          onPrimary: Colors.white,
          secondary: AppColors.stoneBlue,
          onSecondary: Colors.white,
          tertiary: AppColors.scarlet,
          error: AppColors.scarlet,
          surface: AppColors.surface,
          onSurface: AppColors.textDark,
        );

    // Base text styles carry the platform font (Roboto on Android, SF on iOS).
    final text = ThemeData(useMaterial3: true, colorScheme: scheme).textTheme;
    final buttonText = text.labelLarge!.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );

    final roundedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: AppColors.stoneBlue.withValues(alpha: 0.35),
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.egyptianBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge!.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: 0.2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: roundedBorder,
        enabledBorder: roundedBorder,
        focusedBorder: roundedBorder.copyWith(
          borderSide: const BorderSide(
            color: AppColors.egyptianBlue,
            width: 1.8,
          ),
        ),
        errorBorder: roundedBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.scarlet, width: 1.2),
        ),
        focusedErrorBorder: roundedBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.scarlet, width: 1.8),
        ),
        prefixIconColor: AppColors.stoneBlue,
        labelStyle: const TextStyle(color: AppColors.textMuted),
        errorStyle: const TextStyle(
          color: AppColors.scarlet,
          fontWeight: FontWeight.w500,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.egyptianBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.egyptianBlue,
          minimumSize: const Size.fromHeight(54),
          side: const BorderSide(color: AppColors.egyptianBlue, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.egyptianBlue,
        foregroundColor: Colors.white,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
