import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/core/preferences/user_preferences.dart';
import 'package:pregnancy/features/pregnant/pregnant_vitamins_screen.dart';

void main() {
  testWidgets('vitamins screen uses the pink theme', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(UserPreferences.instance.clearPregnancyDates);

    UserPreferences.instance.setDueDate(
      DateTime.now().add(const Duration(days: 80)),
    );

    await tester.pumpWidget(const MaterialApp(home: PregnantVitaminsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Vitamins & Nutrients'), findsOneWidget);
    expect(find.text('Safe daily nourishment'), findsOneWidget);
    expect(find.text('Today’s checklist'), findsOneWidget);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, const Color(0xFFFFF5F7));
  });
}
