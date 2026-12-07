import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'bride_workout_models.dart';

/// Gentle bridal fitness — stamina, posture & confidence for the big day.
class BrideWorkoutPlanScreen extends StatefulWidget {
  const BrideWorkoutPlanScreen({
    super.key,
    this.journeyId = 'bride',
  });

  final String journeyId;

  @override
  State<BrideWorkoutPlanScreen> createState() => _BrideWorkoutPlanScreenState();
}

class _BrideWorkoutPlanScreenState extends State<BrideWorkoutPlanScreen> {
  static const _bg = Color(0xFFFFF5F7);
  static const _defaultImage = 'assets/images/bride_ex_plank.png';

  int _tab = 0;
  final _tabs = const ['For You', 'Gentle', 'Tone'];

  List<_ExerciseItem> _exercises = [];
  List<BrideWorkoutReminder> _reminders = [];
  bool _loading = true;

  List<_ExerciseItem> get _visibleExercises =>
      _exercises.where((e) => e.tabs.contains(_tab)).toList();

  int get _doneCount => _visibleExercises.where((e) => e.done).length;

  int get _activeReminders => _reminders.where((r) => r.enabled).length;

  double get _progress {
    final total = _visibleExercises.length;
    if (total == 0) return 0;
    return _doneCount / total;
  }

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  List<_ExerciseItem> _buildDefaultExercises() => [
    _ExerciseItem(
          id: 'squats',
      title: 'Squats',
      reps: '3 × 15',
      duration: '4 min',
      note: 'Lower-body tone for lehenga comfort',
      tip:
          'Stand tall, feet hip-width. Sit back as if into a chair, then rise. Keep knees soft and chest lifted.',
      image: 'assets/images/bride_ex_squats.png',
      tabs: {0, 2},
    ),
    _ExerciseItem(
          id: 'pushups',
      title: 'Push-ups (knees OK)',
      reps: '3 × 10',
      duration: '4 min',
      note: 'Arms & posture for wedding photos',
      tip:
          'Hands under shoulders. Lower slowly, then press up. Drop to knees anytime — gentle is perfect.',
      image: 'assets/images/bride_ex_pushups.png',
      tabs: {0, 2},
    ),
    _ExerciseItem(
          id: 'plank',
      title: 'Plank Hold',
      reps: '3 × 20 sec',
      duration: '3 min',
      note: 'Core strength & back support',
      tip:
          'Elbows under shoulders, body in one line. Breathe steadily. Stop if you feel strain.',
      image: 'assets/images/bride_ex_plank.png',
      tabs: {0, 1, 2},
    ),
    _ExerciseItem(
          id: 'lunges',
      title: 'Lunges',
      reps: '3 × 12',
      duration: '5 min',
      note: 'Balance for long wedding days',
      tip:
          'Step forward, lower until both knees bend gently, then push back. Hold a wall for balance.',
      image: 'assets/images/bride_ex_lunges.png',
      tabs: {0, 2},
    ),
    _ExerciseItem(
          id: 'cat_cow',
      title: 'Cat–Cow Stretch',
      reps: '10 slow breaths',
      duration: '3 min',
      note: 'Softens back tension from busy days',
      tip:
          'On all fours, inhale as you open the chest, exhale as you round the spine. Move slowly.',
      image: 'assets/images/bride_ex_plank.png',
      tabs: {0, 1},
    ),
    _ExerciseItem(
          id: 'side_stretch',
      title: 'Side Stretch',
      reps: '8 each side',
      duration: '3 min',
      note: 'Opens shoulders for bridal poses',
      tip:
          'Reach one arm overhead and lean gently. Keep hips steady. Switch sides and breathe.',
      image: 'assets/images/bride_ex_pushups.png',
      tabs: {1},
    ),
  ];

  Future<void> _loadAll() async {
    try {
      final repo = UserRepository.instance;
      final completed = await repo.getWorkoutCompletion(
        journeyId: widget.journeyId,
      );
      final customMaps = await repo.getWorkoutCustomExercises(
        journeyId: widget.journeyId,
      );
      final reminderMaps = await repo.getWorkoutReminders(
        journeyId: widget.journeyId,
      );

      final customs = customMaps
          .map(BrideCustomExercise.fromMap)
          .where((e) => e.id.isNotEmpty && e.title.isNotEmpty)
          .map(
            (e) => _ExerciseItem(
              id: e.id,
              title: e.title,
              reps: e.reps.isEmpty ? 'As comfortable' : e.reps,
              duration: e.duration.isEmpty ? '5 min' : e.duration,
              note: e.note.isEmpty ? 'Your custom move' : e.note,
              tip: e.tip.isEmpty
                  ? 'Move gently and stop if anything feels uncomfortable.'
                  : e.tip,
              image: _defaultImage,
              isCustom: true,
              tabs: e.tabs.toSet(),
              done: completed[e.id] ?? false,
            ),
          )
          .toList();

      if (!mounted) return;
      setState(() {
        _exercises = [
          ..._buildDefaultExercises()
              .map((e) => e.copyWith(done: completed[e.id] ?? false)),
          ...customs,
        ];
        _reminders = reminderMaps
            .map(BrideWorkoutReminder.fromMap)
            .where((r) => r.id.isNotEmpty)
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _exercises = _buildDefaultExercises();
        _loading = false;
      });
    }
  }

  Future<void> _persistCustomExercises() async {
    final customs = _exercises.where((e) => e.isCustom).map((e) {
      return BrideCustomExercise(
        id: e.id,
        title: e.title,
        reps: e.reps,
        duration: e.duration,
        note: e.note,
        tip: e.tip,
        tabs: e.tabs.toList()..sort(),
      ).toMap();
    }).toList();
    await UserRepository.instance.saveWorkoutCustomExercises(
      journeyId: widget.journeyId,
      exercises: customs,
    );
  }

  Future<void> _persistReminders() async {
    await UserRepository.instance.saveWorkoutReminders(
      journeyId: widget.journeyId,
      reminders: _reminders.map((r) => r.toMap()).toList(),
    );
  }

  Future<void> _setDone(_ExerciseItem exercise, bool done) async {
    final i = _exercises.indexWhere((e) => e.id == exercise.id);
    if (i == -1) return;
    setState(() => _exercises[i] = _exercises[i].copyWith(done: done));
    try {
      await UserRepository.instance.setWorkoutDone(
        journeyId: widget.journeyId,
        exerciseId: exercise.id,
        done: done,
      );
    } catch (_) {}
  }

  Future<void> _toggleExercise(_ExerciseItem exercise) async {
    await _setDone(exercise, !exercise.done);
  }

  Future<void> _deleteCustomExercise(_ExerciseItem exercise) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove exercise?'),
        content: Text('Remove “${exercise.title}” from your workout list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _exercises.removeWhere((e) => e.id == exercise.id);
      _reminders.removeWhere((r) => r.exerciseId == exercise.id);
    });
    try {
      await _persistCustomExercises();
      await _persistReminders();
    } catch (_) {}
  }

  static String _formatTime(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.softPink,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Future<void> _showRemindersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Workout reminders',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await _addReminder(setModal);
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.magenta,
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      'Reminders are saved with your account.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_reminders.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                          'No reminders yet. Add one for squats, stretches, or your custom moves.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            height: 1.4,
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _reminders.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final reminder = _reminders[index];
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softPink,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.mistPink),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.notifications_active_outlined,
                                    color: AppColors.magenta,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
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
                                  Switch.adaptive(
                                    value: reminder.enabled,
                                    activeThumbColor: AppColors.magenta,
                                    onChanged: (v) async {
                                      setState(() {
                                        _reminders[index] =
                                            reminder.copyWith(enabled: v);
                                      });
                                      setModal(() {});
                                      await _persistReminders();
                                    },
                                  ),
                                  IconButton(
                                    onPressed: () async {
                                      setState(() {
                                        _reminders.removeAt(index);
                                      });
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
            );
          },
        );
      },
    );
  }

  Future<void> _addReminder(StateSetter setModal) async {
    if (_exercises.isEmpty) return;
    var selected = _exercises.first;
    var time = const TimeOfDay(hour: 7, minute: 30);

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialog) {
            return AlertDialog(
              title: const Text('Add workout reminder'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<_ExerciseItem>(
                    initialValue: selected,
                    decoration: _fieldDecoration('Exercise'),
                    items: [
                      for (final e in _exercises)
                        DropdownMenuItem(
                          value: e,
                          child: Text(
                            e.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialog(() => selected = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.schedule_rounded,
                      color: AppColors.magenta,
                    ),
                    title: const Text(
                      'Reminder time',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: Text(
                      _formatTime(time),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.magenta,
                      ),
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: time,
                      );
                      if (picked != null) setDialog(() => time = picked);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true || !mounted) return;
    final reminder = BrideWorkoutReminder(
      id: 'wr_${DateTime.now().millisecondsSinceEpoch}',
      exerciseId: selected.id,
      title: selected.title,
      hour: time.hour,
      minute: time.minute,
    );
    setState(() => _reminders = [..._reminders, reminder]);
    setModal(() {});
    try {
      await _persistReminders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Reminder set for ${reminder.timeLabel}'),
        ),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleExercises;
    final progress = _progress;
    final sessionTitle = _tab == 1
        ? 'Gentle Bridal Stretch'
        : _tab == 2
            ? 'Soft Tone Session'
            : 'Full Body Glow Tone';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bridal Workout',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              'Move gently · feel confident · prepare ahead',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reminders',
            onPressed: _loading ? null : _showRemindersSheet,
            icon: Badge(
              isLabelVisible: _activeReminders > 0,
              label: Text('$_activeReminders'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.magenta,
              ),
            )
          : ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          _SegmentedTabs(
            tabs: _tabs,
            selected: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 16),
          _StaminaCard(
            done: _doneCount,
            total: visible.length,
            progress: progress,
          ),
          const SizedBox(height: 14),
          const _FocusChips(
            items: [
              (Icons.self_improvement_rounded, 'Posture'),
              (Icons.favorite_outline, 'Energy'),
              (Icons.spa_outlined, 'Bridal glow'),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sessionTitle,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _tab == 1
                          ? 'Soft stretches — no pressure, just ease.'
                          : 'Light moves to feel strong for your big day.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                decoration: BoxDecoration(
                  color: AppColors.blush,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '~${visible.fold<int>(0, (s, e) => s + (int.tryParse(e.duration.split(' ').first) ?? 3))} min',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.mistPink),
              boxShadow: [
                BoxShadow(
                  color: AppColors.magenta.withValues(alpha: 0.07),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    _MetaPill(
                      icon: Icons.spa_outlined,
                      label: 'Bride-friendly',
                    ),
                    SizedBox(width: 8),
                    _MetaPill(
                      icon: Icons.speed_outlined,
                      label: 'Easy pace',
                    ),
                    SizedBox(width: 8),
                    _MetaPill(
                      icon: Icons.favorite_outline,
                      label: 'Low impact',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                      if (visible.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Text(
                            'No moves in this session yet.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      else
                for (var i = 0; i < visible.length; i++) ...[
                  _ExerciseCard(
                    exercise: visible[i],
                    index: i + 1,
                            onToggle: () => _toggleExercise(visible[i]),
                    onOpen: () => _showExerciseSheet(visible[i]),
                            onLongPress: visible[i].isCustom
                                ? () => _deleteCustomExercise(visible[i])
                                : null,
                  ),
                          if (i < visible.length - 1)
                            const SizedBox(height: 10),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      final remaining =
                          visible.where((e) => !e.done).toList();
                      if (remaining.isNotEmpty) {
                        _showExerciseSheet(remaining.first);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Beautiful work — all moves done for today.',
                            ),
                          ),
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: Icon(
                      progress >= 1
                          ? Icons.check_circle_outline
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      progress >= 1
                          ? 'Session complete'
                          : _doneCount == 0
                              ? 'Start bridal session'
                              : 'Continue session',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _TipCard(
            icon: Icons.health_and_safety_outlined,
            color: AppColors.iconHealth,
            title: 'Go at your own pace',
            body:
                'Rest anytime. Skip what feels uncomfortable. This is prep — not pressure.',
          ),
                if (_activeReminders > 0) ...[
                  const SizedBox(height: 14),
                  _TipCard(
                    icon: Icons.notifications_active_outlined,
                    color: AppColors.magenta,
                    title: '$_activeReminders active reminder${_activeReminders == 1 ? '' : 's'}',
                    body:
                        'Tap the bell to edit times. Completions sync to your account each day.',
                  ),
                ],
          const SizedBox(height: 22),
          const Text(
            'More Prep Workouts',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Short extras for wedding stamina & posture.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          const _MoreWorkoutCard(
            title: 'Lower Body Strength',
            subtitle: 'For long standing rituals & dances',
            duration: '25 min',
            level: 'Gentle',
            image: 'assets/images/bride_workout_lower.png',
          ),
          const SizedBox(height: 10),
          const _MoreWorkoutCard(
            title: 'Posture & Glow Walk',
            subtitle: 'Easy walk to feel light and upright',
            duration: '15 min',
            level: 'Easy',
            image: 'assets/images/bride_workout_more.png',
          ),
        ],
      ),
    );
  }

  void _showExerciseSheet(_ExerciseItem exercise) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.mistPink,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  exercise.image,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                exercise.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SheetChip(label: exercise.reps),
                  const SizedBox(width: 8),
                  _SheetChip(label: exercise.duration),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                exercise.note,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.magenta,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                exercise.tip,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textDark,
                        side: const BorderSide(color: AppColors.mistPink),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await _setDone(exercise, true);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        exercise.done ? 'Done ✓' : 'Mark done',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({
    required this.tabs,
    required this.selected,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color:
                        selected == i ? AppColors.magenta : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    tabs[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color:
                          selected == i ? AppColors.white : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StaminaCard extends StatelessWidget {
  const _StaminaCard({
    required this.done,
    required this.total,
    required this.progress,
  });

  final int done;
  final int total;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [AppColors.magentaBright, AppColors.magenta],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Wedding Stamina Progress',
                  style: TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  total == 0
                      ? 'Pick a session to begin'
                      : '$done of $total moves done today',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.95),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius:
                            const BorderRadius.all(Radius.circular(8)),
                        child: LinearProgressIndicator(
                          value: progress.clamp(0.05, 1.0),
                          minHeight: 9,
                          backgroundColor:
                              AppColors.white.withValues(alpha: 0.28),
                          color: AppColors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Image.asset(
            'assets/images/bride_workout_hero.png',
            width: 96,
            height: 110,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _FocusChips extends StatelessWidget {
  const _FocusChips({required this.items});

  final List<(IconData, String)> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(item.$1, size: 16, color: AppColors.magenta),
                const SizedBox(width: 6),
                Text(
                  item.$2,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.softPink,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: AppColors.magenta),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    required this.exercise,
    required this.index,
    required this.onToggle,
    required this.onOpen,
    this.onLongPress,
  });

  final _ExerciseItem exercise;
  final int index;
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: exercise.done ? AppColors.softPink : AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: exercise.done
                  ? AppColors.iconHealth.withValues(alpha: 0.35)
                  : AppColors.mistPink,
            ),
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      exercise.image,
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.magenta.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$index',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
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
                      exercise.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        fontSize: 15,
                      ),
                          ),
                        ),
                        if (exercise.isCustom)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AppColors.magenta,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      exercise.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _MiniTag(label: exercise.reps),
                        const SizedBox(width: 6),
                        _MiniTag(label: exercise.duration),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.info_outline,
                          size: 14,
                          color: AppColors.skipGrey,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: exercise.done
                        ? AppColors.iconHealth
                        : Colors.transparent,
                    border: Border.all(
                      color: exercise.done
                          ? AppColors.iconHealth
                          : AppColors.skipGrey,
                      width: 2,
                    ),
                  ),
                  child: exercise.done
                      ? const Icon(
                          Icons.check,
                          size: 18,
                          color: AppColors.white,
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.magenta,
        ),
      ),
    );
  }
}

class _SheetChip extends StatelessWidget {
  const _SheetChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.softPink,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.magenta,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.textMuted,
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

class _MoreWorkoutCard extends StatelessWidget {
  const _MoreWorkoutCard({
    required this.title,
    required this.subtitle,
    required this.duration,
    required this.level,
    required this.image,
  });

  final String title;
  final String subtitle;
  final String duration;
  final String level;
  final String image;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              image,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      size: 14,
                      color: AppColors.iconMedicine,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      duration,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        level,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                  ],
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
    );
  }
}

class _ExerciseItem {
  _ExerciseItem({
    required this.id,
    required this.title,
    required this.reps,
    required this.duration,
    required this.note,
    required this.tip,
    required this.image,
    required this.tabs,
    this.done = false,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String reps;
  final String duration;
  final String note;
  final String tip;
  final String image;
  final Set<int> tabs;
  final bool done;
  final bool isCustom;

  _ExerciseItem copyWith({bool? done}) {
    return _ExerciseItem(
      id: id,
      title: title,
      reps: reps,
      duration: duration,
      note: note,
      tip: tip,
      image: image,
      tabs: tabs,
      done: done ?? this.done,
      isCustom: isCustom,
    );
  }
}
