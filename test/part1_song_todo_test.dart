import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/utils/media_storage.dart';
import 'package:daeri/core/widgets/song_attachment_card.dart';
import 'package:daeri/features/compose/song_picker_sheet.dart';
import 'package:daeri/features/health/todo_tab.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeTodoProvider extends TodoProvider {
  _FakeTodoProvider(this._items);

  final List<TodoModel> _items;

  @override
  List<TodoModel> get todos => _items;

  @override
  List<TodoModel> get pendingTodos => _items.where((t) => !t.isDone).toList();

  @override
  List<TodoModel> get completedTodos => _items.where((t) => t.isDone).toList();

  @override
  bool get isLoading => false;
}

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

  group('TodoTab _TodoCard horizontal alignment', () {
    testWidgets('circle, title, star, and trash share horizontal center', (
      tester,
    ) async {
      final fakeTodos = _FakeTodoProvider([
        TodoModel(
          id: 't1',
          title: 'buy matcha powder',
          notes: 'ceremonial grade',
          dueDate: '2026-12-05',
          createdAt: DateTime(2026, 12, 4),
        ),
      ]);

      await tester.pumpWidget(
        ChangeNotifierProvider<TodoProvider>.value(
          value: fakeTodos,
          child: const MaterialApp(home: Scaffold(body: TodoTab())),
        ),
      );

      final titleFinder = find.text('buy matcha powder');
      final starFinder = find.byIcon(CupertinoIcons.star);
      final trashFinder = find.byIcon(Icons.delete_outline_rounded);
      expect(titleFinder, findsOneWidget);
      expect(starFinder, findsOneWidget);
      expect(trashFinder, findsOneWidget);

      final titleCenterY = tester.getCenter(titleFinder).dy;
      final starCenterY = tester.getCenter(starFinder).dy;
      final trashCenterY = tester.getCenter(trashFinder).dy;

      expect((titleCenterY - starCenterY).abs(), lessThan(2.0));
      expect((titleCenterY - trashCenterY).abs(), lessThan(2.0));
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
