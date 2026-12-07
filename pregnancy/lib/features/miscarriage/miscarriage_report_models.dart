import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class MiscarriageReport {
  const MiscarriageReport({
    required this.id,
    required this.title,
    required this.purpose,
    required this.whenLabel,
    required this.icon,
    required this.whyImportant,
    required this.includes,
    required this.preparation,
    required this.doctorNote,
    this.additional = false,
  });

  final String id;
  final String title;
  final String purpose;
  final String whenLabel;
  final IconData icon;
  final String whyImportant;
  final List<String> includes;
  final String preparation;
  final String doctorNote;
  final bool additional;
}

class MiscarriageReportSchedule {
  const MiscarriageReportSchedule({required this.period, required this.tests});

  final String period;
  final List<String> tests;
}

abstract final class MiscarriageReportData {
  static const recommended = [
    MiscarriageReport(
      id: 'cbc',
      title: 'CBC (Complete Blood Count)',
      purpose: 'Check for anemia or infection.',
      whenLabel: 'When: 1–2 weeks after miscarriage',
      icon: Icons.assignment_outlined,
      whyImportant:
          'It helps detect low hemoglobin, infection or any other blood related issues.',
      includes: [
        'Hemoglobin (Hb)',
        'RBC',
        'WBC',
        'Platelets',
        'MCV, MCH, MCHC',
      ],
      preparation: 'No special preparation needed.',
      doctorNote:
          'Doctor may repeat the test if symptoms like weakness, dizziness or fatigue persist.',
    ),
    MiscarriageReport(
      id: 'hcg',
      title: 'Beta hCG Blood Test',
      purpose: 'Confirm hormone levels are declining.',
      whenLabel: 'When: 1–2 weeks after miscarriage',
      icon: Icons.water_drop_outlined,
      whyImportant:
          'It confirms pregnancy hormone levels are falling as expected after miscarriage.',
      includes: ['Quantitative Beta hCG', 'Serial comparison if repeated'],
      preparation: 'No fasting usually required.',
      doctorNote:
          'Your doctor may repeat Beta hCG until levels return close to non-pregnant range.',
    ),
    MiscarriageReport(
      id: 'ultrasound',
      title: 'Ultrasound (TVS)',
      purpose: 'Check uterus is clear and healing.',
      whenLabel: 'When: 1–2 weeks after miscarriage',
      icon: Icons.search_rounded,
      whyImportant:
          'It helps confirm the uterus is clearing and healing properly after miscarriage.',
      includes: [
        'Uterine lining check',
        'Retained tissue assessment',
        'Healing progress review',
      ],
      preparation: 'Follow clinic instructions before the scan.',
      doctorNote:
          'A follow-up ultrasound may be advised if bleeding continues or symptoms persist.',
    ),
    MiscarriageReport(
      id: 'thyroid',
      title: 'Thyroid Profile (T3, T4, TSH)',
      purpose: 'Rule out thyroid related issues.',
      whenLabel: 'When: 4–6 weeks after miscarriage',
      icon: Icons.health_and_safety_outlined,
      whyImportant:
          'Thyroid imbalance can affect recovery and future pregnancy planning.',
      includes: ['T3', 'T4', 'TSH'],
      preparation: 'Usually no special preparation is needed.',
      doctorNote:
          'Abnormal results may need medicine and a repeat test after a few weeks.',
    ),
    MiscarriageReport(
      id: 'vitamins',
      title: 'Vitamin D & B12',
      purpose: 'Check for nutritional deficiencies.',
      whenLabel: 'When: 4–6 weeks after miscarriage',
      icon: Icons.medication_outlined,
      whyImportant: 'Low Vitamin D or B12 can cause fatigue and slow recovery.',
      includes: ['Vitamin D', 'Vitamin B12'],
      preparation: 'No special preparation needed in most cases.',
      doctorNote:
          'Your doctor may advise supplements and a re-check after treatment.',
    ),
  ];

  static const additional = [
    MiscarriageReport(
      id: 'iron',
      title: 'Iron Studies (Ferritin)',
      purpose: 'Assess iron stores and anemia risk.',
      whenLabel: 'When: 4–6 weeks after miscarriage',
      icon: Icons.bloodtype_outlined,
      whyImportant:
          'It helps identify low iron stores that can cause tiredness and weakness.',
      includes: ['Serum Iron', 'Ferritin', 'TIBC'],
      preparation: 'Morning sample is preferred if advised by your lab.',
      doctorNote: 'Iron supplements may be prescribed if ferritin is low.',
      additional: true,
    ),
    MiscarriageReport(
      id: 'preconception',
      title: 'Preconception Checkup',
      purpose: 'Prepare for a healthier next pregnancy.',
      whenLabel: 'When: 3–6 months after miscarriage',
      icon: Icons.favorite_outline,
      whyImportant: 'It helps ensure your body is ready before trying again.',
      includes: [
        'General health review',
        'Blood work as advised',
        'Doctor consultation',
      ],
      preparation: 'Bring previous reports for review.',
      doctorNote:
          'Your doctor will guide timing based on your recovery and health.',
      additional: true,
    ),
  ];

  static const schedule = [
    MiscarriageReportSchedule(
      period: '1 - 2 Weeks',
      tests: ['CBC', 'Beta hCG', 'Ultrasound (TVS)'],
    ),
    MiscarriageReportSchedule(
      period: '4 - 6 Weeks',
      tests: ['Thyroid Profile', 'Vitamin D & B12', 'Iron Studies (Ferritin)'],
    ),
    MiscarriageReportSchedule(
      period: '6 - 12 Weeks',
      tests: [
        'Repeat CBC (if needed)',
        'Vitamin D (re-check)',
        'Thyroid (if abnormal)',
      ],
    ),
    MiscarriageReportSchedule(
      period: '3 - 6 Months',
      tests: ['Preconception Checkup', 'General Health Screening (as advised)'],
    ),
  ];

  static MiscarriageReport byId(String id) {
    return [...recommended, ...additional].firstWhere((r) => r.id == id);
  }

  static Color iconColor(String id) {
    switch (id) {
      case 'cbc':
        return AppColors.iconFamily;
      case 'hcg':
        return AppColors.magenta;
      case 'ultrasound':
        return AppColors.iconBaby;
      case 'thyroid':
        return AppColors.iconHealth;
      case 'vitamins':
        return AppColors.iconMedicine;
      default:
        return AppColors.iconFamily;
    }
  }
}
