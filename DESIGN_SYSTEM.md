# CS Simplified design system

Everything lives in `lib/theme/app_tokens.dart`, `lib/theme/app_theme.dart` and `lib/widgets/`.
Use these instead of hard-coding colours, gaps, radii or font sizes.

| Need | Use |
|---|---|
| Brand / primary action colour | `context.colors.primary` (navy in light mode, light blue in dark mode) |
| Success / warning / error / Premium | `context.semantic.success`, `.warning`, `.error`, `.premium` (icons, fills, borders). For text: `.successText`, `.warningText`, `.errorText`, `.premiumText` |
| Soft status background | `context.semantic.tint(context.semantic.warning)` |
| Gaps and padding | `AppSpacing.sm / md / lg / xl`, `AppSpacing.screenMargin`, `AppSpacing.sectionGap` |
| Corner radius | `AppRadius.md` (buttons, inputs), `AppRadius.lg` (cards), `AppRadius.pill` |
| Text | `context.appText.titleLarge` (section heading) · `titleMedium` (card heading) · `bodyMedium` (body) · `bodySmall` (secondary) · `labelSmall` (small label) |
| Card | `AppCard(child: ...)`, tappable with `onTap`, status highlight with `AppCard.tinted(...)` |
| Button | `AppButton(label: ..., onTap: ...)`, `outlined: true` for secondary |
| Empty list / no data | `AppEmptyState(icon:, title:, message:, actionLabel:, onAction:)` |
| Error with retry | `ErrorView(message:, onRetry:)` |
| Section title | `SectionHeader(title:, actionLabel:, onAction:)` |

Rules
- Status colours keep their meaning: green success, amber warning, red error, purple Premium.
- Do not set fixed text scaling; Android font size settings must keep working.
- Study Groups avatar colours (`group_widgets.dart`) are intentionally separate.
- Page headings 22 to 26sp, section 17 to 19sp, card headings 14 to 16sp, body 14 to 16sp, secondary 12 to 13sp, small labels 11 to 12sp.
