import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/card_capture_helper.dart';
import '../../core/widgets/widgets.dart';

class _StripTheme {
  const _StripTheme({
    required this.label,
    required this.frameBg,
    required this.borderColor,
    required this.textColor,
    required this.accentColor,
  });

  final String label;
  final Color frameBg;
  final Color borderColor;
  final Color textColor;
  final Color accentColor;
}

const List<_StripTheme> _kStripThemes = [
  _StripTheme(
    label: 'blush',
    frameBg: AppColors.stripBlushBg,
    borderColor: AppColors.dustyRose,
    textColor: AppColors.textPrimary,
    accentColor: AppColors.roseDark,
  ),
  _StripTheme(
    label: 'cream',
    frameBg: AppColors.cream,
    borderColor: AppColors.stripCreamBorder,
    textColor: AppColors.textPrimary,
    accentColor: AppColors.amberDark,
  ),
  _StripTheme(
    label: 'lavender',
    frameBg: AppColors.stripLavenderBg,
    borderColor: AppColors.lavender,
    textColor: AppColors.textPrimary,
    accentColor: AppColors.lavenderDark,
  ),
  _StripTheme(
    label: 'sage',
    frameBg: AppColors.stripSageBg,
    borderColor: AppColors.sage,
    textColor: AppColors.textPrimary,
    accentColor: AppColors.sageDark,
  ),
  _StripTheme(
    label: 'midnight',
    frameBg: AppColors.stripMidnightBg,
    borderColor: AppColors.darkDivider,
    textColor: AppColors.darkText,
    accentColor: AppColors.dustyRose,
  ),
];

/// Local 2–4 cut pastel photobooth film strip studio.
/// Returns the persisted PNG path when [allowAttach] is true and user taps
/// "attach to daets".
class PhotoboothStripSheet extends StatefulWidget {
  const PhotoboothStripSheet({
    super.key,
    this.initialPhotoPaths = const [],
    this.allowAttach = false,
  });

  final List<String> initialPhotoPaths;
  final bool allowAttach;

  static Future<String?> show(
    BuildContext context, {
    List<String> initialPhotoPaths = const [],
    bool allowAttach = false,
  }) {
    return showDaeriBottomSheet<String?>(
      context,
      builder: (_) => PhotoboothStripSheet(
        initialPhotoPaths: initialPhotoPaths,
        allowAttach: allowAttach,
      ),
    );
  }

  @override
  State<PhotoboothStripSheet> createState() => _PhotoboothStripSheetState();
}

class _PhotoboothStripSheetState extends State<PhotoboothStripSheet> {
  final _repaintKey = GlobalKey();
  final _captionCtrl = TextEditingController();
  late List<String> _photos;
  int _themeIdx = 0;
  bool _showDate = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _photos = widget.initialPhotoPaths
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .take(4)
        .toList();
  }

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    final remaining = 4 - _photos.length;
    if (remaining <= 0) return;
    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 85,
      limit: remaining,
    );
    if (picked.isEmpty || !mounted) return;
    setState(() {
      for (final f in picked) {
        if (_photos.length < 4) _photos.add(f.path);
      }
    });
  }

  List<String> _daeriUploadedPhotos(BuildContext context) {
    try {
      final journal = context.read<JournalProvider>();
      final out = <String>[];
      for (final e in journal.entries) {
        for (final p in e.imagePaths) {
          if (p.isNotEmpty && File(p).existsSync()) out.add(p);
        }
        for (final r in journal.repliesFor(e.id)) {
          for (final p in r.imagePaths) {
            if (p.isNotEmpty && File(p).existsSync()) out.add(p);
          }
        }
      }
      return out;
    } on ProviderNotFoundException {
      return const [];
    }
  }

  Future<void> _pickFromDaeriMedia() async {
    final all = _daeriUploadedPhotos(context);
    if (all.isEmpty) {
      DaeriToast.show(
        context,
        message: 'no uploaded photos in daeri yet',
        type: DaeriToastType.info,
      );
      return;
    }
    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setPickerState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.62,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: DaeriSheetHandle()),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'pick from daeri (${_photos.length}/4)',
                        style: AppTextStyles.titleLarge.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('done'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                          ),
                      itemCount: all.length,
                      itemBuilder: (_, idx) {
                        final path = all[idx];
                        final selected = _photos.contains(path);
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _photos.remove(path);
                              } else if (_photos.length < 4) {
                                _photos.add(path);
                              }
                            });
                            setPickerState(() {});
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  File(path),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              if (selected)
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.roseDark,
                                      width: 2.5,
                                    ),
                                    color: AppColors.roseDark.withAlpha(45),
                                  ),
                                  alignment: Alignment.topRight,
                                  padding: const EdgeInsets.all(5),
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: const BoxDecoration(
                                      color: AppColors.roseDark,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '${_photos.indexOf(path) + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _attachToDaet() async {
    if (_busy || _photos.length < 2) return;
    setState(() => _busy = true);
    final file = await CardCaptureHelper.captureToPngFile(
      _repaintKey,
      prefix: 'strip',
      persistToMediaDir: true,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (file != null) {
      Navigator.pop(context, file.path);
    }
  }

  Future<void> _saveToGallery() async {
    if (_busy || _photos.length < 2) return;
    setState(() => _busy = true);
    await CardCaptureHelper.saveToGallery(
      context,
      _repaintKey,
      prefix: 'daeri_strip',
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _shareStrip() async {
    if (_busy || _photos.length < 2) return;
    setState(() => _busy = true);
    await CardCaptureHelper.shareImage(
      context,
      _repaintKey,
      prefix: 'daeri_strip',
      text: 'daeri photobooth',
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final theme = _kStripThemes[_themeIdx];
    final canExport = _photos.length >= 2 && !_busy;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: DaeriSheetHandle()),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    '4-cut photobooth',
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_photos.length}/4 photos',
                    style: AppTextStyles.caption.copyWith(
                      color: c.roseText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _photos.length < 4 ? _pickFromGallery : null,
                      icon: const Icon(
                        CupertinoIcons.photo_on_rectangle,
                        size: 15,
                      ),
                      label: const Text('from gallery'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _photos.length < 4
                          ? _pickFromDaeriMedia
                          : null,
                      icon: const Icon(CupertinoIcons.collections, size: 15),
                      label: const Text('from daeri'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _kStripThemes.length; i++) ...[
                      DaeriFilterChip(
                        label: _kStripThemes[i].label,
                        selected: _themeIdx == i,
                        activeColor: _kStripThemes[i].borderColor,
                        activeTextColor: i == _kStripThemes.length - 1
                            ? Colors.white
                            : AppColors.textPrimary,
                        unselectedColor: c.surfaceAlt,
                        onTap: () => setState(() => _themeIdx = i),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _captionCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'tiny caption under strip (optional)...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  DaeriFilterChip(
                    label: 'date',
                    selected: _showDate,
                    onTap: () => setState(() => _showDate = !_showDate),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_photos.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 28,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.divider),
                  ),
                  child: Column(
                    children: [
                      Icon(CupertinoIcons.film, size: 30, color: c.roseText),
                      const SizedBox(height: 8),
                      Text(
                        'pick 2 to 4 photos to build your strip',
                        style: AppTextStyles.labelLarge,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'tap any slot later to remove or reorder',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                )
              else
                Center(
                  child: Column(
                    children: [
                      RepaintBoundary(
                        key: _repaintKey,
                        child: _PhotoboothStripFrame(
                          photos: _photos,
                          theme: theme,
                          caption: _captionCtrl.text.trim(),
                          showDate: _showDate,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (var i = 0; i < _photos.length; i++)
                            DaeriChip(
                              label: 'remove #${i + 1}',
                              color: c.surfaceAlt,
                              textColor: c.textSecondary,
                              onTap: () => setState(() => _photos.removeAt(i)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              if (widget.allowAttach)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: canExport ? _saveToGallery : null,
                        icon: const Icon(
                          CupertinoIcons.arrow_down_to_line,
                          size: 16,
                        ),
                        label: const Text('save'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: canExport ? _attachToDaet : null,
                        icon: const Icon(CupertinoIcons.plus, size: 16),
                        label: const Text('attach to daets'),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: canExport ? _saveToGallery : null,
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
                        onPressed: canExport ? _shareStrip : null,
                        icon: const Icon(CupertinoIcons.share, size: 16),
                        label: const Text('share strip'),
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

class _PhotoboothStripFrame extends StatelessWidget {
  const _PhotoboothStripFrame({
    required this.photos,
    required this.theme,
    required this.caption,
    required this.showDate,
  });

  final List<String> photos;
  final _StripTheme theme;
  final String caption;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final dateStamp = DateFormat('yyyy.MM.dd').format(DateTime.now());
    return Container(
      width: 224,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: theme.frameBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withAlpha(24),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < photos.length; i++) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.file(
                  File(photos[i]),
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            if (i != photos.length - 1) const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
          if (caption.isNotEmpty) ...[
            Text(
              caption.toLowerCase(),
              style: AppTextStyles.labelSmall.copyWith(
                color: theme.textColor,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                showDate ? dateStamp : 'memories',
                style: AppTextStyles.caption.copyWith(
                  color: theme.textColor.withAlpha(175),
                  fontSize: 10,
                  letterSpacing: 0.6,
                ),
              ),
              Text(
                'daeri',
                style: AppTextStyles.labelSmall.copyWith(
                  color: theme.accentColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
