part of 'daet_albums_screen.dart';

Future<void> _openAlbumFormSheet(
  BuildContext context, {
  DaetAlbum? existing,
  String? initialEntryId,
  String? initialReplyId,
}) async {
  final albumPhotos = existing != null
      ? context
            .read<JournalProvider>()
            .itemsForAlbum(existing.id)
            .expand((item) => item.imagePaths)
            .where((path) => path.isNotEmpty && File(path).existsSync())
            .toSet()
            .toList(growable: false)
      : const <String>[];

  await showDaeriBottomSheet<void>(
    context,
    builder: (_) => _AlbumFormSheet(
      existing: existing,
      initialEntryId: initialEntryId,
      initialReplyId: initialReplyId,
      albumPhotos: albumPhotos,
    ),
  );
}

class _AlbumFormSheet extends StatefulWidget {
  const _AlbumFormSheet({
    this.existing,
    this.initialEntryId,
    this.initialReplyId,
    required this.albumPhotos,
  });

  final DaetAlbum? existing;
  final String? initialEntryId;
  final String? initialReplyId;
  final List<String> albumPhotos;

  @override
  State<_AlbumFormSheet> createState() => _AlbumFormSheetState();
}

class _AlbumFormSheetState extends State<_AlbumFormSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late int _selectedColor;
  late ScrapbookPaperTheme _selectedTheme;
  String? _coverPath;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    _selectedColor =
        widget.existing?.color ?? AppColors.pastelSwatches.first.toARGB32();
    _selectedTheme = widget.existing?.theme ?? ScrapbookPaperTheme.cream;
    _coverPath = widget.existing?.coverImagePath;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final trimmedTitle = _titleCtrl.text.trim();
    if (trimmedTitle.isEmpty) return;
    final journal = context.read<JournalProvider>();
    if (_isEditing) {
      final trimmedDesc = _descCtrl.text.trim();
      await journal.updateAlbum(
        widget.existing!.copyWith(
          title: trimmedTitle,
          description: trimmedDesc.isEmpty ? null : trimmedDesc,
          clearDescription: trimmedDesc.isEmpty,
          coverImagePath: _coverPath,
          clearCoverImage: _coverPath == null,
          color: _selectedColor,
          paperTheme: _selectedTheme.storageKey,
        ),
      );
      if (mounted) {
        Navigator.pop(context);
        DaeriToast.show(context, message: 'scrapbook cover updated');
      }
      return;
    }
    final created = await journal.createAlbum(
      title: trimmedTitle,
      description: _descCtrl.text,
      coverImagePath: _coverPath,
      color: _selectedColor,
      paperTheme: _selectedTheme.storageKey,
    );
    if (created != null && widget.initialEntryId != null) {
      await journal.addEntryToAlbum(created.id, widget.initialEntryId!);
    }
    if (created != null && widget.initialReplyId != null) {
      await journal.addReplyToAlbum(created.id, widget.initialReplyId!);
    }
    if (mounted) {
      Navigator.pop(context);
      DaeriToast.show(context, message: 'scrapbook album created');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final previewTitle = _titleCtrl.text.trim().isEmpty
        ? 'untitled album'
        : _titleCtrl.text.trim().toLowerCase();
    final previewDesc = _descCtrl.text.trim().toLowerCase();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 12),
            Text(
              _isEditing ? 'edit scrapbook cover' : 'new scrapbook album',
              style: AppTextStyles.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            _AlbumCoverPreview(
              title: previewTitle,
              description: previewDesc.isEmpty ? null : previewDesc,
              coverImagePath: _coverPath,
              color: Color(_selectedColor),
              theme: _selectedTheme,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'album title (e.g. jogja trip, favorites 2026)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'short subtitle (optional)',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'cover photo',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const Spacer(),
                if (_coverPath != null)
                  TextButton(
                    onPressed: () => setState(() => _coverPath = null),
                    child: Text(
                      'remove',
                      style: TextStyle(color: c.textSecondary),
                    ),
                  ),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 80,
                    );
                    if (picked != null && mounted) {
                      setState(() => _coverPath = picked.path);
                    }
                  },
                  icon: const Icon(CupertinoIcons.photo, size: 16),
                  label: Text(
                    _coverPath == null ? 'pick photo' : 'change photo',
                  ),
                ),
              ],
            ),
            if (widget.albumPhotos.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'or pick from album photos',
                style: AppTextStyles.captionOf(context),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 54,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.albumPhotos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final path = widget.albumPhotos[idx];
                    final selected = _coverPath == path;
                    return GestureDetector(
                      onTap: () => setState(() => _coverPath = path),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? AppColors.roseDark : c.divider,
                            width: selected ? 2.2 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.file(File(path), fit: BoxFit.cover),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              'pastel cover color',
              style: AppTextStyles.labelLarge.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: AppColors.pastelSwatches.map((swatch) {
                final val = swatch.toARGB32();
                final selected = val == _selectedColor;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = val),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? c.textPrimary : Colors.transparent,
                        width: 2.2,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text(
              'paper style',
              style: AppTextStyles.labelLarge.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: ScrapbookPaperTheme.values.map((t) {
                return DaeriFilterChip(
                  label: t.label,
                  selected: _selectedTheme == t,
                  onTap: () => setState(() => _selectedTheme = t),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                child: Text(_isEditing ? 'save cover' : 'create album'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

