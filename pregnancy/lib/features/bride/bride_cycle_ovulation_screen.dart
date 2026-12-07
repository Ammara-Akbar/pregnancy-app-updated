import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Cycle calendar with period, fertile window & ovulation markers.
/// Driven by the user's period start date (Firebase + local prefs).
class BrideCycleOvulationScreen extends StatefulWidget {
  const BrideCycleOvulationScreen({
    super.key,
    this.journeyId = 'bride',
  });

  final String journeyId;

  @override
  State<BrideCycleOvulationScreen> createState() =>
      _BrideCycleOvulationScreenState();
}

class _BrideCycleOvulationScreenState extends State<BrideCycleOvulationScreen> {
  static const _bg = Color(0xFFFFF5F7);

  bool _loading = true;
  late DateTime _month;
  late DateTime _selectedDay;
  late DateTime _cycleStart;
  int _cycleLength = 28;
  int _periodLength = 5;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _selectedDay = _today;
    _month = DateTime(_today.year, _today.month);
    final lmp = UserPreferences.instance.lastPeriodDate;
    _cycleStart = lmp != null
        ? DateTime(lmp.year, lmp.month, lmp.day)
        : _today.subtract(const Duration(days: 12));
    UserPreferences.instance.addListener(_onPrefs);
    _load();
  }

  @override
  void dispose() {
    UserPreferences.instance.removeListener(_onPrefs);
    super.dispose();
  }

  void _onPrefs() {
    final lmp = UserPreferences.instance.lastPeriodDate;
    if (lmp == null || !mounted) return;
    final clean = DateTime(lmp.year, lmp.month, lmp.day);
    if (!_sameDay(clean, _cycleStart)) {
      setState(() => _cycleStart = clean);
    }
  }

  DateTime? _parseIso(dynamic raw) {
    if (raw is! String || raw.isEmpty) return null;
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getCycleSettings(
        journeyId: widget.journeyId,
      );
      final start = _parseIso(data['periodStart']) ??
          UserPreferences.instance.lastPeriodDate;
      final cycle = (data['cycleLength'] as num?)?.toInt() ?? 28;
      final period = (data['periodLength'] as num?)?.toInt() ?? 5;

      if (!mounted) return;
      setState(() {
        if (start != null) {
          _cycleStart = DateTime(start.year, start.month, start.day);
          UserPreferences.instance.setCycleStartDate(_cycleStart);
        }
        _cycleLength = cycle.clamp(21, 45);
        _periodLength = period.clamp(2, 10);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// 0-based day within the repeating cycle from period start.
  int _dayInCycle(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    final start = DateTime(_cycleStart.year, _cycleStart.month, _cycleStart.day);
    var diff = d.difference(start).inDays % _cycleLength;
    if (diff < 0) diff += _cycleLength;
    return diff;
  }

  bool _isPeriod(DateTime day) => _dayInCycle(day) < _periodLength;

  bool _isOvulation(DateTime day) =>
      _dayInCycle(day) == (_cycleLength - 14).clamp(0, _cycleLength - 1);

  bool _isFertile(DateTime day) {
    final d = _dayInCycle(day);
    final ov = (_cycleLength - 14).clamp(0, _cycleLength - 1);
    final start = (ov - 5).clamp(0, _cycleLength - 1);
    final end = (ov + 1).clamp(0, _cycleLength - 1);
    if (start <= end) return d >= start && d <= end;
    // Wrap-around edge case (very short cycles) — rare.
    return d >= start || d <= end;
  }

  DateTime get _nextPeriod {
    final today = _today;
    final day = _dayInCycle(today);
    if (day == 0) return today.add(Duration(days: _cycleLength));
    return today.add(Duration(days: _cycleLength - day));
  }

  DateTime get _ovulationDay {
    final ovOffset = (_cycleLength - 14).clamp(0, _cycleLength - 1);
    final day = _dayInCycle(_today);
    var daysUntil = (ovOffset - day) % _cycleLength;
    if (daysUntil < 0) daysUntil += _cycleLength;
    return _today.add(Duration(days: daysUntil));
  }

  bool get _inFertileWindow => _isFertile(_today);

  String get _statusTitle {
    if (_isPeriod(_today)) return 'You are on your Period';
    if (_inFertileWindow) return 'You are in Fertile Window';
    if (_isOvulation(_today)) return 'Ovulation day';
    return 'Outside fertile window';
  }

  String get _statusSubtitle {
    if (_isPeriod(_today)) return 'Rest, hydrate & be kind to yourself';
    if (_inFertileWindow || _isOvulation(_today)) {
      return 'Higher chance of pregnancy — plan gently';
    }
    return 'Low chance of pregnancy today';
  }

  void _changeMonth(int offset) {
    setState(() {
      _month = DateTime(_month.year, _month.month + offset);
    });
  }

  Future<void> _editCycle() async {
    final result = await showModalBottomSheet<_CycleEditResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CycleEditSheet(
        periodStart: _cycleStart,
        cycleLength: _cycleLength,
        periodLength: _periodLength,
      ),
    );
    if (result == null || !mounted) return;

    setState(() {
      _cycleStart = result.periodStart;
      _cycleLength = result.cycleLength;
      _periodLength = result.periodLength;
    });

    try {
      await UserRepository.instance.saveCycleSettings(
        journeyId: widget.journeyId,
        periodStart: result.periodStart,
        cycleLength: result.cycleLength,
        periodLength: result.periodLength,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cycle updated')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  Future<void> _markPeriodStarted(DateTime day) async {
    final clean = DateTime(day.year, day.month, day.day);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark period start?'),
        content: Text(
          'Use ${_months[clean.month - 1]} ${clean.day}, ${clean.year} as your period start date?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Save',
              style: TextStyle(color: AppColors.magenta),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() {
      _cycleStart = clean;
      _selectedDay = clean;
    });

    try {
      await UserRepository.instance.saveCycleSettings(
        journeyId: widget.journeyId,
        periodStart: clean,
        cycleLength: _cycleLength,
        periodLength: _periodLength,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Period start saved')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = _nextPeriod;
    final nextLabel = '${next.day} ${_months[next.month - 1]} ${next.year}';
    final startLabel =
        '${_cycleStart.day} ${_months[_cycleStart.month - 1]} ${_cycleStart.year}';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        titleSpacing: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cycle & Ovulation',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              'Based on your period date',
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
            tooltip: 'Edit cycle',
            onPressed: _loading ? null : _editCycle,
            icon: const Icon(Icons.edit_calendar_outlined),
            color: AppColors.magenta,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : RefreshIndicator(
              color: AppColors.magenta,
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            decoration: BoxDecoration(
              color: AppColors.softPink,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _statusTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.magenta,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _statusSubtitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                              const SizedBox(height: 8),
                              Text(
                                'Period start: $startLabel',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
                Image.asset(
                  'assets/images/bride_cycle_blossom.png',
                  width: 88,
                  height: 88,
                  fit: BoxFit.contain,
                ),
              ],
            ),
          ),
                  const SizedBox(height: 12),
                  Text(
                    'Long-press a day to mark it as period start',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted.withValues(alpha: 0.95),
                    ),
                  ),
                  const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _changeMonth(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                      color: AppColors.textDark,
                    ),
                    Expanded(
                      child: Text(
                        '${_months[_month.month - 1]} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _changeMonth(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                      color: AppColors.textDark,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    for (final d in const [
                      'S',
                      'M',
                      'T',
                      'W',
                      'T',
                      'F',
                      'S',
                    ])
                      Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _CalendarGrid(
                  month: _month,
                  selectedDay: _selectedDay,
                  isPeriod: _isPeriod,
                  isFertile: _isFertile,
                  isOvulation: _isOvulation,
                  onSelect: (day) => setState(() => _selectedDay = day),
                          onLongPress: _markPeriodStarted,
                ),
                const SizedBox(height: 14),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                            _LegendDot(
                              color: AppColors.magenta,
                              label: 'Period',
                            ),
                    SizedBox(width: 16),
                            _LegendDot(
                              color: AppColors.iconHealth,
                              label: 'Fertile',
                            ),
                    SizedBox(width: 16),
                            _LegendDot(
                              color: AppColors.iconMedicine,
                              label: 'Ovulation',
                            ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cycle Summary',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCell(
                        label: 'Next Period',
                        value: nextLabel,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 42,
                      color: AppColors.mistPink,
                    ),
                            Expanded(
                      child: _SummaryCell(
                        label: 'Cycle Length',
                        value: '$_cycleLength Days',
                      ),
                    ),
                  ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _SummaryCell(
                                label: 'Period Length',
                                value: '$_periodLength Days',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 42,
                              color: AppColors.mistPink,
                            ),
                            Expanded(
                              child: _SummaryCell(
                                label: 'Next Ovulation',
                                value:
                                    '${_ovulationDay.day} ${_months[_ovulationDay.month - 1]}',
                              ),
                            ),
                          ],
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

class _CycleEditResult {
  const _CycleEditResult({
    required this.periodStart,
    required this.cycleLength,
    required this.periodLength,
  });

  final DateTime periodStart;
  final int cycleLength;
  final int periodLength;
}

class _CycleEditSheet extends StatefulWidget {
  const _CycleEditSheet({
    required this.periodStart,
    required this.cycleLength,
    required this.periodLength,
  });

  final DateTime periodStart;
  final int cycleLength;
  final int periodLength;

  @override
  State<_CycleEditSheet> createState() => _CycleEditSheetState();
}

class _CycleEditSheetState extends State<_CycleEditSheet> {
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

  late DateTime _periodStart = widget.periodStart;
  late int _cycleLength = widget.cycleLength;
  late int _periodLength = widget.periodLength;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _periodStart,
      firstDate: DateTime.now().subtract(const Duration(days: 400)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _periodStart = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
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
            const Text(
              'Edit your cycle',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Predictions update from your period start date.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Last period start',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Material(
              color: AppColors.softPink,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: AppColors.magenta,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_periodStart.day} ${_months[_periodStart.month - 1]} ${_periodStart.year}',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: AppColors.skipGrey,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _StepperRow(
              label: 'Cycle length',
              valueLabel: '$_cycleLength days',
              onMinus: () {
                if (_cycleLength > 21) {
                  setState(() => _cycleLength--);
                }
              },
              onPlus: () {
                if (_cycleLength < 45) {
                  setState(() => _cycleLength++);
                }
              },
            ),
            const SizedBox(height: 10),
            _StepperRow(
              label: 'Period length',
              valueLabel: '$_periodLength days',
              onMinus: () {
                if (_periodLength > 2) {
                  setState(() => _periodLength--);
                }
              },
              onPlus: () {
                if (_periodLength < 10) {
                  setState(() => _periodLength++);
                }
              },
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    _CycleEditResult(
                      periodStart: _periodStart,
                      cycleLength: _cycleLength,
                      periodLength: _periodLength,
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Save cycle',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.valueLabel,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String valueLabel;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.softPink,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
          IconButton(
            onPressed: onMinus,
            icon: const Icon(Icons.remove_circle_outline),
            color: AppColors.magenta,
          ),
          Text(
            valueLabel,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          IconButton(
            onPressed: onPlus,
            icon: const Icon(Icons.add_circle_outline),
            color: AppColors.magenta,
          ),
        ],
      ),
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.month,
    required this.selectedDay,
    required this.isPeriod,
    required this.isFertile,
    required this.isOvulation,
    required this.onSelect,
    required this.onLongPress,
  });

  final DateTime month;
  final DateTime selectedDay;
  final bool Function(DateTime) isPeriod;
  final bool Function(DateTime) isFertile;
  final bool Function(DateTime) isOvulation;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<DateTime> onLongPress;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final startWeekday = first.weekday % 7; // Sunday = 0

    final cells = <Widget>[];
    for (var i = 0; i < startWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      final selected = date.year == selectedDay.year &&
          date.month == selectedDay.month &&
          date.day == selectedDay.day;
      final period = isPeriod(date);
      final fertile = isFertile(date);
      final ovulation = isOvulation(date);

      Color? dot;
      if (period) {
        dot = AppColors.magenta;
      } else if (ovulation) {
        dot = AppColors.iconMedicine;
      } else if (fertile) {
        dot = AppColors.iconHealth;
      }

      cells.add(
        GestureDetector(
          onTap: () => onSelect(date),
          onLongPress: () => onLongPress(date),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.magenta : Colors.transparent,
                ),
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.white : AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dot ?? Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 2,
      childAspectRatio: 0.78,
      children: cells,
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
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
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
