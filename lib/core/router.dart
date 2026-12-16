import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'sync/sync_provider.dart';
import 'theme/theme.dart';
import 'widgets/desktop_nav_sidebar.dart';
import '../features/settings/sync_settings_sheet.dart';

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
import '../features/home/mixtape_screen.dart';
import '../features/home/rollcall_screen.dart';
import '../features/plant/plant_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/uploaded_media_screen.dart';
import '../features/quest/quest_screen.dart';
import '../features/settings/settings_screen.dart';

CustomTransitionPage<void> _slideFadePage(
  GoRouterState state,
  Widget child, {
  double maxWidth = ResponsiveViewport.kDesktopContentMaxWidth,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    child: DesktopContentFrame(maxWidth: maxWidth, child: child),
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
            begin: const Offset(0.06, 0),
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
        pageBuilder: (_, state) => _slideFadePage(
          state,
          const DaetAlbumsScreen(),
          maxWidth: ResponsiveViewport.kDesktopWideCanvasMaxWidth,
        ),
      ),
      GoRoute(
        path: '/mixtape',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) =>
            _slideFadePage(state, const MixtapeScreen()),
      ),
      GoRoute(
        path: '/places',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, state) => _slideFadePage(
          state,
          const MemoryPlacesScreen(),
          maxWidth: ResponsiveViewport.kDesktopWideCanvasMaxWidth,
        ),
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
// App Shell — Adaptive Bottom Navigation (mobile) / Left Sidebar (desktop)
// ─────────────────────────────────────────────────────────────────────────────
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    this.onReselectHome,
  });

  final StatefulNavigationShell navigationShell;
  final VoidCallback? onReselectHome;

  static const _tabs = [
    _NavTab(
      path: '/',
      icon: CupertinoIcons.house_fill,
      label: 'home',
      shortcutHint: 'ctrl+1',
    ),
    _NavTab(
      path: '/health',
      icon: CupertinoIcons.heart_fill,
      label: 'health',
      shortcutHint: 'ctrl+2',
    ),
    _NavTab(
      path: '/quest',
      icon: CupertinoIcons.shield_fill,
      label: 'quest',
      shortcutHint: 'ctrl+3',
    ),
    _NavTab(
      path: '/media',
      icon: CupertinoIcons.film,
      label: 'media',
      shortcutHint: 'ctrl+4',
    ),
    _NavTab(
      path: '/profile',
      icon: CupertinoIcons.person_fill,
      label: 'profile',
      shortcutHint: 'ctrl+5',
    ),
  ];

  void _onTabTap(int index) {
    final isCurrent = index == navigationShell.currentIndex;
    if (index == 0 && isCurrent) {
      onReselectHome?.call();
    }
    navigationShell.goBranch(index, initialLocation: isCurrent);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktopLayout;
    final c = context.daeriColors;
    SyncProvider? sync;
    try {
      sync = context.watch<SyncProvider>();
    } on ProviderNotFoundException {
      sync = null;
    }

    void handleSyncTap() {
      if (sync == null) return;
      if (!sync.isSignedIn || sync.conflict != null) {
        SyncSettingsSheet.show(context);
      } else {
        sync.syncNow();
      }
    }

    final Widget shellBody;
    if (isDesktop) {
      shellBody = Scaffold(
        backgroundColor: c.scaffoldBg,
        body: Row(
          children: [
            DesktopNavSidebar(
              items: _tabs
                  .map(
                    (t) => DesktopNavItem(
                      icon: t.icon,
                      label: t.label,
                      shortcutHint: t.shortcutHint,
                    ),
                  )
                  .toList(),
              selectedIndex: navigationShell.currentIndex,
              expanded: context.isExpandedDesktopSidebar,
              onSelect: _onTabTap,
              onCompose: () => context.push('/compose'),
              onOpenSettings: () => context.push('/settings'),
              syncState: sync?.state,
              onTapSync: sync != null ? handleSyncTap : null,
            ),
            Expanded(
              child: DesktopContentFrame(child: navigationShell),
            ),
          ],
        ),
      );
    } else {
      shellBody = Scaffold(
        body: navigationShell,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.divider, width: 1)),
          ),
          child: NavigationBar(
            height: context.textScaledHeight(72),
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onTabTap,
            destinations: _tabs
                .map(
                  (t) =>
                      NavigationDestination(icon: Icon(t.icon), label: t.label),
                )
                .toList(),
          ),
        ),
      );
    }

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
            context.push('/compose'),
        const SingleActivator(LogicalKeyboardKey.keyS, control: true):
            handleSyncTap,
        const SingleActivator(LogicalKeyboardKey.comma, control: true): () =>
            context.push('/settings'),
        const SingleActivator(LogicalKeyboardKey.digit1, control: true): () =>
            _onTabTap(0),
        const SingleActivator(LogicalKeyboardKey.digit2, control: true): () =>
            _onTabTap(1),
        const SingleActivator(LogicalKeyboardKey.digit3, control: true): () =>
            _onTabTap(2),
        const SingleActivator(LogicalKeyboardKey.digit4, control: true): () =>
            _onTabTap(3),
        const SingleActivator(LogicalKeyboardKey.digit5, control: true): () =>
            _onTabTap(4),
      },
      child: Focus(
        autofocus: isDesktop,
        child: shellBody,
      ),
    );
  }
}

class _NavTab {
  final String path;
  final IconData icon;
  final String label;
  final String shortcutHint;
  const _NavTab({
    required this.path,
    required this.icon,
    required this.label,
    required this.shortcutHint,
  });
}
