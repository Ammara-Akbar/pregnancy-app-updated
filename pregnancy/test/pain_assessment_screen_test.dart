import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/core/preferences/user_preferences.dart';
import 'package:pregnancy/features/pregnant/pregnant_pain_assessment_screen.dart';

void main() {
  testWidgets('pain assessment keeps actions in theme button containers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(UserPreferences.instance.clearPregnancyDates);

    UserPreferences.instance.setDueDate(
      DateTime.now().add(const Duration(days: 80)),
    );

    await tester.pumpWidget(
      const MaterialApp(home: PregnantPainAssessmentScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Pain Assessment'), findsOneWidget);
    expect(find.byTooltip('History'), findsNothing);
    expect(find.byTooltip('Share PDF with doctor'), findsNothing);

    expect(find.text('Where do you feel the pain?'), findsOneWidget);
    expect(find.text('How would you rate your pain?'), findsOneWidget);
    expect(find.text('Our assessment'), findsNothing);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Save'),
      240,
      scrollable: scrollable,
    );
    expect(find.text('Save'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('View guidance'),
      240,
      scrollable: scrollable,
    );
    expect(find.text('View guidance'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('History'),
      240,
      scrollable: scrollable,
    );
    expect(find.text('History'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Share with our care team'),
      240,
      scrollable: scrollable,
    );
    expect(find.text('Share with our care team'), findsOneWidget);
    expect(find.text('Recent pain logs'), findsNothing);
    expect(find.text('Our assessment'), findsNothing);

    await tester.ensureVisible(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Pain History'), findsOneWidget);
    expect(find.text('No pain logs saved yet.'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('View guidance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View guidance'));
    await tester.pumpAndSettle();
    expect(find.text('Our assessment'), findsWidgets);
    expect(
      find.textContaining('You selected moderate pain in the lower abdomen'),
      findsOneWidget,
    );
    expect(find.textContaining('less than 1 hour'), findsOneWidget);
    expect(find.textContaining('comes and goes'), findsWidgets);
    expect(find.text('Done'), findsOneWidget);
  });
}
