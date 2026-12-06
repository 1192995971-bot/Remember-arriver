import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 设计语言：墨绿 + 米白，喜茶式高级克制。
abstract final class AppColors {
  static const Color bg = Color(0xFFFAF9F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF18181B);
  static const Color ink2 = Color(0xFF6B7280);
  static const Color hint = Color(0xFF9CA3AF);
  static const Color green = Color(0xFF1E3A32);
  static const Color green2 = Color(0xFF2F5D4F);
  static const Color greenSoft = Color(0xFFEDF2EE);
  static const Color greenLine = Color(0xFFD8E4DC);
  static const Color line = Color(0x140F172A);
  static const Color transit = Color(0xFF4562A8);
  static const Color transitBg = Color(0xFFEDF1FB);
  static const Color deliver = Color(0xFFB6632F);
  static const Color deliverBg = Color(0xFFFDF0E8);
  static const Color signed = Color(0xFF2F5D4F);
  static const Color signedBg = Color(0xFFEDF2EE);
  static const Color pickup = Color(0xFF7A6433);
  static const Color pickupBg = Color(0xFFF5F0E6);
  static const Color danger = Color(0xFFB44848);
  static const Color dangerBg = Color(0xFFFBEAEA);
}

abstract final class AppRadius {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 26;
}

abstract final class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.green,
      primary: AppColors.green,
      onPrimary: Colors.white,
      secondary: AppColors.green2,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bg,
      fontFamily: '-apple-system, BlinkMacSystemFont, "PingFang SC", "Microsoft YaHei", sans-serif',
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.ink, size: 22),
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.green,
        labelStyle: const TextStyle(fontSize: 12, color: AppColors.ink2),
        secondaryLabelStyle: const TextStyle(fontSize: 12, color: Colors.white),
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.hint),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.green2, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.green,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.green,
        unselectedItemColor: Color(0xFFA6AAA8),
        // Flutter 3.32+ 移除了 selectedFontSize/unselectedFontSize，
        // 统一改用 labelStyle 控制字号。
        selectedLabelStyle: TextStyle(fontSize: 10),
        unselectedLabelStyle: TextStyle(fontSize: 10),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
