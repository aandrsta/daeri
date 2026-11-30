import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/anime/add_media_review_screen.dart';
import '../features/anime/anime_screen.dart';
import '../features/anime/media_detail_screen.dart';
import '../features/compose/compose_screen.dart';
import '../features/habits/habits_screen.dart';
import '../features/home/home_screen.dart';
import '../features/home/tweet_detail_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/profile_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/habits', builder: (_, _) => const HabitsScreen()),
        GoRoute(path: '/media', builder: (_, _) => const AnimeScreen()),
        GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      ],
    ),
    // Full-page compose route (outside ShellRoute so bottom bar is hidden)
    GoRoute(
      path: '/compose',
      builder: (_, state) => ComposeScreen(
        quotedEntryId: state.uri.queryParameters['quoteId'],
      ),
    ),
    GoRoute(
      path: '/tweet/:id',
      builder: (_, state) =>
          TweetDetailScreen(entryId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/profile/edit',
      builder: (_, _) => const EditProfileScreen(),
    ),
    GoRoute(
      path: '/media/add',
      builder: (_, state) => AddMediaReviewScreen(
        isScreens: state.uri.queryParameters['screens'] != '0',
        initialQuery: state.uri.queryParameters['q'] ?? '',
      ),
    ),
    GoRoute(
      path: '/media/detail',
      builder: (_, state) {
        final extra = state.extra;
        if (extra is Map<String, dynamic>) {
          return MediaDetailScreen(
            entry: extra['entry'],
            catalogItem: extra['catalogItem'] as Map<String, dynamic>?,
            mediaType: extra['mediaType'] as String?,
          );
        }
        return const AnimeScreen();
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
      path: '/habits',
      icon: CupertinoIcons.checkmark_circle,
      label: 'habits',
    ),
    _NavTab(
      path: '/media',
      icon: CupertinoIcons.film,
      label: 'media',
    ),
    _NavTab(
      path: '/profile',
      icon: CupertinoIcons.person_fill,
      label: 'profile',
    ),
  ];

  late final PageController _pageCtrl;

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
    _pageCtrl.dispose();
    super.dispose();
  }

  void _onSwipe(int page, BuildContext context) {
    context.go(_tabs[page].path);
  }

  @override
  Widget build(BuildContext context) {
    final currentIdx = _selectedIndex(context);

    // Keep PageView in sync with router without animating on deep-link pushes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pageCtrl.hasClients &&
          _pageCtrl.page?.round() != currentIdx) {
        _pageCtrl.jumpToPage(currentIdx);
      }
    });

    return Scaffold(
      body: PageView(
        controller: _pageCtrl,
        onPageChanged: (i) => _onSwipe(i, context),
        // Use the router-driven child for the current page; other pages are
        // built lazily by their own GoRoute builder.
        children: [
          currentIdx == 0 ? widget.child : const HomeScreen(),
          currentIdx == 1 ? widget.child : const HabitsScreen(),
          currentIdx == 2 ? widget.child : const AnimeScreen(),
          currentIdx == 3 ? widget.child : const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFF0E6F0), width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: currentIdx,
          onDestinationSelected: (i) {
            context.go(_tabs[i].path);
            _pageCtrl.animateToPage(
              i,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeInOutCubic,
            );
          },
          destinations: _tabs
              .map(
                (t) => NavigationDestination(
                  icon: Icon(t.icon),
                  label: t.label,
                ),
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
