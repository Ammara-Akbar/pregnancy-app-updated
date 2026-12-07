import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'pregnant_daily_plan_data.dart';
import 'pregnant_hydration_insights_screen.dart';
import 'pregnant_water_reminder_screen.dart';

class PregnantWaterTrackerScreen extends StatefulWidget {
  const PregnantWaterTrackerScreen({
    super.key,
    this.journeyId,
  });

  final String? journeyId;

  @override
  State<PregnantWaterTrackerScreen> createState() =>
      _PregnantWaterTrackerScreenState();
}

class _PregnantWaterTrackerScreenState
    extends State<PregnantWaterTrackerScreen> {
  bool _loading = true;
  bool _saving = false;

  int _goalGlasses = 8;
  int _glassesDrunk = 0;
  Map<String, dynamic> _settings = const {};

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'bride';

  double get _progress =>
      _goalGlasses <= 0 ? 0 : (_glassesDrunk / _goalGlasses).clamp(0.0, 1.0);

  String get _encouragement {
    if (_glassesDrunk >= _goalGlasses) {
      return "You've hit today's hydration goal. Keep sipping gently.";
    }
    final left = (_goalGlasses - _glassesDrunk).clamp(0, _goalGlasses);
    if (_glassesDrunk == 0) {
      return 'Start with one glass — small sips add up.';
    }
    return '$left more glass${left == 1 ? '' : 'es'} to reach today’s goal.';
  }

  ({String time, String eta}) get _nextReminder {
    if (_settings['remindersEnabled'] == false) {
      return (time: 'Off', eta: 'Reminders paused');
    }
    final startH = (_settings['startHour'] as num?)?.toInt() ?? 8;
    final startM = (_settings['startMinute'] as num?)?.toInt() ?? 0;
    final endH = (_settings['endHour'] as num?)?.toInt() ?? 22;
    final endM = (_settings['endMinute'] as num?)?.toInt() ?? 0;
    final frequency = _settings['frequency']?.toString() ?? '1 Hour';
    final interval = switch (frequency) {
      '30 Minutes' => 30,
      '2 Hours' => 120,
      '3 Hours' => 180,
      _ => 60,
    };

    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day, startH, startM);
    var end = DateTime(now.year, now.month, now.day, endH, endM);
    if (!end.isAfter(start)) {
      end = end.add(const Duration(days: 1));
    }

    DateTime? next;
    for (var t = start; !t.isAfter(end); t = t.add(Duration(minutes: interval))) {
      if (t.isAfter(now)) {
        next = t;
        break;
      }
    }
    next ??= start.add(const Duration(days: 1));

    final mins = next.difference(now).inMinutes;
    final eta = mins < 60
        ? 'In ${mins.clamp(1, 59)} mins'
        : 'In ${(mins / 60).ceil()} hr${mins >= 120 ? 's' : ''}';
    return (time: _formatTimeOfDay(TimeOfDay.fromDateTime(next)), eta: eta);
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final settings = await UserRepository.instance.getWaterSettings(
        journeyId: _journeyId,
      );
      final intake = await UserRepository.instance.getWaterIntake(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      final weeks = UserPreferences.instance.weeksPregnant;
      final storedGoal = (settings['goalGlasses'] as num?)?.toInt();
      final defaultGoal = _journeyId == 'pregnant'
          ? PregnantDailyPlanData.suggestedWaterGoal(weeks)
          : 8;
      setState(() {
        _settings = settings;
        _goalGlasses =
            (storedGoal == null || storedGoal <= 0) ? defaultGoal : storedGoal;
        _glassesDrunk = (intake['glasses'] as num?)?.toInt() ?? 0;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persistGlasses(int glasses) async {
    final previous = _glassesDrunk;
    setState(() {
      _glassesDrunk = glasses.clamp(0, 30);
      _saving = true;
    });
    try {
      await UserRepository.instance.saveWaterIntake(
        journeyId: _journeyId,
        glasses: _glassesDrunk,
      );
      if (_journeyId == 'pregnant') {
        try {
          await PregnantDailyPlanData.loadAndSyncToday(
            journeyId: _journeyId,
            weeks: UserPreferences.instance.weeksPregnant,
          );
        } catch (_) {}
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _glassesDrunk = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addGlass() async {
    if (_glassesDrunk >= 30 || _saving) return;
    await _persistGlasses(_glassesDrunk + 1);
  }

  Future<void> _tapGlass(int index) async {
    if (_saving) return;
    final next = index < _glassesDrunk ? index : index + 1;
    await _persistGlasses(next);
  }

  Future<void> _openReminderSettings() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PregnantWaterReminderScreen(journeyId: _journeyId),
      ),
    );
    if (changed == true || changed == null) {
      await _load();
    }
  }

  Future<void> _editGoalQuick() async {
    var goal = _goalGlasses;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialog) {
            return AlertDialog(
              title: const Text('Daily water goal'),
              content: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () {
                      if (goal > 1) setDialog(() => goal -= 1);
                    },
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '$goal',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      if (goal < 20) setDialog(() => goal += 1);
                    },
                    icon: const Icon(Icons.add_circle_outline),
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

    final previous = _goalGlasses;
    setState(() => _goalGlasses = goal);
    try {
      final next = {
        ..._settings,
        'goalGlasses': goal,
      };
      await UserRepository.instance.saveWaterSettings(
        journeyId: _journeyId,
        settings: next,
      );
      setState(() => _settings = next);
    } catch (error) {
      if (!mounted) return;
      setState(() => _goalGlasses = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reminder = _nextReminder;
    final glassCount = _goalGlasses.clamp(1, 12);

    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        centerTitle: true,
        title: const Text(
          'Water Tracker',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : _openReminderSettings,
            icon: const Icon(Icons.settings_outlined, size: 22),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : SafeArea(
              top: false,
              child: RefreshIndicator(
                color: AppColors.magenta,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Hydration helps your body heal and recover faster.',
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.45,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Material(
                                  color: AppColors.white,
                                  borderRadius: BorderRadius.circular(22),
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              PregnantHydrationInsightsScreen(
                                            journeyId: _journeyId,
                                          ),
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(22),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.insights_rounded,
                                            size: 16,
                                            color: AppColors.magenta,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Hydration Insights',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.magenta,
                                            ),
                                          ),
                                          SizedBox(width: 2),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            size: 18,
                                            color: AppColors.magenta,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Image.asset(
                            'assets/images/water_tracker_woman.png',
                            width: 110,
                            height: 110,
                            fit: BoxFit.contain,
                            errorBuilder: (_, error, stack) => const Icon(
                              Icons.local_drink_rounded,
                              size: 72,
                              color: AppColors.magenta,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      "Today's Progress",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 126,
                          height: 126,
                          child: CustomPaint(
                            painter: _GlassesRingPainter(
                              progress: _progress,
                              trackColor: AppColors.mistPink,
                              progressColor: AppColors.magenta,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      text: '$_glassesDrunk',
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textDark,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: ' of $_goalGlasses',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Text(
                                    'Glasses',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color:
                                    AppColors.mistPink.withValues(alpha: 0.7),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _glassesDrunk >= _goalGlasses
                                      ? 'Goal reached!'
                                      : 'Keep going',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _encouragement,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: Divider(
                                    height: 1,
                                    color: AppColors.mistPink,
                                  ),
                                ),
                                InkWell(
                                  onTap: _editGoalQuick,
                                  child: Row(
                                    children: [
                                      Text(
                                        'Goal: $_goalGlasses Glasses',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.edit_outlined,
                                        size: 15,
                                        color: AppColors.skipGrey,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 12,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < glassCount; i++)
                          GestureDetector(
                            onTap: () => _tapGlass(i),
                            child: SizedBox(
                              width: 34,
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.local_drink_rounded,
                                    size: 30,
                                    color: i < _glassesDrunk
                                        ? AppColors.iconBlue
                                        : AppColors.skipGrey
                                            .withValues(alpha: 0.55),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: i < _glassesDrunk
                                          ? AppColors.textDark
                                          : AppColors.skipGrey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (_glassesDrunk > glassCount) ...[
                      const SizedBox(height: 8),
                      Text(
                        '+${_glassesDrunk - glassCount} extra glass${_glassesDrunk - glassCount == 1 ? '' : 'es'} logged',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.magenta,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    const Text(
                      'Quick Add',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _addGlass,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: AppColors.white,
                          disabledBackgroundColor:
                              AppColors.magenta.withValues(alpha: 0.5),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_saving)
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            else ...[
                              const Text(
                                '+ Add 1 Glass',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.local_drink_rounded, size: 20),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Material(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: _openReminderSettings,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color:
                                  AppColors.mistPink.withValues(alpha: 0.8),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.blush,
                                  borderRadius: BorderRadius.circular(21),
                                ),
                                child: const Icon(
                                  Icons.alarm_rounded,
                                  color: AppColors.magenta,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Next Reminder',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text.rich(
                                      TextSpan(
                                        text: reminder.time,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: '  ${reminder.eta}',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.skipGrey,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.mistPink.withValues(alpha: 0.7),
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.water_drop_rounded,
                            size: 22,
                            color: AppColors.iconBlue,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daily Tip',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Drinking water can help reduce fatigue, improve mood and support recovery.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.45,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(
                            Icons.favorite_border_rounded,
                            size: 18,
                            color: AppColors.magenta,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _GlassesRingPainter extends CustomPainter {
  const _GlassesRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 6.283185307179586, false, track);

    final fill = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      -1.5707963267948966,
      6.283185307179586 * progress.clamp(0.0, 1.0),
      false,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _GlassesRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
