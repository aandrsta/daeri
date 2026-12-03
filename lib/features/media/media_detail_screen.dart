import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';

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
    this.popCountOnSave = 1,
  }) : assert(entry != null || catalogItem != null);

  final MediaEntry? entry;
  final Map<String, dynamic>? catalogItem;
  final String? mediaType;
  final double initialRating;
  final String initialReview;
  final int popCountOnSave;

  @override
  State<MediaDetailScreen> createState() => _MediaDetailScreenState();
}

class _MediaDetailScreenState extends State<MediaDetailScreen> {
  late double _rating;
  late TextEditingController _reviewCtrl;

  Map<String, dynamic>? _extraMeta;
  bool _loadingMeta = false;
  bool _saving = false;

  bool get _isEditingExisting => widget.entry != null;

  String get _title =>
      widget.entry?.title ?? (widget.catalogItem?['title'] ?? '').toString();

  String get _type => widget.entry?.type ?? widget.mediaType ?? 'anime';

  String get _coverUrl =>
      widget.entry?.coverUrl ??
      (widget.catalogItem?['coverUrl'] ?? '').toString();

  int? get _total =>
      widget.entry?.total ?? widget.catalogItem?['total'] as int?;

  int? get _anilistId =>
      widget.entry?.anilistId ?? widget.catalogItem?['id'] as int?;

  @override
  void initState() {
    super.initState();
    _rating = widget.entry?.rating ?? widget.initialRating;
    _reviewCtrl = TextEditingController(
      text: widget.entry?.review ?? widget.initialReview,
    );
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

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final prov = context.read<MediaProvider>();
    final review = _reviewCtrl.text.trim();

    if (_isEditingExisting) {
      final e = widget.entry!;
      await prov.updateMedia(
        MediaEntry(
          id: e.id,
          anilistId: e.anilistId,
          title: e.title,
          type: e.type,
          status: e.status,
          rating: _rating > 0 ? _rating : null,
          review: review.isEmpty ? null : review,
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
      if (mounted) context.pop();
      return;
    }

    await prov.addMedia(
      title: _title,
      type: _type,
      status: 'completed',
      rating: _rating > 0 ? _rating : null,
      review: review.isEmpty ? null : review,
      coverUrl: _coverUrl.isNotEmpty ? _coverUrl : null,
      total: _total,
      anilistId: _anilistId,
    );

    if (!mounted) return;
    // Pop back through add screen to /media if requested
    for (var i = 0; i < widget.popCountOnSave; i++) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('delete review?'),
        content: const Text('this will remove it from your diary.'),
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
    if (ok == true && mounted) {
      await context.read<MediaProvider>().deleteMedia(widget.entry!.id);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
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
                            color: AppColors.textSecondary,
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
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Text(
                  description,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.5,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 22),
            const Divider(height: 1),
            const SizedBox(height: 20),

            // ── Bottom Section: Your Rating & Review ───────────────────────
            Text(
              'your rating & review',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                MediaStarRow(
                  rating: _rating,
                  size: 32,
                  onChanged: (v) => setState(() => _rating = v),
                ),
                if (_rating > 0) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${_rating.toStringAsFixed(1)} / 5.0',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: const Color(0xFFF6B73C),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reviewCtrl,
              maxLines: 6,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              style: AppTextStyles.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'what did you think? ✨',
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.roseDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  _isEditingExisting ? 'save changes' : 'save to diary 🌸',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCover() {
    if (_coverUrl.startsWith('http')) {
      return Image.network(
        _coverUrl,
        width: 112,
        height: 162,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackCover(),
      );
    }
    if (_coverUrl.isNotEmpty && File(_coverUrl).existsSync()) {
      return Image.file(
        File(_coverUrl),
        width: 112,
        height: 162,
        fit: BoxFit.cover,
      );
    }
    return _fallbackCover();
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFFF6B73C).withAlpha(40)
            : AppColors.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlight
              ? const Color(0xFFF6B73C).withAlpha(120)
              : AppColors.divider,
        ),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.w700,
          color: highlight ? const Color(0xFFC48B16) : AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// Interactive star row (0.5–5.0, tap cycles full -> half -> clear).
class MediaStarRow extends StatelessWidget {
  const MediaStarRow({
    super.key,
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
