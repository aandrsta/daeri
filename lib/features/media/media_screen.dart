import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'media_review_widgets.dart';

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
  bool _isSearching = false;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'all';
  _MediaSort _sort = _MediaSort.newest;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tab.dispose();
    _searchCtrl.dispose();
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
                    _searchCtrl.clear();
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                style: AppTextStyles.bodyLarge,
                decoration: InputDecoration(
                  hintText: 'filter your saved reviews...',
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
          // Filter bar: watchs / reads (same pill style as home_screen)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  _MediaFilterTab(
                    label: 'watchs',
                    selected: _tab.index == 0,
                    onTap: () => _tab.animateTo(0),
                  ),
                  _MediaFilterTab(
                    label: 'reads',
                    selected: _tab.index == 1,
                    onTap: () => _tab.animateTo(1),
                  ),
                ],
              ),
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
                            child: GestureDetector(
                              onTap: () => setState(() => _statusFilter = s),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _statusFilter == s
                                      ? AppColors.dustyRose
                                      : AppColors.cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _statusFilter == s
                                        ? AppColors.roseDark
                                        : AppColors.divider,
                                  ),
                                ),
                                child: Text(
                                  s == 'all'
                                      ? 'all'
                                      : mediaStatusLabel(s, _tab.index == 0),
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: _statusFilter == s
                                        ? AppColors.roseDark
                                        : AppColors.textSecondary,
                                    fontWeight: _statusFilter == s
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                PopupMenuButton<_MediaSort>(
                  initialValue: _sort,
                  tooltip: 'sort diary',
                  onSelected: (v) => setState(() => _sort = v),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _MediaSort.newest,
                      child: const Text('newest'),
                    ),
                    PopupMenuItem(
                      value: _MediaSort.watchedAt,
                      child: Text(_tab.index == 0 ? 'watched at' : 'read at'),
                    ),
                    PopupMenuItem(
                      value: _MediaSort.highestRated,
                      child: const Text('highest rated'),
                    ),
                    PopupMenuItem(
                      value: _MediaSort.title,
                      child: const Text('title a–z'),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: const Icon(
                      CupertinoIcons.arrow_up_arrow_down,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content (AnimatedSwitcher without horizontal swipe so AppShell swipe works)
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Builder(
                key: ValueKey('${_tab.index}-$_statusFilter-${_sort.name}'),
                builder: (_) {
                  final tabIdx = _tab.index;
                  final types = tabIdx == 0
                      ? ['anime', 'film']
                      : ['manga', 'book'];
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
                      items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
                    case _MediaSort.watchedAt:
                      items.sort((a, b) {
                        final da = a.finishedAt ?? a.updatedAt;
                        final db = b.finishedAt ?? b.updatedAt;
                        return db.compareTo(da);
                      });
                    case _MediaSort.highestRated:
                      items.sort(
                        (a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0),
                      );
                    case _MediaSort.title:
                      items.sort(
                        (a, b) => a.title.toLowerCase().compareTo(
                          b.title.toLowerCase(),
                        ),
                      );
                  }

                  return _MediaGrid(
                    items: items,
                    searchQuery: _searchQuery,
                    isScreens: tabIdx == 0,
                    onAddReview: () => _openAddReview(
                      context,
                      tabIdx == 0,
                      initialQuery: _searchQuery,
                    ),
                    onTap: (e) => _openDetailSheet(context, e),
                    onQuickPlusOne: (e) =>
                        context.read<MediaProvider>().stepProgress(e.id, 1),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: DaeriFloatingAddButton(
        tooltip: 'write a review',
        onPressed: () => _openAddReview(context, _tab.index == 0),
      ),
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
      ? 'tap + to log your first watch 🌸'
      : 'tap + to log your first read 🌸';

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
            searchQuery.isEmpty ? 'write a review' : 'review "$searchQuery" 🌸',
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2 / 3.55,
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
    if (url.startsWith('http')) {
      return Image.network(
        url,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    if (url.isNotEmpty && File(url).existsSync()) {
      return Image.file(
        File(url),
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
      );
    }
    return _placeholder();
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
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          if (hasRating)
            Row(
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
                return Icon(icon, size: 10, color: const Color(0xFFF6B73C));
              }),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Filter Tab — same style as home_screen's _FilterTab
// ─────────────────────────────────────────────────────────────────────────────
class _MediaFilterTab extends StatelessWidget {
  const _MediaFilterTab({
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
