import 'package:flutter/material.dart';

class PregnantCheckupTemplate {
  const PregnantCheckupTemplate({
    required this.id,
    required this.title,
    required this.note,
    required this.weekStart,
    required this.weekEnd,
    required this.trimester,
    required this.icon,
  });

  final String id;
  final String title;
  final String note;
  final int weekStart;
  final int weekEnd;
  final int trimester; // 1, 2, 3
  final IconData icon;

  bool isRelevantForWeek(int weeks) =>
      weeks >= weekStart && weeks <= weekEnd;

  bool isUpcomingForWeek(int weeks) => weeks < weekStart;

  bool isPastWindow(int weeks) => weeks > weekEnd;

  String get weekLabel =>
      weekStart == weekEnd ? 'Week $weekStart' : 'Weeks $weekStart–$weekEnd';

  String get trimesterLabel => switch (trimester) {
        1 => '1st trimester',
        2 => '2nd trimester',
        _ => '3rd trimester',
      };
}

/// Recommended prenatal checkups by trimester / week window.
abstract final class PregnantCheckupGuide {
  static const templates = <PregnantCheckupTemplate>[
    // 1st trimester
    PregnantCheckupTemplate(
      id: 'first_antenatal',
      title: 'First antenatal visit',
      note: 'Booking, history, baseline bloods & urine',
      weekStart: 6,
      weekEnd: 10,
      trimester: 1,
      icon: Icons.medical_services_outlined,
    ),
    PregnantCheckupTemplate(
      id: 'dating_scan',
      title: 'Dating scan',
      note: 'Confirm dates and early progress',
      weekStart: 8,
      weekEnd: 14,
      trimester: 1,
      icon: Icons.monitor_heart_outlined,
    ),
    PregnantCheckupTemplate(
      id: 'nt_scan',
      title: 'NT / early scan',
      note: 'Nuchal translucency or early anatomy check',
      weekStart: 11,
      weekEnd: 14,
      trimester: 1,
      icon: Icons.health_and_safety_outlined,
    ),
    PregnantCheckupTemplate(
      id: 't1_bloods',
      title: 'First-trimester blood tests',
      note: 'Blood group, anemia, infections as advised',
      weekStart: 8,
      weekEnd: 13,
      trimester: 1,
      icon: Icons.bloodtype_outlined,
    ),
    // 2nd trimester
    PregnantCheckupTemplate(
      id: 'mid_review',
      title: 'Mid-pregnancy review',
      note: 'Growth, blood pressure, and wellbeing check',
      weekStart: 16,
      weekEnd: 20,
      trimester: 2,
      icon: Icons.event_available_outlined,
    ),
    PregnantCheckupTemplate(
      id: 'anomaly_scan',
      title: 'Anomaly / anatomy scan',
      note: 'Detailed baby anatomy ultrasound',
      weekStart: 18,
      weekEnd: 22,
      trimester: 2,
      icon: Icons.child_care_rounded,
    ),
    PregnantCheckupTemplate(
      id: 'glucose',
      title: 'Glucose screening',
      note: 'Gestational diabetes screen (as advised)',
      weekStart: 24,
      weekEnd: 28,
      trimester: 2,
      icon: Icons.science_outlined,
    ),
    PregnantCheckupTemplate(
      id: 't2_blood_pressure',
      title: 'Blood pressure & urine check',
      note: 'Routine monitoring visit',
      weekStart: 24,
      weekEnd: 27,
      trimester: 2,
      icon: Icons.favorite_outline,
    ),
    // 3rd trimester
    PregnantCheckupTemplate(
      id: 'growth_scan',
      title: 'Growth scan',
      note: 'Baby size, fluid, and position check',
      weekStart: 28,
      weekEnd: 36,
      trimester: 3,
      icon: Icons.monitor_weight_outlined,
    ),
    PregnantCheckupTemplate(
      id: 'anti_d',
      title: 'Anti-D / Rh clinic (if needed)',
      note: 'Only if your clinician advises this',
      weekStart: 28,
      weekEnd: 30,
      trimester: 3,
      icon: Icons.vaccines_outlined,
    ),
    PregnantCheckupTemplate(
      id: 'gbs_screen',
      title: 'Group B strep screen',
      note: 'Often offered near weeks 35–37',
      weekStart: 35,
      weekEnd: 37,
      trimester: 3,
      icon: Icons.biotech_outlined,
    ),
    PregnantCheckupTemplate(
      id: 'birth_plan_visit',
      title: 'Birth plan / hospital discussion',
      note: 'Preferences, contacts, and when to go in',
      weekStart: 34,
      weekEnd: 38,
      trimester: 3,
      icon: Icons.edit_note_rounded,
    ),
    PregnantCheckupTemplate(
      id: 'late_antenatal',
      title: 'Late antenatal visits',
      note: 'More frequent checks near due date',
      weekStart: 36,
      weekEnd: 40,
      trimester: 3,
      icon: Icons.calendar_month_outlined,
    ),
  ];

  static int trimesterForWeek(int weeks) {
    if (weeks <= 13) return 1;
    if (weeks <= 27) return 2;
    return 3;
  }

  static Color accentForTrimester(int trimester) => switch (trimester) {
        1 => const Color(0xFF2F8F8A), // teal
        2 => const Color(0xFFC24D7F), // magenta
        _ => const Color(0xFFE06A45), // coral
      };

  static List<PregnantCheckupTemplate> forTrimester(int trimester) =>
      templates.where((t) => t.trimester == trimester).toList();

  static List<PregnantCheckupTemplate> recommendedNow(int weeks) =>
      templates.where((t) => t.isRelevantForWeek(weeks)).toList();

  static Set<String> get templateIds =>
      {for (final t in templates) t.id};
}
