import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/pregnant/pregnant_bp_tracker_screen.dart';

void main() {
  testWidgets('bp tracker opens log, history, and reading form fields', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: PregnantBpTrackerScreen(journeyId: 'new_mother')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Blood pressure'), findsOneWidget);
    expect(find.text('Latest reading'), findsOneWidget);
    expect(find.text('Last 7 days'), findsOneWidget);
    expect(find.text('Recent records'), findsOneWidget);
    expect(find.text('Log reading'), findsOneWidget);

    await tester.tap(find.text('Log reading'));
    await tester.pumpAndSettle();

    expect(find.text('Log blood pressure'), findsOneWidget);
    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Systolic (mmHg)'), findsOneWidget);
    expect(find.text('Diastolic (mmHg)'), findsOneWidget);
    expect(find.text('Pulse (bpm)  Optional'), findsOneWidget);
    expect(find.text('Notes  Optional'), findsOneWidget);
    expect(find.text('Save reading'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('View history'));
    await tester.pumpAndSettle();

    expect(find.text('Blood pressure history'), findsOneWidget);
    expect(find.text('Readings'), findsOneWidget);
  });
}
