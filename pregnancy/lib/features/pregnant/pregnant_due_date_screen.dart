import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';

abstract final class _DuePeach {
  static const bgTop = Color(0xFFFFE8DC);
  static const bgMid = Color(0xFFFFD2C2);
  static const cream = Color(0xFFFFF9F5);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const white = Colors.white;
  static const border = Color(0xFFFFD2C2);
  static const teal = Color(0xFF2F8F8A);
}

enum _CalcMethod { lmp, ultrasound, knownDue }

class PregnantDueDateScreen extends StatefulWidget {
  const PregnantDueDateScreen({
    super.key,
    this.journeyId = 'pregnant',
  });

  final String journeyId;

  @override
  State<PregnantDueDateScreen> createState() => _PregnantDueDateScreenState();
}

class _PregnantDueDateScreenState extends State<PregnantDueDateScreen> {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday',
  ];

  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;

  _CalcMethod _method = _CalcMethod.lmp;
  late DateTime _lmpDate;
  late DateTime _ultrasoundDate;
  late DateTime _knownDueDate;
  int _gaWeeksAtScan = 12;
  int _gaDaysAtScan = 0;
  int _cycleLength = 28;

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  /// Estimated LMP / pregnancy start used for gestational age.
  DateTime get _pregnancyStart {
    switch (_method) {
      case _CalcMethod.lmp:
        return _dateOnly(_lmpDate);
      case _CalcMethod.ultrasound:
        final gaDays = (_gaWeeksAtScan * 7) + _gaDaysAtScan;
        return _dateOnly(_ultrasoundDate).subtract(Duration(days: gaDays));
      case _CalcMethod.knownDue:
        return _dateOnly(_knownDueDate).subtract(const Duration(days: 280));
    }
  }

  DateTime get _dueDate {
    switch (_method) {
      case _CalcMethod.lmp:
        // Naegele adjusted for cycle length.
        final offset = 280 + (_cycleLength - 28);
        return _dateOnly(_lmpDate).add(Duration(days: offset));
      case _CalcMethod.ultrasound:
        final gaDays = (_gaWeeksAtScan * 7) + _gaDaysAtScan;
        return _dateOnly(_ultrasoundDate)
            .add(Duration(days: 280 - gaDays));
      case _CalcMethod.knownDue:
        return _dateOnly(_knownDueDate);
    }
  }

  int get _gestationalDays =>
      _today.difference(_pregnancyStart).inDays.clamp(0, 300);

  int get _weeks => _gestationalDays ~/ 7;
  int get _days => _gestationalDays % 7;

  int get _daysRemaining => _dueDate.difference(_today).inDays;

  double get _progress => (_gestationalDays / 280).clamp(0.0, 1.0);

  int get _trimester {
    if (_weeks < 14) return 1;
    if (_weeks < 28) return 2;
    return 3;
  }

  DateTime get _conceptionEstimate =>
      _pregnancyStart.add(const Duration(days: 14));

  @override
  void initState() {
    super.initState();
    final prefs = UserPreferences.instance;
    _lmpDate = prefs.lastPeriodDate ??
        prefs.dueDate.subtract(const Duration(days: 280));
    _knownDueDate = prefs.dueDate;
    _ultrasoundDate = _today.subtract(const Duration(days: 21));
    _load();
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _load() async {
    try {
      final prefs = UserPreferences.instance;
      await UserRepository.instance.hydrateLocalFromJourney(widget.journeyId);
      final journey =
          await UserRepository.instance.getJourney(widget.journeyId);
      final personalize = journey?['personalize'];
      Map<String, dynamic>? p;
      if (personalize is Map) {
        p = Map<String, dynamic>.from(personalize);
      }

      final methodRaw = p?['dueDateMethod']?.toString();
      final method = switch (methodRaw) {
        'ultrasound' => _CalcMethod.ultrasound,
        'knownDue' => _CalcMethod.knownDue,
        _ => _CalcMethod.lmp,
      };

      final cycle = ((p?['cycleLengthDays'] as num?)?.toInt() ?? 28)
          .clamp(21, 45);
      final gaW =
          ((p?['ultrasoundGaWeeks'] as num?)?.toInt() ?? 12).clamp(4, 40);
      final gaD =
          ((p?['ultrasoundGaDays'] as num?)?.toInt() ?? 0).clamp(0, 6);

      DateTime? usDate;
      final usRaw = p?['ultrasoundDate'];
      if (usRaw is Timestamp) {
        usDate = usRaw.toDate();
      } else if (usRaw is String) {
        usDate = DateTime.tryParse(usRaw);
      }

      if (!mounted) return;
      setState(() {
        _method = method;
        _cycleLength = cycle;
        _gaWeeksAtScan = gaW;
        _gaDaysAtScan = gaD;
        if (usDate != null) _ultrasoundDate = _dateOnly(usDate);
        _lmpDate = prefs.lastPeriodDate ??
            prefs.dueDate.subtract(const Duration(days: 280));
        _knownDueDate = prefs.dueDate;
        _loading = false;
        _dirty = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _pickDate({
    required DateTime initial,
    required DateTime first,
    required DateTime last,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first)
          ? first
          : (initial.isAfter(last) ? last : initial),
      firstDate: first,
      lastDate: last,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _DuePeach.coral,
              onPrimary: _DuePeach.white,
              surface: _DuePeach.cream,
              onSurface: _DuePeach.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      onPicked(_dateOnly(picked));
      _dirty = true;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    final due = _dueDate;
    final start = _pregnancyStart;
    final weeks = _weeks.clamp(1, 42);

    final prefs = UserPreferences.instance;
    prefs.setDueDate(due);
    prefs.setLastPeriodDate(start);

    try {
      final methodKey = switch (_method) {
        _CalcMethod.lmp => 'lmp',
        _CalcMethod.ultrasound => 'ultrasound',
        _CalcMethod.knownDue => 'knownDue',
      };

      await UserRepository.instance.saveJourneyDates(
        journeyId: widget.journeyId,
        lastPeriodDate: start,
        dueDate: due,
        weeksPregnant: weeks,
      );
      await UserRepository.instance.savePersonalize(
        journeyId: widget.journeyId,
        weeksPregnant: weeks,
        personalize: {
          'weeksPregnant': weeks,
          'dueDate': Timestamp.fromDate(due),
          'lastPeriodDate': Timestamp.fromDate(start),
          'dueDateMethod': methodKey,
          'cycleLengthDays': _cycleLength,
          'ultrasoundDate': Timestamp.fromDate(_dateOnly(_ultrasoundDate)),
          'ultrasoundGaWeeks': _gaWeeksAtScan,
          'ultrasoundGaDays': _gaDaysAtScan,
          'dueDateUpdatedAt': FieldValue.serverTimestamp(),
        },
      );

      // Sync local week from gestational calculation after save.
      UserPreferences.instance.setDueDate(due);
      UserPreferences.instance.setLastPeriodDate(start);

      if (!mounted) return;
      setState(() {
        _saving = false;
        _dirty = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Due date saved · Week $weeks · ${_format(due)}',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _DuePeach.ink,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  String _format(DateTime date) =>
      '${_months[date.month - 1]} ${date.day}, ${date.year}';

  String _trimesterLabel(int t) => switch (t) {
        1 => '1st trimester',
        2 => '2nd trimester',
        _ => '3rd trimester',
      };

  List<({String title, String subtitle, DateTime date, bool done})>
      get _milestones {
    final start = _pregnancyStart;
    final items = [
      (
        title: 'End of 1st trimester',
        subtitle: 'Week 13',
        date: start.add(const Duration(days: 13 * 7)),
      ),
      (
        title: 'Anatomy scan window',
        subtitle: 'Around weeks 18–22',
        date: start.add(const Duration(days: 20 * 7)),
      ),
      (
        title: '3rd trimester begins',
        subtitle: 'Week 28',
        date: start.add(const Duration(days: 28 * 7)),
      ),
      (
        title: 'Full term',
        subtitle: 'Week 37',
        date: start.add(const Duration(days: 37 * 7)),
      ),
      (
        title: 'Estimated due date',
        subtitle: _weekdays[_dueDate.weekday - 1],
        date: _dueDate,
      ),
    ];
    return [
      for (final m in items)
        (
          title: m.title,
          subtitle: m.subtitle,
          date: m.date,
          done: !_today.isBefore(m.date),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _daysRemaining;
    final remainingLabel = remaining >= 0
        ? '$remaining day${remaining == 1 ? '' : 's'} to go'
        : '${-remaining} day${remaining == -1 ? '' : 's'} past due';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _DuePeach.bgTop,
        appBar: AppBar(
          backgroundColor: _DuePeach.bgTop,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          foregroundColor: _DuePeach.ink,
          centerTitle: true,
          title: const Text(
            'Due Date Calculator',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_DuePeach.bgTop, _DuePeach.cream, _DuePeach.cream],
              stops: [0, 0.2, 1],
            ),
          ),
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: _DuePeach.magenta),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
                        physics: const BouncingScrollPhysics(),
                        children: [
                          const Text(
                            'Estimate your due date, then save it to your pregnancy profile.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              color: _DuePeach.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _SegmentedTabs(
                            tabs: const ['LMP', 'Ultrasound', 'Known date'],
                            selected: _method.index,
                            onChanged: (i) {
                              setState(() {
                                _method = _CalcMethod.values[i];
                                _dirty = true;
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          if (_method == _CalcMethod.lmp) ...[
                            _DateFieldCard(
                              title: 'Last menstrual period',
                              fieldLabel: 'First day of LMP',
                              value: _format(_lmpDate),
                              onTap: () => _pickDate(
                                initial: _lmpDate,
                                first: _today.subtract(
                                  const Duration(days: 310),
                                ),
                                last: _today,
                                onPicked: (d) => _lmpDate = d,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _StepperCard(
                              title: 'Average cycle length',
                              subtitle:
                                  'Adjusts the due date if your cycle isn’t 28 days',
                              valueLabel: '$_cycleLength days',
                              onMinus: _cycleLength > 21
                                  ? () => setState(() {
                                        _cycleLength--;
                                        _dirty = true;
                                      })
                                  : null,
                              onPlus: _cycleLength < 45
                                  ? () => setState(() {
                                        _cycleLength++;
                                        _dirty = true;
                                      })
                                  : null,
                            ),
                          ] else if (_method == _CalcMethod.ultrasound) ...[
                            _DateFieldCard(
                              title: 'Ultrasound date',
                              fieldLabel: 'Scan date',
                              value: _format(_ultrasoundDate),
                              onTap: () => _pickDate(
                                initial: _ultrasoundDate,
                                first: _today.subtract(
                                  const Duration(days: 300),
                                ),
                                last: _today,
                                onPicked: (d) => _ultrasoundDate = d,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _StepperCard(
                              title: 'Gestational age at scan',
                              subtitle: 'From your ultrasound report',
                              valueLabel:
                                  '$_gaWeeksAtScan w ${_gaDaysAtScan} d',
                              onMinus: () {
                                setState(() {
                                  if (_gaDaysAtScan > 0) {
                                    _gaDaysAtScan--;
                                  } else if (_gaWeeksAtScan > 4) {
                                    _gaWeeksAtScan--;
                                    _gaDaysAtScan = 6;
                                  }
                                  _dirty = true;
                                });
                              },
                              onPlus: () {
                                setState(() {
                                  if (_gaDaysAtScan < 6) {
                                    _gaDaysAtScan++;
                                  } else if (_gaWeeksAtScan < 40) {
                                    _gaWeeksAtScan++;
                                    _gaDaysAtScan = 0;
                                  }
                                  _dirty = true;
                                });
                              },
                            ),
                          ] else ...[
                            _DateFieldCard(
                              title: 'Your known due date',
                              fieldLabel: 'Due date from clinician',
                              value: _format(_knownDueDate),
                              onTap: () => _pickDate(
                                initial: _knownDueDate,
                                first: _today.subtract(
                                  const Duration(days: 30),
                                ),
                                last: _today.add(const Duration(days: 300)),
                                onPicked: (d) => _knownDueDate = d,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _ResultHero(
                            dueDateLabel: _format(_dueDate),
                            weekday: _weekdays[_dueDate.weekday - 1],
                            weeks: _weeks,
                            days: _days,
                            remainingLabel: remainingLabel,
                            trimesterLabel: _trimesterLabel(_trimester),
                            progress: _progress,
                            conceptionLabel: _format(_conceptionEstimate),
                          ),
                          const SizedBox(height: 14),
                          _InfoTips(method: _method),
                          const SizedBox(height: 16),
                          const Text(
                            'Upcoming milestones',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _DuePeach.ink,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final m in _milestones) ...[
                            _MilestoneTile(
                              title: m.title,
                              subtitle: m.subtitle,
                              dateLabel: _format(m.date),
                              done: m.done,
                            ),
                            const SizedBox(height: 8),
                          ],
                          const SizedBox(height: 8),
                          const Text(
                            'Estimates only — your clinician’s dating (especially early ultrasound) may be more accurate.',
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.35,
                              color: _DuePeach.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                        child: SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: FilledButton.icon(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: _DuePeach.coral,
                              foregroundColor: _DuePeach.white,
                              disabledBackgroundColor:
                                  _DuePeach.coral.withValues(alpha: 0.4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: _DuePeach.white,
                                    ),
                                  )
                                : Icon(
                                    _dirty
                                        ? Icons.save_rounded
                                        : Icons.check_circle_outline_rounded,
                                  ),
                            label: Text(
                              _saving
                                  ? 'Saving…'
                                  : _dirty
                                      ? 'Save to my pregnancy'
                                      : 'Saved · update anytime',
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
        ),
      ),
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
        color: _DuePeach.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _DuePeach.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected == i
                        ? _DuePeach.bgTop
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tabs[i],
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected == i
                          ? _DuePeach.coral
                          : _DuePeach.muted,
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

class _DateFieldCard extends StatelessWidget {
  const _DateFieldCard({
    required this.title,
    required this.fieldLabel,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String fieldLabel;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _DuePeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _DuePeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: _DuePeach.ink,
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _DuePeach.bgTop,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _DuePeach.border.withValues(alpha: 0.8),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fieldLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _DuePeach.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          value,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _DuePeach.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.calendar_month_outlined,
                    color: _DuePeach.coral,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperCard extends StatelessWidget {
  const _StepperCard({
    required this.title,
    required this.subtitle,
    required this.valueLabel,
    this.onMinus,
    this.onPlus,
  });

  final String title;
  final String subtitle;
  final String valueLabel;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _DuePeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _DuePeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: _DuePeach.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: _DuePeach.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _RoundBtn(icon: Icons.remove_rounded, onTap: onMinus),
              Expanded(
                child: Text(
                  valueLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _DuePeach.ink,
                  ),
                ),
              ),
              _RoundBtn(icon: Icons.add_rounded, onTap: onPlus),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: onTap == null
          ? _DuePeach.bgTop.withValues(alpha: 0.5)
          : _DuePeach.bgTop,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            color: onTap == null ? _DuePeach.muted : _DuePeach.coral,
          ),
        ),
      ),
    );
  }
}

class _ResultHero extends StatelessWidget {
  const _ResultHero({
    required this.dueDateLabel,
    required this.weekday,
    required this.weeks,
    required this.days,
    required this.remainingLabel,
    required this.trimesterLabel,
    required this.progress,
    required this.conceptionLabel,
  });

  final String dueDateLabel;
  final String weekday;
  final int weeks;
  final int days;
  final String remainingLabel;
  final String trimesterLabel;
  final double progress;
  final String conceptionLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD2C2), Color(0xFFFFE8DC)],
        ),
        border: Border.all(color: _DuePeach.border),
      ),
      child: Column(
        children: [
          const Text(
            'Your estimated due date',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _DuePeach.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            dueDateLabel,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: _DuePeach.ink,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            weekday,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: _DuePeach.magenta,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: _DuePeach.white.withValues(alpha: 0.65),
              color: _DuePeach.coral,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(progress * 100).round()}% of the way · $trimesterLabel',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _DuePeach.muted,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: _DuePeach.white.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'You are',
                    value: '$weeks w $days d',
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: _DuePeach.border,
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Remaining',
                    value: remainingLabel,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.favorite_outline_rounded,
                size: 16,
                color: _DuePeach.magenta,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Estimated conception ~ $conceptionLabel',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _DuePeach.ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _DuePeach.muted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: _DuePeach.ink,
          ),
        ),
      ],
    );
  }
}

class _InfoTips extends StatelessWidget {
  const _InfoTips({required this.method});

  final _CalcMethod method;

  @override
  Widget build(BuildContext context) {
    final tip = switch (method) {
      _CalcMethod.lmp =>
        'LMP dating assumes ovulation around day 14 of your cycle. Longer or shorter cycles shift the due date.',
      _CalcMethod.ultrasound =>
        'Early ultrasounds (before ~14 weeks) are often the most accurate for dating when available.',
      _CalcMethod.knownDue =>
        'Use the due date your clinician gave you so home, tools, and week content stay aligned.',
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _DuePeach.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DuePeach.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_outline_rounded,
            color: _DuePeach.coral,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tip,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: _DuePeach.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneTile extends StatelessWidget {
  const _MilestoneTile({
    required this.title,
    required this.subtitle,
    required this.dateLabel,
    required this.done,
  });

  final String title;
  final String subtitle;
  final String dateLabel;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: _DuePeach.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _DuePeach.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? _DuePeach.teal.withValues(alpha: 0.15)
                  : _DuePeach.bgTop,
            ),
            child: Icon(
              done ? Icons.check_rounded : Icons.flag_outlined,
              size: 18,
              color: done ? _DuePeach.teal : _DuePeach.coral,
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
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _DuePeach.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: _DuePeach.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Text(
            dateLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: done ? _DuePeach.teal : _DuePeach.magenta,
            ),
          ),
        ],
      ),
    );
  }
}
