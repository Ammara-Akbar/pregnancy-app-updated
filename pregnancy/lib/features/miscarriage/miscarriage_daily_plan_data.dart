import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

enum MsPlanTaskKind {
  water,
  meds,
  meals,
  rest,
  walk,
  journal,
  mood,
  general,
}

class MiscarriagePlanTask {
  const MiscarriagePlanTask({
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
  final MsPlanTaskKind kind;
  final bool done;

  MiscarriagePlanTask copyWith({bool? done, String? subtitle}) =>
      MiscarriagePlanTask(
        id: id,
        title: title,
        subtitle: subtitle ?? this.subtitle,
        icon: icon,
        color: color,
        kind: kind,
        done: done ?? this.done,
      );
}

class MiscarriagePlanSyncResult {
  const MiscarriagePlanSyncResult({
    required this.dateKey,
    required this.tasks,
    required this.waterGlasses,
    required this.waterGoal,
    required this.daysSinceLoss,
    required this.recoveryWeek,
    required this.phaseLabel,
  });

  final String dateKey;
  final List<MiscarriagePlanTask> tasks;
  final int waterGlasses;
  final int waterGoal;
  final int daysSinceLoss;
  final int recoveryWeek;
  final String phaseLabel;
}

/// Daily recovery plan for miscarriage support — phase-based + Firebase day keys.
abstract final class MiscarriageDailyPlanData {
  static const journeyId = 'miscarriage_support';

  static int recoveryWeekForDays(int days) =>
      (((days - 1).clamp(0, 9999)) ~/ 7) + 1;

  static String phaseLabelForDays(int days) {
    if (days <= 14) return 'Physical healing';
    if (days <= 28) return 'Hormonal balance';
    if (days <= 42) return 'Emotional healing';
    return 'Finding your pace';
  }

  static int phaseIndexForDays(int days) {
    if (days <= 14) return 0;
    if (days <= 28) return 1;
    if (days <= 42) return 2;
    return 3;
  }

  static int suggestedWaterGoal(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return 8;
      case 1:
        return 8;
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
          'Rest is recovery work — short naps and quiet time help your body heal.',
          'Bleeding and cramping can come and go; call your clinician if you are worried.',
          'Sip water through the day; dehydration can worsen fatigue and dizziness.',
          'Soft, warm meals are enough — appetite often returns slowly.',
          'Feelings may shift hour to hour. Naming them is not weakness.',
        ];
      case 1:
        return const [
          'Hormone shifts can bring mood swings and night sweats — this often eases with time.',
          'Gentle outdoor walks can lift energy without pushing your body.',
          'Iron-rich foods and vitamin C together support rebuilding strength.',
          'Track how you feel after activity; stop if pain or heavy bleeding returns.',
          'You do not owe anyone a timeline for “feeling better.”',
        ];
      case 2:
        return const [
          'Grief can resurface without warning — that does not mean you are going backwards.',
          'Journaling a few lines can release pressure you did not know you were holding.',
          'Protect rest on hard days; emotional healing uses real energy.',
          'Reach out to someone safe, or a counselor, if low mood lasts or deepens.',
          'Movement you enjoy — even a short stroll — can soften tension in the body.',
        ];
      default:
        return const [
          'Listen to your body: some days ask for rest, others for gentle motion.',
          'There is no “right” pace for healing or for trying again — only your readiness.',
          'Keep water, protein, and one kind check-in with yourself as steady anchors.',
          'Celebrate small returns of energy, appetite, or calm — they count.',
          'Support is strength. Ask for help early if you feel stuck or alone.',
        ];
    }
  }

  /// Core daily tasks share IDs with home so Firebase stays in sync.
  static List<MiscarriagePlanTask> tasksForDays(
    int daysSinceLoss, {
    Map<String, bool> completed = const {},
    int waterGlasses = 0,
    int waterGoal = 8,
  }) {
    final phase = phaseIndexForDays(daysSinceLoss);
    final week = recoveryWeekForDays(daysSinceLoss);
    final defs = <MiscarriagePlanTask>[
      MiscarriagePlanTask(
        id: 'water',
        title: 'Drink your water goal',
        subtitle: '$waterGlasses / $waterGoal glasses',
        icon: Icons.water_drop_rounded,
        color: AppColors.iconFamily,
        kind: MsPlanTaskKind.water,
        done: completed['water'] == true || waterGlasses >= waterGoal,
      ),
      MiscarriagePlanTask(
        id: 'meds',
        title: phase == 0
            ? 'Take prescribed meds / supplements'
            : 'Take prescribed meds',
        subtitle: 'As directed — with food if your stomach is sensitive',
        icon: Icons.medication_rounded,
        color: AppColors.iconMedicine,
        kind: MsPlanTaskKind.meds,
        done: completed['meds'] == true,
      ),
      MiscarriagePlanTask(
        id: 'meals',
        title: phase == 0
            ? 'Eat a gentle, nourishing meal'
            : 'Eat balanced, iron-rich meals',
        subtitle: phase == 0
            ? 'Warm, easy foods if appetite is low'
            : 'Protein, greens, and fluids support recovery',
        icon: Icons.restaurant_rounded,
        color: AppColors.iconHealth,
        kind: MsPlanTaskKind.meals,
        done: completed['meals'] == true,
      ),
      MiscarriagePlanTask(
        id: 'mood',
        title: 'Mood check-in',
        subtitle: phase <= 1
            ? 'Name how you feel — support starts with noticing'
            : 'Week $week — feelings may still shift',
        icon: Icons.favorite_rounded,
        color: AppColors.iconHealth,
        kind: MsPlanTaskKind.mood,
        done: completed['mood'] == true,
      ),
    ];

    if (phase == 0) {
      defs.addAll([
        MiscarriagePlanTask(
          id: 'rest',
          title: 'Rest when you need it',
          subtitle: 'Aim for at least one quiet lie-down today',
          icon: Icons.bedtime_rounded,
          color: const Color(0xFF8B6BA8),
          kind: MsPlanTaskKind.rest,
          done: completed['rest'] == true,
        ),
        MiscarriagePlanTask(
          id: 'journal',
          title: 'Gentle emotional write',
          subtitle: 'A few lines — no polish needed',
          icon: Icons.menu_book_rounded,
          color: AppColors.iconBaby,
          kind: MsPlanTaskKind.journal,
          done: completed['journal'] == true,
        ),
        MiscarriagePlanTask(
          id: 'walk',
          title: 'Short indoor stroll if able',
          subtitle: 'Optional — stop if dizzy or in pain',
          icon: Icons.directions_walk_rounded,
          color: AppColors.iconBaby,
          kind: MsPlanTaskKind.walk,
          done: completed['walk'] == true,
        ),
      ]);
    } else if (phase == 1) {
      defs.addAll([
        MiscarriagePlanTask(
          id: 'walk',
          title: 'Gentle outdoor walk',
          subtitle: '10–15 minutes — fresh air if you can',
          icon: Icons.directions_walk_rounded,
          color: AppColors.iconBaby,
          kind: MsPlanTaskKind.walk,
          done: completed['walk'] == true,
        ),
        MiscarriagePlanTask(
          id: 'journal',
          title: 'Journal a feeling or worry',
          subtitle: 'Write what is hard to say out loud',
          icon: Icons.menu_book_rounded,
          color: AppColors.iconBaby,
          kind: MsPlanTaskKind.journal,
          done: completed['journal'] == true,
        ),
        MiscarriagePlanTask(
          id: 'rest',
          title: 'Protect one rest window',
          subtitle: 'Lie down or nap once today without guilt',
          icon: Icons.bedtime_rounded,
          color: const Color(0xFF8B6BA8),
          kind: MsPlanTaskKind.rest,
          done: completed['rest'] == true,
        ),
      ]);
    } else if (phase == 2) {
      defs.addAll([
        MiscarriagePlanTask(
          id: 'walk',
          title: 'Walk or light movement',
          subtitle: 'Move gently — build stamina at your pace',
          icon: Icons.directions_walk_rounded,
          color: AppColors.iconBaby,
          kind: MsPlanTaskKind.walk,
          done: completed['walk'] == true,
        ),
        MiscarriagePlanTask(
          id: 'journal',
          title: 'Write about your feelings',
          subtitle: 'Grief, anger, hope — all belong on the page',
          icon: Icons.menu_book_rounded,
          color: AppColors.iconBaby,
          kind: MsPlanTaskKind.journal,
          done: completed['journal'] == true,
        ),
        MiscarriagePlanTask(
          id: 'rest',
          title: 'Rest or self-care pause',
          subtitle: 'Tea, stretch, shower, or quiet time',
          icon: Icons.bedtime_rounded,
          color: const Color(0xFF8B6BA8),
          kind: MsPlanTaskKind.rest,
          done: completed['rest'] == true,
        ),
      ]);
    } else {
      defs.addAll([
        MiscarriagePlanTask(
          id: 'walk',
          title: 'Move when your body is ready',
          subtitle: 'Walk, stretch, or rest — listen in',
          icon: Icons.directions_walk_rounded,
          color: AppColors.iconBaby,
          kind: MsPlanTaskKind.walk,
          done: completed['walk'] == true,
        ),
        MiscarriagePlanTask(
          id: 'journal',
          title: 'Check in with yourself',
          subtitle: 'What do you need today — not “should”',
          icon: Icons.menu_book_rounded,
          color: AppColors.iconBaby,
          kind: MsPlanTaskKind.journal,
          done: completed['journal'] == true,
        ),
        MiscarriagePlanTask(
          id: 'rest',
          title: 'Honor rest when you need it',
          subtitle: 'Healing is not a straight line',
          icon: Icons.bedtime_rounded,
          color: const Color(0xFF8B6BA8),
          kind: MsPlanTaskKind.rest,
          done: completed['rest'] == true,
        ),
      ]);
    }

    return defs;
  }

  static List<(String title, String body)> nutritionFocus(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return const [
          ('Hydration', 'Sip water through the day — aim for your glass goal.'),
          ('Gentle protein', 'Eggs, yogurt, daal, or soft chicken if appetite allows.'),
          ('Iron', 'Continue iron if prescribed; pair with citrus or tomatoes.'),
          ('Soft, warm foods', 'Soup, porridge, or toast when heavier meals feel hard.'),
        ];
      case 1:
        return const [
          ('Iron + C', 'Greens or lentils with lemon or fruit.'),
          ('Steady meals', 'Small frequent plates beat forcing large ones.'),
          ('Snacks', 'Nuts, fruit, or cheese nearby for energy dips.'),
          ('Fiber + water', 'Helps if constipation lingers after hormones shift.'),
        ];
      case 2:
        return const [
          ('Balanced plate', 'Protein + veggies + whole grains when you can.'),
          ('Comfort without guilt', 'Nourishing food is care, not a test.'),
          ('Limit empty caffeine', 'Hydrate first; caffeine after a meal.'),
          ('Batch when able', 'Soup or daal on a good-energy day for harder ones.'),
        ];
      default:
        return const [
          ('Steady habits', 'Regular meals beat perfect meals.'),
          ('Listen to hunger', 'Appetite may return in waves — that is okay.'),
          ('Stay hydrated', 'Especially on more active days.'),
          ('Enjoy food again', 'Share simple dishes you like when ready.'),
        ];
    }
  }

  static List<(String title, String body)> fitnessFocus(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return const [
          ('Breathing', 'Slow belly breaths while resting — no strain.'),
          ('Indoor stroll', 'Short hallway walks only if you feel steady.'),
          ('Stop signs', 'Heavy bleeding, dizziness, or sharp pain → rest and call.'),
          ('No rush', 'Healing first; fitness rebuilds later.'),
        ];
      case 1:
        return const [
          ('Short walks', '10–15 minutes outdoors if weather and energy allow.'),
          ('Gentle stretch', 'Soft neck, shoulders, and hips — never force.'),
          ('Pace yourself', 'Stop if pain or spotting increases.'),
          ('Skip intensity', 'No high-impact or heavy lifting yet.'),
        ];
      case 2:
        return const [
          ('Build stamina', 'Longer walks as energy allows.'),
          ('Movement you like', 'Stretch, yoga-lite, or stroll — your choice.'),
          ('Recovery days', 'Soreness is fine; sharp pain is not.'),
          ('Body cues', 'Scale back during heavy bleeding or low mood days.'),
        ];
      default:
        return const [
          ('When ready', 'Return to exercise only when you and your clinician agree.'),
          ('Maintain gently', 'Movement you enjoy, most days you feel able.'),
          ('Listen in', 'Rest is still part of the plan.'),
          ('No comparison', 'Your pace is valid — ignore others’ timelines.'),
        ];
    }
  }

  static List<(String title, String body)> sleepFocus(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return const [
          ('Day rest', 'Lie down when tired — chores can wait.'),
          ('Dim evenings', 'Low light and a warm drink can ease wind-down.'),
          ('Expect disruption', 'Hormone shifts and grief can break sleep — this is common.'),
          ('Ask for help', 'Let someone cover errands so you can rest.'),
        ];
      case 1:
        return const [
          ('One stretch', 'Protect one longer sleep block if you can.'),
          ('Wind-down', 'Phone away 10 minutes before you try to sleep.'),
          ('Naps count', 'A 20-minute nap is still recovery.'),
          ('Night sweats', 'Light layers and water by the bed help.'),
        ];
      default:
        return const [
          ('Steady cues', 'Similar bedtime habits support deeper rest.'),
          ('Your sleep', 'Still prioritize one protected rest window.'),
          ('Hard nights', 'Grief waves at night are real — be gentle next day.'),
          ('Support', 'Ongoing insomnia or nightmares deserve clinical care.'),
        ];
    }
  }

  static List<(String title, String body)> selfCareFocus(int days) {
    switch (phaseIndexForDays(days)) {
      case 0:
        return const [
          ('Basic care', 'Shower, soft clothes, and a snack are enough today.'),
          ('Boundaries', 'Limit visitors or updates if you feel overwhelmed.'),
          ('Name feelings', 'Sadness, numbness, or anger can all show up.'),
          ('One safe person', 'Text or call someone who will not rush you.'),
        ];
      case 1:
        return const [
          ('Fresh air', 'Even a porch sit can soften a heavy day.'),
          ('Body kindness', 'Pads, hydration, and rest ready without apology.'),
          ('Joy spark', 'Tea, music, or a short show — small comforts matter.'),
          ('No timeline', 'You do not have to “move on” for anyone else’s comfort.'),
        ];
      default:
        return const [
          ('Connection', 'Friend, partner, community, or counselor check-in.'),
          ('Identity', 'You are still you — loss does not erase who you are.'),
          ('When ready', 'Future plans wait until you feel ready — no pressure.'),
          ('Celebrate gently', 'Notice one kind thing you did for yourself today.'),
        ];
    }
  }

  static Future<int> resolveDaysSinceLoss({int? fallback}) async {
    try {
      final journey =
          await UserRepository.instance.hydrateLocalFromJourney(journeyId);
      if (journey != null) {
        final dates = journey['dates'];
        if (dates is Map && dates['miscarriageDate'] != null) {
          final raw = dates['miscarriageDate'];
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
        final days = journey['daysSinceLoss'];
        if (days is num && days >= 0) return days.round();
      }
    } catch (_) {}
    return fallback ?? 18;
  }

  /// Days since loss as of [date], given current days since loss today.
  static int daysSinceLossOnDate({
    required int daysToday,
    required DateTime date,
  }) {
    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(date.year, date.month, date.day);
    final diff = a.difference(b).inDays;
    return (daysToday - diff).clamp(0, 9999);
  }

  static Future<MiscarriagePlanSyncResult> loadForDate({
    required DateTime date,
    required int daysSinceLossToday,
  }) async {
    final dateKey = UserRepository.dailyTaskDateKey(date);
    final repo = UserRepository.instance;
    final days = daysSinceLossOnDate(
      daysToday: daysSinceLossToday,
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

    return MiscarriagePlanSyncResult(
      dateKey: dateKey,
      tasks: tasks,
      waterGlasses: waterGlasses,
      waterGoal: waterGoal,
      daysSinceLoss: days,
      recoveryWeek: recoveryWeekForDays(days),
      phaseLabel: phaseLabelForDays(days),
    );
  }
}
