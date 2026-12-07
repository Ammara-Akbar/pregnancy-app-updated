import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'bride_recommended_reports_select_screen.dart';

/// Shared recommended-report catalog + readiness % helper.
abstract final class BrideGuideReportData {
  static List<BrideGuideReportCategory> get categories => _categories;

  static int readinessPercent(Map<String, Set<String>> selections) {
    var selected = 0;
    var total = 0;
    for (final category in _categories) {
      total += category.tests.length;
      final saved = selections[category.id] ?? const <String>{};
      selected += saved
          .where((id) => category.tests.any((t) => t.id == id))
          .length;
    }
    if (total == 0) return 0;
    return ((selected / total) * 100).round().clamp(0, 100);
  }

  static final _categories = <BrideGuideReportCategory>[
    BrideGuideReportCategory(
      id: 'blood',
      title: 'Blood & Basic Health',
      summary:
          'CBC, Blood Group, Blood Sugar (FBS/PPBS), Iron, Vitamin D, Vitamin B12',
      countLabel: '7 Reports',
      badgeColor: AppColors.magenta,
      image: 'assets/images/bride_report_icon_blood.png',
      whyItMatters:
          'These basics catch anemia, sugar issues, and vitamin gaps early — useful before marriage and for future pregnancy planning.',
      tests: const [
        BrideGuideTestItem(
          id: 'cbc',
          title: 'CBC (Complete Blood Count)',
          subtitle: 'Checks anemia, infection signs, and overall blood health.',
        ),
        BrideGuideTestItem(
          id: 'blood_group',
          title: 'Blood Group & Rh',
          subtitle: 'ABO and Rh typing for medical and pregnancy readiness.',
        ),
        BrideGuideTestItem(
          id: 'fbs',
          title: 'Blood Sugar (FBS)',
          subtitle: 'Fasting sugar to screen for diabetes risk.',
        ),
        BrideGuideTestItem(
          id: 'ppbs',
          title: 'Blood Sugar (PPBS)',
          subtitle: 'Post-meal sugar for a fuller metabolic picture.',
          optional: true,
        ),
        BrideGuideTestItem(
          id: 'iron',
          title: 'Iron / Ferritin',
          subtitle: 'Helps explain fatigue and supports healthy iron stores.',
        ),
        BrideGuideTestItem(
          id: 'vit_d',
          title: 'Vitamin D',
          subtitle: 'Common deficiency — important for bones and immunity.',
        ),
        BrideGuideTestItem(
          id: 'vit_b12',
          title: 'Vitamin B12',
          subtitle: 'Supports energy, nerves, and healthy blood formation.',
        ),
      ],
    ),
    BrideGuideReportCategory(
      id: 'thyroid',
      title: 'Thyroid & Hormones',
      summary: 'TSH, T3, T4, Prolactin (if needed)',
      countLabel: '4 Reports',
      badgeColor: AppColors.iconBaby,
      image: 'assets/images/bride_report_icon_thyroid.png',
      whyItMatters:
          'Thyroid balance affects energy, cycles, mood, and future fertility. Hormone checks help when periods are irregular.',
      tests: const [
        BrideGuideTestItem(
          id: 'tsh',
          title: 'TSH',
          subtitle: 'Primary thyroid screening test.',
        ),
        BrideGuideTestItem(
          id: 't3',
          title: 'T3',
          subtitle: 'Helps assess active thyroid hormone levels.',
        ),
        BrideGuideTestItem(
          id: 't4',
          title: 'T4',
          subtitle: 'Completes the basic thyroid panel with TSH.',
        ),
        BrideGuideTestItem(
          id: 'prolactin',
          title: 'Prolactin',
          subtitle: 'Useful if cycles are irregular or milk-related symptoms.',
          optional: true,
        ),
      ],
    ),
    BrideGuideReportCategory(
      id: 'womens',
      title: "Women's Health",
      summary:
          'Pelvic Ultrasound, Pap Smear, AMH (if you have irregular periods)',
      countLabel: '3 Reports',
      badgeColor: AppColors.iconCalendar,
      image: 'assets/images/bride_report_icon_womens.png',
      whyItMatters:
          'These checks support reproductive health, cervical screening, and ovarian reserve when advised by your doctor.',
      tests: const [
        BrideGuideTestItem(
          id: 'pelvic_usg',
          title: 'Pelvic Ultrasound',
          subtitle: 'Looks at uterus and ovaries for structural concerns.',
        ),
        BrideGuideTestItem(
          id: 'pap',
          title: 'Pap Smear',
          subtitle: 'Cervical screening based on age and doctor guidance.',
        ),
        BrideGuideTestItem(
          id: 'amh',
          title: 'AMH',
          subtitle: 'Ovarian reserve marker — often if cycles are irregular.',
          optional: true,
        ),
      ],
    ),
    BrideGuideReportCategory(
      id: 'infection',
      title: 'Infection Screening',
      summary: 'HIV, HBsAg, HCV, VDRL, Urine Routine',
      countLabel: '5 Reports',
      badgeColor: AppColors.iconBlue,
      image: 'assets/images/bride_report_icon_infection.png',
      whyItMatters:
          'Pre-marital infection screening protects both partners and helps plan safe, informed next steps with your clinician.',
      tests: const [
        BrideGuideTestItem(
          id: 'hiv',
          title: 'HIV',
          subtitle: 'Standard pre-marital / preconception screen.',
        ),
        BrideGuideTestItem(
          id: 'hbsag',
          title: 'HBsAg (Hepatitis B)',
          subtitle: 'Checks hepatitis B infection status.',
        ),
        BrideGuideTestItem(
          id: 'hcv',
          title: 'HCV (Hepatitis C)',
          subtitle: 'Screens for hepatitis C infection.',
        ),
        BrideGuideTestItem(
          id: 'vdrl',
          title: 'VDRL / Syphilis',
          subtitle: 'Common infectious disease screen before marriage.',
        ),
        BrideGuideTestItem(
          id: 'urine',
          title: 'Urine Routine',
          subtitle: 'Looks for UTI and basic kidney-related clues.',
        ),
      ],
    ),
    BrideGuideReportCategory(
      id: 'genetic',
      title: 'Genetic Screening',
      summary: 'Thalassemia Test, Sickle Cell Test (if in family history)',
      countLabel: '2 Reports',
      badgeColor: AppColors.iconHealth,
      image: 'assets/images/bride_report_icon_genetic.png',
      whyItMatters:
          'Carrier screening helps couples understand inherited risks early, especially where family history is present.',
      tests: const [
        BrideGuideTestItem(
          id: 'thalassemia',
          title: 'Thalassemia Test',
          subtitle: 'Important carrier screen in many South Asian regions.',
        ),
        BrideGuideTestItem(
          id: 'sickle',
          title: 'Sickle Cell Test',
          subtitle: 'Recommended if there is family or regional history.',
          optional: true,
        ),
      ],
    ),
    BrideGuideReportCategory(
      id: 'general',
      title: 'General Health',
      summary:
          'Liver Function Test (LFT), Kidney Function Test (KFT), Lipid Profile, ECG (if needed)',
      countLabel: '4 Reports',
      badgeColor: AppColors.iconMedicine,
      image: 'assets/images/bride_report_icon_general.png',
      whyItMatters:
          'Organ and heart-related baselines help your doctor spot issues that lifestyle or treatment can improve early.',
      tests: const [
        BrideGuideTestItem(
          id: 'lft',
          title: 'Liver Function Test (LFT)',
          subtitle: 'Checks liver enzymes and overall liver health.',
        ),
        BrideGuideTestItem(
          id: 'kft',
          title: 'Kidney Function Test (KFT)',
          subtitle:
              'Screens kidney function with creatinine and related markers.',
        ),
        BrideGuideTestItem(
          id: 'lipid',
          title: 'Lipid Profile',
          subtitle: 'Cholesterol panel for long-term heart health.',
        ),
        BrideGuideTestItem(
          id: 'ecg',
          title: 'ECG',
          subtitle: 'Heart rhythm check when advised by your doctor.',
          optional: true,
        ),
      ],
    ),
    BrideGuideReportCategory(
      id: 'immunity',
      title: 'Immunity & Vaccination',
      summary:
          'Rubella IgG, Vitamin D, Vaccination Status (Tetanus, Hepatitis B, HPV)',
      countLabel: '3 Reports',
      badgeColor: AppColors.burgundy,
      image: 'assets/images/bride_report_icon_vaccine.png',
      whyItMatters:
          'Immunity status and vaccines protect you now and support safer pregnancy planning later.',
      tests: const [
        BrideGuideTestItem(
          id: 'rubella',
          title: 'Rubella IgG',
          subtitle: 'Confirms immunity important for future pregnancy.',
        ),
        BrideGuideTestItem(
          id: 'vaccine_status',
          title: 'Vaccination Status Review',
          subtitle: 'Tetanus, Hepatitis B, HPV — discuss with your clinician.',
        ),
        BrideGuideTestItem(
          id: 'vit_d_imm',
          title: 'Vitamin D (if not done)',
          subtitle: 'Often repeated with immunity planning if levels are low.',
          optional: true,
        ),
      ],
    ),
  ];
}
