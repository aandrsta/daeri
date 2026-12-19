import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/attachment_photo_edit.dart';
import '../utils/attachment_photo_renderer.dart';
import 'attachment_photo_canvas.dart';
import 'daeri_toast.dart';

class AttachmentPhotoEditor extends StatefulWidget {
  const AttachmentPhotoEditor({
    super.key,
    required this.path,
    this.load = AttachmentPhotoRenderer.decode,
    this.save = AttachmentPhotoRenderer.save,
    this.pickOverlay,
  });
  final String path;
  final Future<ui.Image> Function(String) load;
  final Future<String> Function(AttachmentPhotoEdit) save;
  final Future<ui.Image?> Function()? pickOverlay;

  static Future<String?> open(BuildContext context, String path) =>
      Navigator.of(context, rootNavigator: true).push<String>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => AttachmentPhotoEditor(path: path),
        ),
      );
  @override
  State<AttachmentPhotoEditor> createState() => _AttachmentPhotoEditorState();
}

class _AttachmentPhotoEditorState extends State<AttachmentPhotoEditor> {
  AttachmentPhotoEdit? edit;
  PhotoLayer? selected;
  Rect? crop;
  bool busy = false, failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final image = await widget.load(widget.path);
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() => edit = AttachmentPhotoEdit(image));
    } catch (_) {
      if (mounted) {
        setState(() => failed = true);
      }
    }
  }

  @override
  void dispose() {
    edit?.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (busy) {
      return;
    }
    if (crop != null) {
      setState(() => crop = null);
      return;
    }
    if (edit?.changed == true) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('discard changes?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('discard changes'),
            ),
          ],
        ),
      );
      if (!mounted || discard != true) {
        return;
      }
    }
    if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _done() async {
    if (busy) {
      return;
    }
    final session = edit!;
    if (!session.changed) {
      Navigator.pop(context);
      return;
    }
    setState(() => busy = true);
    try {
      final result = await widget.save(session);
      if (mounted) {
        Navigator.pop(context, result);
      }
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        DaeriToast.show(
          context,
          message: 'could not save photo. try again',
          type: DaeriToastType.error,
        );
      }
    }
  }

  Future<ui.Image?> _pick() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) {
      return null;
    }
    return AttachmentPhotoRenderer.decode(file.path, maxSide: 1536);
  }

  Future<void> _addPhoto() async {
    if (busy) {
      return;
    }
    setState(() => busy = true);
    try {
      final image = await (widget.pickOverlay ?? _pick)();
      if (image == null) {
        return;
      }
      if (!mounted) {
        image.dispose();
        return;
      }
      final bounds = edit!.crop;
      final size = applyBoxFit(
        BoxFit.contain,
        Size(image.width.toDouble(), image.height.toDouble()),
        bounds.size * 0.5,
      ).destination;
      final layer = PhotoLayer(
        center: bounds.center,
        width: size.width,
        photo: image,
      );
      edit!.layers.add(layer);
      selected = layer;
    } catch (_) {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'could not open photo',
          type: DaeriToastType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> _text([PhotoLayer? existing]) async {
    final bounds = edit!.crop;
    final unit = bounds.shortestSide;
    final result = await showDialog<PhotoLayer>(
      context: context,
      builder: (_) => _TextDialog(
        layer: existing ?? PhotoLayer(center: bounds.center, width: unit / 14),
        unit: unit,
      ),
    );
    if (!mounted || result == null) {
      return;
    }
    setState(() {
      if (existing == null) {
        edit!.layers.add(result);
      } else {
        edit!.layers[edit!.layers.indexOf(existing)] = result;
      }
      selected = result;
    });
  }

  void _remove() {
    final layer = selected!;
    setState(() {
      edit!.layers.remove(layer);
      selected = null;
    });
    layer.photo?.dispose();
  }

  Widget _tool(IconData icon, String label, VoidCallback action) => TextButton(
    onPressed: action,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 22), const SizedBox(height: 4), Text(label)],
    ),
  );

  Widget _tools(AttachmentPhotoEdit session) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (crop != null) ...[
          const Text('pinch to zoom · drag to position'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                TextButton(
                  onPressed: () => setState(() => crop = session.bounds),
                  child: const Text('original'),
                ),
                for (final aspect in photoCropAspects)
                  TextButton(
                    onPressed: () =>
                        setState(() => crop = session.fit(aspect.$2)),
                    child: Text(aspect.$1),
                  ),
              ],
            ),
          ),
        ] else ...[
          if (selected != null)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (selected!.photo == null)
                    TextButton(
                      onPressed: () => _text(selected),
                      child: const Text('edit text'),
                    ),
                  TextButton(
                    onPressed: _remove,
                    child: const Text('remove layer'),
                  ),
                  IconButton(
                    tooltip: 'deselect',
                    onPressed: () => setState(() => selected = null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _tool(
                Icons.crop,
                'crop',
                () => setState(() => crop = session.crop),
              ),
              _tool(Icons.title, 'text', () => _text()),
              _tool(Icons.add_photo_alternate_outlined, 'add photo', _addPhoto),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = edit;
    return PopScope<String>(
      canPop: !busy && crop == null && session?.changed != true,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) {
          _close();
        }
      },
      child: AbsorbPointer(
        absorbing: busy,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: crop == null ? 'close' : 'cancel crop',
              onPressed: _close,
              icon: const Icon(Icons.close),
            ),
            title: Text(crop == null ? 'preview' : 'crop'),
            actions: [
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else if (session != null)
                TextButton(
                  onPressed: crop == null
                      ? _done
                      : () => setState(() {
                          session.crop = crop!;
                          crop = null;
                          selected = null;
                        }),
                  child: Text(crop == null ? 'done' : 'apply'),
                ),
            ],
          ),
          body: SafeArea(
            child: session == null
                ? Center(
                    child: failed
                        ? const Text('could not open photo')
                        : const CircularProgressIndicator(),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: ColoredBox(
                          color: Colors.black,
                          child: AttachmentPhotoCanvas(
                            edit: session,
                            selected: selected,
                            onSelect: (layer) =>
                                setState(() => selected = layer),
                            crop: crop,
                            onCrop: (value) => setState(() => crop = value),
                            onEditText: () => _text(selected),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: _tools(session),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _TextDialog extends StatefulWidget {
  const _TextDialog({required this.layer, required this.unit});
  final PhotoLayer layer;
  final double unit;
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  static const palette = [
    Colors.white,
    Colors.black,
    Colors.amber,
    Colors.pinkAccent,
    Colors.lightBlueAccent,
    Colors.lightGreenAccent,
  ];
  late String text = widget.layer.text;
  late Color color = widget.layer.color;
  late double size = widget.layer.width;
  @override
  Widget build(BuildContext context) {
    final initial = widget.layer;
    return AlertDialog(
      scrollable: true,
      title: const Text('text'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            initialValue: text,
            autofocus: true,
            maxLines: 3,
            minLines: 1,
            decoration: const InputDecoration(hintText: 'type here'),
            onChanged: (value) => setState(() => text = value),
          ),
          Slider(
            value: size,
            min: (widget.unit / 35).clamp(0.0, initial.width).toDouble(),
            max: initial.width > widget.unit / 4
                ? initial.width
                : widget.unit / 4,
            onChanged: (value) => setState(() => size = value),
          ),
          Wrap(
            children: [
              for (final choice in palette)
                IconButton(
                  onPressed: () => setState(() => color = choice),
                  icon: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: choice,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: choice == color
                            ? Theme.of(context).colorScheme.primary
                            : Colors.grey,
                        width: choice == color ? 4 : 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('cancel'),
        ),
        TextButton(
          onPressed: text.trim().isEmpty
              ? null
              : () => Navigator.pop(
                  context,
                  PhotoLayer(
                    center: initial.center,
                    width: size,
                    text: text.trim(),
                    color: color,
                  )..angle = initial.angle,
                ),
          child: const Text('apply'),
        ),
      ],
    );
  }
}
