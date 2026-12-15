import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';

class PregnantPlanTaskDef {
  const PregnantPlanTaskDef({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.imageAsset,
    this.kind = PregnantTaskKind.general,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String imageAsset;
  final PregnantTaskKind kind;
}

enum PregnantTaskKind { general, water, vitamins, kicks, rest, movement }

class PregnantHomeTask {
  const PregnantHomeTask({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.imageAsset,
    this.kind = PregnantTaskKind.general,
    this.done = false,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final String imageAsset;
  final PregnantTaskKind kind;
  final bool done;
  final bool isCustom;

  PregnantHomeTask copyWith({bool? done}) => PregnantHomeTask(
        id: id,
        title: title,
        subtitle: subtitle,
        icon: icon,
        imageAsset: imageAsset,
        kind: kind,
        done: done ?? this.done,
        isCustom: isCustom,
      );

  bool get isWater =>
      kind == PregnantTaskKind.water || title.toLowerCase().contains('water');

  bool get isVitamins =>
      kind == PregnantTaskKind.vitamins ||
      title.toLowerCase().contains('vitamin') ||
      title.toLowerCase().contains('prenatal');

  Map<String, dynamic> toCustomMap() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'iconCode': icon.codePoint,
        'kind': kind.name,
        'isCustom': true,
      };

  factory PregnantHomeTask.fromCustomMap(
    Map<String, dynamic> map, {
    bool done = false,
  }) {
    final iconCode = (map['iconCode'] as num?)?.toInt();
    final kindName = map['kind']?.toString();
    final kind = PregnantTaskKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => PregnantTaskKind.general,
    );
    return PregnantHomeTask(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? 'Custom task').toString(),
      subtitle: (map['subtitle'] ?? 'Your personal plan item').toString(),
      icon: iconCode == null
          ? Icons.checklist_rounded
          : IconData(iconCode, fontFamily: 'MaterialIcons'),
      imageAsset: 'assets/images/plan_task_rest.png',
      kind: kind,
      done: done,
      isCustom: true,
    );
  }

  static PregnantHomeTask custom({
    required String id,
    required String title,
    String subtitle = '',
  }) {
    return PregnantHomeTask(
      id: id,
      title: title,
      subtitle: subtitle.isEmpty ? 'Your personal plan item' : subtitle,
      icon: Icons.checklist_rounded,
      imageAsset: 'assets/images/plan_task_rest.png',
      isCustom: true,
    );
  }
}

/// Result of loading + syncing today's linked progress into daily tasks.
class PregnantDailySyncResult {
  const PregnantDailySyncResult({
    required this.dateKey,
    required this.tasks,
    required this.completed,
    required this.waterGlasses,
    required this.waterGoal,
    required this.vitaminsTaken,
    required this.vitaminsTotal,
  });

  final String dateKey;
  final List<PregnantHomeTask> tasks;
  final Map<String, bool> completed;
  final int waterGlasses;
  final int waterGoal;
  final int vitaminsTaken;
  final int vitaminsTotal;
}

/// Shared trimester + week-band daily tasks.
/// Completion is stored per calendar day (`dailyTasks/YYYY-MM-DD`).
abstract final class PregnantDailyPlanData {
  static const _img = 'assets/images';

  static const trimesterTasks = <List<PregnantPlanTaskDef>>[
    [
      PregnantPlanTaskDef(
        title: 'Take prescribed prenatal vitamins',
        subtitle: 'Take them with food if they make you feel nauseous.',
        icon: Icons.medication_rounded,
        imageAsset: '$_img/plan_task_vitamins.png',
        kind: PregnantTaskKind.vitamins,
      ),
      PregnantPlanTaskDef(
        title: 'Drink your water goal',
        subtitle: 'Small, regular sips can be easier during nausea.',
        icon: Icons.water_drop_outlined,
        imageAsset: '$_img/plan_task_water.png',
        kind: PregnantTaskKind.water,
      ),
      PregnantPlanTaskDef(
        title: 'Eat a small nourishing snack',
        subtitle: 'Try fruit, yogurt, nuts or whole-grain toast.',
        icon: Icons.apple_rounded,
        imageAsset: '$_img/plan_task_snack.png',
      ),
      PregnantPlanTaskDef(
        title: 'Take a gentle 20-minute walk',
        subtitle: 'Slow down whenever your body asks for rest.',
        icon: Icons.directions_walk_rounded,
        imageAsset: '$_img/plan_task_walk.png',
        kind: PregnantTaskKind.movement,
      ),
      PregnantPlanTaskDef(
        title: 'Practice pelvic floor breathing',
        subtitle: 'Complete 10 gentle contractions with full relaxation.',
        icon: Icons.air_rounded,
        imageAsset: '$_img/plan_task_breathing.png',
      ),
      PregnantPlanTaskDef(
        title: 'Plan an early bedtime',
        subtitle: 'Fatigue is common while your body supports early growth.',
        icon: Icons.bedtime_outlined,
        imageAsset: '$_img/plan_task_bedtime.png',
        kind: PregnantTaskKind.rest,
      ),
    ],
    [
      PregnantPlanTaskDef(
        title: 'Take prescribed prenatal vitamins',
        subtitle: 'Follow the dose and timing given by your clinician.',
        icon: Icons.medication_rounded,
        imageAsset: '$_img/plan_task_vitamins.png',
        kind: PregnantTaskKind.vitamins,
      ),
      PregnantPlanTaskDef(
        title: 'Drink your water goal',
        subtitle: 'Drink extra around exercise and in warm weather.',
        icon: Icons.water_drop_outlined,
        imageAsset: '$_img/plan_task_water.png',
        kind: PregnantTaskKind.water,
      ),
      PregnantPlanTaskDef(
        title: 'Choose an iron-rich meal',
        subtitle: 'Pair lentils, greens or meat with vitamin C foods.',
        icon: Icons.restaurant_rounded,
        imageAsset: '$_img/plan_task_meal.png',
      ),
      PregnantPlanTaskDef(
        title: 'Complete gentle strength movement',
        subtitle: 'Try cat-cow or side-lying leg lifts.',
        icon: Icons.self_improvement_rounded,
        imageAsset: '$_img/plan_task_movement.png',
        kind: PregnantTaskKind.movement,
      ),
      PregnantPlanTaskDef(
        title: 'Notice your baby’s movement',
        subtitle: 'Begin learning what feels usual for your baby.',
        icon: Icons.child_care_rounded,
        imageAsset: '$_img/plan_task_baby.png',
        kind: PregnantTaskKind.kicks,
      ),
      PregnantPlanTaskDef(
        title: 'Stretch and reset your posture',
        subtitle: 'Relax your shoulders and avoid standing too long.',
        icon: Icons.accessibility_new_rounded,
        imageAsset: '$_img/plan_task_posture.png',
      ),
    ],
    [
      PregnantPlanTaskDef(
        title: 'Take prescribed prenatal vitamins',
        subtitle: 'Continue only the supplements advised for you.',
        icon: Icons.medication_rounded,
        imageAsset: '$_img/plan_task_vitamins.png',
        kind: PregnantTaskKind.vitamins,
      ),
      PregnantPlanTaskDef(
        title: 'Drink your water goal',
        subtitle: 'Drink regularly even when you are less active.',
        icon: Icons.water_drop_outlined,
        imageAsset: '$_img/plan_task_water.png',
        kind: PregnantTaskKind.water,
      ),
      PregnantPlanTaskDef(
        title: 'Count or notice baby movements',
        subtitle: 'Pay attention to your baby’s usual daily pattern.',
        icon: Icons.child_care_rounded,
        imageAsset: '$_img/plan_task_baby.png',
        kind: PregnantTaskKind.kicks,
      ),
      PregnantPlanTaskDef(
        title: 'Practice birth-ball movement',
        subtitle: 'Use a stable ball with support nearby.',
        icon: Icons.sports_gymnastics_rounded,
        imageAsset: '$_img/plan_task_birth_ball.png',
        kind: PregnantTaskKind.movement,
      ),
      PregnantPlanTaskDef(
        title: 'Practice calm breathing',
        subtitle: 'Slow breathing can help you relax during labor.',
        icon: Icons.air_rounded,
        imageAsset: '$_img/plan_task_breathing.png',
      ),
      PregnantPlanTaskDef(
        title: 'Rest with your feet supported',
        subtitle: 'Take pressure off your back and swollen feet.',
        icon: Icons.chair_alt_outlined,
        imageAsset: '$_img/plan_task_rest.png',
        kind: PregnantTaskKind.rest,
      ),
    ],
  ];

  /// Extra tasks that change with pregnancy week bands.
  static PregnantPlanTaskDef weekBandTask(int weeks) {
    if (weeks <= 4) {
      return const PregnantPlanTaskDef(
        title: 'Confirm prenatal vitamins with your clinician',
        subtitle: 'Early weeks are when folate support matters most.',
        icon: Icons.verified_outlined,
        imageAsset: '$_img/plan_task_vitamins.png',
        kind: PregnantTaskKind.vitamins,
      );
    }
    if (weeks <= 8) {
      return const PregnantPlanTaskDef(
        title: 'Ease nausea with small frequent bites',
        subtitle: 'Keep a plain snack nearby when mornings feel rough.',
        icon: Icons.restaurant_rounded,
        imageAsset: '$_img/plan_task_snack.png',
      );
    }
    if (weeks <= 13) {
      return const PregnantPlanTaskDef(
        title: 'Write checkup questions for your visit',
        subtitle: 'Note symptoms, medications, and anything worrying you.',
        icon: Icons.edit_note_rounded,
        imageAsset: '$_img/plan_tip_prenatal.png',
      );
    }
    if (weeks <= 20) {
      return const PregnantPlanTaskDef(
        title: 'Protect your posture while sitting',
        subtitle: 'Support your back and stand up every hour.',
        icon: Icons.accessibility_new_rounded,
        imageAsset: '$_img/plan_task_posture.png',
      );
    }
    if (weeks <= 27) {
      return const PregnantPlanTaskDef(
        title: 'Learn your baby’s usual kick window',
        subtitle: 'Notice movement around the same time each day.',
        icon: Icons.child_care_rounded,
        imageAsset: '$_img/plan_task_baby.png',
        kind: PregnantTaskKind.kicks,
      );
    }
    if (weeks <= 32) {
      return const PregnantPlanTaskDef(
        title: 'Review one birth preference today',
        subtitle: 'Support person, pain relief, or skin-to-skin wishes.',
        icon: Icons.favorite_outline_rounded,
        imageAsset: '$_img/plan_tip_energy.png',
      );
    }
    if (weeks <= 36) {
      return const PregnantPlanTaskDef(
        title: 'Check one hospital-bag essential',
        subtitle: 'Documents, chargers, or going-home outfits.',
        icon: Icons.work_outline_rounded,
        imageAsset: '$_img/plan_task_rest.png',
      );
    }
    return const PregnantPlanTaskDef(
      title: 'Know your labor “go to hospital” signs',
      subtitle: 'Ask your care team what counts for your birth place.',
      icon: Icons.local_hospital_outlined,
      imageAsset: '$_img/plan_tip_gentle_move.png',
    );
  }

  static const dailyTips = <String>[
    'Take folic acid or prenatals with food if your stomach feels sensitive.',
    'Sip water across the day — small, frequent drinks are easier than large glasses.',
    'Rest when you can. Fatigue is common and your body is working hard.',
    'Choose one iron-rich food today: greens, lentils, lean meat, or fortified cereal.',
    'A gentle walk can ease stiffness and lift mood — stop if you feel breathless.',
    'Notice baby movements around the same time each day so patterns feel familiar.',
    'Support your posture: soft knees, relaxed shoulders, and a supportive chair.',
    'Keep a light snack nearby for energy dips — fruit, yogurt, or nuts work well.',
    'Practice slow breathing for 2 minutes when anxiety or tightness shows up.',
    'Lie on your left side for a short rest if your ankles feel swollen.',
  ];

  static const desiDailyTips = <String>[
    'Take folic acid or prenatals with food if nausea is strong.',
    'Sip warm water or lemonade across the day — easier than large cold drinks.',
    'Rest after lunch if you can. Fatigue is common in pregnancy.',
    'Add one iron-rich food: spinach, daal, dates, or lean meat with lemon.',
    'Take a gentle evening walk — slow down whenever your body asks.',
    'Notice baby movements after Maghrib or dinner so patterns feel familiar.',
    'Support your back with a cushion while sitting for long stretches.',
    'Keep roasted chana, fruit, or yogurt nearby for energy dips.',
    'Try slow breathing for 2 minutes when stress or tightness shows up.',
    'Rest on your left side if ankles feel swollen after a busy day.',
  ];

  static int trimesterIndexForWeek(int weeks) {
    if (weeks <= 13) return 0;
    if (weeks <= 27) return 1;
    return 2;
  }

  static String trimesterLabel(int weeks) {
    switch (trimesterIndexForWeek(weeks)) {
      case 0:
        return '1st trimester';
      case 1:
        return '2nd trimester';
      default:
        return '3rd trimester';
    }
  }

  /// Suggested water glasses by trimester when user has not set a custom goal.
  static int suggestedWaterGoal(int weeks) {
    switch (trimesterIndexForWeek(weeks)) {
      case 0:
        return 8;
      case 1:
        return 9;
      default:
        return 10;
    }
  }

  static List<PregnantHomeTask> tasksForWeek(
    int weeks, {
    Map<String, bool> completed = const {},
  }) {
    final t = trimesterIndexForWeek(weeks);
    final defs = trimesterTasks[t];
    final band = weekBandTask(weeks);
    final bandId = 'wband_$t';
    return [
      for (var i = 0; i < defs.length; i++)
        PregnantHomeTask(
          id: 't${t}_$i',
          title: defs[i].title,
          subtitle: defs[i].subtitle,
          icon: defs[i].icon,
          imageAsset: defs[i].imageAsset,
          kind: defs[i].kind,
          done: completed['t${t}_$i'] == true,
        ),
      PregnantHomeTask(
        id: bandId,
        title: band.title,
        subtitle: 'Week $weeks · ${band.subtitle}',
        icon: band.icon,
        imageAsset: band.imageAsset,
        kind: band.kind,
        done: completed[bandId] == true,
      ),
    ];
  }

  static String tipForDate(DateTime date, {required bool isDesi}) {
    // General tips only — Desi vs International selection was removed.
    final tips = dailyTips;
    final index = date.difference(DateTime(date.year)).inDays % tips.length;
    return tips[index];
  }

  /// Loads today's completion (new day = empty), syncs water/vitamins into tasks,
  /// and persists any auto-completed linked tasks.
  static Future<PregnantDailySyncResult> loadAndSyncToday({
    required String journeyId,
    required int weeks,
  }) async {
    final dateKey = UserRepository.dailyTaskDateKey();
    final repo = UserRepository.instance;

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
    final vitaminPlan = await repo.getVitaminPlan(journeyId: journeyId);
    final vitaminsTakenMap = await repo.getVitaminsTaken(
      journeyId: journeyId,
      dateKey: dateKey,
    );

    final storedGoal = (waterSettings['goalGlasses'] as num?)?.toInt();
    final waterGoal =
        (storedGoal == null || storedGoal <= 0)
            ? suggestedWaterGoal(weeks)
            : storedGoal.clamp(1, 20);
    final waterGlasses =
        ((waterIntake['glasses'] as num?)?.toInt() ?? 0).clamp(0, 30);

    final selectedVitamins = vitaminPlan.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();
    var vitTotal = selectedVitamins.length;
    var vitTaken = selectedVitamins
        .where((id) => vitaminsTakenMap[id] == true)
        .length;

    final baseTasks = tasksForWeek(weeks, completed: completed);

    // User-added checklist items from Firebase (daily plan settings).
    final customMaps = await repo.getPlanCustomTasks(journeyId: journeyId);
    final customTasks = <PregnantHomeTask>[
      for (final map in customMaps)
        if ((map['id'] ?? '').toString().isNotEmpty)
          PregnantHomeTask.fromCustomMap(
            map,
            done: completed[(map['id'] ?? '').toString()] == true,
          ),
    ];

    final allTasks = [...baseTasks, ...customTasks];

    // Fallback vitamin progress from the vitamins daily task itself.
    if (vitTotal == 0) {
      final vitaminTasks = allTasks.where((t) => t.isVitamins).toList();
      if (vitaminTasks.isNotEmpty) {
        vitTotal = vitaminTasks.length;
        vitTaken = vitaminTasks.where((t) => t.done).length;
      }
    }

    final waterDone = waterGlasses >= waterGoal;
    final vitaminsDone = vitTotal > 0 && vitTaken >= vitTotal;

    var changed = false;
    for (final task in allTasks) {
      if (task.isWater && completed[task.id] != waterDone) {
        completed[task.id] = waterDone;
        changed = true;
      }
      if (task.isVitamins && vitTotal > 0 && completed[task.id] != vitaminsDone) {
        completed[task.id] = vitaminsDone;
        changed = true;
      }
    }

    if (changed) {
      try {
        await repo.saveDailyTaskCompletion(
          journeyId: journeyId,
          completed: completed,
          dateKey: dateKey,
          totalCount: allTasks.length,
        );
      } catch (_) {
        // Local map still updated via setDailyTaskDone paths on next toggle.
        for (final entry in completed.entries) {
          try {
            await repo.setDailyTaskDone(
              journeyId: journeyId,
              taskId: entry.key,
              done: entry.value,
              dateKey: dateKey,
              totalCount: allTasks.length,
            );
          } catch (_) {}
        }
      }
    }

    final tasks = [
      ...tasksForWeek(weeks, completed: completed),
      for (final map in customMaps)
        if ((map['id'] ?? '').toString().isNotEmpty)
          PregnantHomeTask.fromCustomMap(
            map,
            done: completed[(map['id'] ?? '').toString()] == true,
          ),
    ];
    return PregnantDailySyncResult(
      dateKey: dateKey,
      tasks: tasks,
      completed: completed,
      waterGlasses: waterGlasses,
      waterGoal: waterGoal,
      vitaminsTaken: vitTaken,
      vitaminsTotal: vitTotal,
    );
  }
}
