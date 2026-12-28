import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/core/preferences/user_preferences.dart';
import 'package:pregnancy/features/pregnant/pregnant_contraction_timer_screen.dart';

void main() {
  testWidgets('contraction timer opens timing, guides, and history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(UserPreferences.instance.clearPregnancyDates);

    UserPreferences.instance.setDueDate(
      DateTime.now().add(const Duration(days: 40)),
    );

    await tester.pumpWidget(
      const MaterialApp(home: PregnantContractionTimerScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Contraction Timer'), findsOneWidget);
    expect(find.text('Track Your\nContractions'), findsOneWidget);
    expect(find.text('Start Timer'), findsOneWidget);
    expect(find.text('How it Works'), findsOneWidget);
    expect(find.text('My Contraction History'), findsOneWidget);
    expect(find.text('When to Contact Your Care Team'), findsWidgets);

    await tester.tap(find.text('How it Works'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tap Start Timer when a contraction begins.'),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Timer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Contraction #1'), findsOneWidget);
    expect(find.text('In Progress'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('Mark'), findsOneWidget);
    expect(find.text('Last Contraction'), findsOneWidget);
    expect(find.text('This Session'), findsOneWidget);

    await tester.ensureVisible(find.text('Pause'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);

    await tester.tap(
      find.byIcon(Icons.arrow_back_ios_new_rounded).hitTestable(),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Track Your\nContractions'), findsOneWidget);

    await tester.ensureVisible(find.text('My Contraction History'));
    await tester.pump();
    await tester.tap(find.text('My Contraction History'));
    await tester.pumpAndSettle();
    expect(find.text('Contraction History'), findsOneWidget);
    expect(find.text('Export / Share Report'), findsOneWidget);
    expect(find.text('Avg. Duration'), findsOneWidget);
  });
}
