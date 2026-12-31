import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Full-width button. [outlined] gives the secondary style. [loading] shows a
/// spinner and disables the button. Pass [color] only for a meaningful status
/// colour (for example `context.semantic.error` for a destructive action).
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final bool outlined;
  final IconData? icon;
  final Color? color;

  /// Minimum height. Defaults to [AppSizes.buttonHeight] (52).
  final double? height;

  const AppButton({super.key, required this.label, this.onTap,
      this.loading = false, this.outlined = false, this.icon, this.color,
      this.height});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final shape = RoundedRectangleBorder(borderRadius: AppRadius.mdAll);
    // [height] is a MINIMUM: the button grows when a larger Android font size
    // needs more room (the label wraps), and never gets smaller than this.
    final minH = height ?? AppSizes.buttonHeight;
    const pad = EdgeInsets.symmetric(horizontal: 16, vertical: 10);
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton.icon(
              onPressed: loading ? null : onTap,
              icon: icon != null
                  ? Icon(icon, size: AppSizes.iconMd - 2)
                  : const SizedBox.shrink(),
              label: loading
                  ? SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: c))
                  : Text(label, textAlign: TextAlign.center),
              style: OutlinedButton.styleFrom(
                foregroundColor: c, side: BorderSide(color: c),
                shape: shape,
                minimumSize: Size(0, minH),
                padding: pad,
              ),
            )
          : ElevatedButton.icon(
              onPressed: loading ? null : onTap,
              icon: icon != null
                  ? Icon(icon, size: AppSizes.iconMd - 2, color: Colors.white)
                  : const SizedBox.shrink(),
              label: loading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(label, textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: c, elevation: 0,
                shape: shape,
                minimumSize: Size(0, minH),
                padding: pad,
              ),
            ),
    );
  }
}
