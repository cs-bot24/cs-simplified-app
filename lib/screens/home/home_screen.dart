// lib/screens/home/home_screen.dart
//
// Responsive shell.
//
// Mobile (<900px):  bottom NavigationBar with five destinations
//                   (Home, Search, Saved, Planner, Profile; Admin is added
//                   for admins). Offline Materials moved to Profile > Downloads,
//                   with a shortcut on the Saved screen.
// Desktop (≥900px): left NavigationRail replaces bottom nav.
//
// The IndexedStack and all tab screens are identical on both layouts.
// Only the navigation chrome changes.

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/breakpoints.dart';
import '../../providers/auth_provider.dart';
import '../../providers/academic_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/home_provider.dart';
import '../../providers/offline_provider.dart';
import '../../providers/admin_stats_provider.dart';
import '../../providers/study_planner_provider.dart';
import '../../models/level_model.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/material_card.dart';
import '../../widgets/exam_prep_banner.dart';
import '../../widgets/section_header.dart';
import '../../widgets/home_shimmer.dart';
import '../browse/levels_screen.dart';
import '../exam_prep/exam_prep_screen.dart';
import '../offline/offline_screen.dart';
import '../search/search_screen.dart';
import '../notifications/notifications_screen.dart';
import '../admin/admin_dashboard.dart';
import '../request/request_material_screen.dart';
import '../leaderboard/study_champions_screen.dart';
import '../sharing/share_progress_screen.dart';
import '../bookmarks/bookmarks_screen.dart';
import '../profile/profile_screen.dart';
import '../ai/ai_tutor_screen.dart';
import '../study_planner/study_planner_screen.dart';
import '../groups/study_groups_screen.dart';
import '../../services/study_groups_api.dart';
import '../lecturer/ai_lecturer_screen.dart';
import '../../widgets/requires_internet_view.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import 'home_widgets.dart';

// ── Responsive breakpoint ─────────────────────────────────────────────────────
// See lib/core/breakpoints.dart (Phase 2, Task 15) — kept as a local alias
// so the rest of this file (and its many existing call sites) didn't need
// to change beyond this one line.
const _kDesktopBreakpoint = Breakpoints.desktop;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  final _homeTab     = const _HomeTab();
  final _searchTab   = const SearchScreen();
  final _bookmarkTab = const BookmarksScreen();
  final _plannerTab  = const StudyPlannerScreen();
  final _profileTab  = const ProfileScreen();
  final _adminTab    = const AdminDashboard();

  // Tab order (same on every platform):
  //   Home · Search · Saved · Planner · [Admin] · Profile
  // Offline Materials is no longer a tab: it lives in Profile > Downloads and
  // is also reachable from the Saved screen.
  List<Widget> _screens(bool isAdmin) => [
        _homeTab, _searchTab, _bookmarkTab, _plannerTab,
        if (isAdmin) _adminTab,
        _profileTab,
      ];

  int _adminTabIndex(bool isAdmin) => isAdmin ? 4 : -1;

  // Planner is always the fourth tab.
  int _plannerTabIndex(bool isAdmin) => 3;

  bool _statsFetched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      auth.addListener(_onAuthChanged);
      _tryFetchStats();
    });
  }

  void _onAuthChanged() => _tryFetchStats();

  void _tryFetchStats() {
    if (!mounted) return;
    final isAdmin = context.read<AuthProvider>().isAdmin;
    if (isAdmin && !_statsFetched) {
      _statsFetched = true;
      context.read<AdminStatsProvider>().fetchStats();
    }
    if (!isAdmin) _statsFetched = false;
  }

  @override
  void dispose() {
    try { context.read<AuthProvider>().removeListener(_onAuthChanged); } catch (_) {}
    super.dispose();
  }

  void _onTabSelected(int i, bool isAdmin) {
    setState(() => _index = i);
    if (i == _adminTabIndex(isAdmin)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<AdminStatsProvider>().fetchStats();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth       = context.watch<AuthProvider>();
    final isAdmin    = auth.isAdmin;
    final screens    = _screens(isAdmin);
    final adminStats = context.watch<AdminStatsProvider>();
    final totalUnread = isAdmin
        ? adminStats.pendingRequests +
          adminStats.openSupportTickets +
          adminStats.unreadFeedback
        : 0;

    final safeIndex = _index.clamp(0, screens.length - 1);
    if (safeIndex != _index) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _index = safeIndex);
      });
    }

    final plannerBadge = context.watch<StudyPlannerProvider>().unfinishedCount;

    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop   = screenWidth >= _kDesktopBreakpoint;

    if (isDesktop) {
      return _DesktopShell(
        index:        safeIndex,
        screens:      screens,
        isAdmin:      isAdmin,
        totalUnread:  totalUnread,
        onSelect:     (i) => _onTabSelected(i, isAdmin),
        plannerIndex: _plannerTabIndex(isAdmin),
        plannerBadge: plannerBadge,
      );
    }

    // ── Mobile layout — unchanged ────────────────────────────────────────────
    return Scaffold(
      body: IndexedStack(index: safeIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (i) => _onTabSelected(i, isAdmin),
        destinations: _buildDestinations(isAdmin, totalUnread, plannerBadge),
      ),
    );
  }

  List<NavigationDestination> _buildDestinations(
      bool isAdmin, int totalUnread, int plannerBadge) {
    return [
      const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home'),
      const NavigationDestination(
          icon: Icon(Icons.search_outlined),
          selectedIcon: Icon(Icons.search_rounded),
          label: 'Search'),
      const NavigationDestination(
          icon: Icon(Icons.bookmark_outline),
          selectedIcon: Icon(Icons.bookmark_rounded),
          label: 'Saved'),
      NavigationDestination(
          icon: _PlannerNavIcon(
              icon: Icons.calendar_today_outlined, badge: plannerBadge),
          selectedIcon: _PlannerNavIcon(
              icon: Icons.calendar_today_rounded, badge: plannerBadge),
          label: 'Planner'),
      if (isAdmin)
        NavigationDestination(
            icon: _AdminNavIcon(
                icon: Icons.admin_panel_settings_outlined,
                badge: totalUnread, selected: false),
            selectedIcon: _AdminNavIcon(
                icon: Icons.admin_panel_settings_rounded,
                badge: totalUnread, selected: true),
            label: 'Admin'),
      const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profile'),
    ];
  }
}


// ══════════════════════════════════════════════════════════════════════════════
// Desktop Shell — NavigationRail + content
// ══════════════════════════════════════════════════════════════════════════════

class _DesktopShell extends StatelessWidget {
  final int           index;
  final List<Widget>  screens;
  final bool          isAdmin;
  final int           totalUnread;
  final void Function(int) onSelect;
  final int           plannerIndex;
  final int           plannerBadge;

  const _DesktopShell({
    required this.index,
    required this.screens,
    required this.isAdmin,
    required this.totalUnread,
    required this.onSelect,
    required this.plannerIndex,
    required this.plannerBadge,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Row(
        children: [
          // ── Left navigation rail ────────────────────────────────────────
          NavigationRail(
            selectedIndex:    index,
            onDestinationSelected: onSelect,
            labelType:        NavigationRailLabelType.all,
            backgroundColor: isDark
                ? const Color(0xFF1E1E1E)
                : const Color(0xFFF8F8F8),
            indicatorColor:  scheme.primary.withOpacity(0.15),
            selectedIconTheme: IconThemeData(color: scheme.primary),
            selectedLabelTextStyle: TextStyle(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            unselectedLabelTextStyle: TextStyle(
              color: isDark ? Colors.white60 : Colors.black54,
              fontSize: 11,
            ),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text('CS',
                        style: TextStyle(color: Colors.white,
                            fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                ),
              ]),
            ),
            destinations: _buildRailDestinations(context),
          ),

          // Vertical divider
          VerticalDivider(
            width: 1,
            color: isDark ? Colors.white12 : Colors.black.withOpacity(0.08),
          ),

          // ── Main content ────────────────────────────────────────────────
          Expanded(
            child: IndexedStack(index: index, children: screens),
          ),
        ],
      ),
    );
  }

  List<NavigationRailDestination> _buildRailDestinations(BuildContext context) {
    final dests = <NavigationRailDestination>[
      const NavigationRailDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: Text('Home')),
      const NavigationRailDestination(
          icon: Icon(Icons.search_outlined),
          selectedIcon: Icon(Icons.search_rounded),
          label: Text('Search')),
      const NavigationRailDestination(
          icon: Icon(Icons.bookmark_outline),
          selectedIcon: Icon(Icons.bookmark_rounded),
          label: Text('Saved')),
      NavigationRailDestination(
          icon: _PlannerNavIcon(
              icon: Icons.calendar_today_outlined, badge: plannerBadge),
          selectedIcon: _PlannerNavIcon(
              icon: Icons.calendar_today_rounded, badge: plannerBadge),
          label: const Text('Planner')),
    ];

    if (isAdmin) {
      dests.add(NavigationRailDestination(
          icon: _AdminNavIcon(
              icon: Icons.admin_panel_settings_outlined,
              badge: totalUnread, selected: false),
          selectedIcon: _AdminNavIcon(
              icon: Icons.admin_panel_settings_rounded,
              badge: totalUnread, selected: true),
          label: const Text('Admin')));
    }

    dests.add(const NavigationRailDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person_rounded),
        label: Text('Profile')));

    return dests;
  }
}


// ── Planner nav icon with unfinished-sessions badge ───────────────────────────

class _PlannerNavIcon extends StatelessWidget {
  final IconData icon;
  final int      badge;
  const _PlannerNavIcon({required this.icon, required this.badge});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        if (badge > 0)
          Positioned(
            top: -4, right: -6,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: const BoxDecoration(
                  color: Colors.red, shape: BoxShape.circle),
              child: Text(
                badge > 99 ? '99+' : '$badge',
                style: const TextStyle(
                    color: Colors.white, fontSize: 9,
                    fontWeight: FontWeight.bold, height: 1.6),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}


// ── Admin nav icon with badge ─────────────────────────────────────────────────

class _AdminNavIcon extends StatelessWidget {
  final IconData icon;
  final int      badge;
  final bool     selected;
  const _AdminNavIcon({
    required this.icon,
    required this.badge,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        if (badge > 0)
          Positioned(
            top: -4, right: -6,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: const BoxDecoration(
                  color: Colors.red, shape: BoxShape.circle),
              child: Text(
                badge > 99 ? '99+' : '$badge',
                style: const TextStyle(
                    color: Colors.white, fontSize: 9,
                    fontWeight: FontWeight.bold, height: 1.6),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}


// ══════════════════════════════════════════════════════════════════════════════
// Home Tab (content — identical on mobile and desktop)
// ══════════════════════════════════════════════════════════════════════════════

class _HomeTab extends StatefulWidget {
  const _HomeTab();

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> with WidgetsBindingObserver {
  /// Unread Study Group messages across my groups (0 = none / unknown).
  int _groupUnread = 0;

  /// Quietly refreshes the Study Groups indicator; never shows an error.
  Future<void> _loadGroupUnread() async {
    try {
      final groups = await StudyGroupsApi.myGroups();
      final total = groups.fold<int>(0, (sum, g) => sum + g.unreadCount);
      if (mounted && total != _groupUnread) setState(() => _groupUnread = total);
    } catch (_) {
      // offline or signed out: keep whatever we showed before
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AcademicProvider>().fetchLevels();
      context.read<NotificationProvider>().fetchNotifications();
      context.read<HomeProvider>().fetchHome();
      context.read<HomeProvider>().pingStreak();
      context.read<StudyPlannerProvider>().refresh();
      if (!kIsWeb) context.read<OfflineProvider>().loadFromStorage();
      _loadGroupUnread();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<HomeProvider>().pingStreak();
      context.read<StudyPlannerProvider>().refreshIfNewDay();
      _loadGroupUnread();
    }
  }

  Future<void> _onRefresh() async {
    await Future.wait([
      context.read<HomeProvider>().fetchHome(forceRefresh: true),
      context.read<AcademicProvider>().fetchLevels(forceRefresh: true),
      _loadGroupUnread(),
    ]);
  }

  void _goToExamPrep() => requireInternet(context,
      featureName: 'Exam Prep',
      onProceed: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const ExamPrepScreen())));

  @override
  Widget build(BuildContext context) {
    final auth     = context.watch<AuthProvider>();
    final academic = context.watch<AcademicProvider>();
    final home     = context.watch<HomeProvider>();
    final scheme   = Theme.of(context).colorScheme;
    final name     = auth.user?.fullName.split(' ').first ?? 'Student';
    final isDesktop = MediaQuery.of(context).size.width >= _kDesktopBreakpoint;

    final data = home.data;
    final tools = <HomeToolData>[
      HomeToolData(
        icon: Icons.auto_awesome_rounded,
        title: 'AI Tutor',
        description: 'Ask questions and get clear explanations',
        badge: 'PRO',
        onTap: () => requireInternet(context,
            featureName: 'AI Tutor',
            onProceed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AiTutorScreen()))),
      ),
      HomeToolData(
        icon: Icons.school_rounded,
        title: 'AI Lecturer',
        description: 'Learn any topic step by step',
        onTap: () => requireInternet(context,
            featureName: 'AI Lecturer',
            onProceed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AiLecturerScreen()))),
      ),
      HomeToolData(
        icon: Icons.calendar_today_rounded,
        title: 'Study Planner',
        description: 'Plan sessions and get reminders',
        badge: 'PRO',
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const StudyPlannerScreen())),
      ),
      HomeToolData(
        icon: Icons.groups_rounded,
        title: 'Study Groups',
        description: 'Chat and study together',
        badge: _groupUnread > 0
            ? (_groupUnread > 99 ? '99+ new' : '$_groupUnread new')
            : 'NEW',
        badgeHot: _groupUnread > 0,
        onTap: () => requireInternet(context,
            featureName: 'Study Groups',
            onProceed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const StudyGroupsScreen()))
                .then((_) => _loadGroupUnread())),
      ),
    ];

    Widget section(String title, Widget child,
            {double top = AppSpacing.sectionGap}) =>
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                AppSpacing.screenMargin, top, AppSpacing.screenMargin, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(title: title),
                const SizedBox(height: AppSpacing.sm),
                child,
              ],
            ),
          ),
        );

    final content = Scaffold(
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: CustomScrollView(
          slivers: [

            // A. Header: greeting, branding, notifications
            SliverToBoxAdapter(
              child: _buildHeader(context, scheme, name, isDesktop),
            ),

            if (home.loading && home.data == null)
              const SliverToBoxAdapter(child: HomeShimmer()),

            if (home.isShowingStaleData)
              const SliverToBoxAdapter(
                child: RequiresInternetInlineBanner(
                    message: 'Showing saved data — connect to the internet to refresh.'),
              ),

            // Exam prep banner (shown when exam material exists), kept at the
            // top like before.
            if (data != null && data.examPrepCount > 0)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenMargin,
                      AppSpacing.lg, AppSpacing.screenMargin, 0),
                  child: ExamPrepBanner(
                      count: data.examPrepCount, onTap: _goToExamPrep),
                ),
              ),

            // Study reminders: collapsed to its title; tap to expand. Shown
            // only when sessions are scheduled today.
            const SliverToBoxAdapter(child: _StudyRemindersCard()),

            // B. Study progress (existing streak and quote data)
            if (data != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenMargin,
                      AppSpacing.lg, AppSpacing.screenMargin, 0),
                  child: HomeProgressCard(
                    streak: data.streak,
                    quote: data.dailyQuote,
                    onChampions: () => requireInternet(context,
                        featureName: 'Leaderboard',
                        onProceed: () => Navigator.push(context,
                            MaterialPageRoute(
                                builder: (_) => const StudyChampionsScreen()))),
                    onShare: () => Navigator.push(context,
                        MaterialPageRoute(
                            builder: (_) => const ShareProgressScreen())),
                  ),
                ),
              ),

            // C. Continue learning
            if (data != null)
              section(
                'Continue Learning',
                HomeContinueSection(
                  recent: data.recentlyViewed,
                  onBrowse: () {
                    // Search is the second tab.
                    final shell =
                        context.findAncestorStateOfType<_HomeScreenState>();
                    shell?.setState(() => shell._index = 1);
                  },
                ),
              ),

            // D. Study tools
            section('Study Tools',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HomeToolsGrid(tools: tools, singleRow: isDesktop),
                    const SizedBox(height: AppSpacing.sm),
                    // Secondary action. Saved materials live in the Saved tab.
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        icon: const Icon(Icons.add_comment_outlined,
                            size: AppSizes.iconMd - 2),
                        label: const Text("Can't find a material? Request it"),
                        onPressed: () => requireInternet(context,
                            featureName: 'Request Material',
                            onProceed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        const RequestMaterialScreen()))),
                      ),
                    ),
                  ],
                )),

            // E. Browse academic materials
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screenMargin,
                    AppSpacing.sectionGap, AppSpacing.screenMargin,
                    AppSpacing.sm),
                child: SectionHeader(title: 'Browse by Level'),
              ),
            ),

            if (academic.loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenMargin),
                  child: SkeletonList(count: 3),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) {
                      final level = academic.levels[i];
                      return _LevelCard(
                        level: level,
                        onTap: () => requireInternet(ctx,
                            featureName: 'Browse Materials',
                            onProceed: () => Navigator.push(ctx,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        LevelsScreen(level: level)))),
                      );
                    },
                    childCount: academic.levels.length,
                  ),
                ),
              ),

            // F. Trending
            if (data != null && data.trendingMaterials.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenMargin,
                      AppSpacing.lg, AppSpacing.screenMargin, AppSpacing.sm),
                  child: SectionHeader(title: 'Trending This Week'),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenMargin),
                    itemCount: data.trendingMaterials.length,
                    itemBuilder: (_, i) => MaterialCard.horizontal(
                        material: data.trendingMaterials[i]),
                  ),
                ),
              ),
            ],

            if (home.error != null && home.data == null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenMargin,
                      AppSpacing.lg, AppSpacing.screenMargin, 0),
                  child: _ErrorBanner(
                    message: home.error!,
                    onRetry: () =>
                        context.read<HomeProvider>().fetchHome(forceRefresh: true),
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
          ],
        ),
      ),
    );

    // Desktop (Phase 2, Task 4): a sliver list designed for mobile-width
    // content stretches edge-to-edge on a maximized 1920px window if left
    // unconstrained. Centering it within a comfortable reading/scanning
    // width is the standard, low-risk fix — every card/section inside
    // (_buildHeader, trending materials, etc.) is completely unchanged,
    // only the width available to them is bounded. Mobile is untouched.
    if (!isDesktop) return content;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: content,
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme scheme,
      String name, bool isDesktop) {
    final topInset = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(
          AppSpacing.xl, isDesktop ? AppSpacing.xl : topInset + AppSpacing.md,
          AppSpacing.xl, AppSpacing.lg + 4),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hello, $name 👋',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 2),
                const Text('CS Simplified',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Consumer<NotificationProvider>(
            builder: (_, notifs, __) => Semantics(
              button: true,
              label: notifs.unreadCount > 0
                  ? 'Notifications, ${notifs.unreadCount} unread'
                  : 'Notifications',
              child: InkWell(
                borderRadius: AppRadius.mdAll,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationsScreen())),
                child: SizedBox(
                  width: AppSizes.minTouchTarget,
                  height: AppSizes.minTouchTarget,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: AppRadius.mdAll,
                        ),
                        child: const Icon(Icons.notifications_outlined,
                            color: Colors.white, size: AppSizes.iconLg - 2),
                      ),
                      if (notifs.unreadCount > 0)
                        Positioned(
                          top: 8, right: 8,
                          child: Container(
                            width: 10, height: 10,
                            decoration: BoxDecoration(
                                color: context.semantic.error,
                                shape: BoxShape.circle),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


// ── Level card ────────────────────────────────────────────────────────────────

class _LevelCard extends StatelessWidget {
  final LevelModel   level;
  final VoidCallback onTap;
  const _LevelCard({required this.level, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = context.appText;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        onTap: onTap,
        semanticLabel: 'Browse ${level.levelName}',
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: context.colors.primary.withOpacity(0.10),
              borderRadius: AppRadius.mdAll,
            ),
            child: Center(
                child: Text(level.emoji,
                    style: const TextStyle(fontSize: 24))),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(level.levelName,
                    style: text.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('Semesters and courses',
                    style: text.bodySmall
                        ?.copyWith(color: context.colors.onSurfaceVariant)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              color: context.colors.onSurfaceVariant),
        ]),
      ),
    );
  }
}


// ── Error banner ──────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String       message;
  final VoidCallback onRetry;
  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final sem = context.semantic;
    return AppCard.tinted(
      tint: sem.error,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      radius: AppRadius.md,
      child: Row(children: [
        Icon(Icons.error_outline, color: sem.error, size: AppSizes.iconMd),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text(message,
            style: context.appText.bodySmall?.copyWith(color: sem.errorText))),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ]),
    );
  }
}


// ══════════════════════════════════════════════════════════════════════════════
// Study Reminders Card — Home screen visibility for today's study sessions
// ══════════════════════════════════════════════════════════════════════════════

// Study Planner identity: teal (the purple is reserved for Premium).
const _kPlannerAccent = Color(0xFF0E9F8E);

class _StudyRemindersCard extends StatefulWidget {
  const _StudyRemindersCard();

  @override
  State<_StudyRemindersCard> createState() => _StudyRemindersCardState();
}

class _StudyRemindersCardState extends State<_StudyRemindersCard> {
  bool _expanded = false;

  void _openSheet(BuildContext context, List<TodayStudySession> sessions) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TodaySessionsSheet(sessions: sessions),
    );
  }

  @override
  Widget build(BuildContext context) {
    final planner     = context.watch<StudyPlannerProvider>();
    final unfinished  = planner.unfinishedToday;

    // Only render when there is at least one unfinished session today.
    if (unfinished.isEmpty) return const SizedBox.shrink();

    final text  = context.appText;
    final muted = context.colors.onSurfaceVariant;
    final count = unfinished.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screenMargin,
          AppSpacing.md, AppSpacing.screenMargin, 0),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: AppRadius.lgAll,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: _kPlannerAccent.withOpacity(0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Always visible: title, count and the expand arrow.
              Semantics(
                button: true,
                expanded: _expanded,
                label: 'Study Reminders, $count today',
                child: InkWell(
                  borderRadius: AppRadius.lgAll,
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                        minHeight: AppSizes.minTouchTarget),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md + 2,
                          vertical: AppSpacing.md),
                      child: Row(children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: _kPlannerAccent.withOpacity(0.12),
                            borderRadius: AppRadius.mdAll,
                          ),
                          child: const Center(
                            child: Text('📚', style: TextStyle(fontSize: 18)),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text('Study Reminders',
                              style: text.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _kPlannerAccent.withOpacity(0.14),
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: Text('$count today',
                              style: text.labelMedium?.copyWith(
                                  color: context.semantic.premiumText,
                                  fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        AnimatedRotation(
                          turns: _expanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(Icons.keyboard_arrow_down_rounded,
                              color: muted),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),

              // Expanded content.
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: _expanded
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(AppSpacing.md + 2, 0,
                            AppSpacing.md + 2, AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'You have $count study session${count == 1 ? '' : 's'} scheduled today.',
                              style: text.bodyMedium?.copyWith(color: muted),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextButton.icon(
                              onPressed: () => _openSheet(context, unfinished),
                              icon: const Icon(Icons.list_alt_rounded,
                                  size: AppSizes.iconMd),
                              label: const Text("View Today's Sessions"),
                              style: TextButton.styleFrom(
                                foregroundColor: context.semantic.premiumText,
                                padding: EdgeInsets.zero,
                                alignment: Alignment.centerLeft,
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ══════════════════════════════════════════════════════════════════════════════
// Today's Sessions — bottom sheet
// ══════════════════════════════════════════════════════════════════════════════

class _TodaySessionsSheet extends StatelessWidget {
  final List<TodayStudySession> sessions;
  const _TodaySessionsSheet({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : Colors.black)
                      .withOpacity(0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text("📚 Today's Study Sessions",
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface)),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const ClampingScrollPhysics(),
                itemCount: sessions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _TodaySessionTile(session: sessions[i]),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const StudyPlannerScreen()));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPlannerAccent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.calendar_today_rounded,
                    color: Colors.white, size: 16),
                label: const Text('Open Planner',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodaySessionTile extends StatelessWidget {
  final TodayStudySession session;
  const _TodaySessionTile({required this.session});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final timeFmt = DateFormat('h:mm a');
    final timeRange =
        '${timeFmt.format(session.start)} - ${timeFmt.format(session.end)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF3F2FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _kPlannerAccent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(session.courseLabel,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _kPlannerAccent)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(session.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface)),
          ),
          const SizedBox(width: 8),
          Text(timeRange,
              style: TextStyle(
                  fontSize: 11.5,
                  color: isDark ? Colors.white60 : Colors.black54)),
        ],
      ),
    );
  }
}
