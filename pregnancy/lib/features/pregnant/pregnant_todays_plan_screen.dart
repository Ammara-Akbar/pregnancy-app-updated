import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../bride/bride_plan_task.dart';
import 'pregnant_daily_plan_data.dart';
import 'pregnant_diet_screen.dart';
import 'pregnant_exercise_guide_screen.dart';
import 'pregnant_vitamins_screen.dart';
import 'pregnant_water_tracker_screen.dart';
import 'pregnant_weekly_task_insight.dart';
import 'pregnant_weekly_task_insight_screen.dart';

class _PlanTask {
  _PlanTask({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.kind = PregnantTaskKind.general,
    this.done = false,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final PregnantTaskKind kind;
  final bool done;
  final bool isCustom;

  _PlanTask copyWith({bool? done}) => _PlanTask(
        id: id,
        title: title,
        subtitle: subtitle,
        icon: icon,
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

  /// Shorter labels for a scannable checklist.
  String get shortTitle {
    if (isCustom) return title;
    final lower = title.toLowerCase();
    if (isWater) return 'Drink water';
    if (isVitamins) return 'Prenatal vitamins';
    if (lower.contains('snack') || lower.contains('nourish')) {
      return 'Nourishing snack';
    }
    if (lower.contains('walk')) return 'Gentle walk';
    if (lower.contains('pelvic')) return 'Pelvic breathing';
    if (lower.contains('bedtime') || lower.contains('early bed')) {
      return 'Early bedtime';
    }
    if (lower.contains('iron')) return 'Iron-rich meal';
    if (lower.contains('strength') || lower.contains('movement')) {
      return 'Gentle movement';
    }
    if (lower.contains('baby') || lower.contains('kick')) {
      return 'Baby movements';
    }
    if (lower.contains('posture')) return 'Stretch & posture';
    if (lower.contains('birth-ball') || lower.contains('birth ball')) {
      return 'Birth-ball movement';
    }
    if (lower.contains('breathing') || lower.contains('calm')) {
      return 'Calm breathing';
    }
    if (lower.contains('rest') || lower.contains('feet')) return 'Rest & elevate';
    if (lower.contains('nausea')) return 'Ease nausea';
    if (lower.contains('checkup') || lower.contains('questions')) {
      return 'Visit questions';
    }
    if (lower.contains('birth preference')) return 'Birth preference';
    if (lower.contains('hospital-bag') || lower.contains('hospital bag')) {
      return 'Hospital bag';
    }
    if (lower.contains('labor') || lower.contains('hospital')) {
      return 'Labor go-signs';
    }
    if (lower.contains('confirm prenatal')) return 'Confirm vitamins';
    return title;
  }

  Map<String, dynamic> toCustomMap() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'iconCode': icon.codePoint,
        'kind': kind.name,
        'isCustom': true,
      };

  factory _PlanTask.fromHome(PregnantHomeTask task) => _PlanTask(
    id: task.id,
    title: task.title,
    subtitle: task.subtitle,
    icon: task.icon,
    kind: task.kind,
    done: task.done,
    isCustom: task.isCustom,
  );
}

class _DailyExercise {
  const _DailyExercise({
    required this.name,
    required this.image,
    required this.duration,
    required this.benefit,
    required this.steps,
  });

  final String name;
  final String image;
  final String duration;
  final String benefit;
  final List<String> steps;
}

class _DailyTip {
  const _DailyTip({
    required this.title,
    required this.body,
    required this.icon,
    required this.imageAsset,
  });

  final String title;
  final String body;
  final IconData icon;
  final String imageAsset;
}

class _TrimesterPlan {
  const _TrimesterPlan({
    required this.label,
    required this.focus,
    required this.exercises,
    required this.tips,
  });

  final String label;
  final String focus;
  final List<_DailyExercise> exercises;
  final List<_DailyTip> tips;
}

const _trimesterPlans = [
  _TrimesterPlan(
    label: '1st Trimester',
    focus: 'Rest, nourish your body and build gentle daily habits.',
    exercises: [
      _DailyExercise(
        name: 'Brisk Walking',
        image: 'assets/images/exercise_walking.png',
        duration: '20 min',
        benefit: 'Gentle cardio that can support energy and mood.',
        steps: [
          'Start slowly in supportive shoes.',
          'Walk at a pace where you can still talk comfortably.',
          'Cool down for 3-5 minutes and drink water.',
        ],
      ),
      _DailyExercise(
        name: 'Pelvic Floor Breathing',
        image: 'assets/images/exercise_kegel.png',
        duration: '5 min',
        benefit: 'Builds awareness and support around the pelvic floor.',
        steps: [
          'Sit tall and relax your shoulders and belly.',
          'Breathe out and gently lift the pelvic floor.',
          'Hold briefly, fully relax, and repeat 10 times.',
        ],
      ),
    ],
    tips: [
      _DailyTip(
        title: 'Manage morning sickness',
        body:
            'Try small meals every 2-3 hours and keep a plain snack near your bed.',
        icon: Icons.restaurant_rounded,
        imageAsset: 'assets/images/plan_tip_nausea.png',
      ),
      _DailyTip(
        title: 'Protect your energy',
        body:
            'Tiredness is common now. Short rests and an earlier bedtime are useful, not lazy.',
        icon: Icons.bedtime_outlined,
        imageAsset: 'assets/images/plan_tip_energy.png',
      ),
      _DailyTip(
        title: 'Support early development',
        body:
            'Take folic acid or prenatal supplements exactly as advised by your clinician.',
        icon: Icons.favorite_outline_rounded,
        imageAsset: 'assets/images/plan_tip_prenatal.png',
      ),
      _DailyTip(
        title: 'Move gently',
        body:
            'Choose comfortable activity and avoid overheating, breath-holding or pushing through pain.',
        icon: Icons.directions_walk_rounded,
        imageAsset: 'assets/images/plan_tip_gentle_move.png',
      ),
    ],
  ),
  _TrimesterPlan(
    label: '2nd Trimester',
    focus: 'Build comfortable strength and support your changing posture.',
    exercises: [
      _DailyExercise(
        name: 'Cat-Cow Stretch',
        image: 'assets/images/exercise_catcow.png',
        duration: '5-8 min',
        benefit: 'Gently mobilizes the spine and may ease back tension.',
        steps: [
          'Come onto hands and knees with a neutral spine.',
          'Breathe in as you gently lift your chest and tailbone.',
          'Breathe out as you softly round your back. Repeat 8 times.',
        ],
      ),
      _DailyExercise(
        name: 'Side-Lying Leg Lifts',
        image: 'assets/images/exercise_leg_lift.png',
        duration: '10 min',
        benefit: 'Strengthens the hips that support posture and balance.',
        steps: [
          'Lie on your side with your head and bump supported.',
          'Lift the top leg slowly without rolling your hips back.',
          'Lower with control. Repeat 10 times on each side.',
        ],
      ),
    ],
    tips: [
      _DailyTip(
        title: 'Adjust your sleep position',
        body:
            'Side sleeping may feel more comfortable. Use pillows under your bump and between your knees.',
        icon: Icons.bed_outlined,
        imageAsset: 'assets/images/plan_tip_sleep.png',
      ),
      _DailyTip(
        title: 'Support healthy posture',
        body:
            'Keep knees soft, shoulders relaxed and change positions regularly to reduce back strain.',
        icon: Icons.accessibility_new_rounded,
        imageAsset: 'assets/images/plan_tip_posture.png',
      ),
      _DailyTip(
        title: 'Learn movement patterns',
        body:
            'Your baby\'s movements usually become clearer. Notice when they are normally active.',
        icon: Icons.child_care_rounded,
        imageAsset: 'assets/images/plan_tip_baby_moves.png',
      ),
      _DailyTip(
        title: 'Modify exercise',
        body:
            'Avoid long periods flat on your back. Use side-lying, seated or standing options instead.',
        icon: Icons.self_improvement_rounded,
        imageAsset: 'assets/images/plan_tip_modify_exercise.png',
      ),
    ],
  ),
  _TrimesterPlan(
    label: '3rd Trimester',
    focus: 'Prioritize comfort, birth preparation and your baby\'s pattern.',
    exercises: [
      _DailyExercise(
        name: 'Birth Ball Rocking',
        image: 'assets/images/exercise_birth_ball.png',
        duration: '10-15 min',
        benefit: 'Encourages comfortable hip movement and upright posture.',
        steps: [
          'Sit tall with both feet wide and firmly on the floor.',
          'Keep a wall or chair nearby for support.',
          'Rock side to side, then make slow circles with your hips.',
        ],
      ),
      _DailyExercise(
        name: 'Butterfly Stretch',
        image: 'assets/images/exercise_butterfly.png',
        duration: '5 min',
        benefit: 'Gently opens the hips and inner thighs.',
        steps: [
          'Sit supported with the soles of your feet together.',
          'Let your knees relax outward without bouncing.',
          'Breathe slowly and hold for 30-60 seconds.',
        ],
      ),
    ],
    tips: [
      _DailyTip(
        title: 'Know your baby\'s pattern',
        body:
            'Movements should continue until birth. Contact maternity care promptly if movement is reduced or changed.',
        icon: Icons.monitor_heart_outlined,
        imageAsset: 'assets/images/plan_tip_baby_pattern.png',
      ),
      _DailyTip(
        title: 'Prepare without pressure',
        body:
            'Pack essentials, review your birth preferences and save important contact numbers in small steps.',
        icon: Icons.work_outline_rounded,
        imageAsset: 'assets/images/plan_tip_prepare.png',
      ),
      _DailyTip(
        title: 'Ease swelling',
        body:
            'Rest with feet raised, change position often and stay hydrated. Report sudden swelling or severe headache.',
        icon: Icons.chair_alt_outlined,
        imageAsset: 'assets/images/plan_tip_swelling.png',
      ),
      _DailyTip(
        title: 'Practice labor breathing',
        body:
            'Breathe in gently through your nose and release a longer, relaxed breath through your mouth.',
        icon: Icons.air_rounded,
        imageAsset: 'assets/images/plan_tip_labor_breath.png',
      ),
    ],
  ),
];

class PregnantTodaysPlanScreen extends StatefulWidget {
  const PregnantTodaysPlanScreen({
    super.key,
    this.initialTab = 0,
    this.weeksPregnant = 12,
  });

  final int initialTab;
  final int weeksPregnant;

  @override
  State<PregnantTodaysPlanScreen> createState() =>
      _PregnantTodaysPlanScreenState();
}

class _PregnantTodaysPlanScreenState extends State<PregnantTodaysPlanScreen>
    with WidgetsBindingObserver {
  static const _journeyId = 'pregnant';

  late List<_PlanTask> _tasks;
  List<BridePlanReminder> _reminders = [];
  List<PregnantTaskDayInsight> _weekDays = const [];
  int _waterGlasses = 0;
  int _waterGoal = 8;
  bool _loading = true;
  bool _remindersLoading = true;
  bool _showMore = false;
  String _loadedDateKey = '';
  final Set<String> _togglingIds = {};

  int get _trimesterIndex {
    if (widget.weeksPregnant <= 13) return 0;
    if (widget.weeksPregnant <= 27) return 1;
    return 2;
  }

  _TrimesterPlan get _plan => _trimesterPlans[_trimesterIndex];
  int get _done => _tasks.where((task) => task.done).length;
  int get _activeReminders => _reminders.where((r) => r.enabled).length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tasks = PregnantDailyPlanData.tasksForWeek(
      widget.weeksPregnant,
    ).map(_PlanTask.fromHome).toList();
    _loadedDateKey = UserRepository.dailyTaskDateKey();
    _loadDay();
    _loadReminders();
    _loadWeekInsight();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final today = UserRepository.dailyTaskDateKey();
      if (today != _loadedDateKey) {
        _loadDay();
        _loadWeekInsight();
      }
    }
  }

  Future<void> _loadDay() async {
    try {
      final sync = await PregnantDailyPlanData.loadAndSyncToday(
        journeyId: _journeyId,
        weeks: widget.weeksPregnant,
      );
      if (!mounted) return;
      setState(() {
        _loadedDateKey = sync.dateKey;
        _tasks = sync.tasks.map(_PlanTask.fromHome).toList();
        _waterGlasses = sync.waterGlasses;
        _waterGoal = sync.waterGoal;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _loadWeekInsight() async {
    try {
      final maps = await UserRepository.instance.getDailyTaskWeekHistory(
        journeyId: _journeyId,
        days: 7,
        fallbackTotal: _tasks.length,
      );
      if (!mounted) return;
      setState(
        () => _weekDays = maps.map(PregnantTaskDayInsight.fromMap).toList(),
      );
    } catch (_) {}
  }

  Future<void> _loadReminders() async {
    try {
      final maps = await UserRepository.instance.getPlanReminders(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      setState(() {
        _reminders = maps
            .map(BridePlanReminder.fromMap)
            .where((reminder) => reminder.id.isNotEmpty)
            .toList();
        _remindersLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _remindersLoading = false);
    }
  }

  Future<void> _openWeeklyInsight() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PregnantWeeklyTaskInsightScreen(
          weeksPregnant: widget.weeksPregnant,
          totalTasks: _tasks.length,
          initialDays: _weekDays,
        ),
      ),
    );
    if (mounted) await _loadWeekInsight();
  }

  Future<void> _persistReminders() {
    return UserRepository.instance.savePlanReminders(
      journeyId: _journeyId,
      reminders: _reminders.map((reminder) => reminder.toMap()).toList(),
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
    );
  }

  Future<void> _persistCustomTasks() {
    final customs = _tasks
        .where((t) => t.isCustom)
        .map((t) => t.toCustomMap())
        .toList();
    return UserRepository.instance.savePlanCustomTasks(
      journeyId: _journeyId,
      tasks: customs,
    );
  }

  void _replaceTask(_PlanTask task) {
    final i = _tasks.indexWhere((t) => t.id == task.id);
    if (i == -1) return;
    final next = List<_PlanTask>.of(_tasks);
    next[i] = task;
    _tasks = next;
  }

  Future<bool> _setTask(_PlanTask task, bool done) async {
    final previous = task;
    final updated = task.copyWith(done: done);
    setState(() => _replaceTask(updated));
    try {
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: updated.id,
        done: done,
        totalCount: _tasks.length,
      );
      if (mounted) await _loadWeekInsight();
      return true;
    } catch (_) {
      if (!mounted) return false;
      setState(() => _replaceTask(previous));
      _snack('Couldn’t save. Check your connection and try again.');
      return false;
    }
  }

  Future<void> _syncWaterLinked(bool done) async {
    final goal = _waterGoal <= 0
        ? PregnantDailyPlanData.suggestedWaterGoal(widget.weeksPregnant)
        : _waterGoal;
    final glasses = done
        ? goal
        : (_waterGlasses >= goal ? (goal - 1).clamp(0, 30) : _waterGlasses);
    setState(() => _waterGlasses = glasses);
    await UserRepository.instance.saveWaterIntake(
      journeyId: _journeyId,
      glasses: glasses,
    );
  }

  Future<void> _syncVitaminsLinked(bool done) async {
    final plan = await UserRepository.instance.getVitaminPlan(
      journeyId: _journeyId,
    );
    final selected = plan.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();
    for (final id in selected) {
      await UserRepository.instance.setVitaminTaken(
        journeyId: _journeyId,
        supplementId: id,
        taken: done,
      );
    }
  }

  Future<void> _toggleTask(_PlanTask task) async {
    if (_togglingIds.contains(task.id)) return;
    // Always toggle the latest list copy (avoids stale done after rebuilds).
    final i = _tasks.indexWhere((t) => t.id == task.id);
    final current = i == -1 ? task : _tasks[i];
    final next = !current.done;
    setState(() => _togglingIds.add(current.id));
    try {
      if (current.isWater) {
        await _syncWaterLinked(next);
      } else if (current.isVitamins) {
        await _syncVitaminsLinked(next);
      }
      await _setTask(current, next);
    } catch (_) {
      _snack('Couldn’t update this plan item. Try again.');
    } finally {
      if (mounted) setState(() => _togglingIds.remove(current.id));
    }
  }

  Future<void> _openWaterTracker() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            const PregnantWaterTrackerScreen(journeyId: 'pregnant'),
      ),
    );
    if (!mounted) return;
    await _reloadWaterAndSyncTask();
  }

  Future<void> _reloadWaterAndSyncTask() async {
    try {
      final intake = await UserRepository.instance.getWaterIntake(
        journeyId: _journeyId,
      );
      final settings = await UserRepository.instance.getWaterSettings(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      final glasses = (intake['glasses'] as num?)?.toInt() ?? 0;
      final storedGoal = (settings['goalGlasses'] as num?)?.toInt();
      final goal = (storedGoal == null || storedGoal <= 0)
          ? PregnantDailyPlanData.suggestedWaterGoal(widget.weeksPregnant)
          : storedGoal;
      setState(() {
        _waterGlasses = glasses;
        _waterGoal = goal;
      });
      final waterTasks = _tasks.where((t) => t.isWater);
      for (final task in waterTasks) {
        final shouldDone = glasses >= goal;
        if (task.done != shouldDone) {
          await _setTask(task, shouldDone);
        }
      }
    } catch (_) {}
  }

  Future<void> _openVitamins() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            PregnantVitaminsScreen(weeksPregnant: widget.weeksPregnant),
      ),
    );
    if (!mounted) return;
    await _loadDay();
    await _loadWeekInsight();
  }

  void _openTask(_PlanTask task) {
    if (task.isWater) {
      _openWaterTracker();
      return;
    }
    if (task.isVitamins) {
      _openVitamins();
      return;
    }
    _toggleTask(task);
  }

  Future<void> _showAddTaskSheet() async {
    final titleCtrl = TextEditingController();
    final detailCtrl = TextEditingController();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.softPink,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.mistPink,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Add to today’s plan',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Saved to your account on Firebase.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: _fieldDecoration('What do you want to do?'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: detailCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: _fieldDecoration('Optional note'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () {
                  if (titleCtrl.text.trim().isEmpty) return;
                  Navigator.pop(sheetContext, true);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !mounted) return;
    final home = PregnantHomeTask.custom(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: titleCtrl.text.trim(),
      subtitle: detailCtrl.text.trim(),
    );
    final task = _PlanTask.fromHome(home);
    setState(() => _tasks = [..._tasks, task]);
    try {
      await _persistCustomTasks();
      _snack('Added to today’s plan');
    } catch (_) {
      if (!mounted) return;
      setState(() => _tasks.removeWhere((t) => t.id == task.id));
      _snack('Couldn’t save to Firebase. Try again.');
    }
  }

  Future<void> _deleteCustomTask(_PlanTask task) async {
    if (!task.isCustom) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.softPink,
        title: const Text('Remove task?'),
        content: Text('Remove “${task.shortTitle}” from your plan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.magenta),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final removed = task;
    setState(() {
      _tasks.removeWhere((t) => t.id == task.id);
      _reminders.removeWhere((r) => r.taskId == task.id);
    });
    try {
      await _persistCustomTasks();
      await _persistReminders();
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: removed.id,
        done: false,
        totalCount: _tasks.length,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _tasks = [..._tasks, removed]);
      _snack('Couldn’t remove from Firebase. Try again.');
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    return '$hour:${time.minute.toString().padLeft(2, '0')} '
        '${time.period == DayPeriod.am ? 'AM' : 'PM'}';
  }

  InputDecoration _fieldDecoration(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: AppColors.blush,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );

  Future<void> _showRemindersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.softPink,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModal) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.mistPink,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Reminders',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _addReminder(setModal),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
                const Text(
                  'Saved to Firebase · gentle nudges for water, vitamins, and rest.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                if (_remindersLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(
                        color: AppColors.magenta,
                        strokeWidth: 2.5,
                      ),
                    ),
                  )
                else if (_reminders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Text(
                      'No reminders yet. Add one when you want a soft check-in.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _reminders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final reminder = _reminders[index];
                        return Container(
                          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.ringPink),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.notifications_active_outlined,
                                color: AppColors.magenta,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      reminder.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    Text(
                                      'Every day · ${reminder.timeLabel}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                value: reminder.enabled,
                                activeThumbColor: AppColors.magenta,
                                onChanged: (enabled) async {
                                  setState(() {
                                    _reminders[index] = reminder.copyWith(
                                      enabled: enabled,
                                    );
                                  });
                                  setModal(() {});
                                  await _persistReminders();
                                },
                              ),
                              IconButton(
                                tooltip: 'Delete reminder',
                                onPressed: () async {
                                  setState(() => _reminders.removeAt(index));
                                  setModal(() {});
                                  await _persistReminders();
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addReminder(StateSetter setModal) async {
    if (_tasks.isEmpty) return;
    var selected = _tasks.first;
    var time = const TimeOfDay(hour: 9, minute: 0);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          backgroundColor: AppColors.softPink,
          title: const Text(
            'Add a reminder',
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<_PlanTask>(
                initialValue: selected,
                isExpanded: true,
                decoration: _fieldDecoration('Plan item'),
                items: [
                  for (final task in _tasks)
                    DropdownMenuItem(
                      value: task,
                      child: Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setDialog(() => selected = value);
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Reminder time'),
                trailing: Text(
                  _formatTime(time),
                  style: const TextStyle(
                    color: AppColors.magenta,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: dialogContext,
                    initialTime: time,
                  );
                  if (picked != null) setDialog(() => time = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.magenta,
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final reminder = BridePlanReminder(
      id: 'rem_${DateTime.now().millisecondsSinceEpoch}',
      taskId: selected.id,
      title: selected.title,
      hour: time.hour,
      minute: time.minute,
    );
    setState(() => _reminders = [reminder, ..._reminders]);
    setModal(() {});
    await _persistReminders();
  }

  /// Stable order so checking an item doesn’t jump the row (avoids broken UI state).
  List<_PlanTask> get _checklistTasks {
    int rank(_PlanTask t) {
      if (t.isVitamins) return 0;
      if (t.isWater) return 1;
      if (t.isCustom) return 3;
      return 2;
    }

    return List<_PlanTask>.of(_tasks)
      ..sort((a, b) => rank(a).compareTo(rank(b)));
  }

  @override
  Widget build(BuildContext context) {
    final checklist = _checklistTasks;
    final tip = _plan.tips.isNotEmpty ? _plan.tips.first : null;
    final progress = _tasks.isEmpty ? 0.0 : _done / _tasks.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_done);
      },
      child: Scaffold(
        backgroundColor: AppColors.softPink,
        floatingActionButton: _loading
            ? null
            : FloatingActionButton.extended(
                onPressed: _showAddTaskSheet,
                backgroundColor: AppColors.magenta,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Add',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
        appBar: AppBar(
          backgroundColor: AppColors.softPink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.textDark,
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(_done),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
          title: const Text(
            "Today's Plan",
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Reminders',
              onPressed: _showRemindersSheet,
              icon: Badge(
                isLabelVisible: _activeReminders > 0,
                label: Text('$_activeReminders'),
                backgroundColor: AppColors.magenta,
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
            IconButton(
              tooltip: 'Weekly insight',
              onPressed: _openWeeklyInsight,
              icon: const Icon(Icons.insights_outlined, size: 22),
            ),
          ],
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: AppColors.magenta,
                  strokeWidth: 2.5,
                ),
              )
            : SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  children: [
                    // Compact progress — one glance
                    Text(
                      'Week ${widget.weeksPregnant} · ${_plan.label}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.magenta,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0),
                              minHeight: 8,
                              backgroundColor: AppColors.blush,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '$_done of ${_tasks.length}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _done == 0
                          ? 'Tap a circle to check things off.'
                          : _done >= _tasks.length && _tasks.isNotEmpty
                              ? 'All done for today — nice work.'
                              : 'Keep going at your own pace.',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Checklist — the main job
                    if (checklist.isEmpty)
                      const _EmptyCareCard()
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.ringPink),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < checklist.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  indent: 56,
                                  endIndent: 12,
                                  color: AppColors.ringPink,
                                ),
                              _SimpleTaskRow(
                                key: ValueKey(checklist[i].id),
                                task: checklist[i],
                                busy: _togglingIds.contains(checklist[i].id),
                                detail: checklist[i].isWater
                                    ? '$_waterGlasses / $_waterGoal glasses'
                                    : checklist[i].isCustom
                                        ? 'Yours · hold to remove'
                                        : null,
                                onToggle: () => _toggleTask(checklist[i]),
                                onOpen: checklist[i].isWater ||
                                        checklist[i].isVitamins
                                    ? () => _openTask(checklist[i])
                                    : null,
                                onLongPress: checklist[i].isCustom
                                    ? () => _deleteCustomTask(checklist[i])
                                    : null,
                              ),
                            ],
                          ],
                        ),
                      ),

                    const SizedBox(height: 14),

                    // Optional extras — collapsed by default
                    Material(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () => setState(() => _showMore = !_showMore),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Movement & meals',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              Icon(
                                _showMore
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_showMore) ...[
                      const SizedBox(height: 8),
                      _SimpleLinkRow(
                        icon: Icons.self_improvement_rounded,
                        label: _plan.exercises.first.name,
                        trailing: _plan.exercises.first.duration,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PregnantExerciseGuideScreen(
                              initialTrimester: _trimesterIndex,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _SimpleLinkRow(
                        icon: Icons.restaurant_rounded,
                        label: 'Meal ideas',
                        trailing: 'Diet',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PregnantDietScreen(
                              weeksPregnant: widget.weeksPregnant,
                            ),
                          ),
                        ),
                      ),
                    ],

                    if (tip != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        tip.body,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _SimpleTaskRow extends StatelessWidget {
  const _SimpleTaskRow({
    super.key,
    required this.task,
    required this.onToggle,
    this.busy = false,
    this.detail,
    this.onOpen,
    this.onLongPress,
  });

  final _PlanTask task;
  final VoidCallback onToggle;
  final bool busy;
  final String? detail;
  final VoidCallback? onOpen;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final muted = task.done;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      child: Row(
        children: [
          // Checkbox only — never shares the row tap (avoids double-toggle).
          IconButton(
            onPressed: busy ? null : onToggle,
            tooltip: task.done ? 'Mark not done' : 'Mark done',
            icon: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.done ? AppColors.magenta : Colors.transparent,
                border: Border.all(
                  color: task.done ? AppColors.magenta : AppColors.mistPink,
                  width: 2,
                ),
              ),
              child: task.done
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: busy
                  ? null
                  : (onOpen ?? onToggle),
              onLongPress: busy ? null : onLongPress,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.shortTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: muted
                            ? AppColors.textMuted
                            : AppColors.textDark,
                        decoration:
                            muted ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.textMuted,
                      ),
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        detail!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (onOpen != null)
            IconButton(
              onPressed: busy ? null : onOpen,
              icon: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 22,
              ),
            ),
        ],
      ),
    );
  }
}

class _SimpleLinkRow extends StatelessWidget {
  const _SimpleLinkRow({
    required this.icon,
    required this.label,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: AppColors.magenta, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                trailing,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCareCard extends StatelessWidget {
  const _EmptyCareCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: const Text(
        'Nothing on your list right now — enjoy a quiet moment.',
        style: TextStyle(
          color: AppColors.textMuted,
          fontSize: 13,
          height: 1.4,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
