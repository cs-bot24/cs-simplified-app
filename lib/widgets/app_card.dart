import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// The standard card. It takes any [child], so a screen decides its own
/// layout; the card only fixes the shape, border, padding and tap behaviour.
///
///   AppCard(child: ...)                          plain content card
///   AppCard(onTap: ..., child: ...)              tappable (ripple, 48dp min height)
///   AppCard.tinted(tint: context.semantic.warning, child: ...)   status highlight
///   AppCard(padding: EdgeInsets.zero, child: ...) when the child manages its own padding
class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  /// Overrides the theme card colour.
  final Color? color;

  /// Overrides the theme border colour.
  final Color? borderColor;
  final double radius;

  /// Spoken description for screen readers (tappable cards only).
  final String? semanticLabel;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.margin = EdgeInsets.zero,
    this.color,
    this.borderColor,
    this.radius = AppRadius.lg,
    this.semanticLabel,
  });

  /// A card softly tinted in a status colour (success, warning, error, premium).
  factory AppCard.tinted({
    Key? key,
    required Color tint,
    required Widget child,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    EdgeInsetsGeometry padding = const EdgeInsets.all(AppSpacing.cardPadding),
    EdgeInsetsGeometry margin = EdgeInsets.zero,
    double radius = AppRadius.lg,
    String? semanticLabel,
  }) =>
      AppCard(
        key: key,
        onTap: onTap,
        onLongPress: onLongPress,
        padding: padding,
        margin: margin,
        color: tint.withOpacity(0.10),
        borderColor: tint.withOpacity(0.35),
        radius: radius,
        semanticLabel: semanticLabel,
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.cardTheme.shape;
    final themeSide = base is RoundedRectangleBorder ? base.side : BorderSide.none;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: borderColor != null ? BorderSide(color: borderColor!) : themeSide,
    );
    final content = Padding(padding: padding, child: child);
    final tappable = onTap != null || onLongPress != null;
    Widget card = Card(
      margin: margin,
      color: color,
      elevation: 0,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: tappable
          ? InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(minHeight: AppSizes.minTouchTarget),
                child: content,
              ),
            )
          : content,
    );
    if (tappable && semanticLabel != null) {
      card = Semantics(button: true, label: semanticLabel, child: card);
    }
    return card;
  }
}
