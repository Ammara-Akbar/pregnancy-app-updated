import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/new_mother/new_mother_baby_temperature_screen.dart';

void main() {
  testWidgets('log temperature screen shows mock fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LogTemperatureScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Log temperature'), findsOneWidget);
    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Temperature'), findsOneWidget);
    expect(find.text('36.8'), findsOneWidget);
    expect(find.text('°C'), findsOneWidget);
    expect(find.text('°F'), findsOneWidget);
    expect(find.text('Underarm'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('Save temperature'), findsOneWidget);

    await tester.tap(find.text('°F'));
    await tester.pump();
    expect(find.text('98.2'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded));
    await tester.pump();
    expect(find.text('98.3'), findsOneWidget);
  });
}
