import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'theme/theme.dart';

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
import '../features/plant/plant_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/uploaded_media_screen.dart';
import '../features/quest/quest_screen.dart';
import '../features/settings/settings_screen.dart';

CustomTransitionPage<void> _slideFadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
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
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (_, state) =>
              const NoTransitionPage(child: HomeScreen()),
        ),
        GoRoute(
          path: '/health',
          pageBuilder: (_, state) =>
              const NoTransitionPage(child: HealthScreen()),
        ),
        GoRoute(
          path: '/quest',
          pageBuilder: (_, state) =>
              const NoTransitionPage(child: QuestScreen()),
        ),
        GoRoute(
          path: '/media',
          pageBuilder: (_, state) =>
              const NoTransitionPage(child: AnimeScreen()),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (_, state) =>
              const NoTransitionPage(child: ProfileScreen()),
        ),
      ],
    ),
    // Full-page compose route (outside ShellRoute so bottom bar is hidden)
    GoRoute(
      path: '/compose',
      pageBuilder: (_, state) => _slideFadePage(
        state,
        ComposeScreen(quotedEntryId: state.uri.queryParameters['quoteId']),
      ),
    ),
    GoRoute(
      path: '/tweet/:id',
      pageBuilder: (_, state) => _slideFadePage(
        state,
        TweetDetailScreen(entryId: state.pathParameters['id']!),
      ),
    ),
    GoRoute(
      path: '/albums',
      pageBuilder: (_, state) =>
          _slideFadePage(state, const DaetAlbumsScreen()),
    ),
    GoRoute(
      path: '/profile/edit',
      pageBuilder: (_, state) =>
          _slideFadePage(state, const EditProfileScreen()),
    ),
    GoRoute(
      path: '/profile/media',
      pageBuilder: (_, state) =>
          _slideFadePage(state, const UploadedMediaScreen()),
    ),
    GoRoute(
      path: '/expenses',
      pageBuilder: (_, state) =>
          _slideFadePage(state, const ExpenseScreen()),
    ),
    GoRoute(
      path: '/plant',
      pageBuilder: (_, state) => _slideFadePage(state, const PlantScreen()),
    ),
    GoRoute(
      path: '/codex',
      pageBuilder: (_, state) => _slideFadePage(
        state,
        CodexScreen(
          initialTab: CodexTab.fromQuery(state.uri.queryParameters['tab']),
        ),
      ),
    ),
    GoRoute(
      path: '/badges',
      pageBuilder: (_, state) => _slideFadePage(state, const BadgesScreen()),
    ),
    GoRoute(
      path: '/achievements',
      pageBuilder: (_, state) => _slideFadePage(state, const BadgesScreen()),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (_, state) => _slideFadePage(state, const SettingsScreen()),
    ),
    GoRoute(
      path: '/media/add',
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

// ─────────────────────────────────────────────────────────────────────────────
// App Shell with swipe PageView + synced Bottom Navigation
// ─────────────────────────────────────────────────────────────────────────────
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _tabs = [
    _NavTab(path: '/', icon: CupertinoIcons.house_fill, label: 'home'),
    _NavTab(
      path: '/health',
      icon: CupertinoIcons.heart_fill,
      label: 'health',
    ),
    _NavTab(
      path: '/quest',
      icon: CupertinoIcons.shield_fill,
      label: 'quest',
    ),
    _NavTab(path: '/media', icon: CupertinoIcons.film, label: 'media'),
    _NavTab(
      path: '/profile',
      icon: CupertinoIcons.person_fill,
      label: 'profile',
    ),
  ];

  late final PageController _pageCtrl;
  final ValueNotifier<int> _homeScrollTopTrigger = ValueNotifier<int>(0);
  bool _isAnimatingTab = false;

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final idx = _tabs.indexWhere((t) => t.path == location);
    return idx < 0 ? 0 : idx;
  }

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController();
  }

  @override
  void dispose() {
    _homeScrollTopTrigger.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  void _onSwipe(int page, BuildContext context) {
    if (_isAnimatingTab) return;
    context.go(_tabs[page].path);
  }

  Future<void> _onTabTap(int i, BuildContext context) async {
    if (_isAnimatingTab) return;
    final currentIdx = _selectedIndex(context);
    if (i == 0 && currentIdx == 0) {
      _homeScrollTopTrigger.value++;
      return;
    }
    _isAnimatingTab = true;
    context.go(_tabs[i].path);
    if (_pageCtrl.hasClients) {
      await _pageCtrl.animateToPage(
        i,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    _isAnimatingTab = false;
  }

  @override
  Widget build(BuildContext context) {
    final currentIdx = _selectedIndex(context);

    // Keep PageView in sync with router on external deep-links without
    // interrupting active tap animations.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isAnimatingTab &&
          _pageCtrl.hasClients &&
          _pageCtrl.page?.round() != currentIdx) {
        _pageCtrl.jumpToPage(currentIdx);
      }
    });

    return Scaffold(
      body: PageView(
        controller: _pageCtrl,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (i) => _onSwipe(i, context),
        children: [
          HomeScreen(
            key: const PageStorageKey('tab_home'),
            scrollTopTrigger: _homeScrollTopTrigger,
          ),
          const HealthScreen(key: PageStorageKey('tab_health')),
          const QuestScreen(key: PageStorageKey('tab_quest')),
          const AnimeScreen(key: PageStorageKey('tab_media')),
          const ProfileScreen(key: PageStorageKey('tab_profile')),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFF0E6F0), width: 1)),
        ),
        child: NavigationBar(
          height: context.textScaledHeight(72),
          selectedIndex: currentIdx,
          onDestinationSelected: (i) => _onTabTap(i, context),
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
}

class _NavTab {
  final String path;
  final IconData icon;
  final String label;
  const _NavTab({required this.path, required this.icon, required this.label});
}
