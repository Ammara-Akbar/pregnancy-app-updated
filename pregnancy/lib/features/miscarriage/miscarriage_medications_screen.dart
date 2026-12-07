import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../pregnant/pregnant_medicine_reminder_screen.dart';

/// Miscarriage medicine / supplement reminders — Firebase + phone alerts.
/// UI stays the shared reminder list (no layout changes).
class MiscarriageMedicationsScreen extends StatelessWidget {
  const MiscarriageMedicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    UserPreferences.instance.setJourneyId('miscarriage_support');
    return const PregnantMedicineReminderScreen(
      journeyId: 'miscarriage_support',
    );
  }
}
