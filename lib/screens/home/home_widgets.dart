// Building blocks of the Home screen. Kept separate from home_screen.dart so
// the screen file only decides the order of sections.

import 'package:flutter/material.dart';

import '../../models/home_model.dart';
import '../../models/material_model.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/material_card.dart';

// ── Study progress ────────────────────────────────────────────────────────────

/// Streak, longest streak and the daily quote in one card, with shortcuts to
/// the leaderboard and sharing. Uses only data Home already loads.
class HomeProgressCard extends StatelessWidget {
  final StreakModel streak;
  final QuoteModel? quote;
  final VoidCallback onChampions;
  final VoidCallback onShare;

  const HomeProgressCard({
    super.key,
    required this.streak,
    required this.quote,
    required this.onChampions,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final text = context.appText;
    final sem = context.semantic;
    final muted = context.colors.onSurfaceVariant;
    final n = streak.currentStreak;
    final title = n == 0 ? 'Start your streak today' : '$n-day streak';
    final subtitle = n == 0
        ? streak.motivationalMessage
        : 'Longest: ${streak.longestStreak} day${streak.longestStreak == 1 ? '' : 's'} · ${streak.motivationalMessage}';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: sem.tint(sem.warning, opacity: 0.15),
                borderRadius: AppRadius.mdAll,
              ),
              alignment: Alignment.center,
              child: const Text('🔥', style: TextStyle(fontSize: 22)),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: text.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: text.bodySmall?.copyWith(color: muted)),
                ],
              ),
            ),
          ]),
          if (quote != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                      color: context.colors.primary.withOpacity(0.35), width: 2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('"${quote!.quoteText}"',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic, height: 1.45)),
                  if (quote!.author != null) ...[
                    const SizedBox(height: 2),
                    Text('— ${quote!.author}',
                        style: text.labelMedium?.copyWith(color: muted)),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              TextButton.icon(
                onPressed: onChampions,
                icon: const Icon(Icons.emoji_events_outlined,
                    size: AppSizes.iconMd),
                label: const Text('Study Champions'),
              ),
              TextButton.icon(
                onPressed: onShare,
                icon: const Icon(Icons.share_outlined, size: AppSizes.iconMd),
                label: const Text('Share progress'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Continue learning ─────────────────────────────────────────────────────────

/// The most recently opened material, with a clear Continue Reading action.
/// With nothing opened yet it shows a short empty state instead.
class HomeContinueSection extends StatelessWidget {
  final List<MaterialModel> recent;
  final VoidCallback onBrowse;

  const HomeContinueSection({
    super.key,
    required this.recent,
    required this.onBrowse,
  });

  @override
  Widget build(BuildContext context) {
    if (recent.isEmpty) {
      return AppCard(
        child: AppEmptyState(
          compact: true,
          icon: Icons.menu_book_outlined,
          title: 'Nothing to continue yet',
          message: 'Open a material and it will appear here so you can '
              'pick up where you stopped.',
          actionLabel: 'Browse materials',
          onAction: onBrowse,
        ),
      );
    }

    final first = recent.first;
    final more = recent.skip(1).take(2).toList();
    final text = context.appText;
    final muted = context.colors.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          onTap: () => MaterialCard.open(context, first),
          semanticLabel: 'Continue reading ${first.materialTitle}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: context.colors.primary.withOpacity(0.10),
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Icon(Icons.picture_as_pdf_rounded,
                      color: context.colors.primary, size: AppSizes.iconLg),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (first.courseCode != null)
                        Text(first.courseCode!,
                            style: text.labelMedium?.copyWith(
                                color: context.colors.primary,
                                fontWeight: FontWeight.w700)),
                      Text(first.materialTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      if (first.categoryName != null)
                        Text(first.categoryName!,
                            style: text.bodySmall?.copyWith(color: muted)),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => MaterialCard.open(context, first),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Continue Reading'),
                ),
              ),
            ],
          ),
        ),
        for (final m in more) ...[
          const SizedBox(height: AppSpacing.sm),
          MaterialCard.vertical(material: m),
        ],
      ],
    );
  }
}

// ── Study tools ───────────────────────────────────────────────────────────────

class HomeToolData {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  /// Small pill in the corner: 'PRO' (Premium colour), or a count such as
  /// '3 new' when [badgeHot] is true (error colour).
  final String? badge;
  final bool badgeHot;

  const HomeToolData({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.badge,
    this.badgeHot = false,
  });
}

/// Study tools as equal-size cards: two columns on phones, one row on desktop.
class HomeToolsGrid extends StatelessWidget {
  final List<HomeToolData> tools;
  final bool singleRow;

  const HomeToolsGrid({super.key, required this.tools, this.singleRow = false});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // Wide screens: up to 4 cards per row, but never cards narrower than
      // ~170 wide. Phones: two columns.
      final byWidth = (c.maxWidth / 190).floor().clamp(2, 4).toInt();
      final perRow = singleRow
          ? (byWidth < tools.length ? byWidth : tools.length)
          : 2;
      return _buildRows(perRow);
    });
  }

  Widget _buildRows(int perRow) {
    final rows = <Widget>[];
    for (var i = 0; i < tools.length; i += perRow) {
      final slice = tools.sublist(i, (i + perRow).clamp(0, tools.length));
      if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.md));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var j = 0; j < perRow; j++) ...[
              if (j > 0) const SizedBox(width: AppSpacing.md),
              Expanded(
                child: j < slice.length
                    ? _ToolCard(data: slice[j])
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ));
    }
    return Column(children: rows);
  }
}

class _ToolCard extends StatelessWidget {
  final HomeToolData data;
  const _ToolCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final text = context.appText;
    final sem = context.semantic;
    final primary = context.colors.primary;
    final badge = data.badge;
    final badgeColor = data.badgeHot ? sem.error : sem.premium;
    final badgeText = data.badgeHot ? sem.error : sem.premiumText;

    return AppCard(
      onTap: data.onTap,
      semanticLabel: '${data.title}. ${data.description}',
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: primary.withOpacity(0.10),
                borderRadius: AppRadius.mdAll,
              ),
              child: Icon(data.icon, color: primary, size: AppSizes.iconLg - 2),
            ),
            const Spacer(),
            if (badge != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: sem.tint(badgeColor, opacity: 0.14),
                  borderRadius: AppRadius.smAll,
                ),
                child: Text(badge,
                    style: text.labelSmall?.copyWith(
                        color: badgeText, fontWeight: FontWeight.w700)),
              ),
          ]),
          const SizedBox(height: AppSpacing.md),
          Text(data.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(data.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall
                  ?.copyWith(color: context.colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}
