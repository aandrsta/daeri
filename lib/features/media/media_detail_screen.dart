import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';
import 'media_review_widgets.dart';
import 'media_share_card_sheet.dart';

export 'media_review_widgets.dart' show MediaStarRow;

/// Full-page Media Detail + Review screen.
///
/// Supports two modes:
/// 1. Viewing/editing an existing [entry] from the user's diary.
/// 2. Previewing/reviewing a [catalogItem] selected from search before saving.
class MediaDetailScreen extends StatefulWidget {
  const MediaDetailScreen({
    super.key,
    this.entry,
    this.catalogItem,
    this.mediaType,
    this.initialRating = 0,
    this.initialReview = '',
    this.initialStatus = 'completed',
    this.initialProgress,
    this.initialIsRewatch = false,
    this.initialRewatchCount = 0,
    this.initialStartedAt,
    this.initialFinishedAt,
    this.initialTags = const [],
    this.popCountOnSave = 1,
  }) : assert(entry != null || catalogItem != null);

  final MediaEntry? entry;
  final Map<String, dynamic>? catalogItem;
  final String? mediaType;
  final double initialRating;
  final String initialReview;
  final String initialStatus;
  final int? initialProgress;
  final bool initialIsRewatch;
  final int initialRewatchCount;
  final DateTime? initialStartedAt;
  final DateTime? initialFinishedAt;
  final List<String> initialTags;
  final int popCountOnSave;

  @override
  State<MediaDetailScreen> createState() => _MediaDetailScreenState();
}

class _MediaDetailScreenState extends State<MediaDetailScreen> {
  MediaEntry? _currentEntry;
  late double _rating;
  late TextEditingController _reviewCtrl;
  late String _status;
  late int _progress;
  late bool _isRewatch;
  late int _rewatchCount;
  DateTime? _startedAt;
  DateTime? _finishedAt;
  late List<String> _selectedTags;
  bool _isComposerOpen = false;

  Map<String, dynamic>? _extraMeta;
  bool _loadingMeta = false;
  bool _saving = false;

  bool get _isEditingExisting => _currentEntry != null;

  String get _title =>
      _currentEntry?.title ?? (widget.catalogItem?['title'] ?? '').toString();

  String get _type => _currentEntry?.type ?? widget.mediaType ?? 'anime';

  String get _coverUrl =>
      _currentEntry?.coverUrl ??
      (widget.catalogItem?['coverUrl'] ?? '').toString();

  int? get _total =>
      _currentEntry?.total ?? widget.catalogItem?['total'] as int?;

  int? get _anilistId =>
      _currentEntry?.anilistId ?? widget.catalogItem?['id'] as int?;

  @override
  void initState() {
    super.initState();
    _currentEntry = widget.entry;
    _rating = _currentEntry?.rating ?? widget.initialRating;
    _reviewCtrl = TextEditingController(
      text: _currentEntry?.review ?? widget.initialReview,
    );
    _status = _currentEntry?.status ?? widget.initialStatus;
    _progress = _currentEntry?.progress ?? widget.initialProgress ?? 0;
    _isRewatch = _currentEntry?.isRewatch ?? widget.initialIsRewatch;
    _rewatchCount = _currentEntry?.rewatchCount ?? widget.initialRewatchCount;
    _startedAt = _currentEntry?.startedAt ?? widget.initialStartedAt;
    _finishedAt =
        _currentEntry?.finishedAt ??
        widget.initialFinishedAt ??
        (_status == 'completed' ? DateTime.now() : null);
    _selectedTags = List<String>.from(
      _currentEntry?.tags ?? widget.initialTags,
    );
    _isComposerOpen = !_isEditingExisting;
    _extraMeta = widget.catalogItem;
    _maybeLoadDetails();
  }

  @override
  void dispose() {
    _reviewCtrl.dispose();
    super.dispose();
  }

  Future<void> _maybeLoadDetails() async {
    final existingDesc = (_extraMeta?['description'] ?? '').toString().trim();
    final existingGenres = (_extraMeta?['genres'] as List?) ?? [];
    if (existingDesc.isNotEmpty && existingGenres.isNotEmpty) return;

    setState(() => _loadingMeta = true);
    final fetched = await context.read<MediaProvider>().fetchMediaDetails(
      id: _anilistId,
      title: _title,
      type: _type,
    );
    if (!mounted) return;
    setState(() {
      _loadingMeta = false;
      if (fetched != null) {
        _extraMeta = {
          ...?_extraMeta,
          ...fetched,
          if ((_extraMeta?['coverUrl'] ?? '').toString().isNotEmpty)
            'coverUrl': _extraMeta!['coverUrl'],
        };
      }
    });
  }

  String _typeEmoji() {
    switch (_type) {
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

  String _totalLabel(int total) {
    switch (_type) {
      case 'anime':
        return '$total eps';
      case 'manga':
        return '$total chapters';
      case 'film':
        return '$total min';
      default:
        return '$total pages';
    }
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

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final prov = context.read<MediaProvider>();
    final review = _reviewCtrl.text.trim();
    final tags = extractMediaTags(review, _selectedTags);
    final effectiveRewatchCount = _isRewatch
        ? (_rewatchCount > 0 ? _rewatchCount : 1)
        : 0;

    if (_isEditingExisting) {
      final e = _currentEntry!;
      final updated = MediaEntry(
        id: e.id,
        anilistId: e.anilistId,
        title: e.title,
        type: e.type,
        status: _status,
        rating: _rating > 0 ? _rating : null,
        review: review.isEmpty ? null : review,
        progress: _progress,
        total: e.total,
        coverUrl: e.coverUrl,
        tags: tags,
        isRewatch: _isRewatch,
        rewatchCount: effectiveRewatchCount,
        startedAt: _startedAt,
        finishedAt: _finishedAt,
        createdAt: e.createdAt,
        updatedAt: DateTime.now(),
      );
      await prov.updateMedia(updated);
      if (mounted) {
        await trackBounty(context, BountyType.logMediaReview);
        if (!mounted) return;
        setState(() {
          _currentEntry = updated;
          _selectedTags = tags;
          _rewatchCount = effectiveRewatchCount;
          _saving = false;
          _isComposerOpen = false;
        });
      }
      return;
    }

    await prov.addMedia(
      title: _title,
      type: _type,
      status: _status,
      rating: _rating > 0 ? _rating : null,
      review: review.isEmpty ? null : review,
      progress: _progress,
      coverUrl: _coverUrl.isNotEmpty ? _coverUrl : null,
      total: _total,
      anilistId: _anilistId,
      tags: tags,
      isRewatch: _isRewatch,
      rewatchCount: effectiveRewatchCount,
      startedAt: _startedAt,
      finishedAt: _finishedAt,
    );

    if (!mounted) return;
    await trackBounty(context, BountyType.logMediaReview);
    if (!mounted) return;
    // Pop back through add screen to /media if requested
    for (var i = 0; i < widget.popCountOnSave; i++) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'delete review?',
      message: 'this will remove it from your diary.',
    );
    if (ok && mounted) {
      await context.read<MediaProvider>().deleteMedia(_currentEntry!.id);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isScreens = isScreenMediaType(_type);
    final description = (_extraMeta?['description'] ?? '').toString().trim();
    final genres = (_extraMeta?['genres'] as List<dynamic>? ?? [])
        .map((g) => g.toString())
        .where((s) => s.isNotEmpty)
        .toList();
    final year = _extraMeta?['year'] as int?;
    final score = _extraMeta?['score'] as double?;
    final creator = (_extraMeta?['creator'] ?? '').toString().trim();

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          '',
          style: AppTextStyles.titleMedium.copyWith(
            color: AppColors.roseDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'share ticket card',
            onPressed: () => MediaShareCardSheet.show(
              context,
              title: _title,
              mediaType: _type,
              coverUrl: _coverUrl,
              rating: _rating,
              review: _reviewCtrl.text.trim(),
              status: _status,
              dateLabel: _finishedAt != null
                  ? formatMediaDate(_finishedAt!)
                  : (_startedAt != null ? formatMediaDate(_startedAt!) : null),
              isRewatch: _isRewatch,
              rewatchCount: _rewatchCount,
              creator: creator,
            ),
            icon: const Icon(CupertinoIcons.ticket, size: 20),
          ),
          if (_isEditingExisting)
            IconButton(
              tooltip: 'delete review',
              onPressed: _delete,
              icon: const Icon(
                CupertinoIcons.trash,
                color: Colors.redAccent,
                size: 20,
              ),
            ),
        ],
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
            // ── Top Media Info Section ──────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: _buildCover(),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lavender.withAlpha(90),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _type,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.lavenderDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _title,
                        style: AppTextStyles.titleLarge.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (creator.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          creator,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: context.daeriColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (year != null) _MetaPill(label: '$year'),
                          if (_total != null)
                            _MetaPill(label: _totalLabel(_total!)),
                          if (score != null)
                            _MetaPill(
                              label: '★ ${score.toStringAsFixed(1)}',
                              highlight: true,
                            ),
                          if (_isEditingExisting) ...[
                            _MetaPill(
                              label: mediaStatusLabel(_status, isScreens),
                            ),
                            if (_isRewatch)
                              _MetaPill(
                                label:
                                    '${isScreens ? 'rewatch' : 'reread'} ${_rewatchCount > 0 ? _rewatchCount : 1}x',
                              ),
                            if (_finishedAt != null)
                              _MetaPill(
                                label:
                                    '${isScreens ? 'watched' : 'read'} ${formatMediaDate(_finishedAt!)}',
                              ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Genres
            if (genres.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: genres
                    .map(
                      (g) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.dustyRose.withAlpha(70),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          g,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.roseDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],

            // Synopsis / description
            if (_loadingMeta && description.isEmpty) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(minHeight: 2),
            ] else if (description.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'synopsis',
                style: AppTextStyles.labelLarge.copyWith(
                  color: context.daeriColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.daeriColors.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.daeriColors.divider),
                ),
                child: Text(
                  description,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.daeriColors.textPrimary,
                    height: 1.5,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 22),
            const Divider(height: 1),
            const SizedBox(height: 20),

            // ── Bottom Section: Daet-Style Review Card / Composer ─────────
            Text(
              _isEditingExisting && !_isComposerOpen
                  ? 'your review'
                  : 'write a review',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (_isEditingExisting && !_isComposerOpen)
              MediaReviewDaetCard(
                entry: _currentEntry!,
                settings: settings,
                onEdit: () => setState(() => _isComposerOpen = true),
                onDelete: _delete,
              )
            else
              MediaReviewComposerCard(
                settings: settings,
                mediaType: _type,
                rating: _rating,
                onRatingChanged: (v) => setState(() => _rating = v),
                reviewController: _reviewCtrl,
                status: _status,
                onStatusChanged: (s) => setState(() {
                  _status = s;
                  if (s == 'completed') {
                    _finishedAt ??= DateTime.now();
                    if (_total != null && _total! > 0) {
                      _progress = _total!;
                    }
                  } else if (s == 'watching') {
                    _startedAt ??= DateTime.now();
                  }
                }),
                progress: _progress,
                total: _total,
                onProgressChanged: (v) => setState(() => _progress = v),
                isRewatch: _isRewatch,
                rewatchCount: _rewatchCount,
                onRewatchChanged: (v) => setState(() {
                  _isRewatch = v;
                  if (v && _rewatchCount <= 0) _rewatchCount = 1;
                }),
                onRewatchCountChanged: (c) =>
                    setState(() => _rewatchCount = c),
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
                canSubmit: true,
                submitLabel: _isEditingExisting ? 'save' : 'post review',
                onSubmit: _save,
                onCancelEdit: _isEditingExisting
                    ? () => setState(() => _isComposerOpen = false)
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCover() {
    if (_coverUrl.isEmpty) return _fallbackCover();
    return DaeriCachedImage(
      source: _coverUrl,
      width: 112,
      height: 162,
      fit: BoxFit.cover,
      placeholder: _fallbackCover(),
    );
  }

  Widget _fallbackCover() => Container(
    width: 112,
    height: 162,
    color: AppColors.lavender.withAlpha(90),
    child: Center(
      child: Text(_typeEmoji(), style: const TextStyle(fontSize: 38)),
    ),
  );
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, this.highlight = false});
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlight ? AppColors.starGold.withAlpha(40) : c.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlight ? AppColors.starGold.withAlpha(120) : c.divider,
        ),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.w700,
          color: highlight ? c.goldText : c.textSecondary,
        ),
      ),
    );
  }
}
