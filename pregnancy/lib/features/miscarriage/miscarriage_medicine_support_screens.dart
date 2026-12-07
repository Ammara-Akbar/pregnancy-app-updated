import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Shared medicine persistence for miscarriage UI screens.
abstract final class MiscarriageMedicineStore {
  static const journeyId = 'miscarriage_support';

  static Future<List<Map<String, dynamic>>> load() {
    return UserRepository.instance.getMedicineReminders(journeyId: journeyId);
  }

  static Future<Map<String, bool>> takenToday() {
    return UserRepository.instance.getMedicineTaken(journeyId: journeyId);
  }

  static Future<void> saveAll(List<Map<String, dynamic>> reminders) async {
    await UserRepository.instance.saveMedicineReminders(
      journeyId: journeyId,
      reminders: reminders,
    );
    await ReminderNotificationService.instance.syncFromRepository(
      journeyId: journeyId,
    );
  }

  static Future<void> setTaken(String medicineId, bool taken) async {
    await UserRepository.instance.setMedicineTaken(
      journeyId: journeyId,
      medicineId: medicineId,
      taken: taken,
    );
    HapticFeedback.selectionClick();
  }

  static Future<void> syncPlanMedsTask({required bool allTaken}) async {
    try {
      await UserRepository.instance.setDailyTaskDone(
        journeyId: journeyId,
        taskId: 'meds',
        done: allTaken,
      );
    } catch (_) {}
  }
}

class MiscarriageReminderOptionsScreen extends StatefulWidget {
  const MiscarriageReminderOptionsScreen({
    super.key,
    required this.medicineId,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.time,
  });

  final String medicineId;
  final String name;
  final String dosage;
  final String frequency;
  final String time;

  @override
  State<MiscarriageReminderOptionsScreen> createState() =>
      _MiscarriageReminderOptionsScreenState();
}

class _MiscarriageReminderOptionsScreenState
    extends State<MiscarriageReminderOptionsScreen> {
  String _schedule = 'Every day';
  bool _push = true;
  bool _sound = true;
  bool _snooze = true;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final list = await MiscarriageMedicineStore.load();
      final next = <Map<String, dynamic>>[];
      var found = false;
      for (final raw in list) {
        final map = Map<String, dynamic>.from(raw);
        if (map['id']?.toString() == widget.medicineId) {
          found = true;
          map['name'] = widget.name;
          map['dose'] = widget.dosage;
          map['enabled'] = _push;
          map['notes'] = [
            if (_sound) 'sound',
            if (_snooze) 'snooze',
            _schedule,
          ].join(' · ');
          // Parse "9:00 AM" style time if needed — keep existing hour/minute when parse fails.
          final parsed = _tryParseTime(widget.time);
          if (parsed != null) {
            map['hour'] = parsed.$1;
            map['minute'] = parsed.$2;
          }
          map['days'] = _schedule == 'Every day'
              ? const [1, 2, 3, 4, 5, 6, 7]
              : (map['days'] is List
                  ? map['days']
                  : const [1, 2, 3, 4, 5, 6, 7]);
        }
        next.add(map);
      }
      if (!found) {
        final parsed = _tryParseTime(widget.time) ?? (9, 0);
        next.add({
          'id': widget.medicineId,
          'name': widget.name,
          'dose': widget.dosage,
          'hour': parsed.$1,
          'minute': parsed.$2,
          'enabled': _push,
          'days': const [1, 2, 3, 4, 5, 6, 7],
          'withFood': true,
          'category': 'other',
          'notes': _schedule,
        });
      }
      await MiscarriageMedicineStore.saveAll(next);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => MiscarriageMedicineReminderScreen(
            medicineId: widget.medicineId,
            name: widget.name,
            dosage: widget.dosage,
            time: widget.time,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  (int, int)? _tryParseTime(String raw) {
    final t = raw.trim().toUpperCase();
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$').firstMatch(t);
    if (match == null) return null;
    var hour = int.tryParse(match.group(1)!) ?? 9;
    final minute = int.tryParse(match.group(2)!) ?? 0;
    final period = match.group(3);
    if (period == 'PM' && hour < 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return (hour.clamp(0, 23), minute.clamp(0, 59));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            const _MedicineHeader(title: 'Reminder Options'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  _MedicineSummary(
                    name: widget.name,
                    subtitle: '${widget.dosage} • ${widget.frequency}',
                  ),
                  const SizedBox(height: 18),
                  const _SectionLabel('Remind me'),
                  _RoundedPanel(
                    child: Column(
                      children: [
                        for (final option in const [
                          'Every day',
                          'Specific days',
                          'Custom schedule',
                        ])
                          _ScheduleOption(
                            label: option,
                            selected: _schedule == option,
                            onTap: () => setState(() => _schedule = option),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _SectionLabel('Reminder time'),
                  _RoundedPanel(
                    child: Row(
                      children: [
                        const Icon(Icons.access_time_rounded,
                            color: AppColors.iconFamily, size: 22),
                        const SizedBox(width: 13),
                        Text(
                          widget.time,
                          style: const TextStyle(
                            color: AppColors.textDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _RoundedPanel(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    child: Column(
                      children: [
                        _ReminderToggle(
                          icon: Icons.notifications_none_rounded,
                          title: 'Push Notification',
                          subtitle: 'Send notification on time',
                          value: _push,
                          onChanged: (value) =>
                              setState(() => _push = value),
                        ),
                        const Divider(height: 1, color: AppColors.mistPink),
                        _ReminderToggle(
                          icon: Icons.volume_up_outlined,
                          title: 'Play Sound',
                          subtitle: 'Play alert sound',
                          value: _sound,
                          onChanged: (value) =>
                              setState(() => _sound = value),
                        ),
                        const Divider(height: 1, color: AppColors.mistPink),
                        _ReminderToggle(
                          icon: Icons.snooze_rounded,
                          title: 'Snooze Option',
                          subtitle: 'Allow 10 minute snooze if missed',
                          value: _snooze,
                          onChanged: (value) =>
                              setState(() => _snooze = value),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: _PrimaryButton(
                label: _saving ? 'Saving…' : 'Save Reminder',
                onPressed: _saving ? () {} : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MiscarriageMedicineReminderScreen extends StatefulWidget {
  const MiscarriageMedicineReminderScreen({
    super.key,
    required this.medicineId,
    required this.name,
    required this.dosage,
    required this.time,
  });

  final String medicineId;
  final String name;
  final String dosage;
  final String time;

  @override
  State<MiscarriageMedicineReminderScreen> createState() =>
      _MiscarriageMedicineReminderScreenState();
}

class _MiscarriageMedicineReminderScreenState
    extends State<MiscarriageMedicineReminderScreen> {
  bool _busy = false;

  Future<void> _markTaken() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await MiscarriageMedicineStore.setTaken(widget.medicineId, true);
      final list = await MiscarriageMedicineStore.load();
      final taken = await MiscarriageMedicineStore.takenToday();
      final enabled = list.where((m) => m['enabled'] != false).toList();
      final allTaken = enabled.isNotEmpty &&
          enabled.every((m) {
            final id = m['id']?.toString() ?? '';
            return id.isNotEmpty && taken[id] == true;
          });
      await MiscarriageMedicineStore.syncPlanMedsTask(allTaken: allTaken);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.name} marked as taken'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _snooze() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Snoozed — we’ll remind you again with your next alert'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.name;
    final dosage = widget.dosage;
    final time = widget.time;
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 34, 20, 26),
          child: Column(
            children: [
              const Spacer(),
              Image.asset(
                'assets/images/miscarriage_medicine_capsules.png',
                width: 210,
                height: 210,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stack) => Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: .5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.medication_rounded,
                    color: AppColors.magenta,
                    size: 125,
                  ),
                ),
              ),
              const SizedBox(height: 34),
              const Text(
                'Time to Take Your Medicine',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.burgundy,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Don't forget to take your medicine for\na healthier and faster recovery.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.burgundy,
                  fontSize: 13,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 28),
              _RoundedPanel(
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.iconHealth.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(Icons.eco_outlined,
                          color: AppColors.iconHealth, size: 25),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              color: AppColors.textDark,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            dosage,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(
                        color: AppColors.burgundy,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _PrimaryButton(
                label: 'Mark as Taken',
                icon: Icons.check_rounded,
                onPressed: _busy ? () {} : _markTaken,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _snooze,
                icon: const Icon(Icons.access_time_rounded, size: 19),
                label: const Text('Snooze 10 Minutes'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.iconFamily,
                  minimumSize: const Size.fromHeight(52),
                  side: const BorderSide(color: AppColors.mistPink),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    color: AppColors.magenta,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class MiscarriageMedicineDetailScreen extends StatefulWidget {
  const MiscarriageMedicineDetailScreen({
    super.key,
    required this.medicineId,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.time,
  });

  final String medicineId;
  final String name;
  final String dosage;
  final String frequency;
  final String time;

  @override
  State<MiscarriageMedicineDetailScreen> createState() =>
      _MiscarriageMedicineDetailScreenState();
}

class _MiscarriageMedicineDetailScreenState
    extends State<MiscarriageMedicineDetailScreen> {
  bool _paused = false;
  bool _busy = false;
  List<bool> _weekTaken = List<bool>.filled(7, false);

  @override
  void initState() {
    super.initState();
    _hydrate();
  }

  Future<void> _hydrate() async {
    try {
      final list = await MiscarriageMedicineStore.load();
      Map<String, dynamic>? match;
      for (final m in list) {
        if (m['id']?.toString() == widget.medicineId) {
          match = m;
          break;
        }
      }
      final taken = await MiscarriageMedicineStore.takenToday();
      final todayIdx = DateTime.now().weekday - 1; // Mon=0
      final week = List<bool>.filled(7, false);
      if (todayIdx >= 0 && todayIdx < 7) {
        week[todayIdx] = taken[widget.medicineId] == true;
      }
      if (!mounted) return;
      setState(() {
        _paused = match != null && match['enabled'] == false;
        _weekTaken = week;
      });
    } catch (_) {}
  }

  Future<void> _togglePause() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _paused = !_paused;
    });
    try {
      final list = await MiscarriageMedicineStore.load();
      final next = [
        for (final raw in list)
          if (raw['id']?.toString() == widget.medicineId)
            {...raw, 'enabled': !_paused}
          else
            raw,
      ];
      await MiscarriageMedicineStore.saveAll(next);
    } catch (_) {
      if (mounted) setState(() => _paused = !_paused);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete reminder?'),
        content: Text('Remove ${widget.name} from your medicine list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final list = await MiscarriageMedicineStore.load();
    await MiscarriageMedicineStore.saveAll([
      for (final m in list)
        if (m['id']?.toString() != widget.medicineId) m,
    ]);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            _MedicineHeader(
              title: 'Medicine Detail',
              action: IconButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MiscarriageReminderOptionsScreen(
                      medicineId: widget.medicineId,
                      name: widget.name,
                      dosage: widget.dosage,
                      frequency: widget.frequency,
                      time: widget.time,
                    ),
                  ),
                ),
                icon: const Icon(Icons.edit_outlined,
                    color: AppColors.burgundy, size: 21),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                children: [
                  _RoundedPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 47,
                              height: 47,
                              decoration: BoxDecoration(
                                color: AppColors.iconHealth
                                    .withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.eco_outlined,
                                color: AppColors.iconHealth,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.name,
                                    style: const TextStyle(
                                      color: AppColors.textDark,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${widget.dosage} • ${widget.frequency}',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDDF6E7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _paused ? 'Paused' : 'Active',
                                style: const TextStyle(
                                  color: Color(0xFF39A867),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Helps in cell growth, red blood cell formation and supports overall recovery.',
                          style: TextStyle(
                            color: AppColors.burgundy,
                            fontSize: 12.5,
                            height: 1.55,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _SectionLabel('Schedule'),
                  InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => MiscarriageReminderOptionsScreen(
                          medicineId: widget.medicineId,
                          name: widget.name,
                          dosage: widget.dosage,
                          frequency: widget.frequency,
                          time: widget.time,
                        ),
                      ),
                    ),
                    borderRadius: BorderRadius.circular(14),
                    child: _RoundedPanel(
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded,
                              color: AppColors.iconFamily, size: 21),
                          const SizedBox(width: 12),
                          Text(
                            widget.time,
                            style: const TextStyle(
                              color: AppColors.textDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            widget.frequency == 'Once daily'
                                ? 'Every day'
                                : widget.frequency,
                            style: const TextStyle(
                              color: AppColors.burgundy,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Row(
                    children: [
                      Expanded(child: _SectionLabel('Your Progress')),
                      Text(
                        'This Week',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  _RoundedPanel(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 14),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (var i = 0; i < 7; i++)
                              _ProgressDay(
                                day: const [
                                  'Mon',
                                  'Tue',
                                  'Wed',
                                  'Thu',
                                  'Fri',
                                  'Sat',
                                  'Sun'
                                ][i],
                                completed: _weekTaken[i],
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Row(
                          children: [
                            Expanded(
                              child: Text(
                                'View Full History',
                                style: TextStyle(
                                  color: AppColors.textDark,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.iconFamily,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _SectionLabel('Notes'),
                  _RoundedPanel(
                    color: AppColors.blush.withValues(alpha: .55),
                    padding: const EdgeInsets.fromLTRB(14, 15, 14, 38),
                    child: const Text(
                      'Take after breakfast with water.',
                      style: TextStyle(
                        color: AppColors.burgundy,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _togglePause,
                      icon: Icon(_paused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded),
                      label: Text(_paused ? 'Resume' : 'Pause'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        foregroundColor: AppColors.magenta,
                        side: const BorderSide(color: AppColors.magenta),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _delete,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Delete'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: AppColors.magenta,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MedicineHeader extends StatelessWidget {
  const _MedicineHeader({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
            color: AppColors.textDark,
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(width: 44, child: action),
        ],
      ),
    );
  }
}

class _MedicineSummary extends StatelessWidget {
  const _MedicineSummary({
    required this.name,
    required this.subtitle,
  });

  final String name;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _RoundedPanel(
      child: Row(
        children: [
          Container(
            width: 47,
            height: 47,
            decoration: BoxDecoration(
              color: AppColors.iconHealth.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.eco_outlined,
                color: AppColors.iconHealth, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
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

class _ScheduleOption extends StatelessWidget {
  const _ScheduleOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.magenta : AppColors.skipGrey,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppColors.magenta,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundedPanel extends StatelessWidget {
  const _RoundedPanel({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = AppColors.white,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.mistPink.withValues(alpha: .65)),
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textDark,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ReminderToggle extends StatelessWidget {
  const _ReminderToggle({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.iconFamily, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.white,
            activeTrackColor: AppColors.magenta,
          ),
        ],
      ),
    );
  }
}

class _ProgressDay extends StatelessWidget {
  const _ProgressDay({required this.day, required this.completed});

  final String day;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 25,
          height: 25,
          decoration: BoxDecoration(
            color: completed ? const Color(0xFF29B765) : AppColors.white,
            shape: BoxShape.circle,
            border: completed
                ? null
                : Border.all(color: AppColors.iconFamily, width: 1.5),
          ),
          child: completed
              ? const Icon(Icons.check_rounded,
                  color: AppColors.white, size: 17)
              : null,
        ),
        const SizedBox(height: 6),
        Text(
          day,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      backgroundColor: AppColors.magenta,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
    );
    if (icon == null) {
      return FilledButton(
        onPressed: onPressed,
        style: style,
        child: Text(label),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: style,
    );
  }
}
