import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// A friendly "nothing here yet" panel. Everything except [title] is optional,
/// and [child] lets a screen add its own content (a list of suggestions, a
/// second button, an illustration) without changing this widget.
///
///   AppEmptyState(icon: Icons.bookmark_border, title: 'No saved materials',
///       message: 'Tap the bookmark on any material to keep it here.',
///       actionLabel: 'Browse materials', onAction: ...)
///
/// Use [compact] inside a card or a short area. It scrolls when the text is
/// large or the keyboard is open, so it never overflows.
class AppEmptyState extends StatelessWidget {
  final IconData? icon;

  /// Replaces the icon (for example an image or a custom drawing).
  final Widget? leading;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// A second, quieter action (outlined button).
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// Extra content shown under the message and above the buttons.
  final Widget? child;
  final bool compact;

  const AppEmptyState({
    super.key,
    required this.title,
    this.icon,
    this.leading,
    this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.child,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.appText;
    final muted = context.colors.onSurfaceVariant;
    final iconSize = compact ? 40.0 : 64.0;
    final visual = leading ??
        (icon != null
            ? Icon(icon, size: iconSize, color: context.colors.primary.withOpacity(0.55))
            : null);

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (visual != null) ...[
                visual,
                SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
              ],
              Text(title, textAlign: TextAlign.center,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              if (message != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(message!,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: muted)),
              ],
              if (child != null) ...[
                const SizedBox(height: AppSpacing.lg),
                child!,
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.xl - 4),
                ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
              if (secondaryLabel != null && onSecondary != null) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
