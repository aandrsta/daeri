import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
  ],
);

// ─────────────────────────────────────────────────────────────────────────────
// App Shell with Bottom Navigation Bar (Home · Habits · Profile)
// ─────────────────────────────────────────────────────────────────────────────
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  static const _tabs = [
    _NavTab(path: '/', icon: CupertinoIcons.house_fill, label: 'Home'),
    _NavTab(
      path: '/habits',
      icon: CupertinoIcons.checkmark_circle,
      label: 'Habits',
    ),
    _NavTab(path: '/profile', icon: CupertinoIcons.person_fill, label: 'Profile'),
  ];

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final idx = _tabs.indexWhere((t) => t.path == location);
    return idx < 0 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFF0E6F0), width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex(context),
          onDestinationSelected: (i) => context.go(_tabs[i].path),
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
