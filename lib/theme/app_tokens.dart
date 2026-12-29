// CS Simplified design tokens: the single place for colours, spacing, radii,
// sizes and text-style access. New screens should use these instead of
// hard-coding hex values, pixel gaps or font sizes.
//
//   Colours   -> AppColors (brand, raw) and context.semantic (status, theme aware)
//   Spacing   -> AppSpacing
//   Corners   -> AppRadius
//   Sizes     -> AppSizes
//   Text      -> context.appText (a TextTheme, scales with Android font size)
//
// Rules of thumb
//   * Brand navy is for brand surfaces and primary actions. Use
//     Theme.of(context).colorScheme.primary when the colour must adapt to dark mode.
//   * Status colours keep their meaning: green = success, amber = warning,
//     red = error, purple = Premium. Do not recolour unrelated things with them.
//   * Never set a fixed text scale. Text sizes here are ordinary sp values.

import 'package:flutter/material.dart';

/// Raw brand and surface colours. Prefer the theme (colorScheme) in widgets;
/// use these where a const colour is genuinely needed.
class AppColors {
  AppColors._();

  // Brand (unchanged)
  static const navy = Color(0xFF1A3C6E);
  static const navyLight = Color(0xFF2E6DA4); // secondary / light blue
  static const skyTint = Color(0xFFE8F0FE); // light blue tint (inputs, selected)

  // Light surfaces
  static const lightBackground = Color(0xFFF5F7FA);
  static const lightSurface = Colors.white;

  // Dark surfaces and brand-on-dark
  static const darkBackground = Color(0xFF121212);
  static const darkSurface = Color(0xFF1E1E1E);
  static const darkSurfaceHigh = Color(0xFF2A2A2A);
  static const darkAppBar = Color(0xFF1A1A2E);
  static const darkPrimary = Color(0xFF5B9BD5);
  static const darkSecondary = Color(0xFF7AB3E0);
  static const darkSelected = Color(0xFF2A3A5C);
}

/// Status colours that adapt to light and dark mode.
///
/// Each status has two values:
///   * the plain colour ([success], [warning], [error], [premium]) for icons,
///     badges, fills and borders;
///   * a text-safe colour ([successText] ...) that keeps at least 4.5:1
///     contrast for text on the app's card and background colours.
///
/// Use: `context.semantic.warningText`, `context.semantic.tint(context.semantic.error)`.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color success;
  final Color successText;
  final Color warning;
  final Color warningText;
  final Color error;
  final Color errorText;
  final Color premium;
  final Color premiumText;

  const AppSemanticColors({
    required this.success,
    required this.successText,
    required this.warning,
    required this.warningText,
    required this.error,
    required this.errorText,
    required this.premium,
    required this.premiumText,
  });

  static const light = AppSemanticColors(
    success: Color(0xFF10B981),
    successText: Color(0xFF047857),
    warning: Color(0xFFD97706),
    warningText: Color(0xFFB45309),
    error: Color(0xFFE53935),
    errorText: Color(0xFFC62828),
    premium: Color(0xFF6C63FF),
    premiumText: Color(0xFF5B54E6),
  );

  static const dark = AppSemanticColors(
    success: Color(0xFF34D399),
    successText: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    warningText: Color(0xFFFBBF24),
    error: Color(0xFFF87171),
    errorText: Color(0xFFF87171),
    premium: Color(0xFF9D97FF),
    premiumText: Color(0xFF9D97FF),
  );

  /// A soft background for badges and highlighted rows in a status colour.
  Color tint(Color c, {double opacity = 0.12}) => c.withOpacity(opacity);

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? successText,
    Color? warning,
    Color? warningText,
    Color? error,
    Color? errorText,
    Color? premium,
    Color? premiumText,
  }) =>
      AppSemanticColors(
        success: success ?? this.success,
        successText: successText ?? this.successText,
        warning: warning ?? this.warning,
        warningText: warningText ?? this.warningText,
        error: error ?? this.error,
        errorText: errorText ?? this.errorText,
        premium: premium ?? this.premium,
        premiumText: premiumText ?? this.premiumText,
      );

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorText: Color.lerp(errorText, other.errorText, t)!,
      premium: Color.lerp(premium, other.premium, t)!,
      premiumText: Color.lerp(premiumText, other.premiumText, t)!,
    );
  }
}

/// Spacing scale (logical pixels). Use these for gaps, margins and padding.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Horizontal margin of a normal screen.
  static const double screenMargin = 16;

  /// Vertical gap between sections on a screen.
  static const double sectionGap = 24;

  /// Default padding inside a card.
  static const double cardPadding = 16;

  static const EdgeInsets screenPadding =
      EdgeInsets.symmetric(horizontal: screenMargin);
}

/// Corner radii. Cards use [lg], buttons and inputs use [md].
class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double pill = 20;

  static final BorderRadius smAll = BorderRadius.circular(sm);
  static final BorderRadius mdAll = BorderRadius.circular(md);
  static final BorderRadius lgAll = BorderRadius.circular(lg);
  static final BorderRadius pillAll = BorderRadius.circular(pill);
}

/// Shared sizes.
class AppSizes {
  AppSizes._();

  // Icons
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double iconXl = 32;

  /// Full-width primary button height.
  static const double buttonHeight = 52;

  /// Smallest comfortable tap target (Android guideline).
  static const double minTouchTarget = 48;

  /// Widest a text column should be on large screens (empty states, forms).
  static const double maxContentWidth = 560;
}

/// Short access to the theme from any widget:
///   context.appText.titleLarge, context.colors.primary, context.semantic.success
extension AppThemeContext on BuildContext {
  TextTheme get appText => Theme.of(this).textTheme;
  ColorScheme get colors => Theme.of(this).colorScheme;
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  /// Status colours for the current light or dark theme.
  AppSemanticColors get semantic =>
      Theme.of(this).extension<AppSemanticColors>() ??
      (isDarkMode ? AppSemanticColors.dark : AppSemanticColors.light);
}
