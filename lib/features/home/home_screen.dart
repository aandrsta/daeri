import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/sync/sync_models.dart';
import '../../core/sync/sync_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/daet_link_parser.dart';
import '../../core/utils/update_checker.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';
import '../settings/sync_settings_sheet.dart';
import 'day_recap_sheet.dart';

enum _FeedFilter { all, saved }

enum _MediaTypeFilter { all, photos, videos, songs, voice, places, pinned }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.scrollTopTrigger});

  final ValueListenable<int>? scrollTopTrigger;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _FeedFilter _filter = _FeedFilter.all;
  _MediaTypeFilter _mediaFilter = _MediaTypeFilter.all;
  String? _moodFilter;
  String? _hashtagFilter;
  String? _locationFilter;
  DateTime? _jumpDate;
  bool _isSearching = false;
  bool _showFilters = false;
  final _searchCtrl = TextEditingController();
  final _allScrollCtrl = ScrollController();
  final _savedScrollCtrl = ScrollController();
  String _searchQuery = '';

  ScrollController get _activeScrollCtrl =>
      _filter == _FeedFilter.all ? _allScrollCtrl : _savedScrollCtrl;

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
    final ctrl = _activeScrollCtrl;
    if (!mounted || !ctrl.hasClients) return;
    if (ctrl.offset > 0) {
      ctrl.animateTo(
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
    _allScrollCtrl.dispose();
    _savedScrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesQuery(EntryModel e, JournalProvider journal, String q) {
    if (q.isEmpty) return true;
    final lower = q.toLowerCase();
    if (e.isLockedCapsule) return 'time capsule'.contains(lower);
    if (e.body.toLowerCase().contains(lower)) return true;
    if (e.tags.any((t) => t.toLowerCase().contains(lower))) return true;
    if ((e.locationName ?? '').toLowerCase().contains(lower)) return true;
    if ((e.locationAddress ?? '').toLowerCase().contains(lower)) return true;
    final mood = findMoodMeta(e.moodId);
    if (mood != null && mood.label.toLowerCase().contains(lower)) return true;
    final weather = findWeatherMeta(e.weatherId);
    if (weather != null && weather.label.toLowerCase().contains(lower)) {
      return true;
    }
    final replies = journal.repliesFor(e.id);
    if (replies.any(
      (r) =>
          r.body.toLowerCase().contains(lower) ||
          (r.locationName ?? '').toLowerCase().contains(lower) ||
          (r.locationAddress ?? '').toLowerCase().contains(lower),
    )) {
      return true;
    }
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

  Future<void> _pickCalendarJump() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _jumpDate ?? now,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked != null && mounted) {
      await DayRecapSheet.show(
        context,
        date: picked,
        onFilterFeedToDate: () {
          if (mounted) setState(() => _jumpDate = picked);
        },
      );
    }
  }

  bool get _hasActiveSubFilter => _activeFilterCount > 0;

  int get _activeFilterCount {
    var count = 0;
    if (_mediaFilter != _MediaTypeFilter.all) count++;
    if (_moodFilter != null) count++;
    if (_hashtagFilter != null) count++;
    if (_locationFilter != null) count++;
    if (_jumpDate != null) count++;
    return count;
  }

  void _clearAllFilters() {
    setState(() {
      _mediaFilter = _MediaTypeFilter.all;
      _moodFilter = null;
      _hashtagFilter = null;
      _locationFilter = null;
      _jumpDate = null;
    });
  }

  IconData _mediaFilterIcon(_MediaTypeFilter f) => switch (f) {
    _MediaTypeFilter.all => CupertinoIcons.square_grid_2x2,
    _MediaTypeFilter.photos => CupertinoIcons.photo,
    _MediaTypeFilter.videos => CupertinoIcons.play_rectangle,
    _MediaTypeFilter.songs => CupertinoIcons.music_note_2,
    _MediaTypeFilter.voice => CupertinoIcons.mic,
    _MediaTypeFilter.places => CupertinoIcons.placemark,
    _MediaTypeFilter.pinned => CupertinoIcons.pin,
  };

  Future<void> _copyEntryLink(String entryId) async {
    await Clipboard.setData(
      ClipboardData(text: DaetLinkParser.format(entryId)),
    );
    if (mounted) {
      DaeriToast.show(context, message: 'daets link copied');
    }
  }

  void _openEntry(EntryModel? target) {
    if (target == null) return;
    if (target.isLockedCapsule) {
      DaeriToast.show(
        context,
        message:
            'time capsule sealed until ${DateFormat('MMM d, yyyy').format(target.unlockAt!).toLowerCase()}',
        type: DaeriToastType.info,
      );
      return;
    }
    context.push('/tweet/${target.id}');
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final settings = context.watch<SettingsProvider>();
    RollcallProvider? rollcall;
    try {
      rollcall = context.watch<RollcallProvider>();
    } on ProviderNotFoundException {
      rollcall = null;
    }
    final memories = journal.onThisDayEntries;

    final filtered = journal.entries.where((e) {
      final matchesTab = switch (_filter) {
        _FeedFilter.all => true,
        _FeedFilter.saved => e.isSaved,
      };
      if (!matchesTab) return false;

      final matchesMedia = switch (_mediaFilter) {
        _MediaTypeFilter.all => true,
        _MediaTypeFilter.photos => e.imagePaths.isNotEmpty,
        _MediaTypeFilter.videos => e.videoPaths.isNotEmpty,
        _MediaTypeFilter.songs =>
          e.songTitle != null && e.songTitle!.isNotEmpty,
        _MediaTypeFilter.voice =>
          e.voiceNotePath != null && e.voiceNotePath!.isNotEmpty,
        _MediaTypeFilter.places =>
          e.location != null ||
              journal.repliesFor(e.id).any((r) => r.location != null),
        _MediaTypeFilter.pinned => e.isPinned,
      };
      if (!matchesMedia) return false;

      if (_moodFilter != null && e.moodId != _moodFilter) return false;

      if (_hashtagFilter != null &&
          !_matchesQuery(e, journal, _hashtagFilter!)) {
        return false;
      }

      if (_locationFilter != null) {
        final target = _locationFilter!.toLowerCase();
        final entryMatches =
            (e.locationName ?? '').trim().toLowerCase() == target;
        final replyMatches = journal
            .repliesFor(e.id)
            .any((r) => (r.locationName ?? '').trim().toLowerCase() == target);
        if (!entryMatches && !replyMatches) return false;
      }

      if (_jumpDate != null) {
        final d = e.createdAt;
        if (d.year != _jumpDate!.year ||
            d.month != _jumpDate!.month ||
            d.day != _jumpDate!.day) {
          return false;
        }
      }

      return _matchesQuery(e, journal, _searchQuery);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leadingWidth: 96,
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => context.push('/albums'),
              tooltip: 'scrapbook albums',
              icon: const Icon(CupertinoIcons.book_fill, size: 21),
            ),
            IconButton(
              onPressed: () => ThrowbackMemorySheet.show(context),
              tooltip: 'random throwback',
              icon: const Icon(CupertinoIcons.sparkles, size: 20),
            ),
          ],
        ),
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
            onPressed: () => setState(() => _showFilters = !_showFilters),
            tooltip: 'filter feed',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: (_showFilters || _hasActiveSubFilter)
                      ? BoxDecoration(
                          color: AppColors.dustyRose.withAlpha(
                            context.isDark ? 65 : 95,
                          ),
                          shape: BoxShape.circle,
                        )
                      : null,
                  child: const Icon(
                    CupertinoIcons.slider_horizontal_3,
                    size: 21,
                  ),
                ),
                if (_activeFilterCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: const BoxDecoration(
                        color: AppColors.roseDark,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$_activeFilterCount',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: _toggleSearch,
            tooltip: _isSearching ? 'close search' : 'search daets',
            icon: Icon(
              _isSearching ? CupertinoIcons.xmark : CupertinoIcons.search,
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
                  hintText: 'search daets, #tags, places, mood...',
                  prefixIcon: Icon(
                    CupertinoIcons.search,
                    size: 18,
                    color: context.daeriColors.textHint,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 18,
                            color: context.daeriColors.textHint,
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: DaeriSegmentBar<_FeedFilter>(
              options: const [
                DaeriSegmentOption(value: _FeedFilter.all, label: 'all'),
                DaeriSegmentOption(value: _FeedFilter.saved, label: 'saved'),
              ],
              selected: _filter,
              onChanged: (v) => setState(() => _filter = v),
            ),
          ),

          // Collapsible Date, Media & Mood Pill Filter Tray
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: (_showFilters || _hasActiveSubFilter)
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: context.daeriColors.surfaceAlt.withAlpha(
                          context.isDark ? 175 : 220,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: context.daeriColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _FadeHorizontalStrip(
                            child: Row(
                              children: [
                                DaeriFilterChip(
                                  label: _jumpDate != null
                                      ? DateFormat('d MMM yyyy')
                                            .format(_jumpDate!)
                                            .toLowerCase()
                                      : 'date',
                                  icon: CupertinoIcons.calendar,
                                  selected: _jumpDate != null,
                                  trailingIcon: _jumpDate != null
                                      ? CupertinoIcons.xmark
                                      : null,
                                  onTrailingTap: _jumpDate != null
                                      ? () => setState(() => _jumpDate = null)
                                      : null,
                                  onTap: _pickCalendarJump,
                                ),
                                const SizedBox(width: 6),
                                if (_jumpDate != null) ...[
                                  DaeriFilterChip(
                                    label: 'day recap',
                                    icon: CupertinoIcons.book,
                                    selected: false,
                                    onTap: () => DayRecapSheet.show(
                                      context,
                                      date: _jumpDate!,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                if (_hasActiveSubFilter) ...[
                                  DaeriFilterChip(
                                    label: 'clear all',
                                    icon: CupertinoIcons.arrow_counterclockwise,
                                    selected: false,
                                    onTap: _clearAllFilters,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                if (_hashtagFilter != null) ...[
                                  DaeriFilterChip(
                                    label: _hashtagFilter!,
                                    icon: CupertinoIcons.number,
                                    selected: true,
                                    trailingIcon: CupertinoIcons.xmark,
                                    onTap: () =>
                                        setState(() => _hashtagFilter = null),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                if (_locationFilter != null) ...[
                                  DaeriFilterChip(
                                    label: _locationFilter!,
                                    icon: CupertinoIcons.placemark_fill,
                                    selected: true,
                                    trailingIcon: CupertinoIcons.xmark,
                                    onTap: () =>
                                        setState(() => _locationFilter = null),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                for (final f in _MediaTypeFilter.values) ...[
                                  DaeriFilterChip(
                                    label: f.name,
                                    icon: _mediaFilterIcon(f),
                                    selected: _mediaFilter == f,
                                    onTap: () =>
                                        setState(() => _mediaFilter = f),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                if (_mediaFilter == _MediaTypeFilter.songs) ...[
                                  DaeriFilterChip(
                                    label: 'open mixtape',
                                    icon: CupertinoIcons.music_albums,
                                    selected: false,
                                    onTap: () => context.push('/mixtape'),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                if (_mediaFilter ==
                                    _MediaTypeFilter.places) ...[
                                  DaeriFilterChip(
                                    label: 'memory pinboard',
                                    icon: CupertinoIcons.map,
                                    selected: false,
                                    onTap: () => context.push('/places'),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                              ],
                            ),
                          ),
                          if (_showFilters) ...[
                            const SizedBox(height: 7),
                            _FadeHorizontalStrip(
                              child: Row(
                                children: [
                                  DaeriFilterChip(
                                    label: 'any mood',
                                    icon: CupertinoIcons.sparkles,
                                    selected: _moodFilter == null,
                                    onTap: () =>
                                        setState(() => _moodFilter = null),
                                  ),
                                  const SizedBox(width: 6),
                                  for (final m in kMoodOptions) ...[
                                    DaeriFilterChip(
                                      label: m.label,
                                      leading: Text(
                                        m.emoji,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      selected: _moodFilter == m.id,
                                      onTap: () => setState(
                                        () => _moodFilter = _moodFilter == m.id
                                            ? null
                                            : m.id,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Weekly Rollcall Invite Banner (dismissible for this week)
          if (rollcall != null &&
              rollcall.shouldShowHomeBanner &&
              _filter == _FeedFilter.all &&
              !_hasActiveSubFilter &&
              _searchQuery.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _RollcallInviteBanner(
                prompt: RollcallProvider.promptForWeek(rollcall.now),
                streak: rollcall.currentStreak,
                onTap: () => context.push('/rollcall'),
                onDismiss: () => rollcall!.dismissBannerForThisWeek(),
              ),
            ),

          // "On This Day" Memories Banner
          if (memories.isNotEmpty &&
              _filter == _FeedFilter.all &&
              !_hasActiveSubFilter &&
              _searchQuery.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _OnThisDayBanner(
                memories: memories,
                onTapEntry: (entry) => context.push('/tweet/${entry.id}'),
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
                            ? 'try another keyword, #tag, or mood'
                            : (_filter == _FeedFilter.all
                                  ? 'tap the + button below to write your first daets.'
                                  : 'tap save on any daets to collect it here.'),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.dustyRose,
                    backgroundColor: context.daeriColors.cardBg,
                    onRefresh: () async {
                      SyncProvider? sync;
                      try {
                        sync = context.read<SyncProvider>();
                      } on ProviderNotFoundException {
                        sync = null;
                      }
                      if (sync != null && sync.isSignedIn) {
                        final res = await sync.syncNow();
                        if (context.mounted &&
                            res.outcome == SyncOutcome.conflict) {
                          await SyncSettingsSheet.show(context);
                        }
                      }
                      await journal.loadEntries();
                      if (mounted) setState(() {});
                    },
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: ListView.separated(
                        controller: _activeScrollCtrl,
                        key: PageStorageKey('home_feed_${_filter.name}'),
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
                              onTap: () {
                                if (entry.isLockedCapsule) {
                                  DaeriToast.show(
                                    context,
                                    message:
                                        'time capsule sealed until ${DateFormat('MMM d, yyyy').format(entry.unlockAt!).toLowerCase()}',
                                    type: DaeriToastType.info,
                                  );
                                  return;
                                }
                                context.push('/tweet/${entry.id}');
                              },
                              onReply: () {
                                if (entry.isLockedCapsule) {
                                  DaeriToast.show(
                                    context,
                                    message: 'unseals on its target date',
                                    type: DaeriToastType.info,
                                  );
                                  return;
                                }
                                context.push('/tweet/${entry.id}');
                              },
                              onRetweet: () => journal.toggleRetweet(entry.id),
                              onQuoteEcho: () =>
                                  context.push('/compose?quoteId=${entry.id}'),
                              onSave: () => journal.toggleSave(entry.id),
                              onCopyLink: () => _copyEntryLink(entry.id),
                              resolveLinkedEntry: journal.getEntryById,
                              onTapLinkedEntry: (id) =>
                                  _openEntry(journal.getEntryById(id)),
                              onLocationTap: (loc) => setState(
                                () => _locationFilter = loc.name
                                    .trim()
                                    .toLowerCase(),
                              ),
                              onEdit:
                                  settings.allowEditDaets &&
                                      !entry.isLockedCapsule
                                  ? () =>
                                        context.push('/compose?editId=${entry.id}')
                                  : null,
                              onPin: () async {
                                final wasPinned = entry.isPinned;
                                await journal.togglePin(entry.id);
                                if (context.mounted) {
                                  DaeriToast.show(
                                    context,
                                    message: wasPinned
                                        ? 'daets unpinned'
                                        : 'daets pinned to top',
                                  );
                                }
                              },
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
                                FocusScope.of(context).unfocus();
                                setState(() {
                                  _hashtagFilter = _hashtagFilter == tag
                                      ? null
                                      : tag;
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

class _FadeHorizontalStrip extends StatelessWidget {
  const _FadeHorizontalStrip({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Colors.white, Colors.white, Colors.transparent],
        stops: [0.0, 0.92, 1.0],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: 12),
        child: child,
      ),
    );
  }
}

class _RollcallInviteBanner extends StatelessWidget {
  const _RollcallInviteBanner({
    required this.prompt,
    required this.streak,
    required this.onTap,
    required this.onDismiss,
  });

  final String prompt;
  final int streak;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final streakSuffix = streak > 0 ? ' · ${streak}w streak' : '';
    return DaeriCard(
      onTap: onTap,
      color: c.surfaceAlt,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.lavender.withAlpha(c.isDark ? 70 : 110),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text('📸', style: TextStyle(fontSize: 17)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'sunday rollcall$streakSuffix',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.roseText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  prompt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          DaeriChip(
            label: 'pick',
            color: AppColors.roseDark,
            textColor: Colors.white,
            onTap: onTap,
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onDismiss,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(CupertinoIcons.xmark, size: 14, color: c.textHint),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnThisDayBanner extends StatelessWidget {
  const _OnThisDayBanner({required this.memories, required this.onTapEntry});

  final List<EntryModel> memories;
  final ValueChanged<EntryModel> onTapEntry;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final latest = memories.first;
    final yearsAgo = DateTime.now().year - latest.createdAt.year;
    final yearLabel = yearsAgo == 1 ? '1 year ago' : '$yearsAgo years ago';
    final extra = memories.length > 1 ? ' · +${memories.length - 1} more' : '';

    return DaeriCard(
      onTap: () => onTapEntry(latest),
      color: c.surfaceAlt,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.dustyRose.withAlpha(c.isDark ? 70 : 110),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('🕰️', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'on this day · $yearLabel$extra',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.roseText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  latest.body.replaceAll('\n', ' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Icon(CupertinoIcons.chevron_right, size: 16, color: c.roseText),
        ],
      ),
    );
  }
}
