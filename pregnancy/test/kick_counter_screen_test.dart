import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/core/preferences/user_preferences.dart';
import 'package:pregnancy/features/pregnant/pregnant_kick_counter_screen.dart';

void main() {
  testWidgets('kick counter opens counting, history, and settings', (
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
      const MaterialApp(home: PregnantKickCounterScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Kick Counter'), findsOneWidget);
    expect(find.text("Track your baby's movements"), findsOneWidget);
    expect(find.text('Start Kick Count'), findsOneWidget);
    expect(find.text('Kick History'), findsOneWidget);
    expect(find.text('Settings & Target'), findsOneWidget);

    await tester.tap(find.text('Start Kick Count'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Counting Kicks'), findsOneWidget);
    expect(find.text('Tap when you feel a kick'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('End'), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.text('Resume'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded).last);
    await tester.pumpAndSettle();

    expect(
      find.text('Start Kick Count').evaluate().isNotEmpty ||
          find.text('Resume Kick Count').evaluate().isNotEmpty,
      isTrue,
    );

    await tester.tap(find.text('Kick History'));
    await tester.pumpAndSettle();
    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('Weekly Summary'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings & Target'));
    await tester.pumpAndSettle();
    expect(find.text('Daily Target'), findsOneWidget);
    expect(find.text('Reminder'), findsOneWidget);
    expect(find.text('Reminder Time'), findsOneWidget);
  });
}
