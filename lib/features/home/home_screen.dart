import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/update_checker.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

enum _FeedFilter { all, saved }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _FeedFilter _filter = _FeedFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateChecker.check(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final settings = context.watch<SettingsProvider>();

    final filtered = journal.entries.where((e) {
      return switch (_filter) {
        _FeedFilter.all => true,
        _FeedFilter.saved => e.isSaved,
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          'daeri',
          style: AppTextStyles.displayMedium.copyWith(
            color: AppColors.roseDark,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: Column(
        children: [
          // Filter Tabs: All / Saved
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  _FilterTab(
                    label: 'All',
                    selected: _filter == _FeedFilter.all,
                    onTap: () => setState(() => _filter = _FeedFilter.all),
                  ),
                  _FilterTab(
                    label: 'Saved',
                    selected: _filter == _FeedFilter.saved,
                    onTap: () => setState(() => _filter = _FeedFilter.saved),
                  ),
                ],
              ),
            ),
          ),

          // Timeline
          Expanded(
            child: journal.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: DaeriEmptyState(
                        emoji: _filter == _FeedFilter.all ? '🌸' : '✨',
                        title: _filter == _FeedFilter.all
                            ? 'Your timeline is quiet'
                            : 'Nothing here yet',
                        subtitle: _filter == _FeedFilter.all
                            ? 'Tap the + button below to write your first tweet.'
                            : 'Tap Echo or Save on any card to collect it here.',
                      ),
                    ),
                  )
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: ListView.separated(
                      key: ValueKey('${_filter.name}-${filtered.length}'),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final entry = filtered[i];
                        return TweenAnimationBuilder<double>(
                          key: ValueKey(entry.id),
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: Duration(
                            milliseconds: (240 + (i * 35)).clamp(240, 450),
                          ),
                          curve: Curves.easeOutCubic,
                          builder: (_, val, child) => Opacity(
                            opacity: val,
                            child: Transform.translate(
                              offset: Offset(0, (1 - val) * 12),
                              child: child,
                            ),
                          ),
                          child: TweetCard(
                            entry: entry,
                            displayName: settings.displayName,
                            nickname: settings.nickname,
                            avatarEmoji: settings.avatarEmoji,
                            avatarImagePath: settings.avatarImagePath,
                            replyCount: journal.replyCountFor(entry.id),
                            onTap: () => context.push('/tweet/${entry.id}'),
                            onReply: () => context.push('/tweet/${entry.id}'),
                            onRetweet: () => journal.toggleRetweet(entry.id),
                            onSave: () => journal.toggleSave(entry.id),
                            onDelete: () => journal.deleteEntry(entry.id),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: DaeriFloatingAddButton(
        tooltip: 'New journal tweet',
        onPressed: () => context.push('/compose'),
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.dustyRose.withAlpha(110)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.labelSmall.copyWith(
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
