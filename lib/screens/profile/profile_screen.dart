import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/ai_provider.dart';
import '../../providers/offline_provider.dart';
import '../offline/offline_screen.dart';
import '../offline/storage_management_screen.dart';
import '../auth/login_screen.dart';
import '../notifications/notifications_screen.dart';
import '../contact/contact_screen.dart';
import '../feedback/feedback_screen.dart';
import '../request/request_material_screen.dart';
import '../leaderboard/study_champions_screen.dart';
import '../achievements/achievements_screen.dart';
import '../sharing/share_progress_screen.dart';
import '../faq/faq_screen.dart';
import '../ai/ai_tutor_screen.dart';
import '../payments/upgrade_screen.dart';
import '../../core/api_client.dart';
import '../../core/version_check.dart';
import '../../core/constants.dart';
import '../../widgets/requires_internet_view.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth     = context.watch<AuthProvider>();
    final theme    = context.watch<ThemeProvider>();
    final live     = context.watch<AiProvider>().entitlements.subscriptionsLive;
    final loggedIn = auth.isLoggedIn;
    final showSubscription = loggedIn && !auth.isAdmin && live;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SingleChildScrollView(
        child: Column(children: [
          _ProfileHeader(auth: auth),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screenMargin,
                    AppSpacing.sm, AppSpacing.screenMargin, AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [

                    // ── Account ───────────────────────────────────────────
                    _Section(
                      icon: Icons.person_outline_rounded,
                      title: 'Account',
                      children: [
                        Consumer<NotificationProvider>(
                          builder: (_, notifs, __) => _MenuItem(
                            icon: Icons.notifications_outlined,
                            title: 'Notifications',
                            subtitle: notifs.unreadCount > 0
                                ? '${notifs.unreadCount} unread'
                                : 'Stay up to date',
                            badge: notifs.unreadCount > 0
                                ? notifs.unreadCount : null,
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) =>
                                    const NotificationsScreen())),
                          ),
                        ),
                        if (!loggedIn)
                          _MenuItem(
                            icon: Icons.login_rounded,
                            title: 'Sign In',
                            subtitle: 'Access your saved materials',
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(
                                    builder: (_) => const LoginScreen())),
                          ),
                      ],
                    ),

                    // ── Downloads (hidden on web: no local storage) ───────
                    if (!kIsWeb)
                      _Section(
                        icon: Icons.download_for_offline_outlined,
                        title: 'Downloads',
                        children: [
                          Consumer<OfflineProvider>(
                            builder: (_, off, __) => Column(children: [
                              _MenuItem(
                                icon: Icons.download_done_rounded,
                                title: 'Offline Materials',
                                subtitle: off.count == 0
                                    ? 'Materials you download appear here'
                                    : '${off.count} downloaded · ${off.totalStorageUsed} used',
                                onTap: () => Navigator.push(context,
                                    MaterialPageRoute(builder: (_) =>
                                        const OfflineScreen())),
                              ),
                              _MenuItem(
                                icon: Icons.storage_outlined,
                                title: 'Storage & Downloads',
                                subtitle: 'See space used, clear or manage downloads',
                                onTap: () => Navigator.push(context,
                                    MaterialPageRoute(builder: (_) =>
                                        const StorageManagementScreen())),
                              ),
                            ]),
                          ),
                        ],
                      ),

                    // ── Appearance ────────────────────────────────────────
                    _Section(
                      icon: Icons.palette_outlined,
                      title: 'Appearance',
                      children: [
                        AppCard(
                          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Theme',
                                  style: context.appText.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: AppSpacing.md),
                              Row(children: [
                                _ThemeOption(
                                  icon: Icons.light_mode_outlined, label: 'Light',
                                  selected: theme.mode == ThemeMode.light,
                                  onTap: () => theme.setTheme(ThemeMode.light),
                                ),
                                const SizedBox(width: AppSpacing.sm + 2),
                                _ThemeOption(
                                  icon: Icons.dark_mode_outlined, label: 'Dark',
                                  selected: theme.mode == ThemeMode.dark,
                                  onTap: () => theme.setTheme(ThemeMode.dark),
                                ),
                                const SizedBox(width: AppSpacing.sm + 2),
                                _ThemeOption(
                                  icon: Icons.brightness_auto_outlined,
                                  label: 'System',
                                  selected: theme.mode == ThemeMode.system,
                                  onTap: () => theme.setTheme(ThemeMode.system),
                                ),
                              ]),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // ── Subscription ──────────────────────────────────────
                    if (showSubscription)
                      _Section(
                        icon: Icons.workspace_premium_outlined,
                        title: 'Subscription',
                        children: const [_ProBannerTile()],
                      ),

                    // ── Progress ──────────────────────────────────────────
                    _Section(
                      icon: Icons.insights_outlined,
                      title: 'Progress',
                      children: [
                        _MenuItem(
                          icon: Icons.auto_awesome_rounded,
                          title: 'AI Tutor',
                          subtitle: 'Ask academic questions, get instant explanations',
                          onTap: () => requireInternet(context,
                              featureName: 'AI Tutor',
                              onProceed: () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) =>
                                      const AiTutorScreen()))),
                        ),
                        _MenuItem(
                          icon: Icons.emoji_events_outlined,
                          title: 'Study Champions',
                          subtitle: 'View leaderboard and your rank',
                          onTap: () => requireInternet(context,
                              featureName: 'Study Champions',
                              onProceed: () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) =>
                                      const StudyChampionsScreen()))),
                        ),
                        _MenuItem(
                          icon: Icons.military_tech_outlined,
                          title: 'Achievements',
                          subtitle: 'View your badges and milestones',
                          onTap: () => requireInternet(context,
                              featureName: 'Achievements',
                              onProceed: () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) =>
                                      const AchievementsScreen()))),
                        ),
                        _MenuItem(
                          icon: Icons.share_outlined,
                          title: 'Share Progress',
                          subtitle: 'Share your streak, rank or achievements',
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) =>
                                  const ShareProgressScreen())),
                        ),
                      ],
                    ),

                    // ── Support ───────────────────────────────────────────
                    _Section(
                      icon: Icons.support_agent_outlined,
                      title: 'Support',
                      children: [
                        _MenuItem(
                          icon: Icons.help_outline_rounded,
                          title: 'How to Use',
                          subtitle: 'Browse → Course → Download PDF',
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('How to Use'),
                              content: const Text(
                                '1. Select your level (200L, 300L, 400L)\n'
                                '2. Choose a semester\n'
                                '3. Select a course\n'
                                '4. Filter by category\n'
                                '5. Tap a material to open the PDF\n'
                                '6. Bookmark your favourite materials',
                              ),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Got it')),
                              ],
                            ),
                          ),
                        ),
                        _MenuItem(
                          icon: Icons.quiz_outlined,
                          title: 'FAQ',
                          subtitle: 'Find quick answers to common questions',
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(
                                  builder: (_) => const FaqScreen())),
                        ),
                        _MenuItem(
                          icon: Icons.add_comment_outlined,
                          title: 'Request a Material',
                          subtitle: 'Ask for a specific past question or note',
                          onTap: () => requireInternet(context,
                              featureName: 'Request a Material',
                              onProceed: () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) =>
                                      const RequestMaterialScreen()))),
                        ),
                        _MenuItem(
                          icon: Icons.contact_support_outlined,
                          title: 'Contact Admin',
                          subtitle: 'Report issues or ask questions',
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(
                                  builder: (_) => const ContactScreen())),
                        ),
                        _MenuItem(
                          icon: Icons.rate_review_outlined,
                          title: 'Give Feedback',
                          subtitle: 'Rate the app, suggest features',
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(
                                  builder: (_) => const FeedbackScreen())),
                        ),
                      ],
                    ),

                    // ── About ─────────────────────────────────────────────
                    _Section(
                      icon: Icons.info_outline_rounded,
                      title: 'About',
                      children: [
                        _MenuItem(
                          icon: Icons.system_update_rounded,
                          title: 'Check for Updates',
                          subtitle: 'Current version: ${AppConstants.appVersion}',
                          onTap: () async {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Row(children: [
                                SizedBox(width: 18, height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white)),
                                SizedBox(width: 12),
                                Text('Checking for updates...'),
                              ]),
                              duration: Duration(seconds: 3),
                              behavior: SnackBarBehavior.floating,
                            ));
                            await VersionCheck.check(context, showNoUpdate: true);
                          },
                        ),
                        _MenuItem(
                          icon: Icons.info_outline_rounded,
                          title: 'About CS Simplified',
                          subtitle: 'Academic learning platform v${AppConstants.appVersion}',
                          onTap: () => showAboutDialog(
                            context: context,
                            applicationName: 'CS Simplified',
                            applicationVersion: AppConstants.appVersion,
                            applicationLegalese:
                                'Your academic learning hub for CS students.',
                          ),
                        ),
                      ],
                    ),

                    // ── Account Security ──────────────────────────────────
                    if (loggedIn)
                      _Section(
                        icon: Icons.shield_outlined,
                        title: 'Account Security',
                        children: [
                          _MenuItem(
                            icon: Icons.logout_rounded,
                            title: 'Sign Out',
                            subtitle: 'Log out of your account',
                            color: context.semantic.errorText,
                            onTap: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Sign Out'),
                                  content: const Text(
                                      'Are you sure you want to sign out?'),
                                  actions: [
                                    TextButton(
                                        onPressed: () => Navigator.pop(ctx, false),
                                        child: const Text('Cancel')),
                                    TextButton(
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: Text('Sign Out',
                                            style: TextStyle(
                                                color: ctx.semantic.errorText))),
                                  ],
                                ),
                              );
                              if (ok == true && context.mounted) {
                                await context.read<AuthProvider>().logout();
                              }
                            },
                          ),
                          if (!auth.isAdmin) const _DeleteAccountTile(),
                        ],
                      ),

                    const SizedBox(height: AppSpacing.xl),
                    Center(
                      child: Text('CS Simplified v${AppConstants.appVersion}',
                          style: context.appText.labelMedium?.copyWith(
                              color: context.colors.onSurfaceVariant)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ── Header: avatar, name, email, role ─────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  final AuthProvider auth;
  const _ProfileHeader({required this.auth});

  @override
  Widget build(BuildContext context) {
    final text = context.appText;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.xl),
      color: context.colors.primary,
      child: Column(children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.person_rounded, color: Colors.white, size: 40),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          auth.isLoggedIn ? auth.user!.fullName : 'Guest',
          textAlign: TextAlign.center,
          style: text.titleLarge?.copyWith(color: Colors.white, fontSize: 20),
        ),
        if (auth.isLoggedIn) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(auth.user!.email,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: Colors.white70)),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + 2, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: AppRadius.pillAll,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(auth.isAdmin
                      ? Icons.admin_panel_settings_outlined
                      : Icons.school_outlined,
                  size: AppSizes.iconSm, color: Colors.white),
              const SizedBox(width: 6),
              Text(auth.isAdmin ? 'Admin' : 'Student',
                  style: text.labelLarge?.copyWith(color: Colors.white)),
            ]),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text('Sign in to save materials and track progress',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: Colors.white70)),
          ),
      ]),
    );
  }
}

// ── Section: icon + heading, then its rows ────────────────────────────────────

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;
  const _Section({required this.icon, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Row(children: [
              Icon(icon, size: AppSizes.iconMd - 2, color: muted),
              const SizedBox(width: AppSpacing.sm),
              Text(title,
                  style: context.appText.labelLarge?.copyWith(
                      color: muted, fontWeight: FontWeight.w700,
                      letterSpacing: 0.4)),
            ]),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          ...children,
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ThemeOption({required this.icon, required this.label,
      required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    final fg = selected ? primary : context.colors.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label theme',
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdAll,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            decoration: BoxDecoration(
              color: selected ? primary.withOpacity(0.12) : Colors.transparent,
              borderRadius: AppRadius.mdAll,
              border: Border.all(
                color: selected ? primary : Colors.grey.withOpacity(0.3),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(children: [
              Icon(selected ? Icons.check_circle_rounded : icon,
                  size: AppSizes.iconLg, color: fg),
              const SizedBox(height: AppSpacing.xs),
              Text(label,
                  style: context.appText.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final Color? color;
  final int? badge;
  const _MenuItem({required this.icon, required this.title,
      required this.subtitle, required this.onTap, this.color, this.badge});

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.primary;
    final sem = context.semantic;
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: c.withOpacity(0.1),
            borderRadius: AppRadius.mdAll,
          ),
          child: Icon(icon, color: c, size: AppSizes.iconMd),
        ),
        title: Text(title, style: TextStyle(
            fontWeight: FontWeight.w600,
            color: color)),
        subtitle: Text(subtitle, style: context.appText.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: sem.error,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$badge',
                  style: const TextStyle(color: Colors.white,
                      fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          if (badge != null) const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded,
              color: context.colors.onSurfaceVariant),
        ]),
        onTap: onTap,
      ),
    );
  }
}


// ── Delete Account tile ───────────────────────────────────────────────────────

class _DeleteAccountTile extends StatefulWidget {
  const _DeleteAccountTile();
  @override State<_DeleteAccountTile> createState() => _DeleteAccountTileState();
}

class _DeleteAccountTileState extends State<_DeleteAccountTile> {
  bool _deleting = false;

  Future<void> _handleDelete() async {
    // ── Step 1: Warning dialog ─────────────────────────────────────────────
    final proceed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Row(children: [
          Icon(Icons.warning_rounded, color: Colors.red, size: 22),
          SizedBox(width: 8),
          Text('Delete Account'),
        ]),
        content: const Text(
          'Deleting your account is permanent.\n\n'
          'You will lose:\n'
          '• Profile data\n'
          '• Bookmarks\n'
          '• Download history\n'
          '• Support tickets\n'
          '• Achievements (future)\n\n'
          'This action cannot be undone.',
          style: TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;

    // ── Step 2: Type DELETE confirmation ──────────────────────────────────
    final confirmCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Final Confirmation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Type DELETE to confirm:',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              TextField(
                controller: confirmCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'DELETE',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                ),
                onChanged: (_) => setS(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: confirmCtrl.text.trim() == 'DELETE'
                  ? () => Navigator.pop(ctx, true)
                  : null,
              child: Text('Delete My Account',
                  style: TextStyle(
                      color: confirmCtrl.text.trim() == 'DELETE'
                          ? Colors.red
                          : Colors.grey,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
    confirmCtrl.dispose();
    if (confirmed != true || !mounted) return;

    // ── Step 3: Call API ──────────────────────────────────────────────────
    setState(() => _deleting = true);
    try {
      await ApiClient.deleteAccount();
      if (!mounted) return;
      await context.read<AuthProvider>().logout();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Account deleted successfully.'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
    } catch (_) {
      // Never show raw exception text to the user.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Something went wrong. Please check your connection and try again.'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: EdgeInsets.zero,
      borderColor: context.semantic.error.withOpacity(0.35),
      child: ListTile(
        leading: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: _deleting
              ? const Padding(
                  padding: EdgeInsets.all(10),
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.red),
                )
              : const Icon(Icons.delete_forever_rounded,
                  color: Colors.red, size: 20),
        ),
        title: const Text('Delete Account',
            style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red)),
        subtitle: Text('Permanently remove your account',
            style: context.appText.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant)),
        trailing: Icon(Icons.chevron_right_rounded,
            color: Colors.red.withOpacity(0.6)),
        onTap: _deleting ? null : _handleDelete,
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Pro Subscription Banner Tile
// ══════════════════════════════════════════════════════════════════════════════

class _ProBannerTile extends StatefulWidget {
  const _ProBannerTile();
  @override
  State<_ProBannerTile> createState() => _ProBannerTileState();
}

class _ProBannerTileState extends State<_ProBannerTile> {
  Map<String, dynamic>? _status;
  bool _loading = true;

  static const _kAccent = Color(0xFF6C63FF);

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final data = await ApiClient.getSubscriptionStatus();
      if (mounted) setState(() { _status = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entitlements = context.watch<AiProvider>().entitlements;

    // While monetization is off, every user resolves to "premium" server-side
    // so isPaidUser would incorrectly show "Pro Active" to everyone.
    // Hide the banner entirely until SUBSCRIPTIONS_ENFORCED = true on the server.
    if (!entitlements.subscriptionsLive) {
      return const SizedBox.shrink();
    }

    final isAdminOverride = entitlements.isAdminOverride;
    final isPro           = entitlements.isPaidUser;

    if (_loading) {
      return const SizedBox(
        height: 56,
        child: Center(child: SizedBox(
            width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }

    // ── Admin override banner ────────────────────────────────────────────────
    if (isAdminOverride) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A237E), Color(0xFF283593)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          const Text('🔧', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          const Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Premium: Active',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.w700, fontSize: 14)),
              Text('Access Type: Admin Override',
                  style: TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          )),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('Lifetime',
                style: TextStyle(color: Colors.white,
                    fontWeight: FontWeight.w700, fontSize: 11)),
          ),
        ]),
      );
    }

    // ── Active pro banner ────────────────────────────────────────────────────
    if (isPro) {
      final days = _status?['days_remaining'] as int?;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4A45C8), _kAccent],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          const Text('⭐', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pro Active',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.w700, fontSize: 14)),
              if (days != null)
                Text('$days days remaining',
                    style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          )),
          TextButton(
            onPressed: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const UpgradeScreen()));
              _loadStatus();
              if (mounted) context.read<AiProvider>().loadPlan();
            },
            child: const Text('Renew',
                style: TextStyle(color: Colors.white,
                    fontWeight: FontWeight.w700, fontSize: 12)),
          ),
        ]),
      );
    }

    // ── Free user upgrade prompt ─────────────────────────────────────────────
    return GestureDetector(
      onTap: () async {
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => const UpgradeScreen()));
        _loadStatus();
        if (mounted) context.read<AiProvider>().loadPlan();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: context.semantic.premium.withOpacity(0.08),
          borderRadius: AppRadius.mdAll,
          border: Border.all(
              color: context.semantic.premium.withOpacity(0.25)),
        ),
        child: Row(children: [
          const Text('⭐', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Upgrade to Pro',
                  style: TextStyle(fontWeight: FontWeight.w700,
                      fontSize: 14, color: context.semantic.premiumText)),
              Text('Unlock AI Lecturer, unlimited AI & more',
                  style: TextStyle(fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          )),
          Icon(Icons.chevron_right_rounded,
              color: context.semantic.premiumText, size: 20),
        ]),
      ),
    );
  }
}
