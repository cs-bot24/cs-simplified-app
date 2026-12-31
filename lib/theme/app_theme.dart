import 'package:flutter/material.dart';

import 'app_tokens.dart';

class AppTheme {
  // ── Brand colors ────────────────────────────────────────────────────────────
  // Kept for existing callers; the values live in AppColors (app_tokens.dart).
  static const primary     = AppColors.navy;
  static const primaryLight = AppColors.navyLight;
  static const accent      = AppColors.skyTint;

  // ── Typography ──────────────────────────────────────────────────────────────
  // Ordinary sp sizes, so Android font scaling keeps working. Weights of the
  // roles Material widgets use internally (list tiles, buttons, dialogs) are
  // left at the Material defaults so existing screens do not change; use
  // copyWith(fontWeight: FontWeight.w600) for an emphasised heading.
  //   headlineMedium 26 / headlineSmall 24 : page headings (22-26)
  //   titleLarge 18                        : section headings (17-19)
  //   titleMedium 16 / titleSmall 14       : card headings (14-16)
  //   bodyLarge 16 / bodyMedium 14         : body (14-16)
  //   bodySmall 13                         : secondary information (12-13)
  //   labelMedium 12 / labelSmall 11       : small labels (11-12)
  static const TextTheme textTheme = TextTheme(
    headlineMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.25),
    headlineSmall:  TextStyle(fontSize: 24),
    titleLarge:     TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3),
    titleMedium:    TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    titleSmall:     TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    bodyLarge:      TextStyle(fontSize: 16),
    bodyMedium:     TextStyle(fontSize: 14),
    bodySmall:      TextStyle(fontSize: 13),
    labelLarge:     TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    labelMedium:    TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
    labelSmall:     TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
  );

  // App bar title: the page heading. 22sp is what Material 3 already used;
  // only the weight is new.
  static const TextStyle _appBarTitle =
      TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white);

  static final RoundedRectangleBorder _buttonShape =
      RoundedRectangleBorder(borderRadius: AppRadius.mdAll);

  // ── Light theme ─────────────────────────────────────────────────────────────
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
        primary: primary,
        secondary: primaryLight,
        surface: Colors.white,
        background: AppColors.lightBackground,
      ),
      scaffoldBackgroundColor: AppColors.lightBackground,
      cardColor: Colors.white,
      textTheme: textTheme,
      extensions: const <ThemeExtension<dynamic>>[AppSemanticColors.light],
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: _appBarTitle,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary),
          shape: _buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          shape: _buttonShape,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: _buttonShape,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: accent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: MaterialStateProperty.resolveWith((states) => IconThemeData(
              size: AppSizes.iconLg,
              color: states.contains(MaterialState.selected)
                  ? primary
                  : Colors.black54,
            )),
        labelTextStyle: MaterialStateProperty.resolveWith((states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(MaterialState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: states.contains(MaterialState.selected)
                  ? primary
                  : Colors.black54,
            )),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: AppRadius.mdAll),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: accent,
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: Colors.grey.shade100),
        ),
      ),
      fontFamily: 'Roboto',
    );
    return _withComponents(base,
        surface: Colors.white,
        chipSelected: accent,
        outline: Colors.grey.shade300);
  }

  // ── Dark theme ──────────────────────────────────────────────────────────────
  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
        primary: AppColors.darkPrimary,
        secondary: AppColors.darkSecondary,
        surface: AppColors.darkSurface,
        background: AppColors.darkBackground,
      ),
      scaffoldBackgroundColor: AppColors.darkBackground,
      cardColor: AppColors.darkSurface,
      textTheme: textTheme,
      extensions: const <ThemeExtension<dynamic>>[AppSemanticColors.dark],
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkAppBar,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: _appBarTitle,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkPrimary,
          side: const BorderSide(color: AppColors.darkPrimary),
          shape: _buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.darkPrimary,
          shape: _buttonShape,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.darkPrimary,
          foregroundColor: Colors.white,
          shape: _buttonShape,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        indicatorColor: AppColors.darkSelected,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: MaterialStateProperty.resolveWith((states) => IconThemeData(
              size: AppSizes.iconLg,
              color: states.contains(MaterialState.selected)
                  ? AppColors.darkSecondary
                  : Colors.white60,
            )),
        labelTextStyle: MaterialStateProperty.resolveWith((states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(MaterialState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: states.contains(MaterialState.selected)
                  ? AppColors.darkSecondary
                  : Colors.white60,
            )),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: AppRadius.mdAll),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceHigh,
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: const BorderSide(color: AppColors.darkPrimary, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: const BorderSide(color: AppColors.darkSurfaceHigh),
        ),
      ),
      fontFamily: 'Roboto',
    );
    return _withComponents(base,
        surface: AppColors.darkSurface,
        chipSelected: AppColors.darkSelected,
        outline: AppColors.darkSurfaceHigh);
  }

  // ── Shared component themes (same for light and dark) ───────────────────────
  // Dialogs, bottom sheets, snack bars, chips and list tiles. Colours come
  // from the colour scheme / the per-theme surfaces above, so both themes get
  // the same shapes, text sizes and spacing.
  static ThemeData _withComponents(
    ThemeData base, {
    required Color surface,
    required Color chipSelected,
    required Color outline,
  }) {
    final scheme = base.colorScheme;
    return base.copyWith(
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        titleTextStyle: TextStyle(
            fontSize: 18, fontWeight: FontWeight.w700, color: scheme.onSurface),
        contentTextStyle: TextStyle(
            fontSize: 14, height: 1.4, color: scheme.onSurfaceVariant),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg + 4)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        contentTextStyle: TextStyle(fontSize: 14, color: scheme.onInverseSurface),
        actionTextColor: scheme.inversePrimary,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.pillAll,
          side: BorderSide(color: outline),
        ),
        side: BorderSide(color: outline),
        selectedColor: chipSelected,
        checkmarkColor: scheme.primary,
        labelStyle: TextStyle(fontSize: 13, color: scheme.onSurface),
        secondaryLabelStyle: TextStyle(fontSize: 13, color: scheme.onSurface),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 6,
      ),
    );
  }
}
