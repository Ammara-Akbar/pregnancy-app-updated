import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../bride/bride_plan_task.dart';
import '../bride/bride_sleep_tracker_screen.dart';
import '../pregnant/pregnant_medicine_reminder_screen.dart';
import '../pregnant/pregnant_water_tracker_screen.dart';
import 'miscarriage_daily_checkin_screen.dart';
import 'miscarriage_daily_plan_data.dart';
import 'miscarriage_emotional_support_screen.dart';
import 'miscarriage_nutrition_guide_screen.dart';
import 'miscarriage_recovery_workout_screen.dart';

/// Daily recovery plan — Firebase-backed, phase-aware for miscarriage support.
class MiscarriagePlanScreen extends StatefulWidget {
  const MiscarriagePlanScreen({
    super.key,
    this.showBack = false,
    this.daysSinceLoss,
  });

  final bool showBack;
  final int? daysSinceLoss;

  @override
  State<MiscarriagePlanScreen> createState() => _MiscarriagePlanScreenState();
}

class _MiscarriagePlanScreenState extends State<MiscarriagePlanScreen>
    with WidgetsBindingObserver {
  static const _journeyId = MiscarriageDailyPlanData.journeyId;
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  late List<DateTime> _weekDays;
  late int _selectedIndex;
  int _daysToday = 18;
  List<MiscarriagePlanTask> _tasks = const [];
  int _waterGlasses = 0;
  int _waterGoal = 8;
  int _daysForSelected = 18;
  int _recoveryWeek = 3;
  String _phaseLabel = 'Hormonal balance';
  String _tip = '';
  bool _loading = true;
  bool _saving = false;
  String _loadedDateKey = '';
  List<BridePlanReminder> _reminders = [];
  bool _remindersLoading = true;

  bool get _isToday {
    final d = _weekDays[_selectedIndex];
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  bool get _isFuture {
    final d = _weekDays[_selectedIndex];
    final now = DateTime.now();
    final a = DateTime(now.year, now.month, now.day);
    final b = DateTime(d.year, d.month, d.day);
    return b.isAfter(a);
  }

  int get _doneCount => _tasks.where((t) => t.done).length;
  int get _activeReminders => _reminders.where((r) => r.enabled).length;

  static TimeOfDay _defaultReminderTime(String taskId) {
    switch (taskId) {
      case 'water':
        return const TimeOfDay(hour: 9, minute: 0);
      case 'meds':
        return const TimeOfDay(hour: 10, minute: 0);
      case 'meals':
        return const TimeOfDay(hour: 13, minute: 0);
      case 'mood':
        return const TimeOfDay(hour: 20, minute: 0);
      case 'rest':
        return const TimeOfDay(hour: 14, minute: 0);
      case 'journal':
        return const TimeOfDay(hour: 21, minute: 0);
      case 'walk':
        return const TimeOfDay(hour: 17, minute: 0);
      default:
        return const TimeOfDay(hour: 10, minute: 0);
    }
  }

  BridePlanReminder? _reminderForTask(String taskId) {
    for (final r in _reminders) {
      if (r.taskId == taskId || r.id == 'plan_$taskId') return r;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    UserPreferences.instance.setJourneyId(_journeyId);
    _weekDays = _buildWeek();
    _selectedIndex = _weekDays.indexWhere((d) {
      final now = DateTime.now();
      return d.year == now.year && d.month == now.month && d.day == now.day;
    });
    if (_selectedIndex < 0) _selectedIndex = _weekDays.length - 1;
    _daysToday = widget.daysSinceLoss ?? 18;
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isToday) {
      _loadSelectedDay();
    }
  }

  List<DateTime> _buildWeek() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Monday-start week containing today.
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return List.generate(7, (i) => monday.add(Duration(days: i)));
  }

  Future<void> _bootstrap() async {
    final days = await MiscarriageDailyPlanData.resolveDaysSinceLoss(
      fallback: widget.daysSinceLoss ?? 18,
    );
    if (!mounted) return;
    setState(() => _daysToday = days);
    await _loadSelectedDay();
  }

  Future<void> _loadSelectedDay() async {
    final date = _weekDays[_selectedIndex];
    setState(() => _loading = true);
    try {
      if (_isFuture) {
        final days = MiscarriageDailyPlanData.daysSinceLossOnDate(
          daysToday: _daysToday,
          date: date,
        );
        final tasks = MiscarriageDailyPlanData.tasksForDays(
          days,
          waterGoal: MiscarriageDailyPlanData.suggestedWaterGoal(days),
        );
        if (!mounted) return;
        setState(() {
          _tasks = tasks.map((t) => t.copyWith(done: false)).toList();
          _waterGlasses = 0;
          _waterGoal = MiscarriageDailyPlanData.suggestedWaterGoal(days);
          _daysForSelected = days;
          _recoveryWeek = MiscarriageDailyPlanData.recoveryWeekForDays(days);
          _phaseLabel = MiscarriageDailyPlanData.phaseLabelForDays(days);
          _tip = MiscarriageDailyPlanData.tipForDays(days, date);
          _loadedDateKey = UserRepository.dailyTaskDateKey(date);
          _loading = false;
        });
        await _ensurePlanReminders();
        return;
      }

      final sync = await MiscarriageDailyPlanData.loadForDate(
        date: date,
        daysSinceLossToday: _daysToday,
      );
      if (!mounted) return;
      setState(() {
        _tasks = sync.tasks;
        _waterGlasses = sync.waterGlasses;
        _waterGoal = sync.waterGoal;
        _daysForSelected = sync.daysSinceLoss;
        _recoveryWeek = sync.recoveryWeek;
        _phaseLabel = sync.phaseLabel;
        _tip = MiscarriageDailyPlanData.tipForDays(sync.daysSinceLoss, date);
        _loadedDateKey = sync.dateKey;
        _loading = false;
      });
      await _ensurePlanReminders();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _ensurePlanReminders() async {
    try {
      final maps = await UserRepository.instance.getPlanReminders(
        journeyId: _journeyId,
      );
      var list = maps
          .map(BridePlanReminder.fromMap)
          .where((r) => r.id.isNotEmpty)
          .toList();
      var changed = false;

      for (final task in _tasks) {
        final i = list.indexWhere(
          (r) => r.taskId == task.id || r.id == 'plan_${task.id}',
        );
        if (i < 0) {
          final t = _defaultReminderTime(task.id);
          list.add(
            BridePlanReminder(
              id: 'plan_${task.id}',
              taskId: task.id,
              title: task.title,
              hour: t.hour,
              minute: t.minute,
              enabled: true,
            ),
          );
          changed = true;
        } else if (list[i].title != task.title || list[i].taskId != task.id) {
          final old = list[i];
          list[i] = BridePlanReminder(
            id: old.id.isEmpty ? 'plan_${task.id}' : old.id,
            taskId: task.id,
            title: task.title,
            hour: old.hour,
            minute: old.minute,
            enabled: old.enabled,
          );
          changed = true;
        }
      }

      if (!mounted) return;
      setState(() {
        _reminders = list;
        _remindersLoading = false;
      });
      if (changed) await _persistReminders();
    } catch (_) {
      if (!mounted) return;
      setState(() => _remindersLoading = false);
    }
  }

  Future<void> _persistReminders() async {
    await UserRepository.instance.savePlanReminders(
      journeyId: _journeyId,
      reminders: _reminders.map((r) => r.toMap()).toList(),
    );
    await ReminderNotificationService.instance.syncFromRepository(
      journeyId: _journeyId,
    );
  }

  Future<void> _setReminderEnabled(String taskId, bool enabled) async {
    final existing = _reminderForTask(taskId);
    if (existing == null) {
      MiscarriagePlanTask? task;
      for (final t in _tasks) {
        if (t.id == taskId) {
          task = t;
          break;
        }
      }
      if (task == null) return;
      final t = _defaultReminderTime(taskId);
      final created = BridePlanReminder(
        id: 'plan_$taskId',
        taskId: taskId,
        title: task.title,
        hour: t.hour,
        minute: t.minute,
        enabled: enabled,
      );
      setState(() => _reminders = [..._reminders, created]);
    } else {
      setState(() {
        _reminders = [
          for (final r in _reminders)
            if (r.id == existing.id || r.taskId == taskId)
              r.copyWith(enabled: enabled)
            else
              r,
        ];
      });
    }
    try {
      await _persistReminders();
    } catch (_) {}
  }

  Future<void> _pickReminderTime(BridePlanReminder reminder) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: reminder.hour, minute: reminder.minute),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final exists = _reminders.any(
        (r) => r.id == reminder.id || r.taskId == reminder.taskId,
      );
      if (!exists) {
        _reminders = [
          ..._reminders,
          reminder.copyWith(hour: picked.hour, minute: picked.minute),
        ];
      } else {
        _reminders = [
          for (final r in _reminders)
            if (r.id == reminder.id || r.taskId == reminder.taskId)
              r.copyWith(hour: picked.hour, minute: picked.minute)
            else
              r,
        ];
      }
    });
    try {
      await _persistReminders();
    } catch (_) {}
  }

  Future<void> _showRemindersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.softPink,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final items = [
            for (final task in _tasks)
              _reminderForTask(task.id) ??
                  BridePlanReminder(
                    id: 'plan_${task.id}',
                    taskId: task.id,
                    title: task.title,
                    hour: _defaultReminderTime(task.id).hour,
                    minute: _defaultReminderTime(task.id).minute,
                    enabled: false,
                  ),
          ];
          return SafeArea(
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
                  const Text(
                    'Checklist reminders',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Get a gentle nudge for today\'s tasks. Turn any off anytime.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                      height: 1.4,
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
                  else if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 22),
                      child: Text(
                        'No checklist tasks yet.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final reminder = items[index];
                          return Container(
                            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.mistPink.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  reminder.enabled
                                      ? Icons.notifications_active_rounded
                                      : Icons.notifications_off_outlined,
                                  color: reminder.enabled
                                      ? AppColors.magenta
                                      : AppColors.textMuted,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: InkWell(
                                    onTap: () async {
                                      await _pickReminderTime(reminder);
                                      setModal(() {});
                                    },
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                ),
                                Switch.adaptive(
                                  value: reminder.enabled,
                                  activeThumbColor: AppColors.magenta,
                                  onChanged: (enabled) async {
                                    await _setReminderEnabled(
                                      reminder.taskId,
                                      enabled,
                                    );
                                    setModal(() {});
                                  },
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
          );
        },
      ),
    );
  }

  Future<void> _toggleTask(MiscarriagePlanTask task) async {
    if (_isFuture || _saving) return;
    final next = !task.done;
    setState(() {
      _tasks = [
        for (final t in _tasks)
          if (t.id == task.id) t.copyWith(done: next) else t,
      ];
    });

    setState(() => _saving = true);
    try {
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: task.id,
        done: next,
        dateKey: _loadedDateKey,
        totalCount: _tasks.length,
      );
      if (task.kind == MsPlanTaskKind.water && next) {
        await UserRepository.instance.saveWaterIntake(
          journeyId: _journeyId,
          glasses: _waterGoal,
          dateKey: _loadedDateKey,
        );
        setState(() {
          _waterGlasses = _waterGoal;
          _tasks = [
            for (final t in _tasks)
              if (t.id == 'water')
                t.copyWith(
                  done: true,
                  subtitle: '$_waterGlasses / $_waterGoal glasses',
                )
              else
                t,
          ];
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _tasks = [
          for (final t in _tasks)
            if (t.id == task.id) t.copyWith(done: !next) else t,
        ];
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openTask(MiscarriagePlanTask task) async {
    if (_isFuture) return;
    Widget? page;
    switch (task.kind) {
      case MsPlanTaskKind.water:
        page = const PregnantWaterTrackerScreen(journeyId: _journeyId);
      case MsPlanTaskKind.meds:
        page = const PregnantMedicineReminderScreen(journeyId: _journeyId);
      case MsPlanTaskKind.mood:
        page = const MiscarriageDailyCheckinScreen();
      case MsPlanTaskKind.rest:
        page = const BrideSleepTrackerScreen(journeyId: _journeyId);
      case MsPlanTaskKind.walk:
        page = MiscarriageRecoveryWorkoutScreen(daysSinceLoss: _daysToday);
      case MsPlanTaskKind.journal:
        page = const MiscarriageEmotionalSupportScreen();
      case MsPlanTaskKind.meals:
        _showFocusSheet(
          title: 'Nutrition for $_phaseLabel',
          items: MiscarriageDailyPlanData.nutritionFocus(_daysForSelected),
          accent: AppColors.iconHealth,
          actionPage: const MiscarriageNutritionGuideScreen(),
          actionLabel: 'Open nutrition guide',
        );
        return;
      case MsPlanTaskKind.general:
        break;
    }
    if (page != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => page!),
      );
      if (mounted) await _loadSelectedDay();
    }
  }

  void _showFocusSheet({
    required String title,
    required List<(String, String)> items,
    required Color accent,
    Widget? actionPage,
    String? actionLabel,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            20 + MediaQuery.of(ctx).padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.mistPink,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Day $_daysForSelected · Week $_recoveryWeek · $_phaseLabel',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              for (final item in items) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$1,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$2,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (actionPage != null && actionLabel != null) ...[
                const SizedBox(height: 6),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => actionPage),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      actionLabel,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = _tasks.isEmpty ? 0.0 : _doneCount / _tasks.length;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading && _tasks.isEmpty
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Row(
                    children: [
                      if (widget.showBack)
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textDark,
                          ),
                        ),
                      const Expanded(
                        child: Text(
                          'My Plan',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      if (_saving)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.magenta,
                          ),
                        )
                      else
                        IconButton(
                          tooltip: 'Checklist reminders',
                          onPressed: _showRemindersSheet,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          icon: Badge(
                            isLabelVisible: _activeReminders > 0,
                            label: Text('$_activeReminders'),
                            backgroundColor: AppColors.magenta,
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$_phaseLabel · Day $_daysForSelected · Week $_recoveryWeek',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 64,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _weekDays.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final d = _weekDays[index];
                        final selected = index == _selectedIndex;
                        final isToday = () {
                          final now = DateTime.now();
                          return d.year == now.year &&
                              d.month == now.month &&
                              d.day == now.day;
                        }();
                        return GestureDetector(
                          onTap: () async {
                            if (index == _selectedIndex) return;
                            setState(() => _selectedIndex = index);
                            await _loadSelectedDay();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 52,
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.magenta
                                  : AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? AppColors.magenta
                                    : isToday
                                        ? AppColors.magenta.withValues(
                                            alpha: 0.45,
                                          )
                                        : AppColors.ringPink,
                                width: isToday && !selected ? 1.6 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _weekdays[d.weekday - 1],
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? Colors.white
                                        : AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${d.day}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: selected
                                        ? Colors.white
                                        : AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.mistPink.withValues(alpha: 0.8),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _isToday
                                    ? "Today's recovery plan"
                                    : _isFuture
                                        ? 'Upcoming plan preview'
                                        : 'Plan for this day',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            Text(
                              '$_doneCount/${_tasks.length}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.magenta,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            backgroundColor: AppColors.mistPink,
                            color: AppColors.magenta,
                          ),
                        ),
                        if (_isFuture) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Future days unlock when you reach them.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE8F0),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.magenta, width: 1.2),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lightbulb_outline_rounded,
                          color: AppColors.magenta,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Recovery tip',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.magenta,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _tip,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isToday ? "Today's checklist" : 'Daily checklist',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _showRemindersSheet,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.magenta,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          _activeReminders > 0
                              ? 'Reminders · $_activeReminders'
                              : 'Reminders',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.magenta,
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.mistPink.withValues(alpha: 0.7),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0; i < _tasks.length; i++) ...[
                            _PlanTaskTile(
                              task: _tasks[i],
                              enabled: !_isFuture,
                              reminderOn:
                                  _reminderForTask(_tasks[i].id)?.enabled ??
                                      false,
                              onToggleReminder: () => _setReminderEnabled(
                                _tasks[i].id,
                                !(_reminderForTask(_tasks[i].id)?.enabled ??
                                    false),
                              ),
                              onToggle: () => _toggleTask(_tasks[i]),
                              onOpen: () => _openTask(_tasks[i]),
                            ),
                            if (i < _tasks.length - 1)
                              Divider(
                                height: 1,
                                indent: 58,
                                color: AppColors.mistPink.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  const Text(
                    'Care focus',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Guidance matched to your recovery week',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.35,
                    children: [
                      _FocusTile(
                        icon: Icons.restaurant_rounded,
                        title: 'Nutrition',
                        subtitle: 'Heal & rebuild',
                        color: AppColors.iconHealth,
                        onTap: () => _showFocusSheet(
                          title: 'Nutrition plan',
                          items: MiscarriageDailyPlanData.nutritionFocus(
                            _daysForSelected,
                          ),
                          accent: AppColors.iconHealth,
                          actionPage: const MiscarriageNutritionGuideScreen(),
                          actionLabel: 'Open nutrition guide',
                        ),
                      ),
                      _FocusTile(
                        icon: Icons.directions_walk_rounded,
                        title: 'Movement',
                        subtitle: 'Gentle recovery',
                        color: const Color(0xFF8B6BA8),
                        onTap: () => _showFocusSheet(
                          title: 'Movement plan',
                          items: MiscarriageDailyPlanData.fitnessFocus(
                            _daysForSelected,
                          ),
                          accent: const Color(0xFF8B6BA8),
                          actionPage: MiscarriageRecoveryWorkoutScreen(
                            daysSinceLoss: _daysForSelected,
                          ),
                          actionLabel: 'Open recovery workouts',
                        ),
                      ),
                      _FocusTile(
                        icon: Icons.spa_rounded,
                        title: 'Self-care',
                        subtitle: 'Mind & heart',
                        color: AppColors.magenta,
                        onTap: () => _showFocusSheet(
                          title: 'Self-care plan',
                          items: MiscarriageDailyPlanData.selfCareFocus(
                            _daysForSelected,
                          ),
                          accent: AppColors.magenta,
                          actionPage: const MiscarriageEmotionalSupportScreen(),
                          actionLabel: 'Open mental wellbeing',
                        ),
                      ),
                      _FocusTile(
                        icon: Icons.nightlight_round,
                        title: 'Rest',
                        subtitle: 'Sleep & pause',
                        color: AppColors.iconFamily,
                        onTap: () => _showFocusSheet(
                          title: 'Rest plan',
                          items: MiscarriageDailyPlanData.sleepFocus(
                            _daysForSelected,
                          ),
                          accent: AppColors.iconFamily,
                          actionPage: const BrideSleepTrackerScreen(
                            journeyId: _journeyId,
                          ),
                          actionLabel: 'Open sleep tracker',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _PlanTaskTile extends StatelessWidget {
  const _PlanTaskTile({
    required this.task,
    required this.enabled,
    required this.reminderOn,
    required this.onToggleReminder,
    required this.onToggle,
    required this.onOpen,
  });

  final MiscarriagePlanTask task;
  final bool enabled;
  final bool reminderOn;
  final VoidCallback onToggleReminder;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      child: InkWell(
        onTap: enabled ? onOpen : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: task.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(task.icon, color: task.color, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                          decoration:
                              task.done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        task.subtitle,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: reminderOn ? 'Turn reminder off' : 'Turn reminder on',
                  onPressed: enabled ? onToggleReminder : null,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: Icon(
                    reminderOn
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    size: 20,
                    color: reminderOn
                        ? AppColors.magenta
                        : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 2),
                GestureDetector(
                  onTap: enabled ? onToggle : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: task.done
                          ? AppColors.iconHealth
                          : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: task.done
                            ? AppColors.iconHealth
                            : AppColors.skipGrey,
                        width: 1.6,
                      ),
                    ),
                    child: task.done
                        ? const Icon(
                            Icons.check,
                            size: 13,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusTile extends StatelessWidget {
  const _FocusTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF0E4EA)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
