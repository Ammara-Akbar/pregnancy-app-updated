import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pregnancy/features/pregnant/pregnant_medicine_reminder_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('add reminder can choose a medicine icon', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: PregnantMedicineReminderScreen(journeyId: 'new_mother'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Medicine reminders'), findsOneWidget);
    expect(find.text('Add reminder'), findsOneWidget);

    await tester.tap(find.text('Add reminder'));
    await tester.pumpAndSettle();

    expect(find.text('Medicine icon'), findsOneWidget);
    expect(find.text('Medicine name *'), findsOneWidget);
    expect(find.text('Capsule'), findsOneWidget);

    await tester.tap(find.text('Capsule'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Medicine Icon'), findsOneWidget);
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('Medicine bottle'), findsOneWidget);
    expect(find.text('Syrup'), findsOneWidget);
    expect(find.text('Drops'), findsOneWidget);
    expect(find.text('Injection'), findsOneWidget);
    expect(find.text('Use Icon'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    final sheetScroll = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Other medicine'),
      120,
      scrollable: sheetScroll,
    );
    expect(find.text('Cream'), findsOneWidget);
    expect(find.text('Supplements'), findsOneWidget);
    expect(find.text('Other medicine'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Tablet'),
      -120,
      scrollable: sheetScroll,
    );
    await tester.tap(find.text('Tablet'));
    await tester.pump();
    await tester.tap(find.text('Use Icon'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Medicine Icon'), findsNothing);
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('Medicine name *'), findsOneWidget);
  });

  test('missing medicine icon falls back to the capsule asset', () {
    expect(medicineIconAsset(null), 'assets/images/med_icon_capsule.png');
    expect(medicineIconAsset('unknown'), 'assets/images/med_icon_capsule.png');
    expect(medicineIconAsset('tablet'), 'assets/images/med_icon_tablet.png');
  });
}
