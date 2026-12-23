import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'media_review_widgets.dart';
import 'media_wrapped_sheet.dart';

enum _MediaSort { newest, watchedAt, highestRated, title }

// ─────────────────────────────────────────────────────────────────────────────
// MediaScreen — Letterboxd-style kawaii review diary
// ─────────────────────────────────────────────────────────────────────────────
class AnimeScreen extends StatefulWidget {
  const AnimeScreen({super.key});

  @override
  State<AnimeScreen> createState() => _AnimeScreenState();
}

class _AnimeScreenState extends State<AnimeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  final Set<int> _visitedTabs = {0};
  bool _isSearching = false;
  String _searchQuery = '';
  String _statusFilter = 'all';
  _MediaSort _sort = _MediaSort.newest;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (!_tab.indexIsChanging) {
        _visitedTabs.add(_tab.index);
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = context.watch<MediaProvider>();
    final allItems = media.items;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          'daeri',
          style: AppTextStyles.displayMedium.copyWith(
            color: AppColors.roseDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'media wrapped',
            icon: const Icon(CupertinoIcons.chart_bar_alt_fill, size: 20),
            onPressed: () => MediaWrappedSheet.show(context, allItems),
          ),
          if (allItems.isNotEmpty || _isSearching)
            IconButton(
              tooltip: _isSearching ? 'close search' : 'filter your diary',
              icon: Icon(
                _isSearching ? CupertinoIcons.xmark : CupertinoIcons.search,
              ),
              onPressed: () {
                setState(() {
                  _isSearching = !_isSearching;
                  if (!_isSearching) {
                    _searchQuery = '';
                  }
                });
              },
            ),
        ],
      ),
      body: Column(
        children: [
          if (_isSearching)
            DaeriSearchField(
              placeholder: 'search titles, reviews, #tags',
              onChanged: (query) => setState(() => _searchQuery = query),
            ),

          // Filter bar: watchs / reads
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: DaeriSegmentBar<int>(
              options: const [
                DaeriSegmentOption(value: 0, label: 'watchs'),
                DaeriSegmentOption(value: 1, label: 'reads'),
              ],
              selected: _tab.index,
              onChanged: (i) {
                _visitedTabs.add(i);
                _tab.animateTo(i);
              },
            ),
          ),

          // Status filter chips + sort button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final s in ['all', ...kMediaStatuses])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: DaeriFilterChip(
                              label: s == 'all'
                                  ? s
                                  : mediaStatusLabel(s, _tab.index == 0),
                              selected: _statusFilter == s,
                              activeColor: context.isDark
                                  ? Color.alphaBlend(
                                      AppColors.roseDark.withAlpha(125),
                                      context.daeriColors.cardBg,
                                    )
                                  : AppColors.dustyRose,
                              activeTextColor: context.isDark
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              onTap: () => setState(() => _statusFilter = s),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'sort diary',
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _pickSort,
                    child: Icon(
                      CupertinoIcons.arrow_up_arrow_down_circle,
                      size: 25,
                      color: context.daeriColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content (IndexedStack preserves scroll & state across watchs/reads tabs)
          Expanded(
            child: IndexedStack(
              index: _tab.index,
              children: [
                _buildTabGrid(context, tabIdx: 0, allItems: allItems),
                if (_visitedTabs.contains(1))
                  _buildTabGrid(context, tabIdx: 1, allItems: allItems)
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: DaeriFloatingAddButton(
          tooltip: 'write a review',
          onPressed: () => _openAddReview(context, _tab.index == 0),
        ),
      ),
    );
  }

  Future<void> _pickSort() async {
    final labels = {
      _MediaSort.newest: 'newest',
      _MediaSort.watchedAt: _tab.index == 0 ? 'watched at' : 'read at',
      _MediaSort.highestRated: 'highest rated',
      _MediaSort.title: 'title a–z',
    };
    final choice = await showCupertinoModalPopup<_MediaSort>(
      context: context,
      semanticsDismissible: true,
      builder: (ctx) {
        final c = ctx.daeriColors;
        final text = Theme.of(ctx).textTheme.bodyLarge!;
        return CupertinoActionSheet(
          title: Text('sort diary', style: Theme.of(ctx).textTheme.labelLarge),
          actions: [
            for (final option in labels.entries)
              CupertinoActionSheetAction(
                onPressed: () => Navigator.of(ctx).pop(option.key),
                child: Semantics(
                  selected: option.key == _sort,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (option.key == _sort) ...[
                        Icon(
                          CupertinoIcons.check_mark,
                          color: c.roseText,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(child: Text(option.value, style: text)),
                    ],
                  ),
                ),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'cancel',
              style: text.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        );
      },
    );
    if (mounted && choice != null) setState(() => _sort = choice);
  }

  Widget _buildTabGrid(
    BuildContext context, {
    required int tabIdx,
    required List<MediaEntry> allItems,
  }) {
    final types = tabIdx == 0 ? ['anime', 'film'] : ['manga', 'book'];
    final items = allItems.where((m) {
      if (!types.contains(m.type)) return false;
      if (_statusFilter != 'all' && m.status != _statusFilter) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        return m.title.toLowerCase().contains(q) ||
            (m.review ?? '').toLowerCase().contains(q) ||
            m.tags.any((t) => t.toLowerCase().contains(q));
      }
      return true;
    }).toList();

    switch (_sort) {
      case _MediaSort.newest:
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case _MediaSort.watchedAt:
        items.sort((a, b) {
          final da = a.finishedAt ?? a.createdAt;
          final db = b.finishedAt ?? b.createdAt;
          return db.compareTo(da);
        });
      case _MediaSort.highestRated:
        items.sort((a, b) {
          final cmp = (b.rating ?? 0).compareTo(a.rating ?? 0);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        });
      case _MediaSort.title:
        items.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }

    return _MediaGrid(
      items: items,
      searchQuery: _searchQuery,
      isScreens: tabIdx == 0,
      onAddReview: () =>
          _openAddReview(context, tabIdx == 0, initialQuery: _searchQuery),
      onTap: (e) => _openDetailSheet(context, e),
      onQuickPlusOne: (e) =>
          context.read<MediaProvider>().stepProgress(e.id, 1),
    );
  }

  void _openAddReview(
    BuildContext context,
    bool isScreens, {
    String initialQuery = '',
  }) {
    final prov = context.read<MediaProvider>();
    final uri = Uri(
      path: '/media/add',
      queryParameters: {
        'screens': isScreens ? '1' : '0',
        if (initialQuery.trim().isNotEmpty) 'q': initialQuery.trim(),
      },
    );
    context.push(uri.toString()).then((_) {
      if (mounted) prov.loadMedia();
    });
  }

  void _openDetailSheet(BuildContext context, MediaEntry entry) {
    final prov = context.read<MediaProvider>();
    context.push('/media/detail', extra: {'entry': entry}).then((_) {
      if (mounted) prov.loadMedia();
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Media grid — 3-column Letterboxd-style cover grid
// ─────────────────────────────────────────────────────────────────────────────
class _MediaGrid extends StatelessWidget {
  const _MediaGrid({
    required this.items,
    required this.searchQuery,
    required this.isScreens,
    required this.onAddReview,
    required this.onTap,
    required this.onQuickPlusOne,
  });

  final List<MediaEntry> items;
  final String searchQuery;
  final bool isScreens;
  final VoidCallback onAddReview;
  final ValueChanged<MediaEntry> onTap;
  final ValueChanged<MediaEntry> onQuickPlusOne;

  String get _emptyEmoji => isScreens ? '🎬' : '📖';
  String get _emptyLabel =>
      isScreens ? 'no screens reviewed yet' : 'no reads reviewed yet';
  String get _emptyHint => isScreens
      ? 'tap + to log your first watch'
      : 'tap + to log your first read';

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return DaeriEmptyState(
        emoji: _emptyEmoji,
        title: _emptyLabel,
        subtitle: searchQuery.isNotEmpty
            ? 'no results for "$searchQuery"'
            : _emptyHint,
        action: ElevatedButton(
          onPressed: onAddReview,
          child: Text(
            searchQuery.isEmpty ? 'write a review' : 'review "$searchQuery"',
          ),
        ),
      );
    }

    return GridView.builder(
      key: PageStorageKey('media_grid_${isScreens ? 'watchs' : 'reads'}'),
      padding: EdgeInsets.fromLTRB(
        12,
        12,
        12,
        DaeriFloatingAddButton.scrollClearance(context),
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: context.adaptiveAspectRatio(2 / 3.55),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) => _MediaGridCell(
        entry: items[i],
        onTap: () => onTap(items[i]),
        onQuickPlusOne: () => onQuickPlusOne(items[i]),
      ),
    );
  }
}

class _MediaGridCell extends StatelessWidget {
  const _MediaGridCell({
    required this.entry,
    required this.onTap,
    required this.onQuickPlusOne,
  });
  final MediaEntry entry;
  final VoidCallback onTap;
  final VoidCallback onQuickPlusOne;

  String _fallback() {
    switch (entry.type) {
      case 'anime':
        return '🎌';
      case 'film':
        return '🎬';
      case 'manga':
        return '📖';
      default:
        return '📚';
    }
  }

  Widget _buildCover() {
    final url = entry.coverUrl ?? '';
    if (url.isEmpty) return _placeholder();
    return DaeriCachedImage(
      source: url,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      placeholder: _placeholder(),
    );
  }

  Widget _placeholder() => Container(
    width: double.infinity,
    height: double.infinity,
    color: AppColors.lavender.withAlpha(90),
    child: Center(
      child: Text(_fallback(), style: const TextStyle(fontSize: 32)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final hasRating = entry.rating != null && entry.rating! > 0;
    final canIncrement =
        entry.status != 'completed' &&
        entry.status != 'dropped' &&
        (entry.total == null || entry.progress < entry.total!);

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover fills remaining vertical space so title + stars never overflow
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _buildCover(),
                ),
                if (entry.progress > 0 || entry.total != null)
                  Positioned(
                    left: 5,
                    bottom: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(155),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        entry.total != null
                            ? '${entry.progress}/${entry.total}'
                            : '${entry.progress} ${mediaUnitLabel(entry.type)}',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                if (canIncrement)
                  Positioned(
                    right: 5,
                    bottom: 5,
                    child: GestureDetector(
                      onTap: onQuickPlusOne,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.roseDark,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '+1',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          // Title
          Text(
            entry.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(
              color: context.daeriColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: 12,
            child: hasRating
                ? Row(
                    children: List.generate(5, (i) {
                      final v = entry.rating!;
                      IconData icon;
                      if (v >= i + 1) {
                        icon = Icons.star_rounded;
                      } else if (v >= i + 0.5) {
                        icon = Icons.star_half_rounded;
                      } else {
                        icon = Icons.star_outline_rounded;
                      }
                      return Icon(icon, size: 10, color: AppColors.starGold);
                    }),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
