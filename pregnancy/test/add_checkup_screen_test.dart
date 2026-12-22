import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/new_mother/new_mother_postpartum_checkup_screen.dart';

void main() {
  testWidgets('baby checkups hub shows upcoming and completed tabs', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NewMotherPostpartumCheckupScreen(daysPostpartum: 30),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Baby checkups'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Add checkup'), findsOneWidget);

    await tester.tap(find.text('Add checkup'));
    await tester.pumpAndSettle();

    expect(find.text('Checkup title'), findsOneWidget);
    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Save checkup'), findsOneWidget);

    await tester.tap(find.text('Save checkup'));
    await tester.pump();
    expect(find.text('Add a checkup title to save'), findsOneWidget);
  });
}
