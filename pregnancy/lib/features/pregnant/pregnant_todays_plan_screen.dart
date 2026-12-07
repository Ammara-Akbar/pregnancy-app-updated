import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../bride/bride_plan_task.dart';
import 'pregnant_breathing_screen.dart';
import 'pregnant_daily_plan_data.dart';
import 'pregnant_diet_screen.dart';
import 'pregnant_exercise_guide_screen.dart';
import 'pregnant_home_care.dart';
import 'pregnant_home_insights.dart';
import 'pregnant_trimester_diet.dart';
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
    required this.imageAsset,
    this.kind = PregnantTaskKind.general,
    this.done = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final String imageAsset;
  final PregnantTaskKind kind;
  bool done;

  bool get isWater =>
      kind == PregnantTaskKind.water || title.toLowerCase().contains('water');

  bool get isVitamins =>
      kind == PregnantTaskKind.vitamins ||
      title.toLowerCase().contains('vitamin') ||
      title.toLowerCase().contains('prenatal');

  factory _PlanTask.fromHome(PregnantHomeTask task) => _PlanTask(
    id: task.id,
    title: task.title,
    subtitle: task.subtitle,
    icon: task.icon,
    imageAsset: task.imageAsset,
    kind: task.kind,
    done: task.done,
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

  final _tasksKey = GlobalKey();
  final _movementKey = GlobalKey();
  late List<_PlanTask> _tasks;
  List<BridePlanReminder> _reminders = [];
  List<PregnantTaskDayInsight> _weekDays = const [];
  PregnantDailyCheckIn _checkIn = PregnantDailyCheckIn.empty;
  int _waterGlasses = 0;
  int _waterGoal = 8;
  int _vitaminsTaken = 0;
  int _vitaminsTotal = 0;
  bool _loading = true;
  bool _remindersLoading = true;
  String _loadedDateKey = '';

  int get _trimesterIndex {
    if (widget.weeksPregnant <= 13) return 0;
    if (widget.weeksPregnant <= 27) return 1;
    return 2;
  }

  _TrimesterPlan get _plan => _trimesterPlans[_trimesterIndex];
  int get _done => _tasks.where((task) => task.done).length;
  int get _activeReminders => _reminders.where((r) => r.enabled).length;

  List<_PlanTask> get _mustDo => _tasks.where((task) {
    final text = task.title.toLowerCase();
    return text.contains('vitamin') ||
        text.contains('water') ||
        text.contains('prescribed') ||
        text.contains('medication') ||
        text.contains('prenatal');
  }).toList();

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
      final checkIn = await PregnantHomeCheckInStore.load(sync.dateKey);
      if (!mounted) return;
      setState(() {
        _loadedDateKey = sync.dateKey;
        _tasks = sync.tasks.map(_PlanTask.fromHome).toList();
        _waterGlasses = sync.waterGlasses;
        _waterGoal = sync.waterGoal;
        _vitaminsTaken = sync.vitaminsTaken;
        _vitaminsTotal = sync.vitaminsTotal;
        _checkIn = checkIn;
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

  Future<void> _setTask(_PlanTask task, bool done) async {
    setState(() => task.done = done);
    try {
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: task.id,
        done: done,
        totalCount: _tasks.length,
      );
      await _loadWeekInsight();
    } catch (_) {}
  }

  Future<void> _toggleTask(_PlanTask task) => _setTask(task, !task.done);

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

  void _handleTask(_PlanTask task) {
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

  HomeSmartTipData get _smartTip {
    return PregnantHomeCare.tipFor(
      checkIn: _checkIn,
      weeks: widget.weeksPregnant,
      waterGlasses: _waterGlasses,
      waterGoal: _waterGoal,
      vitaminsTaken: _vitaminsTaken,
      vitaminsTotal: _vitaminsTotal > 0
          ? _vitaminsTotal
          : _mustDo.where((t) => t.isVitamins).length,
      fallbackTip: _plan.focus,
    );
  }

  void _runTipAction() {
    final tip = _smartTip;
    switch (tip.kind) {
      case HomeDoNowKind.breathing:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PregnantBreathingScreen()),
        );
        return;
      case HomeDoNowKind.kicks:
        _scrollTo(_movementKey);
        return;
      case HomeDoNowKind.task:
      case HomeDoNowKind.plan:
      case HomeDoNowKind.movement:
      case HomeDoNowKind.diet:
        _scrollTo(_tasksKey);
        return;
      case HomeDoNowKind.checkIn:
      case HomeDoNowKind.symptoms:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Update your daily check-in from the home screen.'),
          ),
        );
        return;
      case HomeDoNowKind.water:
        _openWaterTracker();
        return;
      case HomeDoNowKind.vitamins:
        _openVitamins();
        return;
    }
  }

  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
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
                  'Gentle nudges for water, vitamins, and rest.',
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

  List<_PlanTask> get _checklistTasks {
    final mustIds = _mustDo.map((t) => t.id).toSet();
    final rest = _tasks.where((t) => !mustIds.contains(t.id)).toList();
    return [..._mustDo, ...rest];
  }

  @override
  Widget build(BuildContext context) {
    final diet = PregnantTrimesterDiet.forWeek(widget.weeksPregnant);
    final checklist = _checklistTasks;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_done);
      },
      child: Scaffold(
        backgroundColor: AppColors.softPink,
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
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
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
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    _FriendlyHero(
                      week: widget.weeksPregnant,
                      trimesterLabel: _plan.label,
                      focus: _plan.focus,
                      done: _done,
                      total: _tasks.length,
                    ),
                    const SizedBox(height: 12),
                    _PersonalTipCard(tip: _smartTip, onAction: _runTipAction),
                    const SizedBox(height: 20),
                    _SectionTitle(
                      key: _tasksKey,
                      title: 'Your checklist',
                      subtitle: 'Tap a card to open it or mark it done.',
                    ),
                    const SizedBox(height: 10),
                    if (checklist.isEmpty)
                      const _EmptyCareCard()
                    else
                      for (final task in checklist) ...[
                        _TaskCard(
                          task: task,
                          highlight: _mustDo.any((m) => m.id == task.id),
                          waterGlasses:
                              task.title.toLowerCase().contains('water')
                                  ? _waterGlasses
                                  : null,
                          waterGoal: _waterGoal,
                          onTap: () => _handleTask(task),
                        ),
                        const SizedBox(height: 10),
                      ],
                    const SizedBox(height: 18),
                    _SectionTitle(
                      key: _movementKey,
                      title: 'Gentle extras',
                      subtitle: 'Optional ideas when you have energy.',
                    ),
                    const SizedBox(height: 10),
                    _QuickExtraCard(
                      icon: Icons.self_improvement_rounded,
                      tint: const Color(0xFFE8F5E0),
                      iconColor: const Color(0xFF5BA88A),
                      title: _plan.exercises.first.name,
                      subtitle:
                          '${_plan.exercises.first.duration} · ${_plan.exercises.first.benefit}',
                      cta: 'Try movement',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PregnantExerciseGuideScreen(
                            initialTrimester: _trimesterIndex,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _QuickExtraCard(
                      icon: Icons.restaurant_rounded,
                      tint: AppColors.blush,
                      iconColor: AppColors.magenta,
                      title: 'Meal ideas',
                      subtitle: diet.meals.isEmpty
                          ? 'Balanced plates for this trimester'
                          : diet.meals.first.$3,
                      cta: 'See meals',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PregnantDietScreen(
                            weeksPregnant: widget.weeksPregnant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_plan.tips.isNotEmpty) ...[
                      const _SectionTitle(
                        title: 'A gentle tip',
                        subtitle: 'One small idea for this stage.',
                      ),
                      const SizedBox(height: 10),
                      _TipCard(tip: _plan.tips.first),
                      const SizedBox(height: 12),
                    ],
                    const _UrgentCareNote(),
                  ],
                ),
              ),
      ),
    );
  }
}

class _FriendlyHero extends StatelessWidget {
  const _FriendlyHero({
    required this.week,
    required this.trimesterLabel,
    required this.focus,
    required this.done,
    required this.total,
  });

  final int week;
  final String trimesterLabel;
  final String focus;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : done / total;
    final message = done == 0
        ? 'A gentle start is perfect.'
        : done >= total && total > 0
            ? 'Beautiful work today.'
            : 'You’re doing great — keep going.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Week $week · $trimesterLabel',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.magenta,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            focus,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 10,
                    backgroundColor: AppColors.blush,
                    color: AppColors.magenta,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$done/$total',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PersonalTipCard extends StatelessWidget {
  const _PersonalTipCard({required this.tip, required this.onAction});
  final HomeSmartTipData tip;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onAction,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.ringPink),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.blush,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(tip.emoji, style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tip.title,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tip.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tip.actionLabel,
                      style: const TextStyle(
                        color: AppColors.magenta,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    super.key,
    required this.title,
    required this.subtitle,
  });
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onTap,
    this.waterGlasses,
    this.waterGoal = 8,
    this.highlight = false,
  });
  final _PlanTask task;
  final VoidCallback onTap;
  final int? waterGlasses;
  final int waterGoal;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final isWater = waterGlasses != null;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: task.done
                  ? AppColors.mistPink
                  : highlight
                      ? AppColors.magenta.withValues(alpha: 0.45)
                      : AppColors.ringPink,
              width: highlight && !task.done ? 1.4 : 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: isWater
                      ? const Color(0xFFE0F2FE)
                      : AppColors.blush,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset(
                  task.imageAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    task.icon,
                    color: isWater ? AppColors.iconBlue : AppColors.magenta,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            style: TextStyle(
                              color: AppColors.textDark,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              decoration: task.done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        if (highlight && !task.done)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.blush,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'Start here',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isWater
                          ? '$waterGlasses of $waterGoal glasses · tap to log'
                          : task.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isWater)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                )
              else
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: task.done ? AppColors.magenta : AppColors.blush,
                  ),
                  child: Icon(
                    task.done ? Icons.check_rounded : Icons.add_rounded,
                    size: 18,
                    color: task.done ? Colors.white : AppColors.magenta,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickExtraCard extends StatelessWidget {
  const _QuickExtraCard({
    required this.icon,
    required this.tint,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.ringPink),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cta,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip});
  final _DailyTip tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Image.asset(
              tip.imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Icon(tip.icon, color: AppColors.magenta, size: 22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tip.title,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip.body,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UrgentCareNote extends StatelessWidget {
  const _UrgentCareNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.favorite_outline_rounded,
            color: AppColors.magenta,
            size: 22,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Listen to your body. Reach out to your care team right away for heavy bleeding, severe pain, fluid leakage, a bad headache, or fewer baby movements.',
              style: TextStyle(
                color: AppColors.textDark,
                fontSize: 12.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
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
      child: const Row(
        children: [
          Icon(Icons.spa_rounded, color: AppColors.magenta),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Nothing on your list right now — enjoy a quiet moment.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
