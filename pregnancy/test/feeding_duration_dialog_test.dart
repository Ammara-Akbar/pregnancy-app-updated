import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/new_mother/new_mother_feeding_tracker_screen.dart';

void main() {
  testWidgets('manual duration dialog closes without a dependents assertion', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LogFeedingScreen()));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Manual duration'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Manual duration'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      '18',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('18 min'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Manual duration'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Manual duration'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
