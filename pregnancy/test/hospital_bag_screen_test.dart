import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/core/preferences/user_preferences.dart';
import 'package:pregnancy/features/pregnant/pregnant_hospital_bag_screen.dart';

void main() {
  testWidgets('hospital bag opens checklist, documents, stage, and reminder', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(UserPreferences.instance.clearPregnancyDates);

    UserPreferences.instance.setDueDate(
      DateTime.now().add(const Duration(days: 50)),
    );

    await tester.pumpWidget(
      const MaterialApp(home: PregnantHospitalBagScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Hospital Bag'), findsWidgets);
    expect(find.text('Your Packing Progress'), findsOneWidget);
    expect(find.text('Packing Checklist'), findsOneWidget);
    expect(find.text("Mom's Documents"), findsOneWidget);
    expect(find.text('Recommended by Stage'), findsOneWidget);

    await tester.tap(find.text('Packing Checklist'));
    await tester.pumpAndSettle();
    expect(find.text('Packing Checklist'), findsOneWidget);
    expect(find.text('For Mom (7 items)'), findsOneWidget);
    expect(find.text('Comfortable birth outfit'), findsOneWidget);
    expect(find.text('Documents'), findsOneWidget);
    await tester.tap(find.text('Comfortable birth outfit'));
    await tester.pump();
    expect(find.text('Packed: 1 of 24 items (4%)'), findsOneWidget);
    await tester.tap(
      find.byIcon(Icons.arrow_back_ios_new_rounded).hitTestable(),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("Mom's Documents"));
    await tester.pumpAndSettle();
    expect(find.text('Important Documents'), findsOneWidget);
    expect(find.text('Mother ID / Passport'), findsOneWidget);
    await tester.tap(
      find.byIcon(Icons.arrow_back_ios_new_rounded).hitTestable(),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Recommended by Stage'));
    await tester.tap(find.text('Recommended by Stage'));
    await tester.pumpAndSettle();
    expect(find.text('What to Pack\nand When'), findsOneWidget);
    expect(find.text('28 – 32 Weeks'), findsOneWidget);
    await tester.tap(
      find.byIcon(Icons.arrow_back_ios_new_rounded).hitTestable(),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tips & Reminders'));
    await tester.tap(find.text('Tips & Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set Hospital Bag Reminder'));
    await tester.pumpAndSettle();
    expect(find.text('Hospital Bag Reminder'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save Reminder'),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Save Reminder'), findsOneWidget);
  });
}
