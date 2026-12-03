import 'package:flutter/material.dart';

/// 색은 회색 계열 하나와 강조색(초록) 하나만 쓴다.
/// 위험 등급 색은 의미가 있을 때(배지 점, 비율 막대)만 쓴다.
class AppColors {
  AppColors._();

  static const bg = Color(0xFFF3F4F2);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF1B1D1F);
  static const textSub = Color(0xFF51565C);
  static const textMuted = Color(0xFF878C92);
  static const line = Color(0x161B1D1F);
  static const lineStrong = Color(0xFFCDD0CC);
  static const fill = Color(0xFFECEDEA);
  static const accent = Color(0xFF16785A);
  static const accentSoft = Color(0xFFE4F1EA);
  static const warn = Color(0xFFBF5A3F);
  static const warnSoft = Color(0xFFF8EBE6);

  static Color risk(int level) => switch (level) {
        1 => const Color(0xFF16785A),
        2 => const Color(0xFF3C7F8C),
        3 => const Color(0xFFB08423),
        4 => const Color(0xFFC46A2E),
        _ => const Color(0xFFBF4A3F),
      };
}

class AppText {
  AppText._();

  static const _tabular = [FontFeature.tabularFigures()];

  static const title = TextStyle(
    fontSize: 26,
    height: 1.36,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );
  static const heading = TextStyle(
    fontSize: 19,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 1.55,
    color: AppColors.textSub,
  );
  static const label = TextStyle(
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
  );
  static const caption = TextStyle(
    fontSize: 13,
    height: 1.45,
    color: AppColors.textMuted,
  );
  static const figure = TextStyle(
    fontSize: 28,
    height: 1.2,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
    fontFeatures: _tabular,
  );
  static const figureSmall = TextStyle(
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
    fontFeatures: _tabular,
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.accent).copyWith(
      primary: AppColors.accent,
      onPrimary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.warn,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.accentSoft,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.text
                : AppColors.textMuted,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.text,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
        actionTextColor: const Color(0xFF8FD6B4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }
}
