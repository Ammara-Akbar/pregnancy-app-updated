import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/new_mother/new_mother_baby_sleep_tracker_screen.dart';

void main() {
  testWidgets('log sleep screen shows nap and night options', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LogSleepScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Log sleep'), findsOneWidget);
    expect(find.text('Nap'), findsOneWidget);
    expect(find.text('Night sleep'), findsOneWidget);
    expect(find.text('Start time'), findsOneWidget);
    expect(find.text('End time'), findsOneWidget);
    expect(find.text('Save sleep'), findsOneWidget);

    await tester.tap(find.text('Night sleep'));
    await tester.pump();
    expect(find.text('Duration'), findsOneWidget);
  });
}
