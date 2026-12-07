import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class SleepLogResult {
  const SleepLogResult({
    required this.nightDate,
    required this.bedtime,
    required this.wakeTime,
    required this.napped,
    required this.qualityIndex,
    required this.feelIndex,
    required this.awakenings,
    required this.beforeBed,
    required this.caffeine,
    required this.notes,
  });

  /// Calendar day this log belongs to (usually wake-up morning).
  final DateTime nightDate;
  final TimeOfDay bedtime;
  final TimeOfDay wakeTime;
  final bool napped;
  final int qualityIndex; // 0–4
  final int feelIndex; // 0–4
  final int awakenings;
  final Set<String> beforeBed;
  final bool caffeine;
  final String notes;

  Duration get duration {
    final wake = DateTime(
      nightDate.year,
      nightDate.month,
      nightDate.day,
      wakeTime.hour,
      wakeTime.minute,
    );
    var bed = DateTime(
      nightDate.year,
      nightDate.month,
      nightDate.day,
      bedtime.hour,
      bedtime.minute,
    );
    if (!wake.isAfter(bed)) {
      bed = bed.subtract(const Duration(days: 1));
    }
    return wake.difference(bed);
  }

  String get durationLabel {
    final h = duration.inHours;
    final m = duration.inMinutes.remainder(60);
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  double get durationHours => duration.inMinutes / 60.0;

  int get score {
    final hours = durationHours;
    var score = 55;
    if (hours >= 7 && hours <= 9) {
      score = 78 + ((hours - 7) * 5).round();
    } else if (hours >= 6 && hours < 7) {
      score = 65 + ((hours - 6) * 10).round();
    } else if (hours > 9 && hours <= 10) {
      score = 80;
    }
    score += (qualityIndex - 2) * 4;
    score += (feelIndex - 2) * 3;
    score -= awakenings * 2;
    if (caffeine) score -= 3;
    if (beforeBed.contains('Used Phone')) score -= 2;
    if (beforeBed.contains('Meditated') || beforeBed.contains('Read Book')) {
      score += 2;
    }
    if (beforeBed.contains('Body pillow') ||
        beforeBed.contains('Left-side sleep')) {
      score += 2;
    }
    if (beforeBed.contains('Heartburn')) score -= 2;
    if (beforeBed.contains('Bathroom trips')) score -= 1;
    return score.clamp(40, 98);
  }

  String get qualityLabel {
    const labels = ['Very Poor', 'Poor', 'Average', 'Good', 'Excellent'];
    return labels[qualityIndex.clamp(0, 4)];
  }

  String get statusLabel {
    if (score >= 85) return 'Excellent Sleep';
    if (score >= 70) return 'Good Sleep';
    if (score >= 55) return 'Fair Sleep';
    return 'Restless Night';
  }

  Map<String, dynamic> toFirestoreMap(String dateKey) {
    return {
      'date': dateKey,
      'bedHour': bedtime.hour,
      'bedMinute': bedtime.minute,
      'wakeHour': wakeTime.hour,
      'wakeMinute': wakeTime.minute,
      'durationMinutes': duration.inMinutes,
      'napped': napped,
      'qualityIndex': qualityIndex,
      'feelIndex': feelIndex,
      'awakenings': awakenings,
      'beforeBed': beforeBed.toList(),
      'caffeine': caffeine,
      'notes': notes,
      'score': score,
      'statusLabel': statusLabel,
    };
  }
}

/// 3-step wizard: Duration → Quality → Habits.
class BrideLogSleepDataScreen extends StatefulWidget {
  const BrideLogSleepDataScreen({
    super.key,
    this.initialDate,
    this.initialLog,
    this.forPregnancy = false,
  });

  final bool forPregnancy;

  final DateTime? initialDate;
  final Map<String, dynamic>? initialLog;

  @override
  State<BrideLogSleepDataScreen> createState() =>
      _BrideLogSleepDataScreenState();
}

class _BrideLogSleepDataScreenState extends State<BrideLogSleepDataScreen> {
  static const _bg = Color(0xFFFFF5F7);

  int _step = 0;
  late DateTime _nightDate;

  TimeOfDay _from = const TimeOfDay(hour: 22, minute: 30);
  TimeOfDay _to = const TimeOfDay(hour: 6, minute: 0);
  bool _napped = false;

  int _qualityIndex = 3; // Good
  int _feelIndex = 3; // Fresh
  int _awakenings = 1;

  final Set<String> _beforeBed = {};
  bool _caffeine = false;
  final _notesCtrl = TextEditingController();

  List<String> get _habits {
    const base = [
      'Used Phone',
      'Read Book',
      'Meditated',
      'Watched TV',
      'Listen to Music',
      'Other',
    ];
    if (!widget.forPregnancy) return base;
    return [
      ...base,
      'Heartburn',
      'Bathroom trips',
      'Body pillow',
      'Left-side sleep',
    ];
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _nightDate = widget.initialDate ??
        DateTime(now.year, now.month, now.day);
    final log = widget.initialLog;
    if (log != null) {
      _from = TimeOfDay(
        hour: (log['bedHour'] as num?)?.toInt() ?? 22,
        minute: (log['bedMinute'] as num?)?.toInt() ?? 30,
      );
      _to = TimeOfDay(
        hour: (log['wakeHour'] as num?)?.toInt() ?? 6,
        minute: (log['wakeMinute'] as num?)?.toInt() ?? 0,
      );
      _napped = log['napped'] == true;
      _qualityIndex = (log['qualityIndex'] as num?)?.toInt() ?? 3;
      _feelIndex = (log['feelIndex'] as num?)?.toInt() ?? 3;
      _awakenings = (log['awakenings'] as num?)?.toInt() ?? 0;
      _caffeine = log['caffeine'] == true;
      final before = log['beforeBed'];
      if (before is List) {
        _beforeBed.addAll(before.map((e) => e.toString()));
      }
      _notesCtrl.text = log['notes']?.toString() ?? '';
    } else {
      _beforeBed.add('Used Phone');
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Duration get _duration {
    final wake = DateTime(
      _nightDate.year,
      _nightDate.month,
      _nightDate.day,
      _to.hour,
      _to.minute,
    );
    var bed = DateTime(
      _nightDate.year,
      _nightDate.month,
      _nightDate.day,
      _from.hour,
      _from.minute,
    );
    if (!wake.isAfter(bed)) {
      bed = bed.subtract(const Duration(days: 1));
    }
    return wake.difference(bed);
  }

  String get _durationLabel {
    final h = _duration.inHours;
    final m = _duration.inMinutes.remainder(60);
    return '$h h ${m.toString().padLeft(2, '0')} m';
  }

  String _fmt(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  String _fmtDate(DateTime d) {
    const months = [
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
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nightDate,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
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
      setState(() {
        _nightDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _pickTime({required bool from}) async {
    final initial = from ? _from : _to;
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
        if (from) {
          _from = picked;
        } else {
          _to = picked;
        }
      });
    }
  }

  void _next() {
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    Navigator.pop(
      context,
      SleepLogResult(
        nightDate: _nightDate,
        bedtime: _from,
        wakeTime: _to,
        napped: _napped,
        qualityIndex: _qualityIndex,
        feelIndex: _feelIndex,
        awakenings: _awakenings,
        beforeBed: Set<String>.from(_beforeBed),
        caffeine: _caffeine,
        notes: _notesCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'Log Sleep',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month_outlined),
            color: AppColors.magenta,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
            child: _StepHeader(step: _step),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Material(
              color: AppColors.softPink,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_rounded,
                        color: AppColors.magenta,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Wake morning · ${_fmtDate(_nightDate)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.edit_calendar_outlined,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              children: [
                if (_step == 0) _buildDuration(),
                if (_step == 1) _buildQuality(),
                if (_step == 2) _buildHabits(),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    _step < 2 ? 'Next' : 'Save Sleep Data',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDuration() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Title('What time did you sleep?'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _TimeBox(
                label: 'From',
                value: _fmt(_from),
                onTap: () => _pickTime(from: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _TimeBox(
                label: 'To',
                value: _fmt(_to),
                onTap: () => _pickTime(from: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const _Title('Total Sleep'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _durationLabel,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const Icon(
                Icons.nightlight_round,
                color: AppColors.magenta,
                size: 28,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const _Title('Did you nap today?'),
        const SizedBox(height: 10),
        _YesNoRow(
          value: _napped,
          onChanged: (v) => setState(() => _napped = v),
        ),
      ],
    );
  }

  Widget _buildQuality() {
    const qualities = [
      'Very Poor',
      'Poor',
      'Average',
      'Good',
      'Excellent',
    ];
    const feels = [
      ('😫', 'Very Tired'),
      ('🙁', 'Tired'),
      ('😐', 'Okay'),
      ('😊', 'Fresh'),
      ('🤩', 'Very Fresh'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Title('Sleep Quality'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < qualities.length; i++)
              _SelectChip(
                label: qualities[i],
                leading: Icon(
                  Icons.star_rounded,
                  size: 16,
                  color: _qualityIndex == i
                      ? AppColors.white
                      : AppColors.magenta,
                ),
                selected: _qualityIndex == i,
                filled: true,
                onTap: () => setState(() => _qualityIndex = i),
              ),
          ],
        ),
        const SizedBox(height: 22),
        const _Title('How did you feel when you woke up?'),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < feels.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _EmojiCard(
                  emoji: feels[i].$1,
                  label: feels[i].$2,
                  selected: _feelIndex == i,
                  onTap: () => setState(() => _feelIndex = i),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 22),
        const _Title('Night Awakenings'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              _CircleBtn(
                icon: Icons.remove,
                onTap: () {
                  if (_awakenings > 0) setState(() => _awakenings--);
                },
              ),
              Expanded(
                child: Text(
                  '$_awakenings time${_awakenings == 1 ? '' : 's'}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              _CircleBtn(
                icon: Icons.add,
                filled: true,
                onTap: () {
                  if (_awakenings < 10) setState(() => _awakenings++);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHabits() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Title('Before Bed'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final h in _habits)
              _SelectChip(
                label: h,
                selected: _beforeBed.contains(h),
                onTap: () {
                  setState(() {
                    if (_beforeBed.contains(h)) {
                      _beforeBed.remove(h);
                    } else {
                      _beforeBed.add(h);
                    }
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 22),
        const _Title('Caffeine Intake'),
        const SizedBox(height: 10),
        _YesNoRow(
          value: _caffeine,
          onChanged: (v) => setState(() => _caffeine = v),
        ),
        const SizedBox(height: 22),
        const _Title('Notes (Optional)'),
        const SizedBox(height: 10),
        TextField(
          controller: _notesCtrl,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Any notes about your sleep?',
            hintStyle: const TextStyle(color: AppColors.skipGrey),
            filled: true,
            fillColor: AppColors.white,
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.mistPink),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.mistPink),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  const BorderSide(color: AppColors.magenta, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Duration', 'Quality', 'Habits'];
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 18),
                color: i <= step ? AppColors.magenta : AppColors.mistPink,
              ),
            ),
          Column(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= step ? AppColors.magenta : Colors.transparent,
                  border: Border.all(
                    color: i <= step ? AppColors.magenta : AppColors.skipGrey,
                    width: 2,
                  ),
                ),
                child: i < step
                    ? const Icon(Icons.check, size: 18, color: AppColors.white)
                    : Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: i == step
                              ? AppColors.white
                              : AppColors.skipGrey,
                        ),
                      ),
              ),
              const SizedBox(height: 6),
              Text(
                labels[i],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: i <= step ? AppColors.magenta : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: AppColors.textDark,
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  const _TimeBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: AppColors.magenta,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _YesNoRow extends StatelessWidget {
  const _YesNoRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget button(String label, bool selected, VoidCallback onTap) {
      return Expanded(
        child: Material(
          color: selected ? AppColors.softPink : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? AppColors.magenta : AppColors.mistPink,
                  width: selected ? 1.8 : 1,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.magenta : AppColors.textDark,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        button('No', !value, () => onChanged(false)),
        const SizedBox(width: 10),
        button('Yes', value, () => onChanged(true)),
      ],
    );
  }
}

class _SelectChip extends StatelessWidget {
  const _SelectChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    this.filled = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (filled ? AppColors.magenta : AppColors.softPink)
        : AppColors.white;
    final fg = selected
        ? (filled ? AppColors.white : AppColors.magenta)
        : AppColors.textDark;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.mistPink,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 4)],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmojiCard extends StatelessWidget {
  const _EmojiCard({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.magenta : AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.mistPink,
            ),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.white : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  const _CircleBtn({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? AppColors.magenta : AppColors.softPink,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            size: 18,
            color: filled ? AppColors.white : AppColors.magenta,
          ),
        ),
      ),
    );
  }
}
