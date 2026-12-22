import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/pregnant/pregnant_weight_tracker_screen.dart';

void main() {
  testWidgets('weight tracker opens the log weight form', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: PregnantWeightTrackerScreen(journeyId: 'new_mother'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Weight tracker'), findsOneWidget);
    expect(find.text('Latest recorded weight'), findsOneWidget);
    expect(find.text('Recent records'), findsOneWidget);
    expect(find.text('Log weight'), findsOneWidget);

    await tester.tap(find.text('Log weight'));
    await tester.pumpAndSettle();

    expect(find.text('Log weight'), findsWidgets);
    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Weight'), findsOneWidget);
    expect(find.text('kg'), findsOneWidget);
    expect(find.text('lb'), findsOneWidget);
    expect(find.text('Save weight'), findsOneWidget);

    await tester.tap(find.text('lb'));
    await tester.pump();
    expect(find.text('lb'), findsOneWidget);
  });
}
