import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import 'media_detail_screen.dart';
import 'media_review_widgets.dart';

/// Full-page screen to search/pick a title and write a review.
class AddMediaReviewScreen extends StatefulWidget {
  const AddMediaReviewScreen({
    super.key,
    required this.isScreens,
    this.initialQuery = '',
  });

  final bool isScreens;
  final String initialQuery;

  @override
  State<AddMediaReviewScreen> createState() => _AddMediaReviewScreenState();
}

class _AddMediaReviewScreenState extends State<AddMediaReviewScreen> {
  final _searchCtrl = TextEditingController();
  final _reviewCtrl = TextEditingController();
  Timer? _debounce;

  bool _isSearching = false;
  bool _hasSearched = false;
  bool _showingPopular = false;
  String? _searchError;
  int _searchSeq = 0;
  List<Map<String, dynamic>> _results = [];

  // Selected media metadata
  Map<String, dynamic>? _selectedItem;
  String? _selectedTitle;
  String? _selectedCoverUrl;
  int? _selectedTotal;
  int? _selectedAnilistId;
  String _selectedType = '';

  double _rating = 0;
  String _status = 'completed';
  int _progress = 0;
  bool _isRewatch = false;
  int _rewatchCount = 0;
  DateTime? _startedAt;
  DateTime? _finishedAt = DateTime.now();
  final List<String> _selectedTags = [];
  bool _saving = false;
  late String _subType;

  @override
  void initState() {
    super.initState();
    _subType = widget.isScreens ? 'anime' : 'manga';
    _selectedType = _subType;
    if (widget.initialQuery.trim().isNotEmpty) {
      _searchCtrl.text = widget.initialQuery.trim();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _runSearch(widget.initialQuery.trim());
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadPopular();
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _reviewCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadPopular() async {
    if (_subType != 'anime' && _subType != 'manga') return;
    final seq = ++_searchSeq;
    setState(() {
      _isSearching = true;
      _searchError = null;
      _showingPopular = true;
      _hasSearched = false;
    });
    final prov = context.read<MediaProvider>();
    final res = await prov.fetchPopularAniList(_subType);
    if (!mounted || seq != _searchSeq) return;
    setState(() {
      _isSearching = false;
      _results = res;
      _searchError = res.isEmpty ? prov.lastSearchError : null;
    });
  }

  Future<void> _runSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      _loadPopular();
      return;
    }
    final seq = ++_searchSeq;
    setState(() {
      _isSearching = true;
      _searchError = null;
      _showingPopular = false;
      _hasSearched = true;
    });
    final prov = context.read<MediaProvider>();
    List<Map<String, dynamic>> res;
    if (_subType == 'anime' || _subType == 'manga') {
      res = await prov.searchAniList(q, _subType);
    } else if (_subType == 'film') {
      res = await prov.searchMovies(q);
    } else {
      res = await prov.searchBooks(q);
    }
    if (!mounted || seq != _searchSeq) return;
    setState(() {
      _isSearching = false;
      _results = res;
      _searchError = res.isEmpty ? prov.lastSearchError : null;
    });
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    if (val.trim().isEmpty) {
      setState(() {
        _results = [];
        _hasSearched = false;
        _searchError = null;
      });
      _loadPopular();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _runSearch(val);
    });
  }

  void _selectResult(Map<String, dynamic> r) {
    setState(() {
      _selectedItem = r;
      _selectedTitle = (r['title'] ?? '').toString();
      _selectedCoverUrl = (r['coverUrl'] ?? '').toString();
      _selectedTotal = r['total'] as int?;
      _selectedAnilistId = r['id'] as int?;
      _selectedType = _subType;
      _results = [];
      _searchCtrl.text = _selectedTitle!;
    });
  }

  Future<void> _pickDate({required bool isStarted}) async {
    final initial =
        (isStarted ? _startedAt : _finishedAt) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1990),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isStarted) {
          _startedAt = picked;
        } else {
          _finishedAt = picked;
        }
      });
    }
  }

  void _openSelectedDetail() {
    final title = _selectedTitle?.trim() ?? _searchCtrl.text.trim();
    if (title.isEmpty) return;

    final item = {
      ...?_selectedItem,
      'title': title,
      'coverUrl': _selectedCoverUrl ?? '',
      'total': _selectedTotal,
      'id': _selectedAnilistId,
    };

    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => MediaDetailScreen(
          catalogItem: item,
          mediaType: _selectedType.isEmpty ? _subType : _selectedType,
          initialRating: _rating,
          initialReview: _reviewCtrl.text,
          initialStatus: _status,
          initialProgress: _progress,
          initialIsRewatch: _isRewatch,
          initialRewatchCount: _rewatchCount,
          initialStartedAt: _startedAt,
          initialFinishedAt: _finishedAt,
          initialTags: _selectedTags,
          popCountOnSave: 2,
        ),
      ),
    );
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
    if (_saving) return;
    final title = _selectedTitle?.trim() ?? _searchCtrl.text.trim();
    if (title.isEmpty) return;
    setState(() => _saving = true);
    final review = _reviewCtrl.text.trim();
    final tags = extractMediaTags(review, _selectedTags);
    final effectiveRewatchCount = _isRewatch
        ? (_rewatchCount > 0 ? _rewatchCount : 1)
        : 0;

    await context.read<MediaProvider>().addMedia(
      title: title,
      type: _selectedType.isEmpty ? _subType : _selectedType,
      status: _status,
      rating: _rating > 0 ? _rating : null,
      review: review.isEmpty ? null : review,
      progress: _progress,
      coverUrl: (_selectedCoverUrl ?? '').isNotEmpty ? _selectedCoverUrl : null,
      total: _selectedTotal,
      anilistId: _selectedAnilistId,
      tags: tags,
      isRewatch: _isRewatch,
      rewatchCount: effectiveRewatchCount,
      startedAt: _startedAt,
      finishedAt: _finishedAt,
    );

    if (mounted) context.pop();
  }

  String _unitLabel(String type) {
    switch (type) {
      case 'film':
        return 'min';
      case 'book':
        return 'pages';
      case 'manga':
        return 'chapters';
      default:
        return 'eps';
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = widget.isScreens
        ? [('anime', 'anime'), ('film', 'film')]
        : [('manga', 'manga'), ('book', 'book')];

    final hasSelection = _selectedTitle != null;
    final canSave =
        _searchCtrl.text.trim().isNotEmpty || _selectedTitle != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('review'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.of(context).viewInsets.bottom + 32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                          _selectedItem = null;
                          _selectedTitle = null;
                          _selectedCoverUrl = null;
                          _selectedTotal = null;
                          _selectedAnilistId = null;
                          _searchError = null;
                          _hasSearched = false;
                          _showingPopular = false;
                          _searchCtrl.clear();
                        });
                        _loadPopular();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.dustyRose.withAlpha(
                                  context.isDark ? 95 : 255,
                                )
                              : context.daeriColors.cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: active
                                ? AppColors.roseDark
                                : context.daeriColors.divider,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            label,
                            style: AppTextStyles.labelLarge.copyWith(
                              color: active
                                  ? context.daeriColors.roseText
                                  : context.daeriColors.textSecondary,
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
                            _selectedItem = null;
                            _selectedTitle = null;
                            _selectedCoverUrl = null;
                            _selectedTotal = null;
                            _selectedAnilistId = null;
                            _searchError = null;
                            _hasSearched = false;
                          });
                          _loadPopular();
                        },
                      )
                    : null,
              ),
            ),

            // Reactive search results
            if (_results.isNotEmpty) ...[
              const SizedBox(height: 10),
              if (_showingPopular)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Text(
                    'trending now',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.roseDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Container(
                constraints: const BoxConstraints(maxHeight: 280),
                decoration: BoxDecoration(
                  color: context.daeriColors.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.daeriColors.divider),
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
                              '${r['total']} ${_unitLabel(_subType)}',
                              style: AppTextStyles.caption,
                            )
                          : null,
                      onTap: () => _selectResult(r),
                    );
                  },
                ),
              ),
            ] else if (!_isSearching &&
                !hasSelection &&
                (_searchError != null || _hasSearched)) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: context.daeriColors.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.daeriColors.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _searchError ?? 'no results — you can still type the title & save manually',
                        style: AppTextStyles.caption,
                      ),
                    ),
                    if (_searchError != null)
                      TextButton(
                        onPressed: () => _runSearch(_searchCtrl.text),
                        child: const Text('retry'),
                      ),
                  ],
                ),
              ),
            ],

            // Selected cover preview — tap cover or title to open detail page!
            if (hasSelection) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.daeriColors.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.daeriColors.divider),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _openSelectedDetail,
                      child: (_selectedCoverUrl ?? '').isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: (_selectedCoverUrl!.startsWith('http'))
                                  ? Image.network(
                                      _selectedCoverUrl!,
                                      width: 72,
                                      height: 100,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const SizedBox(
                                        width: 72,
                                        height: 100,
                                      ),
                                    )
                                  : Image.file(
                                      File(_selectedCoverUrl!),
                                      width: 72,
                                      height: 100,
                                      fit: BoxFit.cover,
                                    ),
                            )
                          : Container(
                              width: 72,
                              height: 100,
                              decoration: BoxDecoration(
                                color: AppColors.lavender.withAlpha(90),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                CupertinoIcons.book,
                                color: AppColors.lavenderDark,
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: _openSelectedDetail,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedTitle ?? '',
                                  style: AppTextStyles.titleMedium.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (_selectedTotal != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '$_selectedTotal ${_unitLabel(_subType)}',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  'tap for details',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.roseDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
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
              ),
            ],

            const SizedBox(height: 18),

            // Daet-style comment composer card
            MediaReviewComposerCard(
              settings: context.watch<SettingsProvider>(),
              mediaType: _selectedType.isEmpty ? _subType : _selectedType,
              rating: _rating,
              onRatingChanged: (v) => setState(() => _rating = v),
              reviewController: _reviewCtrl,
              status: _status,
              onStatusChanged: (s) => setState(() {
                _status = s;
                if (s == 'completed') {
                  _finishedAt ??= DateTime.now();
                  if (_selectedTotal != null && _selectedTotal! > 0) {
                    _progress = _selectedTotal!;
                  }
                } else if (s == 'watching') {
                  _startedAt ??= DateTime.now();
                }
              }),
              progress: _progress,
              total: _selectedTotal,
              onProgressChanged: (v) => setState(() => _progress = v),
              isRewatch: _isRewatch,
              rewatchCount: _rewatchCount,
              onRewatchChanged: (v) => setState(() {
                _isRewatch = v;
                if (v && _rewatchCount <= 0) _rewatchCount = 1;
              }),
              onRewatchCountChanged: (c) => setState(() => _rewatchCount = c),
              startedAt: _startedAt,
              finishedAt: _finishedAt,
              onPickStartedAt: () => _pickDate(isStarted: true),
              onClearStartedAt: () => setState(() => _startedAt = null),
              onPickFinishedAt: () => _pickDate(isStarted: false),
              onSetFinishedToday: () =>
                  setState(() => _finishedAt = DateTime.now()),
              selectedTags: _selectedTags,
              onToggleTag: (t) => setState(() {
                if (_selectedTags.contains(t)) {
                  _selectedTags.remove(t);
                } else {
                  _selectedTags.add(t);
                }
              }),
              saving: _saving,
              canSubmit: canSave,
              submitLabel: 'post review',
              onSubmit: _save,
            ),
          ],
        ),
      ),
    );
  }
}
