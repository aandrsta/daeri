import 'dart:io';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:daeri/core/models/attachment_photo_edit.dart';
import 'package:daeri/core/utils/attachment_photo_renderer.dart';
import 'package:flutter_test/flutter_test.dart';

ui.Image solid(int w, int h, ui.Color color) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(color, ui.BlendMode.src);
  final pic = recorder.endRecording();
  final image = pic.toImageSync(w, h);
  pic.dispose();
  return image;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('save, decode and crop a copy without modifying the original', () async {
    final dir = await Directory.systemTemp.createTemp('photo_test_');
    addTearDown(() => dir.delete(recursive: true));
    final original = AttachmentPhotoEdit(
      solid(400, 300, const ui.Color(0xff000000)),
    );
    addTearDown(original.dispose);
    final path = await AttachmentPhotoRenderer.save(
      original,
      baseDirOverride: dir,
    );
    final bytes = await File(path).readAsBytes();
    final edit = AttachmentPhotoEdit(
      await AttachmentPhotoRenderer.decode(path, maxSide: 200),
    );
    addTearDown(edit.dispose);
    expect(edit.bounds.size, const ui.Size(200, 150));
    edit.crop = edit.fit(1);
    edit.layers.add(
      PhotoLayer(center: edit.crop.center, width: 24, text: 'daeri'),
    );
    final result = await AttachmentPhotoRenderer.save(
      edit,
      baseDirOverride: dir,
    );
    expect(result, isNot(path));
    final copy = await AttachmentPhotoRenderer.decode(result);
    addTearDown(copy.dispose);
    expect(copy.width, 150);
    expect(copy.height, 150);
    final pixels = await copy.toByteData();
    expect(
      [for (var i = 0; i < pixels!.lengthInBytes; i += 4) pixels.getUint8(i)]
          .any((r) => r > 0),
      isTrue,
    );
    expect(await File(path).readAsBytes(), bytes);
    expect(dir.listSync(), hasLength(1));
  });
  for (final portrait in [true, false]) {
    test(
      'crop preserves layer order, rotation and source coordinates portrait=$portrait',
      () async {
        final edit = AttachmentPhotoEdit(
          solid(
            portrait ? 100 : 200,
            portrait ? 200 : 100,
            const ui.Color(0xff000000),
          ),
        );
        addTearDown(edit.dispose);
        final center = edit.bounds.center;
        edit.layers.add(
          PhotoLayer(
            center: center,
            width: 60,
            photo: solid(30, 30, const ui.Color(0xff00ff00)),
          ),
        );
        edit.layers.add(
          PhotoLayer(
            center: center,
            width: 40,
            photo: solid(40, 10, const ui.Color(0xffff0000)),
          )..angle = math.pi / 2,
        );
        edit.crop = edit.fit(1);
        final output = await AttachmentPhotoRenderer.render(edit);
        addTearDown(output.dispose);
        expect(output.width, 100);
        expect(output.height, 100);
        final bytes = (await output.toByteData())!;
        int pixel(int x, int y) => bytes.getUint32((y * 100 + x) * 4);
        expect(pixel(50, 65), 0xff0000ff);
        expect(pixel(65, 50), 0x00ff00ff);
        expect(pixel(10, 10), 0x000000ff);
        final zoom = edit.zoom(edit.crop, center, const ui.Offset(.5, .5), 2);
        expect(zoom.center, center);
        expect(zoom.width, 50);
        expect(
          edit.zoom(zoom, center, const ui.Offset(10, 10), 1).topLeft,
          ui.Offset.zero,
        );
      },
    );
  }
}
