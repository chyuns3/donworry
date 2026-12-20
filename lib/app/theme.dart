import 'package:flutter/material.dart';

/// 색은 회색 계열 하나와 강조색(남보라) 하나를 쓴다.
/// 처음엔 신뢰의 파랑이었지만 토스와 너무 닮았다는 리뷰(12/20)로 강조색만 바꿨다.
/// (청록+따뜻한 회색도 해 봤지만 앱 전체 느낌이 달라져 회색은 되돌림)
/// 남보라는 파랑의 신뢰감을 남기면서 다른 금융 앱과 겹치지 않고, 분홍 저금통·금빛 동전과 어울린다.
/// 글자는 흰 바탕과 앱 바탕에서 모두 명도 대비 4.5:1 이상 (accent 6.5 이상, textMuted 4.8 이상).
/// 빨강(warn)은 거절·빼기·지우기 버튼과 손실 경고에만 쓴다.
class AppColors {
  AppColors._();

  static const bg = Color(0xFFF2F4F7);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF191F28);
  static const textSub = Color(0xFF4E5968);
  static const textMuted = Color(0xFF626D7A);
  static const line = Color(0x14191F28);
  static const lineStrong = Color(0xFFCDD3DB);
  static const fill = Color(0xFFE9EDF2);
  static const accent = Color(0xFF4B3FD1);
  static const accentSoft = Color(0xFFECEBFC);
  static const warn = Color(0xFFC8322F);
  static const warnSoft = Color(0xFFFDECEA);

  /// 화면 바깥(웹·태블릿에서 휴대폰 너비 밖)
  static const outside = Color(0xFFE2E7EE);

  static Color risk(int level) => switch (level) {
        1 => const Color(0xFF4B3FD1),
        2 => const Color(0xFF2E8FA8),
        3 => const Color(0xFFA9761A),
        4 => const Color(0xFFE0702A),
        _ => const Color(0xFFC8322F),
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
        actionTextColor: const Color(0xFFB9B3FF),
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
