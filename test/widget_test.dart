import 'package:daeri/core/utils/update_checker.dart';
import 'package:daeri/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    UpdateChecker.disableAutoCheckForTest = true;
    await tester.pumpWidget(const DaeriApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
