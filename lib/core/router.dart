import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'theme/theme.dart';
import 'widgets/widgets.dart';

import '../features/badges/badges_screen.dart';
import '../features/codex/codex_screen.dart';
import '../features/expenses/expense_screen.dart';
import '../features/media/add_media_review_screen.dart';
import '../features/media/media_screen.dart';
import '../features/media/media_detail_screen.dart';
import '../features/compose/compose_screen.dart';
import '../features/health/health_screen.dart';
import '../features/home/home_screen.dart';
import '../features/home/daet_albums_screen.dart';
import '../features/home/daet_detail_screen.dart';
import '../features/home/memory_places_screen.dart';
import '../features/home/rollcall_screen.dart';
import '../features/plant/plant_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/uploaded_media_screen.dart';
import '../features/quest/quest_screen.dart';
import '../features/settings/settings_screen.dart';

CustomTransitionPage<void> _slideFadePage(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    child: child,
    transitionsBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.05, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final GoRouter appRouter = createAppRouter();

GoRouter createAppRouter({
  ValueNotifier<int>? homeScrollTopTrigger,
  String initialLocation = '/',
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final scrollTopTrigger = homeScrollTopTrigger ?? ValueNotifier<int>(0);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(
          navigationShell: navigationShell,
          onReselectHome: () => scrollTopTrigger.value++,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                pageBuilder: (_, state) => NoTransitionPage(
                  key: const ValueKey('page_tab_home'),
                  child: HomeScreen(
                    key: const PageStorageKey('tab_home'),
                    scrollTopTrigger: scrollTopTrigger,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/health',
                pageBuilder: (_, state) => NoTransitionPage(
                  key: const ValueKey('page_tab_health'),
                  child: HealthScreen(
                    key: const PageStorageKey('tab_health'),
                    initialTab: state.uri.queryParameters['tab'],
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/quest',
                pageBuilder: (_, state) => const NoTransitionPage(
                  key: ValueKey('page_tab_quest'),
                  child: QuestScreen(key: PageStorageKey('tab_quest')),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/media',
                pageBuilder: (_, state) => const NoTransitionPage(
                  key: ValueKey('page_tab_media'),
                  child: AnimeScreen(key: PageStorageKey('tab_media')),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                pageBuilder: (_, state) => const NoTransitionPage(
                  key: ValueKey('page_tab_profile'),
                  child: ProfileScreen(key: PageStorageKey('tab_profile')),
                ),
              ),
            ],
          ),
        ],
      ),
      // Full-page routes (outside StatefulShellRoute so bottom bar is hidden
      // while all shell tab branches remain mounted and preserved underneath)
      GoRoute(
        path: '/compose',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) => _slideFadePage(
          state,
          ComposeScreen(
            quotedEntryId: state.uri.queryParameters['quoteId'],
            editEntryId: state.uri.queryParameters['editId'],
          ),
        ),
      ),
      GoRoute(
        path: '/tweet/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) => _slideFadePage(
          state,
          TweetDetailScreen(entryId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/albums',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) =>
            _slideFadePage(state, const DaetAlbumsScreen()),
      ),
      GoRoute(
        path: '/places',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) =>
            _slideFadePage(state, const MemoryPlacesScreen()),
      ),
      GoRoute(
        path: '/rollcall',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) =>
            _slideFadePage(state, const RollcallScreen()),
      ),
      GoRoute(
        path: '/profile/edit',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) =>
            _slideFadePage(state, const EditProfileScreen()),
      ),
      GoRoute(
        path: '/profile/media',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) =>
            _slideFadePage(state, const UploadedMediaScreen()),
      ),
      GoRoute(
        path: '/expenses',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) =>
            _slideFadePage(state, const ExpenseScreen()),
      ),
      GoRoute(
        path: '/plant',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) => _slideFadePage(state, const PlantScreen()),
      ),
      GoRoute(
        path: '/codex',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) => _slideFadePage(
          state,
          CodexScreen(
            initialTab: CodexTab.fromQuery(state.uri.queryParameters['tab']),
          ),
        ),
      ),
      GoRoute(
        path: '/badges',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) => _slideFadePage(state, const BadgesScreen()),
      ),
      GoRoute(
        path: '/achievements',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) => _slideFadePage(state, const BadgesScreen()),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) =>
            _slideFadePage(state, const SettingsScreen()),
      ),
      GoRoute(
        path: '/media/add',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) => _slideFadePage(
          state,
          AddMediaReviewScreen(
            isScreens: state.uri.queryParameters['screens'] != '0',
            initialQuery: state.uri.queryParameters['q'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/media/detail',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) {
          final extra = state.extra;
          if (extra is Map<String, dynamic>) {
            return _slideFadePage(
              state,
              MediaDetailScreen(
                entry: extra['entry'],
                catalogItem: extra['catalogItem'] as Map<String, dynamic>?,
                mediaType: extra['mediaType'] as String?,
              ),
            );
          }
          return _slideFadePage(state, const AnimeScreen());
        },
      ),
    ],
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// App Shell — Bottom Navigation Bar
// ─────────────────────────────────────────────────────────────────────────────
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    this.onReselectHome,
  });

  final StatefulNavigationShell navigationShell;
  final VoidCallback? onReselectHome;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  static const _tabs = [
    DaeriNavTab(
      path: '/',
      icon: CupertinoIcons.house,
      activeIcon: CupertinoIcons.house_fill,
      label: 'home',
    ),
    DaeriNavTab(
      path: '/health',
      icon: CupertinoIcons.heart,
      activeIcon: CupertinoIcons.heart_fill,
      label: 'health',
    ),
    DaeriNavTab(
      path: '/quest',
      icon: CupertinoIcons.shield,
      activeIcon: CupertinoIcons.shield_fill,
      label: 'quest',
    ),
    DaeriNavTab(
      path: '/media',
      icon: CupertinoIcons.film,
      activeIcon: CupertinoIcons.film_fill,
      label: 'media',
    ),
    DaeriNavTab(
      path: '/profile',
      icon: CupertinoIcons.person,
      activeIcon: CupertinoIcons.person_fill,
      label: 'profile',
    ),
  ];

  late final AnimationController _tabAnimCtrl;
  late final Animation<double> _tabFade;
  late Animation<Offset> _tabSlide;
  int _lastTabIndex = 0;
  int _tabDirection = 1;
  double _horizontalDragDistance = 0;

  @override
  void initState() {
    super.initState();
    _lastTabIndex = widget.navigationShell.currentIndex;
    _tabAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: 1.0,
    );
    final curved = CurvedAnimation(
      parent: _tabAnimCtrl,
      curve: Curves.easeOutCubic,
    );
    _tabFade = Tween<double>(begin: 0.96, end: 1.0).animate(curved);
    _tabSlide = Tween<Offset>(
      begin: Offset(_tabDirection * 0.035, 0),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.navigationShell.currentIndex;
    if (next != _lastTabIndex) {
      _animateTabChange(next);
    }
  }

  @override
  void dispose() {
    _tabAnimCtrl.dispose();
    super.dispose();
  }

  void _onTabTap(int index) {
    HapticFeedback.selectionClick();
    final isCurrent = index == widget.navigationShell.currentIndex;
    if (index == 0 && isCurrent) {
      widget.onReselectHome?.call();
    } else if (!isCurrent) {
      _animateTabChange(index);
    }
    widget.navigationShell.goBranch(index, initialLocation: isCurrent);
  }

  void _animateTabChange(int index) {
    _tabDirection = index > _lastTabIndex ? 1 : -1;
    _lastTabIndex = index;
    _tabSlide = Tween<Offset>(
      begin: Offset(_tabDirection * 0.035, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _tabAnimCtrl, curve: Curves.easeOutCubic),
    );
    _tabAnimCtrl.forward(from: 0.0);
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond.dx;
    final dragDistance = _horizontalDragDistance;
    _horizontalDragDistance = 0;
    final isFling = velocity.abs() >= 500;
    final isLongSwipe =
        dragDistance.abs() >= MediaQuery.sizeOf(context).width * 0.18;
    if (!isFling && !isLongSwipe) return;

    final direction = isFling
        ? (velocity < 0 ? 1 : -1)
        : (dragDistance < 0 ? 1 : -1);
    final nextIndex = widget.navigationShell.currentIndex + direction;
    if (nextIndex < 0 || nextIndex >= _tabs.length) return;
    _onTabTap(nextIndex);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final activeColor = c.isDark ? AppColors.darkRoseText : AppColors.roseDark;
    final inactiveColor = c.textHint;
    final barHeight = context.textScaledHeight(54);
    return Scaffold(
      extendBody: true,
      body: GestureDetector(
        onHorizontalDragStart: (_) => _horizontalDragDistance = 0,
        onHorizontalDragUpdate: (details) =>
            _horizontalDragDistance += details.delta.dx,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: ScrollConfiguration(
          behavior: const _IosScrollBehavior(),
          child: FadeTransition(
            opacity: _tabFade,
            child: SlideTransition(
              position: _tabSlide,
              child: widget.navigationShell,
            ),
          ),
        ),
      ),
      bottomNavigationBar: DaeriIosTabBar(
        selectedIndex: widget.navigationShell.currentIndex,
        activeColor: activeColor,
        inactiveColor: inactiveColor,
        barHeight: barHeight,
        tabs: _tabs,
        onTap: _onTabTap,
      ),
      floatingActionButton: widget.navigationShell.currentIndex == 0
          ? DaeriFloatingAddButton(
              tooltip: 'new journal tweet',
              onPressed: () => context.push('/compose'),
            )
          : null,
    );
  }
}

class _IosScrollBehavior extends MaterialScrollBehavior {
  const _IosScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}

class DaeriIosTabBar extends StatelessWidget {
  const DaeriIosTabBar({
    super.key,
    required this.selectedIndex,
    required this.activeColor,
    required this.inactiveColor,
    required this.barHeight,
    required this.tabs,
    required this.onTap,
  });

  final int selectedIndex;
  final Color activeColor;
  final Color inactiveColor;
  final double barHeight;
  final List<DaeriNavTab> tabs;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final scaffoldBg = Theme.of(context).scaffoldBackgroundColor;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.38, 0.72, 1.0],
          colors: [
            scaffoldBg.withAlpha(0),
            scaffoldBg.withAlpha(185),
            scaffoldBg,
            scaffoldBg,
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(c.isDark ? 70 : 22),
                  blurRadius: 22,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.cardBg.withAlpha(c.isDark ? 195 : 210),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withAlpha(c.isDark ? 36 : 175),
                      width: 1,
                    ),
                  ),
                  child: SizedBox(
                    height: barHeight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 5,
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final itemWidth =
                              constraints.maxWidth / tabs.length;
                          return Stack(
                            children: [
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                                left: selectedIndex * itemWidth,
                                top: 0,
                                bottom: 0,
                                width: itemWidth,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: activeColor.withAlpha(
                                      c.isDark ? 48 : 34,
                                    ),
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  for (var i = 0; i < tabs.length; i++)
                                    Expanded(
                                      child: _IosTabItem(
                                        icon: selectedIndex == i
                                            ? (tabs[i].activeIcon ??
                                                tabs[i].icon)
                                            : tabs[i].icon,
                                        label: tabs[i].label,
                                        selected: selectedIndex == i,
                                        activeColor: activeColor,
                                        inactiveColor: inactiveColor,
                                        onTap: () => onTap(i),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IosTabItem extends StatelessWidget {
  const _IosTabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Center(
          child: AnimatedScale(
            scale: selected ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: Icon(icon, size: 25, color: color),
          ),
        ),
      ),
    );
  }
}

class DaeriNavTab {
  final String path;
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  const DaeriNavTab({
    required this.path,
    required this.icon,
    this.activeIcon,
    required this.label,
  });
}
