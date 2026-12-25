import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/constants/app_currency.dart';

extension MoneyColors on ColorScheme {
  Color get income => brightness == Brightness.light
      ? const Color(0xFF0F7354)
      : const Color(0xFF6FD6AE);

  Color get warning => brightness == Brightness.light
      ? const Color(0xFF8A5300)
      : const Color(0xFFFFB95C);

  Color currencyAccent(AppCurrency currency) =>
      onSurfaceTint(Color(currency.colorHex));

  Color onSurfaceTint(Color color) => brightness == Brightness.light
      ? color
      : Color.lerp(color, Colors.white, 0.5)!;
}

extension TabularFigures on TextStyle {
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

class AppTheme {
  static ThemeData get lightTheme => _buildTheme(Brightness.light);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    const seed = Color(0xFF0E7C66);
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorSchemeSeed: seed,
    );
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    final isDark = brightness == Brightness.dark;

    final defaultTextColor = colorScheme.onSurface;
    final textTheme = base.textTheme
        .apply(bodyColor: defaultTextColor, displayColor: defaultTextColor)
        .copyWith(
          headlineLarge: base.textTheme.headlineLarge?.copyWith(
            fontSize: 34.sp,
            fontWeight: FontWeight.w800,
            color: defaultTextColor,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            color: defaultTextColor,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontSize: 17.sp,
            fontWeight: FontWeight.w700,
            color: defaultTextColor,
          ),
          bodyLarge: base.textTheme.bodyLarge?.copyWith(
            fontSize: 16.sp,
            fontWeight: FontWeight.w400,
            color: defaultTextColor,
          ),
          bodySmall: base.textTheme.bodySmall?.copyWith(
            fontSize: 12.sp,
            fontWeight: FontWeight.w400,
            color: defaultTextColor,
          ),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(
            fontSize: 14.sp,
            color: defaultTextColor,
          ),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: defaultTextColor,
          ),
        );

    return base.copyWith(
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF101413)
          : const Color(0xFFF6F8F4),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        systemOverlayStyle:
            (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                .copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: isDark
                      ? const Color(0xFF18201E)
                      : Colors.white,
                  systemNavigationBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                ),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? const Color(0xFF18201E) : Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF18201E) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF18201E) : Colors.white,
        surfaceTintColor: Colors.transparent,
        height: 68.h,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }
}
