import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('only the newest toast survives even in the same frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const Scaffold()),
    );
    final context = tester.element(find.byType(Scaffold));
    DaeriToast.show(context, message: 'first');
    DaeriToast.show(context, message: 'Saved');
    await tester.pumpAndSettle();
    expect(find.text('first'), findsNothing);
    expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsOneWidget);
    expect(find.bySemanticsLabel('success, saved'), findsOneWidget);

    await tester.tap(find.text('saved'));
    await tester.pump(const Duration(milliseconds: 40));
    DaeriToast.show(context, message: 'new message', type: DaeriToastType.info);
    await tester.pumpAndSettle();
    expect(find.text('saved'), findsNothing);
    expect(find.byIcon(CupertinoIcons.info_circle_fill), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(Dismissible), findsNothing);
  });

  testWidgets(
    'dark toast respects safe area, reduced motion and swipe dismissal',
    (tester) async {
      const top = 47.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              viewPadding: const EdgeInsets.only(top: top),
              disableAnimations: true,
              textScaler: TextScaler.linear(1.6),
            ),
            child: child!,
          ),
          home: const Scaffold(),
        ),
      );
      DaeriToast.show(
        tester.element(find.byType(Scaffold)),
        message: 'could not save your changes. try again later.',
        type: DaeriToastType.error,
      );
      await tester.pump();
      final banner = find.byType(Dismissible);
      expect(tester.getTopLeft(banner).dy, top + 8);
      expect(
        find.byIcon(CupertinoIcons.exclamationmark_circle_fill),
        findsOneWidget,
      );
      await tester.fling(banner, const Offset(0, -160), 950);
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tapping a toast dismisses it before the timeout', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const Scaffold()),
    );
    DaeriToast.show(
      tester.element(find.byType(Scaffold)),
      message: 'saved',
      topOffset: 60,
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(Dismissible)).dy, 60);
    await tester.tap(find.text('saved'));
    await tester.pumpAndSettle();
    expect(find.text('saved'), findsNothing);
  });

  testWidgets('search updates, trims and clears the query', (tester) async {
    var query = '';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: DaeriSearchField(
            placeholder: 'search daets',
            onChanged: (value) => query = value,
          ),
        ),
      ),
    );
    await tester.enterText(
      find.byType(CupertinoSearchTextField),
      '  #weekend ',
    );
    await tester.pump();
    expect(query, '#weekend');
    await tester.tap(find.byIcon(CupertinoIcons.xmark_circle_fill));
    await tester.pump();
    expect(query, isEmpty);
  });
}
