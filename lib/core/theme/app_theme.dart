import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  const AppTheme(this.font, [this.weight = AppFontWeight.bold]);
  final AppFontWeight weight;
  final AppFont font;

  static ThemeData get light => const AppTheme(AppFont.nunito).lightTheme;
  static ThemeData get dark => const AppTheme(AppFont.nunito).darkTheme;

  ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    splashFactory: NoSplash.splashFactory,
    scaffoldBackgroundColor: AppColors.scaffoldBg,
    dividerColor: AppColors.divider,
    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.light,
      primaryColor: AppColors.roseDark,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    colorScheme: const ColorScheme.light(
      primary: AppColors.roseDark,
      primaryContainer: AppColors.dustyRose,
      secondary: AppColors.lavenderDark,
      secondaryContainer: AppColors.lavender,
      surface: AppColors.cardBg,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.divider,
    ),
    fontFamily: font.family,
    fontFamilyFallback: AppTextStyles.emojiFallback,
    iconTheme: const IconThemeData(color: AppColors.textPrimary),
    textTheme: TextTheme(
      displayLarge: AppTextStyles.displayLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textPrimary,
      ),
      displayMedium: AppTextStyles.displayMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textPrimary,
      ),
      titleLarge: AppTextStyles.titleLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textPrimary,
      ),
      titleMedium: AppTextStyles.titleMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textPrimary,
      ),
      bodyLarge: AppTextStyles.bodyLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textPrimary,
      ),
      bodyMedium: AppTextStyles.bodyMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textSecondary,
      ),
      labelLarge: AppTextStyles.labelLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textPrimary,
      ),
      labelSmall: AppTextStyles.labelSmall.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textHint,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.cardBg,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.cardBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: AppTextStyles.titleMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textPrimary,
      ),
      contentTextStyle: AppTextStyles.bodyMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textSecondary,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.cardBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.scaffoldBg,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      shape: Border(
        bottom: BorderSide(color: Colors.black.withAlpha(18), width: 0.5),
      ),
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      titleTextStyle: AppTextStyles.titleLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textPrimary,
        letterSpacing: -0.3,
      ),
      iconTheme: const IconThemeData(color: AppColors.roseDark),
      actionsIconTheme: const IconThemeData(color: AppColors.roseDark),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.cardBg,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.dustyRose,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppTextStyles.labelLarge.copyWith(
            fontFamily: font.family,
            color: AppColors.roseDark,
          );
        }
        return AppTextStyles.labelSmall.copyWith(
          fontFamily: font.family,
          color: AppColors.textHint,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: AppColors.roseDark, size: 22);
        }
        return const IconThemeData(color: AppColors.textHint, size: 22);
      }),
      elevation: 0,
      height: 72,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 0.5,
      space: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.scaffoldBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.roseDark, width: 1.5),
      ),
      hintStyle: AppTextStyles.bodyMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textHint,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.roseDark,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: AppTextStyles.labelLarge.copyWith(
          fontWeight: weight.value,
          fontFamily: font.family,
          color: Colors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.roseDark,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: StadiumBorder(),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.divider,
      selectedColor: AppColors.dustyRose,
      labelStyle: AppTextStyles.labelSmall.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.textPrimary,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
    ),
  );

  ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    splashFactory: NoSplash.splashFactory,
    scaffoldBackgroundColor: AppColors.darkBg,
    dividerColor: AppColors.darkDivider,
    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: AppColors.darkRoseText,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    colorScheme: const ColorScheme.dark(
      primary: AppColors.dustyRose,
      primaryContainer: AppColors.roseDark,
      secondary: AppColors.lavender,
      secondaryContainer: AppColors.lavenderDark,
      surface: AppColors.darkCard,
      onPrimary: AppColors.darkBg,
      onSecondary: AppColors.darkBg,
      onSurface: AppColors.darkText,
      onSurfaceVariant: AppColors.darkTextSub,
      outline: AppColors.darkDivider,
    ),
    fontFamily: font.family,
    fontFamilyFallback: AppTextStyles.emojiFallback,
    iconTheme: const IconThemeData(color: AppColors.darkText),
    textTheme: TextTheme(
      displayLarge: AppTextStyles.displayLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkText,
      ),
      displayMedium: AppTextStyles.displayMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkText,
      ),
      titleLarge: AppTextStyles.titleLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkText,
      ),
      titleMedium: AppTextStyles.titleMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkText,
      ),
      bodyLarge: AppTextStyles.bodyLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkText,
      ),
      bodyMedium: AppTextStyles.bodyMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkTextSub,
      ),
      labelLarge: AppTextStyles.labelLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkText,
      ),
      labelSmall: AppTextStyles.labelSmall.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkTextSub,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.darkCard,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.darkCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: AppTextStyles.titleMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkText,
      ),
      contentTextStyle: AppTextStyles.bodyMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkTextSub,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.darkCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.darkBg,
      foregroundColor: AppColors.darkText,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      shape: Border(
        bottom: BorderSide(color: Colors.white.withAlpha(18), width: 0.5),
      ),
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      titleTextStyle: AppTextStyles.titleLarge.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkText,
        letterSpacing: -0.3,
      ),
      iconTheme: const IconThemeData(color: AppColors.darkRoseText),
      actionsIconTheme: const IconThemeData(color: AppColors.darkRoseText),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.darkCard,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.roseDark.withAlpha(110),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppTextStyles.labelLarge.copyWith(
            fontFamily: font.family,
            color: AppColors.darkRoseText,
          );
        }
        return AppTextStyles.labelSmall.copyWith(
          fontFamily: font.family,
          color: AppColors.darkTextSub,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: AppColors.darkRoseText, size: 22);
        }
        return const IconThemeData(color: AppColors.darkTextSub, size: 22);
      }),
      elevation: 0,
      height: 72,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.darkDivider,
      thickness: 0.5,
      space: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.darkSurfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.darkDivider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.darkDivider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.dustyRose, width: 1.5),
      ),
      hintStyle: AppTextStyles.bodyMedium.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkTextHint,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.roseDark,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: AppTextStyles.labelLarge.copyWith(
          fontWeight: weight.value,
          fontFamily: font.family,
          color: Colors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.roseDark,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: StadiumBorder(),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.darkSurfaceAlt,
      selectedColor: AppColors.roseDark.withAlpha(140),
      labelStyle: AppTextStyles.labelSmall.copyWith(
        fontWeight: weight.value,
        fontFamily: font.family,
        color: AppColors.darkText,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
    ),
  );
}
