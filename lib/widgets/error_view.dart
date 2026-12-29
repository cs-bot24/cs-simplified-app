import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Full-area error with an optional Retry button. [message] should already be
/// plain language. The optional [icon], [title] and [retryLabel] let a screen
/// adapt it (for example a "nothing found" or "sign in" variant).
class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final IconData icon;
  final String? title;
  final String retryLabel;

  const ErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.wifi_off_rounded,
    this.title,
    this.retryLabel = 'Retry',
  });

  @override
  Widget build(BuildContext context) {
    final text = context.appText;
    final muted = context.colors.onSurfaceVariant;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 64, color: muted.withOpacity(0.6)),
            const SizedBox(height: AppSpacing.lg),
            if (title != null) ...[
              Text(title!, textAlign: TextAlign.center,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: AppSpacing.sm),
            ],
            Text(message, textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: muted)),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.xl - 4),
              ElevatedButton(onPressed: onRetry, child: Text(retryLabel)),
            ],
          ]),
        ),
      ),
    );
  }
}
