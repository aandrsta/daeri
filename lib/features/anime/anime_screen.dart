import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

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
        title: _isSearching
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                style: AppTextStyles.bodyLarge,
                decoration: InputDecoration(
                  hintText: 'search your diary...',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  fillColor: Colors.transparent,
                  contentPadding: EdgeInsets.zero,
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 18,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
              )
            : Text(
                'media',
                style: AppTextStyles.displayMedium.copyWith(
                  color: AppColors.roseDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
        actions: [
          IconButton(
            tooltip: _isSearching ? 'close' : 'search',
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
          // Filter bar: screens / reads (same pill style as home_screen)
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
                  _MediaFilterTab(
                    label: '🎬 screens',
                    selected: _tab.index == 0,
                    onTap: () => _tab.animateTo(0),
                  ),
                  _MediaFilterTab(
                    label: '📖 reads',
                    selected: _tab.index == 1,
                    onTap: () => _tab.animateTo(1),
                  ),
                ],
              ),
            ),
          ),
          // TabBarView
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [0, 1].map((tabIdx) {
                final types =
                    tabIdx == 0 ? ['anime', 'film'] : ['manga', 'book'];
                final items = allItems.where((m) {
                  if (!types.contains(m.type)) return false;
                  if (_searchQuery.isNotEmpty) {
                    final q = _searchQuery.toLowerCase();
                    return m.title.toLowerCase().contains(q) ||
                        (m.review ?? '').toLowerCase().contains(q);
                  }
                  return true;
                }).toList();
                return _MediaGrid(
                  items: items,
                  searchQuery: _searchQuery,
                  isScreens: tabIdx == 0,
                  onAddReview: () => _openAddReview(context, tabIdx == 0),
                  onTap: (e) => _openDetailSheet(context, e),
                );
              }).toList(),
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

  void _openAddReview(BuildContext context, bool isScreens) {
    final prov = context.read<MediaProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddReviewSheet(isScreens: isScreens),
    ).then((_) {
      if (mounted) prov.loadMedia();
    });
  }

  void _openDetailSheet(BuildContext context, MediaEntry entry) {
    final prov = context.read<MediaProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReviewDetailSheet(entry: entry),
    ).then((_) {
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
  });

  final List<MediaEntry> items;
  final String searchQuery;
  final bool isScreens;
  final VoidCallback onAddReview;
  final ValueChanged<MediaEntry> onTap;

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
        action: searchQuery.isEmpty
            ? ElevatedButton(
                onPressed: onAddReview,
                child: const Text('write a review'),
              )
            : null,
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2 / 3.4,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) =>
          _MediaGridCell(entry: items[i], onTap: () => onTap(items[i])),
    );
  }
}

class _MediaGridCell extends StatelessWidget {
  const _MediaGridCell({required this.entry, required this.onTap});
  final MediaEntry entry;
  final VoidCallback onTap;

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

  Widget _buildCover(BoxConstraints box) {
    final url = entry.coverUrl ?? '';
    Widget cover;
    if (url.startsWith('http')) {
      cover = Image.network(
        url,
        width: box.maxWidth,
        height: box.maxWidth * 1.5,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(box),
      );
    } else if (url.isNotEmpty && File(url).existsSync()) {
      cover = Image.file(
        File(url),
        width: box.maxWidth,
        height: box.maxWidth * 1.5,
        fit: BoxFit.cover,
      );
    } else {
      cover = _placeholder(box);
    }
    return cover;
  }

  Widget _placeholder(BoxConstraints box) => Container(
    width: box.maxWidth,
    height: box.maxWidth * 1.5,
    color: AppColors.lavender.withAlpha(90),
    child: Center(
      child: Text(_fallback(), style: const TextStyle(fontSize: 32)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final hasRating = entry.rating != null && entry.rating! > 0;

    return GestureDetector(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (_, box) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: _buildCover(box),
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
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Review Detail Sheet — tap a card to view/edit
// ─────────────────────────────────────────────────────────────────────────────
class _ReviewDetailSheet extends StatefulWidget {
  const _ReviewDetailSheet({required this.entry});
  final MediaEntry entry;

  @override
  State<_ReviewDetailSheet> createState() => _ReviewDetailSheetState();
}

class _ReviewDetailSheetState extends State<_ReviewDetailSheet> {
  late double _rating;
  late TextEditingController _reviewCtrl;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _rating = widget.entry.rating ?? 0;
    _reviewCtrl = TextEditingController(text: widget.entry.review ?? '');
  }

  @override
  void dispose() {
    _reviewCtrl.dispose();
    super.dispose();
  }

  String _typeEmoji() {
    switch (widget.entry.type) {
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

  Future<void> _save() async {
    final e = widget.entry;
    await context.read<MediaProvider>().updateMedia(
      MediaEntry(
        id: e.id,
        anilistId: e.anilistId,
        title: e.title,
        type: e.type,
        status: e.status,
        rating: _rating > 0 ? _rating : null,
        review: _reviewCtrl.text.trim().isEmpty
            ? null
            : _reviewCtrl.text.trim(),
        progress: e.progress,
        total: e.total,
        coverUrl: e.coverUrl,
        tags: e.tags,
        isRewatch: e.isRewatch,
        rewatchCount: e.rewatchCount,
        startedAt: e.startedAt,
        finishedAt: e.finishedAt,
        createdAt: e.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await context.read<MediaProvider>().deleteMedia(widget.entry.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final coverUrl = e.coverUrl ?? '';
    final hasCover = coverUrl.isNotEmpty;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          controller: ctrl,
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Cover + metadata row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cover
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: hasCover
                          ? (coverUrl.startsWith('http')
                                ? Image.network(
                                    coverUrl,
                                    width: 90,
                                    height: 128,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        _fallbackCover(e.type),
                                  )
                                : Image.file(
                                    File(coverUrl),
                                    width: 90,
                                    height: 128,
                                    fit: BoxFit.cover,
                                  ))
                          : _fallbackCover(e.type),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Type badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lavender.withAlpha(90),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${_typeEmoji()} ${e.type}',
                              style: AppTextStyles.labelSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.lavenderDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            e.title,
                            style: AppTextStyles.titleLarge,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (e.total != null) ...[
                            const SizedBox(height: 4),
                            Text(_totalLabel(e), style: AppTextStyles.caption),
                          ],
                          const SizedBox(height: 10),
                          // Interactive stars
                          _StarRow(
                            rating: _rating,
                            onChanged: (v) => setState(() => _rating = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Divider(height: 1),
              const SizedBox(height: 16),

              // Review text
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _editing
                    ? TextField(
                        controller: _reviewCtrl,
                        maxLines: 6,
                        minLines: 3,
                        autofocus: true,
                        textCapitalization: TextCapitalization.sentences,
                        style: AppTextStyles.bodyLarge,
                        decoration: const InputDecoration(
                          hintText: 'what did you think? ✨',
                          border: OutlineInputBorder(),
                        ),
                      )
                    : GestureDetector(
                        onTap: () => setState(() => _editing = true),
                        child: Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 64),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Text(
                            _reviewCtrl.text.isEmpty
                                ? 'tap to write your review...'
                                : _reviewCtrl.text,
                            style: _reviewCtrl.text.isEmpty
                                ? AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textHint,
                                    fontStyle: FontStyle.italic,
                                  )
                                : AppTextStyles.bodyLarge,
                          ),
                        ),
                      ),
              ),

              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.roseDark,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('save'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      tooltip: 'delete',
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('delete review?'),
                            content: const Text(
                              'this will remove it from your diary.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text(
                                  'delete',
                                  style: TextStyle(color: Colors.redAccent),
                                ),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) _delete();
                      },
                      icon: const Icon(
                        CupertinoIcons.trash,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallbackCover(String type) {
    final emoji = type == 'anime'
        ? '🎌'
        : type == 'film'
        ? '🎬'
        : type == 'manga'
        ? '📖'
        : '📚';
    return Container(
      width: 90,
      height: 128,
      decoration: BoxDecoration(
        color: AppColors.lavender.withAlpha(90),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 32))),
    );
  }

  String _totalLabel(MediaEntry e) {
    switch (e.type) {
      case 'anime':
        return '${e.total} eps';
      case 'manga':
        return '${e.total} chapters';
      case 'film':
        return '${e.total} min';
      default:
        return '${e.total} pages';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Add Review Sheet — search + fill rating + review
// ─────────────────────────────────────────────────────────────────────────────
class _AddReviewSheet extends StatefulWidget {
  const _AddReviewSheet({required this.isScreens});
  final bool isScreens;

  @override
  State<_AddReviewSheet> createState() => _AddReviewSheetState();
}

class _AddReviewSheetState extends State<_AddReviewSheet> {
  final _searchCtrl = TextEditingController();
  final _reviewCtrl = TextEditingController();
  Timer? _debounce;

  bool _isSearching = false;
  List<Map<String, dynamic>> _results = [];

  // Selected media metadata
  String? _selectedTitle;
  String? _selectedCoverUrl;
  int? _selectedTotal;
  int? _selectedAnilistId;
  String _selectedType = '';

  double _rating = 0;

  // Which sub-type (anime/film or manga/book)
  late String _subType;

  @override
  void initState() {
    super.initState();
    _subType = widget.isScreens ? 'anime' : 'manga';
    _selectedType = _subType;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _reviewCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    if (val.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      setState(() => _isSearching = true);
      final prov = context.read<MediaProvider>();
      List<Map<String, dynamic>> res;
      if (_subType == 'anime' || _subType == 'manga') {
        res = await prov.searchAniList(val.trim(), _subType);
      } else if (_subType == 'film') {
        res = await prov.searchMovies(val.trim());
      } else {
        res = await prov.searchBooks(val.trim());
      }
      if (mounted) {
        setState(() {
          _isSearching = false;
          _results = res;
        });
      }
    });
  }

  void _selectResult(Map<String, dynamic> r) {
    setState(() {
      _selectedTitle = (r['title'] ?? '').toString();
      _selectedCoverUrl = (r['coverUrl'] ?? '').toString();
      _selectedTotal = r['total'] as int?;
      _selectedAnilistId = r['id'] as int?;
      _selectedType = _subType;
      _results = [];
      _searchCtrl.text = _selectedTitle!;
    });
  }

  Future<void> _pickLocalCover() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedCoverUrl = picked.path;
        _selectedTitle ??= '';
      });
    }
  }

  Future<void> _save() async {
    final title = _selectedTitle?.trim() ?? _searchCtrl.text.trim();
    if (title.isEmpty) return;
    final review = _reviewCtrl.text.trim();

    await context.read<MediaProvider>().addMedia(
      title: title,
      type: _selectedType.isEmpty ? _subType : _selectedType,
      status: 'completed',
      rating: _rating > 0 ? _rating : null,
      review: review.isEmpty ? null : review,
      coverUrl: (_selectedCoverUrl ?? '').isNotEmpty ? _selectedCoverUrl : null,
      total: _selectedTotal,
      anilistId: _selectedAnilistId,
    );

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final types = widget.isScreens
        ? [('anime', '🎌 anime'), ('film', '🎬 film')]
        : [('manga', '📖 manga'), ('book', '📚 book')];

    final hasSelection = _selectedTitle != null;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('write a review 🌸', style: AppTextStyles.titleLarge),
            const SizedBox(height: 14),

            // Sub-type toggle
            Row(
              children: types.map((t) {
                final (key, label) = t;
                final active = _subType == key;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _subType = key;
                          _selectedType = key;
                          _results = [];
                          _selectedTitle = null;
                          _selectedCoverUrl = null;
                          _selectedTotal = null;
                          _selectedAnilistId = null;
                          _searchCtrl.clear();
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.dustyRose
                              : AppColors.scaffoldBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: active
                                ? AppColors.roseDark
                                : AppColors.divider,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            label,
                            style: AppTextStyles.labelLarge.copyWith(
                              color: active
                                  ? AppColors.roseDark
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Search bar (reactive)
            TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'search title...',
                prefixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : const Icon(CupertinoIcons.search, size: 18),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          CupertinoIcons.xmark_circle_fill,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {
                            _results = [];
                            _selectedTitle = null;
                            _selectedCoverUrl = null;
                            _selectedTotal = null;
                            _selectedAnilistId = null;
                          });
                        },
                      )
                    : null,
              ),
            ),

            // Reactive search results
            if (_results.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(maxHeight: 240),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 56),
                  itemBuilder: (_, i) {
                    final r = _results[i];
                    final coverUrl = (r['coverUrl'] ?? '').toString();
                    return ListTile(
                      dense: true,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: coverUrl.isNotEmpty
                            ? Image.network(
                                coverUrl,
                                width: 36,
                                height: 50,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox(width: 36, height: 50),
                              )
                            : const SizedBox(width: 36, height: 50),
                      ),
                      title: Text(
                        (r['title'] ?? '').toString(),
                        maxLines: 2,
                        style: AppTextStyles.labelLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: r['total'] != null
                          ? Text(
                              '${r['total']} ${_subType == 'film'
                                  ? 'min'
                                  : _subType == 'book'
                                  ? 'pages'
                                  : _subType == 'manga'
                                  ? 'chapters'
                                  : 'eps'}',
                              style: AppTextStyles.caption,
                            )
                          : null,
                      onTap: () => _selectResult(r),
                    );
                  },
                ),
              ),
            ],

            // Selected cover preview + local pick option
            if (hasSelection) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  if ((_selectedCoverUrl ?? '').isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: (_selectedCoverUrl!.startsWith('http'))
                          ? Image.network(
                              _selectedCoverUrl!,
                              width: 72,
                              height: 100,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox(width: 72, height: 100),
                            )
                          : Image.file(
                              File(_selectedCoverUrl!),
                              width: 72,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedTitle ?? '',
                          style: AppTextStyles.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_selectedTotal != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            '$_selectedTotal ${_subType == 'film'
                                ? 'min'
                                : _subType == 'book'
                                ? 'pages'
                                : _subType == 'manga'
                                ? 'chapters'
                                : 'eps'}',
                            style: AppTextStyles.caption,
                          ),
                        ],
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: _pickLocalCover,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lavender.withAlpha(70),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.photo_on_rectangle,
                                  size: 14,
                                  color: AppColors.lavenderDark,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'custom cover',
                                  style: AppTextStyles.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 14),

            // Rating
            Row(
              children: [
                Text('your rating', style: AppTextStyles.labelLarge),
                const SizedBox(width: 12),
                _StarRow(
                  rating: _rating,
                  size: 28,
                  onChanged: (v) => setState(() => _rating = v),
                ),
                if (_rating > 0) ...[
                  const SizedBox(width: 6),
                  Text(
                    _rating.toStringAsFixed(1),
                    style: AppTextStyles.labelLarge.copyWith(
                      color: const Color(0xFFF6B73C),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),

            // Review text
            TextField(
              controller: _reviewCtrl,
              maxLines: 4,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'write your thoughts... ✨',
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    (_searchCtrl.text.trim().isNotEmpty ||
                        _selectedTitle != null)
                    ? _save
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.roseDark,
                  foregroundColor: Colors.white,
                ),
                child: const Text('save to diary'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Interactive star row (0.5–5.0, tap cycles full→half→clear)
// ─────────────────────────────────────────────────────────────────────────────
class _StarRow extends StatelessWidget {
  const _StarRow({
    required this.rating,
    required this.onChanged,
    this.size = 24,
  });

  final double rating;
  final ValueChanged<double> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final starNum = i + 1.0;
        IconData icon;
        if (rating >= starNum) {
          icon = Icons.star_rounded;
        } else if (rating >= starNum - 0.5) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            if (rating == starNum) {
              onChanged(starNum - 0.5);
            } else if (rating == starNum - 0.5) {
              onChanged(0);
            } else {
              onChanged(starNum);
            }
          },
          child: Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Icon(
              icon,
              size: size,
              color: rating > i + 0.1
                  ? const Color(0xFFF6B73C)
                  : AppColors.textHint,
            ),
          ),
        );
      }),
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
