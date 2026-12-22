import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/new_mother/new_mother_care_guides_screen.dart';

void main() {
  testWidgets('care guides lists articles and opens details', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: NewMotherCareGuidesScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Care Guides'), findsOneWidget);
    expect(find.text('All articles'), findsOneWidget);
    expect(find.text('Understanding baby crying'), findsOneWidget);
    expect(find.text('Baby bathing basics'), findsOneWidget);
    expect(find.text('Feeding your baby'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'sleep');
    await tester.pump();
    expect(find.text('Baby sleep basics'), findsOneWidget);
    expect(find.text('Diaper care'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tester.tap(find.text('Understanding baby crying'));
    await tester.pumpAndSettle();

    expect(find.text('Guide details'), findsOneWidget);
    expect(find.text('Understanding your baby'), findsOneWidget);
    expect(
      find.text('When to contact a healthcare professional'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Saved guides'));
    await tester.pumpAndSettle();
    expect(find.text('Saved Guides'), findsOneWidget);
    expect(find.text('Search saved articles'), findsOneWidget);
  });
}
