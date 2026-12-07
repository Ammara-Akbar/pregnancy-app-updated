import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class SleepLogResult {
  const SleepLogResult({
    required this.nightOf,
    required this.bedtime,
    required this.wakeTime,
    required this.quality,
  });

  final DateTime nightOf;
  final TimeOfDay bedtime;
  final TimeOfDay wakeTime;
  final int quality; // 1–5

  Duration get duration {
    final bed = DateTime(
      nightOf.year,
      nightOf.month,
      nightOf.day,
      bedtime.hour,
      bedtime.minute,
    );
    var wake = DateTime(
      nightOf.year,
      nightOf.month,
      nightOf.day,
      wakeTime.hour,
      wakeTime.minute,
    );
    if (!wake.isAfter(bed)) {
      wake = wake.add(const Duration(days: 1));
    }
    return wake.difference(bed);
  }

  String get durationLabel {
    final h = duration.inHours;
    final m = duration.inMinutes.remainder(60);
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  int get sleepScore {
    final hours = duration.inMinutes / 60.0;
    var score = 55;
    if (hours >= 7 && hours <= 9) {
      score = 78 + ((hours - 7) * 6).round();
    } else if (hours >= 6 && hours < 7) {
      score = 65 + ((hours - 6) * 10).round();
    } else if (hours > 9 && hours <= 10) {
      score = 80;
    } else {
      score = 58;
    }
    score += (quality - 3) * 4;
    return score.clamp(40, 98);
  }

  String get qualityLabel {
    if (quality >= 5) return 'Excellent Sleep';
    if (quality >= 4) return 'Good Sleep';
    if (quality >= 3) return 'Fair Sleep';
    if (quality >= 2) return 'Light Sleep';
    return 'Restless Night';
  }
}

/// Bottom sheet: guide + log bedtime/wake for bridal sleep tracking.
Future<SleepLogResult?> showLogSleepSheet(BuildContext context) {
  return showModalBottomSheet<SleepLogResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _LogSleepSheet(),
  );
}

class _LogSleepSheet extends StatefulWidget {
  const _LogSleepSheet();

  @override
  State<_LogSleepSheet> createState() => _LogSleepSheetState();
}

class _LogSleepSheetState extends State<_LogSleepSheet> {
  late DateTime _nightOf;
  late TimeOfDay _bedtime;
  late TimeOfDay _wakeTime;
  int _quality = 4;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _nightOf = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 1));
    _bedtime = const TimeOfDay(hour: 23, minute: 0);
    _wakeTime = const TimeOfDay(hour: 6, minute: 30);
  }

  String _fmtTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nightOf,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: AppColors.white,
              surface: AppColors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _nightOf = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _pickTime({required bool bedtime}) async {
    final initial = bedtime ? _bedtime : _wakeTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: AppColors.white,
              surface: AppColors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (bedtime) {
          _bedtime = picked;
        } else {
          _wakeTime = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = SleepLogResult(
      nightOf: _nightOf,
      bedtime: _bedtime,
      wakeTime: _wakeTime,
      quality: _quality,
    );
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: SingleChildScrollView(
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
              const SizedBox(height: 16),
              const Text(
                'Log your sleep',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Just tell us when you slept and how you feel. We’ll turn it into a simple score.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.softPink,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.mistPink),
                ),
                child: const Column(
                  children: [
                    _HowStep(
                      step: '1',
                      text: 'Choose which night you’re logging',
                    ),
                    SizedBox(height: 8),
                    _HowStep(
                      step: '2',
                      text: 'Set bedtime and wake-up time',
                    ),
                    SizedBox(height: 8),
                    _HowStep(
                      step: '3',
                      text: 'Rate how rested you feel (1–5)',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Night of',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              _SelectTile(
                icon: Icons.calendar_today_outlined,
                label:
                    '${_nightOf.day} ${_months[_nightOf.month - 1]} ${_nightOf.year}',
                onTap: _pickDate,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bedtime',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _SelectTile(
                          icon: Icons.bedtime_outlined,
                          label: _fmtTime(_bedtime),
                          onTap: () => _pickTime(bedtime: true),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Wake time',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _SelectTile(
                          icon: Icons.wb_sunny_outlined,
                          label: _fmtTime(_wakeTime),
                          onTap: () => _pickTime(bedtime: false),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'How rested do you feel?',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: List.generate(5, (i) {
                  final q = i + 1;
                  final selected = _quality == q;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i < 4 ? 6 : 0),
                      child: GestureDetector(
                        onTap: () => setState(() => _quality = q),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.magenta
                                : AppColors.softPink,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? AppColors.magenta
                                  : AppColors.mistPink,
                            ),
                          ),
                          child: Text(
                            '$q',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? AppColors.white
                                  : AppColors.textDark,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 6),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tired',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                  Text(
                    'Energized',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.blush,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timelapse_rounded, color: AppColors.magenta),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Preview: ${preview.durationLabel} · Score ${preview.sleepScore}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(
                      context,
                      SleepLogResult(
                        nightOf: _nightOf,
                        bedtime: _bedtime,
                        wakeTime: _wakeTime,
                        quality: _quality,
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Save sleep log',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HowStep extends StatelessWidget {
  const _HowStep({required this.step, required this.text});

  final String step;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.magenta,
            shape: BoxShape.circle,
          ),
          child: Text(
            step,
            style: const TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectTile extends StatelessWidget {
  const _SelectTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.softPink,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.magenta),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const Icon(
                Icons.edit_outlined,
                size: 16,
                color: AppColors.skipGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
