import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/models.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/card_capture_helper.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

enum DaetShareCardStyle { polaroid, minimalNote }

class _SharePalette {
  const _SharePalette({
    required this.label,
    required this.bgTop,
    required this.bgBottom,
    required this.cardBg,
    required this.accent,
  });

  final String label;
  final Color bgTop;
  final Color bgBottom;
  final Color cardBg;
  final Color accent;
}

const List<_SharePalette> _kSharePalettes = [
  _SharePalette(
    label: 'blush',
    bgTop: AppColors.shareBlushTop,
    bgBottom: AppColors.shareBlushBottom,
    cardBg: AppColors.shareBlushCard,
    accent: AppColors.roseDark,
  ),
  _SharePalette(
    label: 'cream',
    bgTop: AppColors.cream,
    bgBottom: AppColors.shareCreamBottom,
    cardBg: AppColors.shareCreamCard,
    accent: AppColors.amberDark,
  ),
  _SharePalette(
    label: 'lavender',
    bgTop: AppColors.shareLavenderTop,
    bgBottom: AppColors.shareLavenderBottom,
    cardBg: AppColors.shareLavenderCard,
    accent: AppColors.lavenderDark,
  ),
  _SharePalette(
    label: 'sage',
    bgTop: AppColors.shareSageTop,
    bgBottom: AppColors.shareSageBottom,
    cardBg: AppColors.shareSageCard,
    accent: AppColors.sageDark,
  ),
];

/// Renders a single Daet into a cozy Polaroid or Minimal Note PNG card.
class DaetShareCardSheet extends StatefulWidget {
  const DaetShareCardSheet({
    super.key,
    required this.entry,
    required this.displayName,
    required this.nickname,
  });

  final EntryModel entry;
  final String displayName;
  final String nickname;

  static Future<void> show(
    BuildContext context, {
    required EntryModel entry,
    required String displayName,
    required String nickname,
  }) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => DaetShareCardSheet(
        entry: entry,
        displayName: displayName,
        nickname: nickname,
      ),
    );
  }

  @override
  State<DaetShareCardSheet> createState() => _DaetShareCardSheetState();
}

class _DaetShareCardSheetState extends State<DaetShareCardSheet> {
  final _repaintKey = GlobalKey();
  late DaetShareCardStyle _style;
  int _paletteIdx = 0;
  bool _busy = false;

  List<String> get _validImages => widget.entry.imagePaths
      .where((p) => p.isNotEmpty && File(p).existsSync())
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _style = _validImages.isNotEmpty
        ? DaetShareCardStyle.polaroid
        : DaetShareCardStyle.minimalNote;
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    await CardCaptureHelper.saveToGallery(
      context,
      _repaintKey,
      prefix: 'daeri_card',
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    await CardCaptureHelper.shareImage(
      context,
      _repaintKey,
      prefix: 'daeri_card',
      text: 'from daeri',
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final palette = _kSharePalettes[_paletteIdx];
    final images = _validImages;
    final hasPhoto = images.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: DaeriSheetHandle()),
              const SizedBox(height: 12),
              Text(
                'share daets card',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (hasPhoto) ...[
                DaeriSegmentBar<DaetShareCardStyle>(
                  options: const [
                    DaeriSegmentOption(
                      value: DaetShareCardStyle.polaroid,
                      label: 'polaroid',
                    ),
                    DaeriSegmentOption(
                      value: DaetShareCardStyle.minimalNote,
                      label: 'minimal note',
                    ),
                  ],
                  selected: _style,
                  onChanged: (v) => setState(() => _style = v),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  for (var i = 0; i < _kSharePalettes.length; i++) ...[
                    DaeriFilterChip(
                      label: _kSharePalettes[i].label,
                      selected: _paletteIdx == i,
                      activeColor: _kSharePalettes[i].bgBottom,
                      activeTextColor: AppColors.textPrimary,
                      unselectedColor: c.surfaceAlt,
                      onTap: () => setState(() => _paletteIdx = i),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Center(
                child: RepaintBoundary(
                  key: _repaintKey,
                  child: _DaetCardCanvas(
                    entry: widget.entry,
                    displayName: widget.displayName,
                    nickname: widget.nickname,
                    style: _style,
                    palette: palette,
                    photoPath: hasPhoto ? images.first : null,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _save,
                      icon: const Icon(
                        CupertinoIcons.arrow_down_to_line,
                        size: 16,
                      ),
                      label: const Text('save png'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _share,
                      icon: const Icon(CupertinoIcons.share, size: 16),
                      label: const Text('share card'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DaetCardCanvas extends StatelessWidget {
  const _DaetCardCanvas({
    required this.entry,
    required this.displayName,
    required this.nickname,
    required this.style,
    required this.palette,
    this.photoPath,
  });

  final EntryModel entry;
  final String displayName;
  final String nickname;
  final DaetShareCardStyle style;
  final _SharePalette palette;
  final String? photoPath;

  String _cleanText(String raw) {
    return raw
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('~~', '')
        .replaceAll('*', '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final mood = findMoodMeta(entry.moodId);
    final weather = findWeatherMeta(entry.weatherId);
    final loc = entry.location;
    final dateText = DateFormat('d MMM yyyy · HH:mm')
        .format(entry.createdAt)
        .toLowerCase();
    final bodyText = _cleanText(entry.body);

    final footerParts = <String>[
      if (loc != null) loc.name.toLowerCase(),
      if (weather != null) weather.label,
      dateText,
    ];

    return Container(
      width: 320,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [palette.bgTop, palette.bgBottom],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Container(
        padding: EdgeInsets.fromLTRB(
          14,
          14,
          14,
          style == DaetShareCardStyle.polaroid ? 18 : 16,
        ),
        decoration: BoxDecoration(
          color: palette.cardBg,
          borderRadius: BorderRadius.circular(
            style == DaetShareCardStyle.polaroid ? 14 : 20,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withAlpha(24),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (style == DaetShareCardStyle.polaroid && photoPath != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Image.file(
                    File(photoPath!),
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$displayName · $nickname',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (mood != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: mood.color.withAlpha(110),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(mood.emoji, style: const TextStyle(fontSize: 11)),
                        const SizedBox(width: 4),
                        Text(
                          mood.label,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textPrimary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            if (bodyText.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                bodyText,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textPrimary,
                  height: 1.5,
                  fontSize: style == DaetShareCardStyle.polaroid ? 13.5 : 15,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: style == DaetShareCardStyle.polaroid ? 5 : 10,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (entry.songTitle != null && entry.songTitle!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: palette.bgTop.withAlpha(180),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.music_note_2,
                      size: 13,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${entry.songTitle!.toLowerCase()} — ${(entry.songArtist ?? 'unknown').toLowerCase()}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (weather != null) ...[
                  Icon(weather.icon, size: 12, color: palette.accent),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    footerParts.join(' · '),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 10.5,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'daeri',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: palette.accent,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
