import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final bg = isDark ? AppColors.bgDark : AppColors.bgLight;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final divider = isDark ? AppColors.dividerDark : AppColors.dividerLight;

    final palette = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    );
    final colorScheme = palette.copyWith(
      primary: isDark ? palette.primary : AppColors.primary,
      secondary: isDark ? AppColors.accentDark : AppColors.accent,
      onSecondary: isDark ? bg : Colors.white,
      error: isDark ? AppColors.fakeDark : AppColors.fake,
      onError: isDark ? bg : Colors.white,
      surface: surface,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      outlineVariant: divider,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      dividerColor: divider,

      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarBrightness: brightness,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: surface,
          systemNavigationBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
        ),
      ),

      // Type scale — giữ Material default (đã theo tỷ lệ hệ thống sẵn),
      // chỉ gán vai trò + màu theo token.
      textTheme: TextTheme(
        // Dùng cho số % confidence trên popup kết quả — con số nổi bật nhất app.
        displayLarge: TextStyle(
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        // Label REAL / FAKE
        titleMedium: TextStyle(
          fontWeight: FontWeight.w500,
          color: textPrimary,
        ),
        // Nội dung mô tả (description từ API)
        bodyMedium: TextStyle(
          color: textPrimary,
          height: 1.4,
        ),
        bodySmall: TextStyle(
          color: textSecondary,
        ),
        // Timestamp trong History
        labelSmall: TextStyle(
          color: textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ).apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),

      // Chip trạng thái REAL/FAKE dùng radius.sm — set trực tiếp ở widget,
      // đây chỉ khai báo theme mặc định cho Chip nếu dùng ChipTheme.
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        labelStyle: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        side: BorderSide(color: divider),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
        ),
      ),

      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: divider),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        height: 72,
        indicatorColor: colorScheme.secondaryContainer,
      ),
    );
  }
}
