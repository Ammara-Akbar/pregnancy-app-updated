import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/new_mother/new_mother_growth_tracker_screen.dart';

void main() {
  testWidgets('growth tracker opens add measurement and history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: NewMotherGrowthTrackerScreen(babyName: 'Noah')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Baby Growth'), findsOneWidget);
    expect(find.text('Latest measurements'), findsOneWidget);
    expect(find.text('Weight'), findsWidgets);
    expect(find.text('Length'), findsWidgets);
    expect(find.text('Head'), findsWidgets);
    expect(find.text('Add measurement'), findsOneWidget);

    await tester.tap(find.text('Add measurement'));
    await tester.pumpAndSettle();

    expect(find.text('Add measurement'), findsWidgets);
    expect(find.text('Enter the measurements you have.'), findsOneWidget);
    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Weight (optional)'), findsOneWidget);
    expect(find.text('Length (optional)'), findsOneWidget);
    expect(find.text('Head circumference (optional)'), findsOneWidget);
    expect(find.text('Notes (optional)'), findsOneWidget);
    expect(find.text('Save measurement'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('View history >'));
    await tester.pumpAndSettle();

    expect(find.text('Growth history'), findsOneWidget);
  });
}
