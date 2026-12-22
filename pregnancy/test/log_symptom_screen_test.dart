import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/new_mother/new_mother_health_symptoms_screen.dart';

void main() {
  testWidgets('log symptom requires a selected symptom', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LogSymptomScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Log symptom'), findsOneWidget);
    expect(find.text('Cough'), findsOneWidget);
    expect(find.text('Runny nose'), findsOneWidget);
    expect(find.text('Rash'), findsOneWidget);
    expect(find.text('Vomiting'), findsOneWidget);
    expect(find.text('Diarrhea'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('Save symptom'), findsOneWidget);

    await tester.tap(find.text('Save symptom'));
    await tester.pump();
    expect(find.text('Select a symptom to save'), findsOneWidget);

    await tester.tap(find.text('Runny nose'));
    await tester.pump();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });
}
