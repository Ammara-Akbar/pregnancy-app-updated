import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/new_mother/new_mother_tummy_time_timer_screen.dart';

void main() {
  testWidgets('tummy time opens the timer and past session form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: NewMotherTummyTimeTimerScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Tummy Time'), findsOneWidget);
    expect(find.text('Recent history'), findsOneWidget);
    expect(find.text('Start timer'), findsOneWidget);
    expect(find.text('Log past session'), findsOneWidget);

    await tester.tap(find.text('Start timer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tummy time in progress'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('End session'), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded).last);
    await tester.pumpAndSettle();

    expect(find.text('Start timer'), findsOneWidget);
    await tester.tap(find.text('Log past session'));
    await tester.pumpAndSettle();

    expect(find.text('Log tummy time'), findsOneWidget);
    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Duration'), findsOneWidget);
    expect(find.text('Save session'), findsOneWidget);
  });
}
