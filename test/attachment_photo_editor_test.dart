import 'dart:ui' as ui;

import 'package:daeri/core/widgets/attachment_photo_editor.dart';
import 'package:daeri/core/widgets/attachment_photo_canvas.dart';
import 'package:daeri/core/widgets/media_attachment_composer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

ui.Image fixture() {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(Colors.blue, BlendMode.src);
  final pic = recorder.endRecording();
  final image = pic.toImageSync(400, 300);
  pic.dispose();
  return image;
}

void main() {
  testWidgets('small dark screen preserves moved overlay after failed export', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: AttachmentPhotoEditor(
          path: 'photo',
          load: (_) async => fixture(),
          pickOverlay: () async => fixture(),
          save: (_) async {
            attempts++;
            throw StateError('full disk');
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('add photo'));
    await tester.pumpAndSettle();
    final canvas = find.byType(AttachmentPhotoCanvas);
    final layer = tester
        .widget<AttachmentPhotoCanvas>(canvas)
        .edit
        .layers
        .single;
    final before = layer.center;
    await tester.drag(canvas, const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(layer.center.dx, greaterThan(before.dx));
    final moved = layer.center;
    await tester.tap(find.text('done'));
    await tester.pumpAndSettle();
    expect(find.text('could not save photo. try again'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(
      tester.widget<AttachmentPhotoCanvas>(canvas).edit.layers.single.center,
      moved,
    );
    expect(find.text('done'), findsOneWidget);
  });

  testWidgets('only the upper right button removes the second photo', (
    tester,
  ) async {
    var draft = const MediaAttachmentDraft(
      imagePaths: ['missing1', 'missing2', 'missing3'],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 210,
            child: MediaAttachmentPreviewList(
              draft: draft,
              onChanged: (value) => draft = value,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final box = tester.getRect(find.byType(Image).at(1));
    for (final offset in [
      box.center,
      box.bottomRight - const Offset(5, 5),
      box.topLeft + const Offset(6, 6),
    ]) {
      await tester.tapAt(offset);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(AttachmentPhotoEditor), findsOneWidget);
      expect(
        tester
            .widget<AttachmentPhotoEditor>(find.byType(AttachmentPhotoEditor))
            .path,
        'missing2',
      );
      await tester.tap(find.byTooltip('close'));
      await tester.pumpAndSettle();
      expect(draft.imagePaths, hasLength(3));
    }
    await tester.dragFrom(box.center, const Offset(-90, 0));
    await tester.pumpAndSettle();
    expect(find.byType(AttachmentPhotoEditor), findsNothing);
    expect(draft.imagePaths, hasLength(3));
    final second = tester.getRect(find.byType(Image).at(1));
    await tester.tapAt(second.topRight + const Offset(-15, 15));
    await tester.pumpAndSettle();
    expect(draft.imagePaths, ['missing1', 'missing3']);
    expect(find.byType(AttachmentPhotoEditor), findsNothing);
  });

  testWidgets('crop cancel, text and overlay, discard guard, save once', (
    tester,
  ) async {
    String? result;
    var saves = 0;
    var picks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AttachmentPhotoEditor(
                      path: 'photo',
                      load: (_) async => fixture(),
                      pickOverlay: () async => ++picks == 1 ? null : fixture(),
                      save: (edit) async {
                        saves++;
                        expect(edit.layers.first.text, 'hello');
                        expect(edit.layers.last.photo, isNotNull);
                        expect(edit.crop.width, edit.crop.height);
                        return 'edited';
                      },
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(String text) async {
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    await tap('open');
    await tap('done');
    expect(saves, 0);
    await tap('open');
    await tap('crop');
    await tap('1:1');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AttachmentPhotoCanvas>(find.byType(AttachmentPhotoCanvas))
          .edit
          .changed,
      isFalse,
    );
    await tap('text');
    await tester.enterText(find.byType(TextFormField), 'hello');
    await tester.pump();
    await tap('apply');
    await tap('add photo');
    expect(find.text('edit text'), findsOneWidget);
    await tap('add photo');
    await tap('remove layer');
    await tap('add photo');
    await tap('crop');
    await tap('1:1');
    await tap('apply');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap('keep editing');
    await tap('done');
    expect(result, 'edited');
    expect(saves, 1);
    await tap('open');
    await tap('add photo');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap('discard changes');
    expect(result, isNull);
    expect(saves, 1);
  });
}
