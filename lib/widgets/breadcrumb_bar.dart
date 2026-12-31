import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Read-only location trail, e.g. `100 Level › First Semester › COSC 101`.
/// It is purely informational: it adds no navigation step (the app bar back
/// button still goes up one level). The last item is emphasised.
class BreadcrumbBar extends StatelessWidget {
  final List<String> items;
  const BreadcrumbBar({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final parts = items.where((e) => e.trim().isNotEmpty).toList();
    if (parts.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final base = context.appText.bodySmall
        ?.copyWith(fontSize: 13, color: scheme.onSurfaceVariant);
    final children = <Widget>[];
    for (var i = 0; i < parts.length; i++) {
      final last = i == parts.length - 1;
      if (i > 0) {
        children.add(Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Icon(Icons.chevron_right_rounded,
              size: 16, color: scheme.onSurfaceVariant),
        ));
      }
      children.add(Text(
        parts[i],
        style: last
            ? base?.copyWith(
                color: scheme.onSurface, fontWeight: FontWeight.w600)
            : base,
      ));
    }
    return Semantics(
      label: 'Location: ${parts.join(', ')}',
      excludeSemantics: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenMargin, AppSpacing.md, AppSpacing.screenMargin, 0),
        child: Row(children: children),
      ),
    );
  }
}
