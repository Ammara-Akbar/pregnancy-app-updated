import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'pregnant_home_insights.dart';

enum HomeDoNowKind {
  water,
  vitamins,
  task,
  checkIn,
  symptoms,
  breathing,
  kicks,
  plan,
  movement,
  diet,
}

class HomeSmartTipData {
  const HomeSmartTipData({
    required this.emoji,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.kind,
  });

  final String emoji;
  final String title;
  final String body;
  final String actionLabel;
  final HomeDoNowKind kind;
}

/// Personalized home care helpers — tips and checkup prep.
abstract final class PregnantHomeCare {
  static HomeSmartTipData tipFor({
    required PregnantDailyCheckIn checkIn,
    required int weeks,
    required int waterGlasses,
    required int waterGoal,
    required int vitaminsTaken,
    required int vitaminsTotal,
    String? fallbackTip,
  }) {
    if (checkIn.mood != null && checkIn.mood! <= 1) {
      return const HomeSmartTipData(
        emoji: '🤍',
        title: 'Be gentle with yourself',
        body:
            'Low days are common in pregnancy. Rest, sip water, and tell someone you trust how you feel.',
        actionLabel: 'Try calm breathing',
        kind: HomeDoNowKind.breathing,
      );
    }
    if (checkIn.energy != null && checkIn.energy! <= 1) {
      return const HomeSmartTipData(
        emoji: '🍪',
        title: 'Energy dip support',
        body:
            'Try a small snack with protein + carbs, then a short rest. Avoid skipping meals when you can.',
        actionLabel: 'Open today’s plan',
        kind: HomeDoNowKind.plan,
      );
    }
    if (checkIn.sleep != null && checkIn.sleep! <= 1) {
      return const HomeSmartTipData(
        emoji: '🌙',
        title: 'After a rough night',
        body:
            'Keep today lighter. A 10-minute wind-down tonight (dim lights + slow breathing) can help.',
        actionLabel: 'Start breathing',
        kind: HomeDoNowKind.breathing,
      );
    }
    if (!checkIn.symptomsLogged &&
        (checkIn.mood != null && checkIn.mood! <= 2)) {
      return const HomeSmartTipData(
        emoji: '🩺',
        title: 'Log how your body feels',
        body:
            'Tracking symptoms helps you notice patterns — and know when to call your doctor.',
        actionLabel: 'Log symptoms',
        kind: HomeDoNowKind.symptoms,
      );
    }
    if (waterGoal > 0 && waterGlasses < (waterGoal * 0.5).ceil()) {
      return HomeSmartTipData(
        emoji: '💧',
        title: 'Hydration check',
        body:
            'You’re at $waterGlasses of $waterGoal glasses. Small sips across the day are easier than catching up later.',
        actionLabel: 'Add a glass',
        kind: HomeDoNowKind.water,
      );
    }
    if (vitaminsTotal > 0 && vitaminsTaken < vitaminsTotal) {
      return const HomeSmartTipData(
        emoji: '💊',
        title: 'Prenatal reminder',
        body:
            'Taking prenatals with food can be gentler on your stomach. Mark them when done.',
        actionLabel: 'Open vitamins',
        kind: HomeDoNowKind.vitamins,
      );
    }
    if (weeks >= 28) {
      return const HomeSmartTipData(
        emoji: '👶',
        title: 'Movement matters now',
        body:
            'In the third trimester, noticing kicks daily helps you learn your baby’s usual pattern.',
        actionLabel: 'Open kick counter',
        kind: HomeDoNowKind.kicks,
      );
    }
    return HomeSmartTipData(
      emoji: '✨',
      title: 'Today’s gentle tip',
      body: fallbackTip ??
          'Rest when you need it, drink water steadily, and celebrate small wins.',
      actionLabel: 'See today’s plan',
      kind: HomeDoNowKind.plan,
    );
  }

  static List<String> checkupPrepForWeek(int weeks) {
    if (weeks <= 13) {
      return const [
        'List questions about nausea, vitamins, and early scans',
        'Bring any prior reports / medication list',
        'Note first day of last period if asked',
      ];
    }
    if (weeks <= 27) {
      return const [
        'Write questions about anatomy scan / glucose test',
        'Note baby movements you’ve felt',
        'Bring insurance card & recent lab results',
      ];
    }
    return const [
      'Ask about birth plan, hospital timing, and warning signs',
      'Note kick patterns and any contractions',
      'Pack questions on breastfeeding / postpartum support',
    ];
  }
}

abstract final class CheckupPrepStore {
  static String _key(String checkupId) => 'pregnant_checkup_prep_$checkupId';

  static Future<Set<String>> load(String checkupId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(checkupId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toSet();
      }
    } catch (_) {}
    return {};
  }

  static Future<void> save(String checkupId, Set<String> done) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(checkupId), jsonEncode(done.toList()));
  }
}
