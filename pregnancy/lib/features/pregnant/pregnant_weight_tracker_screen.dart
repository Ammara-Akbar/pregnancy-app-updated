import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kHero = 'assets/images/weight_tracker_header.png';
const _kScale = 'assets/images/weight_scale_icon.png';

const _months = [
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

double _kgToLb(double kg) => kg / 0.45359237;
double _lbToKg(double lb) => lb * 0.45359237;

String _formatWeight(double kg, String unit) {
  final value = unit == 'lb' ? _kgToLb(kg) : kg;
  return '${value.toStringAsFixed(1)} $unit';
}

DateTime? _dateFromKey(String? key) {
  final parts = key?.split('-') ?? const <String>[];
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

String _formatTime(Map<String, dynamic> log) {
  final hour = (log['hour'] as num?)?.toInt();
  final minute = (log['minute'] as num?)?.toInt();
  if (hour == null || minute == null) return '';
  final h = hour % 12 == 0 ? 12 : hour % 12;
  final m = minute.toString().padLeft(2, '0');
  final period = hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $period';
}

String _dayWord(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return 'Today';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return '${_months[d.month - 1]} ${d.day}';
}

String _shortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

String _longDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String _recordWhen(Map<String, dynamic> log) {
  final date = _dateFromKey(log['date']?.toString());
  if (date == null) return log['date']?.toString() ?? '';
  final time = _formatTime(log);
  final word = _dayWord(date);
  if (word == 'Today' || word == 'Yesterday') {
    return time.isEmpty ? word : '$word, $time';
  }
  final day = '${_months[date.month - 1]} ${date.day}, ${date.year}';
  return time.isEmpty ? day : '$day, $time';
}

String _rangeLabel(DateTime start, DateTime end) {
  if (start.year == end.year && start.month == end.month) {
    return '${_months[start.month - 1]} ${start.day} – ${end.day}, ${end.year}';
  }
  if (start.year == end.year) {
    return '${_shortDate(start)} – ${_shortDate(end)}, ${end.year}';
  }
  return '${_longDate(start)} – ${_longDate(end)}';
}

class PregnantWeightTrackerScreen extends StatefulWidget {
  const PregnantWeightTrackerScreen({super.key, this.journeyId});

  final String? journeyId;

  @override
  State<PregnantWeightTrackerScreen> createState() =>
      _PregnantWeightTrackerScreenState();
}

class _PregnantWeightTrackerScreenState
    extends State<PregnantWeightTrackerScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _logs = [];
  String _unit = 'kg';
  late DateTime _weekEnd;

  String get _journeyId =>
      widget.journeyId ?? UserPreferences.instance.journeyId ?? 'pregnant';

  bool get _isPregnantJourney => _journeyId == 'pregnant';

  DateTime get _weekStart => _weekEnd.subtract(const Duration(days: 6));

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _weekEnd = DateTime(now.year, now.month, now.day);
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final settings = await UserRepository.instance.getWeightSettings(
        journeyId: _journeyId,
      );
      final logs = await UserRepository.instance.getWeightLogs(
        journeyId: _journeyId,
        limit: 180,
      );
      if (!mounted) return;
      setState(() {
        _unit = settings['unit']?.toString() == 'lb' ? 'lb' : 'kg';
        _logs = [
          for (final log in logs)
            if (((log['weightKg'] as num?)?.toDouble() ?? 0) > 0) log,
        ];
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _weekLogs {
    return [
      for (final log in _logs)
        if (_inRange(log, _weekStart, _weekEnd)) log,
    ];
  }

  Map<String, dynamic>? get _latest => _logs.isEmpty ? null : _logs.last;

  Future<void> _openLog({Map<String, dynamic>? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LogWeightScreen(
          journeyId: _journeyId,
          unit: _unit,
          existing: existing,
          latestKg: (_latest?['weightKg'] as num?)?.toDouble(),
        ),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _openDetails(Map<String, dynamic> log) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            WeightDetailsScreen(journeyId: _journeyId, unit: _unit, log: log),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WeightHistoryScreen(
          journeyId: _journeyId,
          unit: _unit,
          initialWeekEnd: _weekEnd,
        ),
      ),
    );
    if (mounted) await _load();
  }

  void _shiftWeek(int days) {
    final next = _weekEnd.add(Duration(days: days));
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);
    if (next.isAfter(todayDay)) return;
    setState(() => _weekEnd = next);
  }

  DoctorReport _doctorReport() {
    return DoctorReport(
      title: 'Weight tracking log',
      clinicalFocus: 'Weight self-monitoring',
      pregnancyWeek: _isPregnantJourney
          ? UserPreferences.instance.currentPregnancyWeek
          : null,
      summary: [
        if (_latest != null)
          DoctorKv(
            'Latest weight',
            _formatWeight((_latest!['weightKg'] as num).toDouble(), _unit),
          ),
        DoctorKv('Logged days', '${_logs.length}'),
      ],
      sections: [
        if (_logs.isEmpty)
          const DoctorSection(
            title: 'Data',
            paragraphs: ['No weight entries were saved.'],
          )
        else
          DoctorSection(
            title: 'Entries',
            tableHeaders: const ['Date', 'Weight', 'Note'],
            tableRows: [
              for (final log in _logs)
                [
                  log['date']?.toString() ?? '—',
                  _formatWeight((log['weightKg'] as num).toDouble(), _unit),
                  (log['note']?.toString().trim().isNotEmpty ?? false)
                      ? log['note'].toString().trim()
                      : '—',
                ],
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest = _latest;
    final weekLogs = _weekLogs;
    final recent = weekLogs.reversed.take(4).toList();
    final body = _loading
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.magenta),
          )
        : RefreshIndicator(
            color: AppColors.magenta,
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                _WeightHeader(
                  title: 'Weight tracker',
                  subtitle:
                      'Record your weight during pregnancy and motherhood for your health records.',
                  onShare: () => DoctorShare.present(
                    context,
                    subject: 'Weight log for my care team',
                    report: _doctorReport(),
                  ),
                ),
                const SizedBox(height: 12),
                _RangeBar(
                  label: _rangeLabel(_weekStart, _weekEnd),
                  onPrev: () => _shiftWeek(-7),
                  onNext: () => _shiftWeek(7),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Latest recorded weight',
                  style: TextStyle(fontWeight: FontWeight.w700, color: _kMuted),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            latest == null
                                ? '— $_unit'
                                : _formatWeight(
                                    (latest['weightKg'] as num).toDouble(),
                                    _unit,
                                  ),
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            latest == null
                                ? 'No weight recorded yet'
                                : 'Last recorded: ${_recordWhen(latest)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _kMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Image.asset(
                      _kScale,
                      width: 78,
                      height: 78,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _ChartCard(logs: weekLogs, unit: _unit),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Recent records',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _kText,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _openHistory,
                      child: const Text(
                        'View history',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                  ],
                ),
                if (recent.isEmpty)
                  const _EmptyCard('No weight records in this week.')
                else
                  for (final log in recent) ...[
                    _WeightRecordTile(
                      log: log,
                      unit: _unit,
                      onTap: () => _openDetails(log),
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 8),
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => _openLog(),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text(
                      'Log weight',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _kBg,
        body: SafeArea(
          child: _isPregnantJourney
              ? PregnantDatesGate(
                  message:
                      'Weight tracking shows your records by week. Add your date to unlock it.',
                  child: body,
                )
              : body,
        ),
      ),
    );
  }
}

bool _inRange(Map<String, dynamic> log, DateTime start, DateTime end) {
  final date = _dateFromKey(log['date']?.toString());
  if (date == null) return false;
  return !date.isBefore(start) && !date.isAfter(end);
}

class LogWeightScreen extends StatefulWidget {
  const LogWeightScreen({
    super.key,
    required this.journeyId,
    this.unit = 'kg',
    this.existing,
    this.latestKg,
  });

  final String journeyId;
  final String unit;
  final Map<String, dynamic>? existing;
  final double? latestKg;

  @override
  State<LogWeightScreen> createState() => _LogWeightScreenState();
}

class _LogWeightScreenState extends State<LogWeightScreen> {
  late DateTime _date;
  late TimeOfDay _time;
  late String _unit;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final parsed = _dateFromKey(existing?['date']?.toString());
    final now = DateTime.now();
    _date = parsed ?? DateTime(now.year, now.month, now.day);
    _time = TimeOfDay(
      hour: (existing?['hour'] as num?)?.toInt() ?? now.hour,
      minute: (existing?['minute'] as num?)?.toInt() ?? now.minute,
    );
    _unit = widget.unit == 'lb' ? 'lb' : 'kg';
    final kg =
        (existing?['weightKg'] as num?)?.toDouble() ?? widget.latestKg ?? 60;
    final shown = _unit == 'lb' ? _kgToLb(kg) : kg;
    _weightCtrl = TextEditingController(text: shown.toStringAsFixed(1));
    _notesCtrl = TextEditingController(
      text: existing?['note']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null || !mounted) return;
    setState(() => _time = picked);
  }

  void _setUnit(String unit) {
    if (unit == _unit) return;
    final current = double.tryParse(
      _weightCtrl.text.trim().replaceAll(',', '.'),
    );
    setState(() {
      if (current != null) {
        final kg = _unit == 'lb' ? _lbToKg(current) : current;
        final shown = unit == 'lb' ? _kgToLb(kg) : kg;
        _weightCtrl.text = shown.toStringAsFixed(1);
      }
      _unit = unit;
    });
  }

  Future<void> _save() async {
    final raw = double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.'));
    if (raw == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter a weight')));
      return;
    }
    final kg = _unit == 'lb' ? _lbToKg(raw) : raw;
    if (kg < 20 || kg > 250) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a weight between 20 and 250 kg')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final oldKey = widget.existing?['date']?.toString();
      final newKey = UserRepository.dailyTaskDateKey(_date);
      await UserRepository.instance.saveWeightLog(
        journeyId: widget.journeyId,
        weightKg: double.parse(kg.toStringAsFixed(1)),
        dateKey: newKey,
        note: _notesCtrl.text.trim(),
        hour: _time.hour,
        minute: _time.minute,
      );
      if (oldKey != null && oldKey.isNotEmpty && oldKey != newKey) {
        await UserRepository.instance.deleteWeightLog(
          journeyId: widget.journeyId,
          dateKey: oldKey,
        );
      }
      try {
        final settings = await UserRepository.instance.getWeightSettings(
          journeyId: widget.journeyId,
        );
        await UserRepository.instance.saveWeightSettings(
          journeyId: widget.journeyId,
          settings: {...settings, 'unit': _unit},
        );
      } catch (_) {}
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_weightError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _WeightHeader(
              title: editing ? 'Edit weight' : 'Log weight',
              subtitle:
                  'Add a weight record to keep your pregnancy and motherhood health records up to date.',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  const Text(
                    'Date',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PickerField(
                    icon: Icons.calendar_today_outlined,
                    label: _longDate(_date),
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Time',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PickerField(
                    icon: Icons.schedule,
                    label: _time.format(context),
                    onTap: _pickTime,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Weight',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _kBorder),
                    ),
                    child: TextField(
                      controller: _weightCtrl,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _UnitChip(
                          label: 'kg',
                          selected: _unit == 'kg',
                          onTap: () => _setUnit('kg'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _UnitChip(
                          label: 'lb',
                          selected: _unit == 'lb',
                          onTap: () => _setUnit('lb'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Notes (optional)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesCtrl,
                    maxLength: 300,
                    maxLines: 4,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText:
                          'Add notes, e.g., how you’re feeling, or any relevant details for your healthcare provider.',
                      filled: true,
                      fillColor: Colors.white,
                      counterText: '${_notesCtrl.text.characters.length}/300',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: _kBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: _kBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.magenta),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _saving ? 'Saving…' : 'Save weight',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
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

class WeightHistoryScreen extends StatefulWidget {
  const WeightHistoryScreen({
    super.key,
    required this.journeyId,
    required this.unit,
    required this.initialWeekEnd,
  });

  final String journeyId;
  final String unit;
  final DateTime initialWeekEnd;

  @override
  State<WeightHistoryScreen> createState() => _WeightHistoryScreenState();
}

class _WeightHistoryScreenState extends State<WeightHistoryScreen> {
  String _range = 'Week';
  bool _loading = true;
  List<Map<String, dynamic>> _logs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final logs = await UserRepository.instance.getWeightLogs(
        journeyId: widget.journeyId,
        limit: 180,
      );
      if (!mounted) return;
      setState(() {
        _logs = [
          for (final log in logs)
            if (((log['weightKg'] as num?)?.toDouble() ?? 0) > 0) log,
        ];
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _visible {
    final end = widget.initialWeekEnd;
    if (_range == 'Week') {
      final start = end.subtract(const Duration(days: 6));
      return [
        for (final log in _logs)
          if (_inRange(log, start, end)) log,
      ];
    }
    if (_range == 'Month') {
      return [
        for (final log in _logs)
          if (_dateFromKey(log['date']?.toString())?.year == end.year &&
              _dateFromKey(log['date']?.toString())?.month == end.month)
            log,
      ];
    }
    return _logs;
  }

  Future<void> _openDetails(Map<String, dynamic> log) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WeightDetailsScreen(
          journeyId: widget.journeyId,
          unit: widget.unit,
          log: log,
        ),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible.reversed.toList();
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const _WeightHeader(
              title: 'Weight history',
              subtitle: 'View your recorded weights over time.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  for (final label in const ['Week', 'Month', 'All']) ...[
                    Expanded(
                      child: _UnitChip(
                        label: label,
                        selected: _range == label,
                        onTap: () => setState(() => _range = label),
                      ),
                    ),
                    if (label != 'All') const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.magenta,
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        _ChartCard(logs: _visible, unit: widget.unit),
                        const SizedBox(height: 18),
                        const Text(
                          'Previous measurements',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (items.isEmpty)
                          const _EmptyCard('No weight records in this range.')
                        else
                          for (final log in items) ...[
                            _WeightRecordTile(
                              log: log,
                              unit: widget.unit,
                              onTap: () => _openDetails(log),
                            ),
                            const SizedBox(height: 10),
                          ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class WeightDetailsScreen extends StatelessWidget {
  const WeightDetailsScreen({
    super.key,
    required this.journeyId,
    required this.unit,
    required this.log,
  });

  final String journeyId;
  final String unit;
  final Map<String, dynamic> log;

  Future<void> _edit(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LogWeightScreen(journeyId: journeyId, unit: unit, existing: log),
      ),
    );
    if (saved == true && context.mounted) Navigator.pop(context, true);
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Delete record?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
        ),
        content: const Text('Remove this weight record from your history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await UserRepository.instance.deleteWeightLog(
        journeyId: journeyId,
        dateKey: log['date']?.toString() ?? '',
      );
      if (context.mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_weightError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final kg = (log['weightKg'] as num?)?.toDouble() ?? 0;
    final date = _dateFromKey(log['date']?.toString());
    final time = _formatTime(log);
    final note = log['note']?.toString().trim() ?? '';
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const _WeightHeader(
              title: 'Weight details',
              subtitle: 'View, edit, or delete this weight record.',
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _kBorder),
              ),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF0F5),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(_kScale, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _formatWeight(kg, unit),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: _kMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        date == null ? '—' : _longDate(date),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _kMuted,
                        ),
                      ),
                      if (time.isNotEmpty) ...[
                        const SizedBox(width: 14),
                        const Icon(Icons.schedule, size: 16, color: _kMuted),
                        const SizedBox(width: 6),
                        Text(
                          time,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _kMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Notes',
              style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                note.isEmpty ? 'No notes added.' : note,
                style: const TextStyle(
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: _kText,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.edit_outlined),
                label: const Text(
                  'Edit record',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => _delete(context),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text(
                  'Delete record',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.magenta,
                  side: const BorderSide(color: _kBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightHeader extends StatelessWidget {
  const _WeightHeader({
    required this.title,
    required this.subtitle,
    this.onShare,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            color: _kText,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: _kMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onShare != null)
            IconButton(
              tooltip: 'Share with doctor',
              onPressed: onShare,
              icon: const Icon(Icons.ios_share_rounded, color: _kText),
            ),
          Image.asset(_kHero, width: 86, height: 78, fit: BoxFit.contain),
        ],
      ),
    );
  }
}

class _RangeBar extends StatelessWidget {
  const _RangeBar({
    required this.label,
    required this.onPrev,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_left_rounded),
            color: _kText,
          ),
          const Icon(
            Icons.calendar_today_outlined,
            size: 16,
            color: AppColors.magenta,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: _kText,
              ),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
            color: _kText,
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.logs, required this.unit});

  final List<Map<String, dynamic>> logs;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weight ($unit)',
            style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 168,
            width: double.infinity,
            child: logs.isEmpty
                ? const Center(
                    child: Text(
                      'No readings in this range',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                  )
                : CustomPaint(
                    painter: _WeightChartPainter(logs: logs, unit: unit),
                  ),
          ),
        ],
      ),
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  const _WeightChartPainter({required this.logs, required this.unit});

  final List<Map<String, dynamic>> logs;
  final String unit;

  @override
  void paint(Canvas canvas, Size size) {
    final values = [
      for (final log in logs)
        unit == 'lb'
            ? _kgToLb((log['weightKg'] as num).toDouble())
            : (log['weightKg'] as num).toDouble(),
    ];
    if (values.isEmpty) return;

    const left = 34.0;
    const bottom = 22.0;
    final chartWidth = size.width - left;
    final chartHeight = size.height - bottom;
    final minW = values.reduce((a, b) => a < b ? a : b);
    final maxW = values.reduce((a, b) => a > b ? a : b);
    final span = (maxW - minW).abs() < 0.4 ? 1.0 : (maxW - minW);
    final padMin = minW - span * 0.25;
    final padMax = maxW + span * 0.25;
    final range = (padMax - padMin).clamp(0.8, 400.0);

    final grid = Paint()
      ..color = _kBorder
      ..strokeWidth = 1;
    final line = Paint()
      ..color = AppColors.magenta
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = AppColors.magenta;

    for (var i = 0; i < 4; i++) {
      final y = chartHeight * i / 3;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      final label = (padMax - range * i / 3).toStringAsFixed(1);
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(fontSize: 9, color: _kMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(0, y - text.height / 2));
    }

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? left + chartWidth / 2
          : left + i * chartWidth / (values.length - 1);
      final normalized = ((values[i] - padMin) / range).clamp(0.0, 1.0);
      final y = chartHeight - normalized * (chartHeight - 10) - 4;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 4, dot);
      final valueText = TextPainter(
        text: TextSpan(
          text: values[i].toStringAsFixed(1),
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: _kText,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      valueText.paint(canvas, Offset(x - valueText.width / 2, y - 16));

      final date = _dateFromKey(logs[i]['date']?.toString());
      if (date != null) {
        final label = TextPainter(
          text: TextSpan(
            text: _shortDate(date),
            style: const TextStyle(fontSize: 9, color: _kMuted),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(canvas, Offset(x - label.width / 2, chartHeight + 4));
      }
    }
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) =>
      oldDelegate.logs != logs || oldDelegate.unit != unit;
}

class _WeightRecordTile extends StatelessWidget {
  const _WeightRecordTile({
    required this.log,
    required this.unit,
    required this.onTap,
  });

  final Map<String, dynamic> log;
  final String unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final kg = (log['weightKg'] as num?)?.toDouble() ?? 0;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.asset(_kScale, fit: BoxFit.contain),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatWeight(kg, unit),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _recordWhen(log),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _kMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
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
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.magenta),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _kText,
                  ),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, color: _kMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnitChip extends StatelessWidget {
  const _UnitChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.magenta : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? AppColors.magenta : _kBorder),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : _kText,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w600, color: _kMuted),
      ),
    );
  }
}

String _weightError(Object error) {
  try {
    return UserRepository.instance.messageFor(error);
  } catch (_) {
    return 'Could not update weight records.';
  }
}
