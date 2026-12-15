import 'pregnant_symptom_guide.dart';

/// Bridges daily log chip ids ↔ care-guide symptoms and related app actions.
abstract final class PregnantSymptomLinks {
  /// Log chip id → keywords matched against [PregnantSymptom.title].
  static const Map<String, List<String>> logToGuideKeywords = {
    'sym_nausea': ['nausea', 'morning sickness'],
    'sym_vomiting': ['nausea', 'morning sickness'],
    'dig_nausea': ['nausea', 'morning sickness'],
    'sym_fatigue': ['fatigue'],
    'mood_low_energy': ['fatigue'],
    'sym_breast': ['breast'],
    'sym_cramps': ['cramp', 'pulling'],
    'sym_headache': ['headache', 'lightheaded'],
    'sym_dizziness': ['headache', 'lightheaded', 'dizziness'],
    'dig_constipation': ['constipation', 'bloating'],
    'dig_bloating': ['constipation', 'bloating'],
    'dig_gas': ['constipation', 'bloating'],
    'sym_backache': ['back', 'hip'],
    'sym_heartburn': ['heartburn', 'acidity'],
    'sym_swelling': ['swelling', 'ankle', 'foot'],
    'sym_pelvic': ['pelvic', 'pubic'],
    'sym_braxton': ['braxton'],
    'sym_short_breath': ['breath'],
    'dis_itch': ['itch'],
    'well_illness': ['cold', 'congestion'],
  };

  static List<PregnantSymptom> guideForWeek(int weeks) =>
      PregnantTrimesterSymptoms.forWeek(weeks).symptoms;

  static PregnantSymptom? matchGuide(String logId, int weeks) {
    final keys = logToGuideKeywords[logId];
    if (keys == null || keys.isEmpty) return null;
    final symptoms = guideForWeek(weeks);
    for (final s in symptoms) {
      final title = s.title.toLowerCase();
      for (final k in keys) {
        if (title.contains(k)) return s;
      }
    }
    // Fall back across all trimesters so tips still show.
    for (final plan in PregnantTrimesterSymptoms.all()) {
      for (final s in plan.symptoms) {
        final title = s.title.toLowerCase();
        for (final k in keys) {
          if (title.contains(k)) return s;
        }
      }
    }
    return null;
  }

  static List<PregnantSymptom> tipsForSelected(
    Iterable<String> logIds,
    int weeks,
  ) {
    final seen = <String>{};
    final out = <PregnantSymptom>[];
    for (final id in logIds) {
      final match = matchGuide(id, weeks);
      if (match == null) continue;
      if (!seen.add(match.title)) continue;
      out.add(match);
    }
    return out;
  }

  static bool suggestsHydration(Iterable<String> logIds) {
    const ids = {
      'sym_nausea',
      'sym_vomiting',
      'sym_headache',
      'sym_dizziness',
      'sym_fatigue',
      'dig_constipation',
      'well_water',
      'mood_low_energy',
    };
    return logIds.any(ids.contains);
  }

  static bool suggestsPainTool(Iterable<String> logIds) {
    const ids = {
      'sym_backache',
      'sym_cramps',
      'sym_headache',
      'sym_pelvic',
      'sym_braxton',
      'well_illness',
    };
    return logIds.any(ids.contains);
  }

  static bool suggestsRest(Iterable<String> logIds) {
    const ids = {
      'sym_fatigue',
      'mood_low_energy',
      'well_rest',
      'well_stress',
      'mood_anxious',
      'mood_sad',
    };
    return logIds.any(ids.contains);
  }

  static const Map<String, String> logLabels = {
    'mood_calm': 'Calm',
    'mood_happy': 'Happy',
    'mood_energetic': 'Energetic',
    'mood_swings': 'Mood swings',
    'mood_irritated': 'Irritated',
    'mood_sad': 'Sad',
    'mood_anxious': 'Anxious',
    'mood_low_energy': 'Low energy',
    'mood_confused': 'Confused',
    'mood_emotional': 'Emotional',
    'sym_nausea': 'Nausea',
    'sym_vomiting': 'Vomiting',
    'sym_headache': 'Headache',
    'sym_backache': 'Backache',
    'sym_cramps': 'Cramps',
    'sym_breast': 'Breast tenderness',
    'sym_dizziness': 'Dizziness',
    'sym_fatigue': 'Fatigue',
    'sym_swelling': 'Swelling',
    'sym_heartburn': 'Heartburn',
    'sym_pelvic': 'Pelvic pressure',
    'sym_braxton': 'Braxton Hicks',
    'sym_short_breath': 'Short of breath',
    'sym_none': 'Feeling fine',
    'dig_nausea': 'Nausea',
    'dig_bloating': 'Bloating',
    'dig_constipation': 'Constipation',
    'dig_diarrhea': 'Diarrhea',
    'dig_gas': 'Gas',
    'dig_appetite_up': 'Hungry',
    'dig_appetite_down': 'Low appetite',
    'dig_food_aversion': 'Food aversion',
    'dig_cravings': 'Cravings',
    'dis_normal': 'Normal discharge',
    'dis_clear': 'Clear discharge',
    'dis_increased': 'Increased discharge',
    'dis_clumpy': 'Clumpy white discharge',
    'dis_gray': 'Gray discharge',
    'dis_yellow': 'Yellow / green discharge',
    'dis_bloody': 'Spotting / blood',
    'dis_odor': 'Unusual odor',
    'dis_itch': 'Itching',
    'baby_kicks': 'Felt kicks',
    'baby_less_move': 'Less movement',
    'baby_hiccups': 'Hiccups',
    'baby_roll': 'Rolling / stretch',
    'preg_test_pos': 'Test positive',
    'preg_test_neg': 'Test negative',
    'preg_test_faint': 'Faint line',
    'preg_test_none': "Didn't take tests",
    'act_none': "Didn't exercise",
    'act_walk': 'Walking',
    'act_yoga': 'Yoga',
    'act_stretch': 'Stretching',
    'act_swim': 'Swimming',
    'act_prenatal': 'Prenatal class',
    'act_gym': 'Light gym',
    'act_dance': 'Dancing',
    'act_cycle': 'Cycling',
    'well_stress': 'Stress',
    'well_meditate': 'Meditation',
    'well_journal': 'Journaling',
    'well_kegel': 'Kegel exercises',
    'well_breathe': 'Breathing exercises',
    'well_rest': 'Extra rest',
    'well_water': 'Hydrated well',
    'well_illness': 'Disease or injury',
    'int_sex': 'Sex',
    'int_touch': 'Sensual touch',
    'int_orgasm': 'Orgasm',
    'int_drive_high': 'High sex drive',
    'int_drive_neutral': 'Neutral sex drive',
    'int_drive_low': 'Low sex drive',
    'int_none': 'None today',
  };

  static String labelFor(String id) => logLabels[id] ?? id;

  static const urgentIds = {
    'dis_bloody',
    'baby_less_move',
    'dis_yellow',
    'dis_gray',
    'sym_dizziness',
    'sym_short_breath',
    'well_illness',
  };

  static bool hasUrgentFlags(Iterable<String> logIds) =>
      logIds.any(urgentIds.contains);

  static String overallHeadline(Iterable<String> logIds) {
    final ids = logIds.toSet();
    if (ids.contains('sym_none') && ids.length == 1) {
      return 'You’re feeling fine today';
    }
    if (hasUrgentFlags(ids)) {
      return 'Some signs need closer attention';
    }
    if (suggestsRest(ids) || suggestsPainTool(ids)) {
      return 'Your body is asking for extra care';
    }
    if (ids.any((e) => e.startsWith('mood_happy') || e == 'mood_calm')) {
      return 'A steadier day overall';
    }
    return 'Here’s your health check-in summary';
  }

  static String overallBody(Iterable<String> logIds, int weeks) {
    final ids = logIds.toSet();
    if (hasUrgentFlags(ids)) {
      return 'Based on what you logged in week $weeks, contact your clinician the same day if anything feels severe or sudden.';
    }
    if (ids.contains('sym_none') && ids.length == 1) {
      return 'Keep gentle habits today — hydration, a short walk, and your prenatal routine.';
    }
    final tips = tipsForSelected(ids, weeks);
    if (tips.isNotEmpty) {
      return 'We matched ${tips.length} care tip${tips.length == 1 ? '' : 's'} to what you felt today. Use them as comfort guidance, not a diagnosis.';
    }
    return 'Your log is saved for week $weeks. Review the notes below and rest when you need to.';
  }
}
