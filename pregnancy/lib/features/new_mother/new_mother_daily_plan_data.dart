import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

enum NmPlanTaskKind {
  water,
  meds,
  meals,
  feed,
  walk,
  pelvic,
  mood,
  rest,
  care,
  general,
}

class NewMotherPlanTask {
  const NewMotherPlanTask({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.kind,
    this.done = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final NmPlanTaskKind kind;
  final bool done;

  NewMotherPlanTask copyWith({bool? done, String? subtitle}) =>
      NewMotherPlanTask(
        id: id,
        title: title,
        subtitle: subtitle ?? this.subtitle,
        icon: icon,
        color: color,
        kind: kind,
        done: done ?? this.done,
      );
}

class NewMotherPlanSyncResult {
  const NewMotherPlanSyncResult({
    required this.dateKey,
    required this.tasks,
    required this.waterGlasses,
    required this.waterGoal,
    required this.daysPostpartum,
    required this.recoveryWeek,
    required this.phaseLabel,
  });

  final String dateKey;
  final List<NewMotherPlanTask> tasks;
  final int waterGlasses;
  final int waterGoal;
  final int daysPostpartum;
  final int recoveryWeek;
  final String phaseLabel;
}

/// Daily recovery plan for new mothers — phase-based + Firebase day keys.
abstract final class NewMotherDailyPlanData {
  static const journeyId = 'new_mother';

  static int recoveryWeekForDays(int days) =>
      (((days - 1).clamp(0, 9999)) ~/ 7) + 1;

  static String phaseLabelForDays(int days) {
    if (days <= 14) return 'Early recovery';
    if (days <= 42) return 'Building strength';
    if (days <= 84) return 'Ongoing healing';
    return 'Settling in';
  }

  static int phaseIndexForDays(int days) {
    if (days <= 14) return 0;
    if (days <= 42) return 1;
    if (days <= 84) return 2;
    return 3;
  }

  static int suggestedWaterGoal(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return 8;
      case 1:
        return 9;
      default:
        return 8;
    }
  }

  static String tipForDays(int days, DateTime date) {
    final tips = tipsForPhase(phaseIndexForDays(days));
    final index = date.difference(DateTime(date.year)).inDays % tips.length;
    return tips[index];
  }

  static List<String> tipsForPhase(int phase) {
    switch (phase) {
      case 0:
        return const [
          'Rest when your baby sleeps — even 20 minutes helps healing.',
          'Drink water every time you sit to feed; milk supply needs fluid.',
          'Ask for help with chores so you can focus on recovery and baby.',
          'Call your doctor for heavy bleeding, fever, or chest pain.',
          'Skin-to-skin settles baby and supports bonding and milk flow.',
        ];
      case 1:
        return const [
          'Short outdoor walks can lift mood and ease stiffness — go gently.',
          'Pair iron-rich foods with vitamin C (citrus, tomatoes) for absorption.',
          'Pelvic floor work: quality over quantity — stop if you feel pressure.',
          'Log feeds if you feel unsure — patterns become clearer in a few days.',
          'Protect sleep: one longer stretch at night is a win, not a failure.',
        ];
      case 2:
        return const [
          'Rebuild core slowly — breathe out on effort, never hold your breath.',
          'Keep postpartum checkups; ask about bleeding, mood, and pelvic health.',
          'Tummy time for baby can be short and frequent — a few minutes count.',
          'Stay hydrated on busier days; thirst can sneak up during errands.',
          'Celebrate small wins — recovery is not linear.',
        ];
      default:
        return const [
          'Keep routines that work: water, protein, and one gentle move daily.',
          'Check in on your mood weekly — support is strength, not weakness.',
          'Baby growth spurts can disrupt sleep; this phase usually passes.',
          'Return to exercise only when your clinician clears you.',
          'Protect connection time with your baby without perfection pressure.',
        ];
    }
  }

  /// Core daily tasks share IDs with home so Firebase stays in sync.
  static List<NewMotherPlanTask> tasksForDays(
    int daysPostpartum, {
    Map<String, bool> completed = const {},
    int waterGlasses = 0,
    int waterGoal = 8,
  }) {
    final phase = phaseIndexForDays(daysPostpartum);
    final week = recoveryWeekForDays(daysPostpartum);
    final defs = <NewMotherPlanTask>[
      NewMotherPlanTask(
        id: 'water',
        title: 'Drink your water goal',
        subtitle: '$waterGlasses / $waterGoal glasses',
        icon: Icons.water_drop_rounded,
        color: AppColors.iconFamily,
        kind: NmPlanTaskKind.water,
        done: completed['water'] == true || waterGlasses >= waterGoal,
      ),
      NewMotherPlanTask(
        id: 'meds',
        title: phase == 0 ? 'Take iron / prescribed meds' : 'Take prescribed meds',
        subtitle: 'With food if your stomach is sensitive',
        icon: Icons.medication_rounded,
        color: AppColors.iconMedicine,
        kind: NmPlanTaskKind.meds,
        done: completed['meds'] == true,
      ),
      NewMotherPlanTask(
        id: 'meals',
        title: phase <= 1
            ? 'Eat a protein-rich meal'
            : 'Eat balanced, iron-rich meals',
        subtitle: phase == 0
            ? 'Supports healing and milk supply'
            : 'Lentils, eggs, greens, dairy, or lean meat',
        icon: Icons.restaurant_rounded,
        color: AppColors.iconHealth,
        kind: NmPlanTaskKind.meals,
        done: completed['meals'] == true,
      ),
      NewMotherPlanTask(
        id: 'feed',
        title: 'Log baby feeds',
        subtitle: phase == 0
            ? 'Frequent feeds are normal early on'
            : 'Note timing to spot patterns',
        icon: Icons.child_care_rounded,
        color: AppColors.iconBaby,
        kind: NmPlanTaskKind.feed,
        done: completed['feed'] == true,
      ),
    ];

    if (phase == 0) {
      defs.addAll([
        NewMotherPlanTask(
          id: 'rest',
          title: 'Rest when baby sleeps',
          subtitle: 'Aim for at least one short nap or quiet lie-down',
          icon: Icons.bedtime_rounded,
          color: const Color(0xFF8B6BA8),
          kind: NmPlanTaskKind.rest,
          done: completed['rest'] == true,
        ),
        NewMotherPlanTask(
          id: 'pelvic',
          title: 'Gentle pelvic floor awareness',
          subtitle: '5 slow breaths — no straining',
          icon: Icons.self_improvement_rounded,
          color: AppColors.magenta,
          kind: NmPlanTaskKind.pelvic,
          done: completed['pelvic'] == true,
        ),
        NewMotherPlanTask(
          id: 'mood',
          title: 'Mood check-in',
          subtitle: 'Name how you feel — support starts with noticing',
          icon: Icons.favorite_rounded,
          color: AppColors.iconHealth,
          kind: NmPlanTaskKind.mood,
          done: completed['mood'] == true,
        ),
        NewMotherPlanTask(
          id: 'skin',
          title: 'Skin-to-skin or quiet cuddle',
          subtitle: 'Even 10 minutes soothes baby and you',
          icon: Icons.volunteer_activism_rounded,
          color: AppColors.magenta,
          kind: NmPlanTaskKind.care,
          done: completed['skin'] == true,
        ),
      ]);
    } else if (phase == 1) {
      defs.addAll([
        NewMotherPlanTask(
          id: 'walk',
          title: '15-minute gentle walk',
          subtitle: 'Fresh air if you can — stop if pain increases',
          icon: Icons.directions_walk_rounded,
          color: AppColors.iconBaby,
          kind: NmPlanTaskKind.walk,
          done: completed['walk'] == true,
        ),
        NewMotherPlanTask(
          id: 'pelvic',
          title: 'Pelvic floor practice',
          subtitle: '5–10 minutes, easy effort',
          icon: Icons.self_improvement_rounded,
          color: AppColors.magenta,
          kind: NmPlanTaskKind.pelvic,
          done: completed['pelvic'] == true,
        ),
        NewMotherPlanTask(
          id: 'mood',
          title: 'Mood check-in',
          subtitle: 'Week $week — recovery moods can swing',
          icon: Icons.favorite_rounded,
          color: AppColors.iconHealth,
          kind: NmPlanTaskKind.mood,
          done: completed['mood'] == true,
        ),
        NewMotherPlanTask(
          id: 'rest',
          title: 'Protect one rest window',
          subtitle: 'Lie down or nap while baby rests once today',
          icon: Icons.bedtime_rounded,
          color: const Color(0xFF8B6BA8),
          kind: NmPlanTaskKind.rest,
          done: completed['rest'] == true,
        ),
      ]);
    } else if (phase == 2) {
      defs.addAll([
        NewMotherPlanTask(
          id: 'walk',
          title: '20-minute walk or light move',
          subtitle: 'Build stamina gradually',
          icon: Icons.directions_walk_rounded,
          color: AppColors.iconBaby,
          kind: NmPlanTaskKind.walk,
          done: completed['walk'] == true,
        ),
        NewMotherPlanTask(
          id: 'pelvic',
          title: 'Pelvic floor + gentle core',
          subtitle: 'From your postpartum exercise plan',
          icon: Icons.self_improvement_rounded,
          color: AppColors.magenta,
          kind: NmPlanTaskKind.pelvic,
          done: completed['pelvic'] == true,
        ),
        NewMotherPlanTask(
          id: 'mood',
          title: 'Mood check-in',
          subtitle: 'Note energy and stress levels',
          icon: Icons.favorite_rounded,
          color: AppColors.iconHealth,
          kind: NmPlanTaskKind.mood,
          done: completed['mood'] == true,
        ),
        NewMotherPlanTask(
          id: 'tummy',
          title: 'Baby tummy time',
          subtitle: 'A few short sessions across the day',
          icon: Icons.baby_changing_station_rounded,
          color: AppColors.iconBlue,
          kind: NmPlanTaskKind.care,
          done: completed['tummy'] == true,
        ),
      ]);
    } else {
      defs.addAll([
        NewMotherPlanTask(
          id: 'walk',
          title: 'Daily movement you enjoy',
          subtitle: 'Walk, stretch, or cleared exercise',
          icon: Icons.directions_walk_rounded,
          color: AppColors.iconBaby,
          kind: NmPlanTaskKind.walk,
          done: completed['walk'] == true,
        ),
        NewMotherPlanTask(
          id: 'pelvic',
          title: 'Maintain pelvic floor habit',
          subtitle: 'Short daily practice',
          icon: Icons.self_improvement_rounded,
          color: AppColors.magenta,
          kind: NmPlanTaskKind.pelvic,
          done: completed['pelvic'] == true,
        ),
        NewMotherPlanTask(
          id: 'mood',
          title: 'Mood check-in',
          subtitle: 'Reach out early if low mood lasts',
          icon: Icons.favorite_rounded,
          color: AppColors.iconHealth,
          kind: NmPlanTaskKind.mood,
          done: completed['mood'] == true,
        ),
        NewMotherPlanTask(
          id: 'bond',
          title: 'One focused bond moment',
          subtitle: 'Read, sing, or play without screens',
          icon: Icons.menu_book_rounded,
          color: AppColors.magenta,
          kind: NmPlanTaskKind.care,
          done: completed['bond'] == true,
        ),
      ]);
    }

    return defs;
  }

  static List<(String title, String body)> nutritionFocus(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return const [
          ('Hydration', 'Drink with every feed — aim for your water goal.'),
          ('Protein', 'Eggs, daal, yogurt, chicken, or paneer at each meal.'),
          ('Iron', 'Continue iron if prescribed; pair with citrus or tomatoes.'),
          ('Soft, warm foods', 'Easy-to-digest meals if appetite is low.'),
        ];
      case 1:
        return const [
          ('Iron + C', 'Greens/lentils with lemon or fruit.'),
          ('Calcium', 'Milk, yogurt, or fortified alternatives.'),
          ('Snacks', 'Keep nuts, fruit, or cheese nearby for energy dips.'),
          ('Fiber + water', 'Helps if constipation is lingering.'),
        ];
      case 2:
        return const [
          ('Balanced plate', 'Protein + veggies + whole grains.'),
          ('Sustain milk', 'Extra snack if breastfeeding and hungry.'),
          ('Limit empty caffeine', 'Hydrate first; caffeine after a meal.'),
          ('Meal prep help', 'Batch soup/daal on a good-energy day.'),
        ];
      default:
        return const [
          ('Steady habits', 'Regular meals beat perfect meals.'),
          ('Family foods', 'Share simple dishes you enjoy.'),
          ('Listen to hunger', 'Growth spurts may raise appetite.'),
          ('Stay hydrated', 'Especially on active days.'),
        ];
    }
  }

  static List<(String title, String body)> fitnessFocus(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return const [
          ('Breathing', 'Gentle belly breathing while resting.'),
          ('Pelvic awareness', 'Soft contractions — never push through pain.'),
          ('Walk indoors', 'Short hallway walks if cleared and comfortable.'),
          ('Stop signs', 'Heavy bleeding, dizziness, or pelvic heaviness → rest.'),
        ];
      case 1:
        return const [
          ('Short walks', '10–15 minutes outdoors if weather allows.'),
          ('Pelvic floor', '5–10 minutes from your exercise plan.'),
          ('Posture', 'Support your back while feeding.'),
          ('No crunch rush', 'Avoid intense ab work until cleared.'),
        ];
      case 2:
        return const [
          ('Build stamina', '20-minute walks as energy allows.'),
          ('Core + pelvic', 'Follow postpartum exercise progressions.'),
          ('Strength gently', 'Light loads only with clinician OK.'),
          ('Recovery days', 'Soreness is fine; sharp pain is not.'),
        ];
      default:
        return const [
          ('Maintain', 'Movement you enjoy, most days.'),
          ('Pelvic habit', 'Keep short daily practice.'),
          ('Listen in', 'Scale back during illness or heavy periods.'),
          ('Clearance', 'Advance intensity only when cleared.'),
        ];
    }
  }

  static List<(String title, String body)> sleepFocus(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return const [
          ('Day sleep', 'Rest when baby sleeps — dishes can wait.'),
          ('Night shifts', 'Trade night duty with a partner if possible.'),
          ('Dim lights', 'Low light for night feeds helps melatonin.'),
          ('Expect disruption', 'Newborn sleep is irregular — this is normal.'),
        ];
      case 1:
        return const [
          ('One stretch', 'Protect one longer sleep block if you can.'),
          ('Wind-down', 'Phone away 10 minutes before you try to sleep.'),
          ('Share load', 'Ask someone to take morning baby duty once.'),
          ('Naps count', 'A 20-minute nap is still recovery.'),
        ];
      default:
        return const [
          ('Routine seeds', 'Similar bedtime cues help baby settle.'),
          ('Your sleep', 'Still prioritize one protected rest window.'),
          ('Overtired baby', 'Earlier wind-down can prevent late meltdowns.'),
          ('Ask for help', 'Sleep debt affects mood and milk — support matters.'),
        ];
    }
  }

  static List<(String title, String body)> selfCareFocus(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return const [
          ('Shower + snack', 'Basic care is enough today.'),
          ('Say no', 'Limit visitors if you feel overwhelmed.'),
          ('Name feelings', 'Baby blues are common; lasting low mood needs help.'),
          ('Touch base', 'Text one supportive person daily.'),
        ];
      case 1:
        return const [
          ('Fresh air', 'Even a porch sit can lift mood.'),
          ('Body kindness', 'Soft clothes, pads, and hydration ready.'),
          ('Boundaries', 'Protect feeding and nap windows.'),
          ('Joy spark', 'One small thing just for you (tea, song, stretch).'),
        ];
      default:
        return const [
          ('Connection', 'Friend, partner, or community check-in.'),
          ('Identity', 'You are still you — motherhood is added, not erased.'),
          ('Health visits', 'Ask about pelvic, mood, and contraception.'),
          ('Celebrate', 'Notice one thing you handled well today.'),
        ];
    }
  }

  static Future<int> resolveDaysPostpartum({int? fallback}) async {
    try {
      final journey =
          await UserRepository.instance.hydrateLocalFromJourney(journeyId);
      if (journey != null) {
        final dates = journey['dates'];
        if (dates is Map && dates['deliveryDate'] != null) {
          final raw = dates['deliveryDate'];
          DateTime? d;
          if (raw is Timestamp) {
            d = raw.toDate();
          } else if (raw is DateTime) {
            d = raw;
          } else if (raw is String) {
            d = DateTime.tryParse(raw);
          }
          if (d != null) {
            final today = DateTime.now();
            final a = DateTime(today.year, today.month, today.day);
            final b = DateTime(d.year, d.month, d.day);
            return a.difference(b).inDays.clamp(0, 9999);
          }
        }
        final days = journey['daysPostpartum'];
        if (days is num && days >= 0) return days.round();
      }
      final profile = await UserRepository.instance.getProfile();
      if (profile?.daysPostpartum != null && profile!.daysPostpartum! >= 0) {
        return profile.daysPostpartum!;
      }
    } catch (_) {}
    return fallback ?? 18;
  }

  /// Days postpartum as of [date], given current days postpartum today.
  static int daysPostpartumOnDate({
    required int daysToday,
    required DateTime date,
  }) {
    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(date.year, date.month, date.day);
    final diff = a.difference(b).inDays;
    return (daysToday - diff).clamp(0, 9999);
  }

  static Future<NewMotherPlanSyncResult> loadForDate({
    required DateTime date,
    required int daysPostpartumToday,
  }) async {
    final dateKey = UserRepository.dailyTaskDateKey(date);
    final repo = UserRepository.instance;
    final days = daysPostpartumOnDate(
      daysToday: daysPostpartumToday,
      date: date,
    );

    final completed = Map<String, bool>.from(
      await repo.getDailyTaskCompletion(
        journeyId: journeyId,
        dateKey: dateKey,
      ),
    );

    final waterSettings = await repo.getWaterSettings(journeyId: journeyId);
    final waterIntake = await repo.getWaterIntake(
      journeyId: journeyId,
      dateKey: dateKey,
    );

    final storedGoal = (waterSettings['goalGlasses'] as num?)?.toInt();
    final waterGoal = (storedGoal == null || storedGoal <= 0)
        ? suggestedWaterGoal(days)
        : storedGoal.clamp(4, 20);
    final waterGlasses =
        ((waterIntake['glasses'] as num?)?.toInt() ?? 0).clamp(0, 30);

    final waterDone = waterGlasses >= waterGoal;
    if (completed['water'] != waterDone) {
      completed['water'] = waterDone;
      try {
        await repo.setDailyTaskDone(
          journeyId: journeyId,
          taskId: 'water',
          done: waterDone,
          dateKey: dateKey,
        );
      } catch (_) {}
    }

    final tasks = tasksForDays(
      days,
      completed: completed,
      waterGlasses: waterGlasses,
      waterGoal: waterGoal,
    );

    return NewMotherPlanSyncResult(
      dateKey: dateKey,
      tasks: tasks,
      waterGlasses: waterGlasses,
      waterGoal: waterGoal,
      daysPostpartum: days,
      recoveryWeek: recoveryWeekForDays(days),
      phaseLabel: phaseLabelForDays(days),
    );
  }
}
