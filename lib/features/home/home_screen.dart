import 'package:flutter/foundation.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/update_checker.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

enum _FeedFilter { all, saved }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.scrollTopTrigger});

  final ValueListenable<int>? scrollTopTrigger;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _FeedFilter _filter = _FeedFilter.all;
  bool _isSearching = false;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    widget.scrollTopTrigger?.addListener(_handleScrollTopTrigger);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateChecker.check(context);
    });
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollTopTrigger != widget.scrollTopTrigger) {
      oldWidget.scrollTopTrigger?.removeListener(_handleScrollTopTrigger);
      widget.scrollTopTrigger?.addListener(_handleScrollTopTrigger);
    }
  }

  void _handleScrollTopTrigger() {
    if (!mounted || !_scrollCtrl.hasClients) return;
    if (_scrollCtrl.offset > 0) {
      _scrollCtrl.animateTo(
        0.0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      context.read<JournalProvider>().loadEntries();
    }
  }

  @override
  void dispose() {
    widget.scrollTopTrigger?.removeListener(_handleScrollTopTrigger);
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesQuery(EntryModel e, JournalProvider journal, String q) {
    if (q.isEmpty) return true;
    final lower = q.toLowerCase();
    if (e.body.toLowerCase().contains(lower)) return true;
    if (e.tags.any((t) => t.toLowerCase().contains(lower))) return true;
    final mood = findMoodMeta(e.moodId);
    if (mood != null && mood.label.toLowerCase().contains(lower)) return true;
    final replies = journal.repliesFor(e.id);
    if (replies.any((r) => r.body.toLowerCase().contains(lower))) return true;
    return false;
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchCtrl.clear();
        _searchQuery = '';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final settings = context.watch<SettingsProvider>();

    final filtered = journal.entries.where((e) {
      final matchesTab = switch (_filter) {
        _FeedFilter.all => true,
        _FeedFilter.saved => e.isSaved,
      };
      if (!matchesTab) return false;
      return _matchesQuery(e, journal, _searchQuery);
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
        actions: [
          IconButton(
            onPressed: _toggleSearch,
            tooltip: _isSearching ? 'close search' : 'search daets',
            icon: Icon(
              _isSearching ? CupertinoIcons.xmark : CupertinoIcons.search,
              color: AppColors.textPrimary,
              size: 21,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isSearching)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'search daets, #tags, mood...',
                  prefixIcon: const Icon(
                    CupertinoIcons.search,
                    size: 18,
                    color: AppColors.textHint,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 18,
                            color: AppColors.textHint,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ),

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
                    label: 'all',
                    selected: _filter == _FeedFilter.all,
                    onTap: () => setState(() => _filter = _FeedFilter.all),
                  ),
                  _FilterTab(
                    label: 'saved',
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
                        emoji: _searchQuery.isNotEmpty
                            ? '🔍'
                            : (_filter == _FeedFilter.all ? '🌸' : '✨'),
                        title: _searchQuery.isNotEmpty
                            ? 'no matching daets'
                            : (_filter == _FeedFilter.all
                                  ? 'your timeline is quiet'
                                  : 'nothing here yet'),
                        subtitle: _searchQuery.isNotEmpty
                            ? 'try another keyword, #tag, or mood ✨'
                            : (_filter == _FeedFilter.all
                                  ? 'tap the + button below to write your first daet.'
                                  : 'tap Save on any daet to collect it here.'),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.dustyRose,
                    backgroundColor: AppColors.cardBg,
                    onRefresh: () async {
                      await journal.loadEntries();
                      if (mounted) setState(() {});
                    },
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: ListView.separated(
                        controller: _scrollCtrl,
                        key: ValueKey(
                          '${_filter.name}-${_searchQuery.hashCode}-${filtered.length}',
                        ),
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final entry = filtered[i];
                          final quotedEntry = entry.quotedEntryId != null
                              ? journal.getEntryById(entry.quotedEntryId!)
                              : null;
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
                              quotedEntry: quotedEntry,
                              onTapQuoted: quotedEntry != null
                                  ? () =>
                                        context.push('/tweet/${quotedEntry.id}')
                                  : null,
                              onTap: () => context.push('/tweet/${entry.id}'),
                              onReply: () => context.push('/tweet/${entry.id}'),
                              onRetweet: () => journal.toggleRetweet(entry.id),
                              onQuoteEcho: () =>
                                  context.push('/compose?quoteId=${entry.id}'),
                              onSave: () => journal.toggleSave(entry.id),
                              onDelete: () async {
                                final confirmed = await showDaeriConfirmDialog(
                                  context,
                                  title: 'delete this daets?',
                                  message: 'this daets and its replies will be permanently removed.',
                                );
                                if (confirmed && context.mounted) {
                                  await journal.deleteEntry(entry.id);
                                  if (context.mounted) {
                                    DaeriToast.show(
                                      context,
                                      message: 'daets deleted',
                                      type: DaeriToastType.info,
                                    );
                                  }
                                }
                              },
                              onHashtagTap: (tag) {
                                setState(() {
                                  _isSearching = true;
                                  _searchCtrl.text = tag;
                                  _searchQuery = tag;
                                });
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: DaeriFloatingAddButton(
        tooltip: 'new journal tweet',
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
