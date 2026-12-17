import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/utils/media_storage.dart';
import 'package:daeri/core/widgets/song_attachment_card.dart';
import 'package:daeri/features/compose/song_picker_sheet.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EntryModel songStartMs', () {
    test('defaults to 0 when missing from map and round-trips via toMap', () {
      final now = DateTime(2026, 12, 4, 10, 0);
      final legacy = EntryModel.fromMap({
        'id': 'e1',
        'body': 'hello',
        'created_at': now.millisecondsSinceEpoch,
        'updated_at': now.millisecondsSinceEpoch,
      });
      expect(legacy.songStartMs, 0);

      final withOffset = legacy.copyWith(
        songTitle: 'Blue',
        songArtist: 'Yung Kai',
        songPreviewUrl: 'https://example.com/preview.m4a',
        songStartMs: 14000,
      );
      final map = withOffset.toMap();
      expect(map['song_start_ms'], 14000);

      final restored = EntryModel.fromMap(map);
      expect(restored.songStartMs, 14000);
      expect(restored.songTitle, 'Blue');
    });
  });

  group('SongAttachmentCard startMs display', () {
    testWidgets('shows start offset label and edit button when configured', (
      tester,
    ) async {
      var edited = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SongAttachmentCard(
              title: 'Blue',
              artist: 'Yung Kai',
              previewUrl: 'https://example.com/preview.m4a',
              startMs: 12000,
              onEditStart: () => edited = true,
            ),
          ),
        ),
      );

      expect(find.text('blue'), findsOneWidget);
      expect(find.text('yung kai · from 0:12'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.slider_horizontal_3), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.slider_horizontal_3));
      expect(edited, isTrue);
    });
  });

  group('TodoModel serialization', () {
    test('round-trips dueDate, priority, and subtasks cleanly', () {
      final created = DateTime(2026, 12, 4);
      final todo = TodoModel(
        id: 't1',
        title: 'buy matcha powder',
        notes: 'ceremonial grade',
        priority: 1,
        dueDate: '2026-12-05',
        subtasks: const [TodoSubtask(id: 's1', title: 'check whisk', isDone: true)],
        createdAt: created,
      );
      final restored = TodoModel.fromMap(todo.toMap());
      expect(restored.id, 't1');
      expect(restored.title, 'buy matcha powder');
      expect(restored.priority, 1);
      expect(restored.dueDate, '2026-12-05');
      expect(restored.subtasks.length, 1);
      expect(restored.subtasks.first.isDone, isTrue);
    });
  });

  group('Local Full-Duration Song Import & Trimmer', () {
    test('parseAudioFileName extracts artist and title cleanly', () {
      final pair = SongPickerSheet.parseAudioFileName(
        r'C:\Music\Yung Kai - Blue.mp3',
      );
      expect(pair.artist, 'Yung Kai');
      expect(pair.title, 'Blue');

      final numbered = SongPickerSheet.parseAudioFileName(
        '/storage/emulated/0/Music/01 - Laufey - From The Start.flac',
      );
      expect(numbered.artist, 'Laufey');
      expect(numbered.title, 'From The Start');

      final simple = SongPickerSheet.parseAudioFileName(
        'rainy_night_piano.m4a',
      );
      expect(simple.artist, 'local audio');
      expect(simple.title, 'rainy night piano');
    });

    test(
      'MediaStorage classifies .flac/.opus and detects remote vs local URL',
      () {
        expect(MediaStorage.classifyExtension('.flac'), MediaKind.audio);
        expect(MediaStorage.mimeTypeForExtension('.flac'), 'audio/flac');
        expect(MediaStorage.mimeTypeForExtension('.opus'), 'audio/opus');
        expect(
          MediaStorage.isRemoteUrl('https://audio.example.com/a.m4a'),
          isTrue,
        );
        expect(
          MediaStorage.isRemoteUrl('/data/user/0/daeri/song.mp3'),
          isFalse,
        );
        expect(MediaStorage.isRemoteUrl(r'C:\Users\kano\song.mp3'), isFalse);
      },
    );

    testWidgets(
      'SongAttachmentCard displays full trimmed range for local song',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SongAttachmentCard(
                title: 'Blue',
                artist: 'Yung Kai',
                previewUrl: '/tmp/daeri_media/abc123.mp3',
                startMs: 75000,
                endMs: 125000,
              ),
            ),
          ),
        );
        expect(find.text('blue'), findsOneWidget);
        expect(find.text('yung kai · 1:15 - 2:05'), findsOneWidget);
      },
    );
  });
}
