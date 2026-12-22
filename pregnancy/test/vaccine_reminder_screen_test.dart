import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/new_mother/new_mother_vaccine_tracker_screen.dart';

void main() {
  testWidgets('vaccine reminders open the add reminder form', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: NewMotherVaccineTrackerScreen(babyName: 'Noah')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('Vaccine'), findsWidgets);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Recorded'), findsOneWidget);
    expect(find.text('Add reminder'), findsOneWidget);

    await tester.tap(find.text('Add reminder'));
    await tester.pumpAndSettle();

    expect(find.text('Add vaccine reminder'), findsOneWidget);
    expect(find.text('Vaccine name *'), findsOneWidget);
    expect(find.text('Dose number (optional)'), findsOneWidget);
    expect(find.text('Date *'), findsOneWidget);
    expect(find.text('Time *'), findsOneWidget);
    expect(find.text('Clinic (optional)'), findsOneWidget);
    expect(find.text('Save reminder'), findsOneWidget);
  });
}
