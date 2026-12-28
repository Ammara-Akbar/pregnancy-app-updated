import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/core/preferences/user_preferences.dart';
import 'package:pregnancy/features/pregnant/pregnant_baby_position_assessment_screen.dart';

void main() {
  testWidgets('baby position check walks through the observation steps', (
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
      const MaterialApp(home: PregnantBabyPositionAssessmentScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text("Know your baby's position"), findsOneWidget);
    expect(find.text('Add Position'), findsOneWidget);
    expect(find.text('Edit Position'), findsNothing);
    expect(find.text('Position History'), findsOneWidget);
    expect(find.text('Position Guide'), findsOneWidget);
    expect(find.text('Tips & Exercises'), findsOneWidget);
    expect(find.text('Current Week'), findsOneWidget);

    await tester.tap(find.text('Position Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Head Down (Cephalic)'), findsOneWidget);
    expect(find.text('Breech'), findsOneWidget);
    expect(find.text('Transverse'), findsOneWidget);
    expect(find.text('Oblique'), findsOneWidget);
    await tester.tap(find.text('Head Down (Cephalic)'));
    await tester.pumpAndSettle();
    expect(find.text('What it means'), findsOneWidget);
    expect(find.text('Save guide'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tips & Exercises'));
    await tester.pumpAndSettle();
    expect(find.text('Helpful Tips'), findsOneWidget);
    expect(find.text('Notice your baby’s usual movements'), findsOneWidget);
    expect(find.text('Save tip'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Pelvic Tilt'), 240);
    expect(find.text('Pelvic Tilt'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Open-Knee Chest'), 240);
    expect(find.text('Open-Knee Chest'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Use a Birth Ball'), 240);
    expect(find.text('Use a Birth Ball'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Pelvic Tilt'), -240);
    await tester.tap(find.text('Pelvic Tilt'));
    await tester.pumpAndSettle();
    expect(find.text('Exercise Details'), findsOneWidget);
    expect(find.text('How to do it'), findsOneWidget);
    expect(find.text('Save exercise'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Position History'));
    await tester.pumpAndSettle();
    expect(find.text('No baby position checks saved yet.'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Position'));
    await tester.pumpAndSettle();

    expect(find.text('About your pregnancy'), findsOneWidget);
    expect(find.text('Step 1 of 7'), findsOneWidget);

    await tester.tap(find.text('Yes'));
    await tester.pump();
    await tester.tap(find.text('Round'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(
      find.text("Where do you feel most of your baby's movements?"),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Right side'));
    await tester.tap(find.text('Right side'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Where do you feel the strongest kicks?'), findsOneWidget);
  });
}
