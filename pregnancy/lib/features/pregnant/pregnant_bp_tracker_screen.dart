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
const _kHero = 'assets/images/bp_tracker_header.png';
const _kDiastolic = Color(0xFFF0A8C0);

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

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

DateTime _takenAtOf(Map<String, dynamic> reading) {
  final ms = (reading['takenAtMs'] as num?)?.toInt();
  if (ms != null && ms > 0) {
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }
  return DateTime.tryParse(reading['takenAt']?.toString() ?? '') ??
      DateTime.now();
}

String _formatTime(DateTime at) {
  final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final m = at.minute.toString().padLeft(2, '0');
  final period = at.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $period';
}

String _longDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String _shortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

String _dayChip(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return 'Today';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return _longDate(day);
}

String _recordWhen(DateTime at) {
  final word = _dayChip(at);
  if (word == 'Today' || word == 'Yesterday') {
    return '$word · ${_formatTime(at)}';
  }
  return '${_longDate(at)} · ${_formatTime(at)}';
}

String _rangeLabel(DateTime start, DateTime end) {
  if (start.year == end.year) {
    return '${_shortDate(start)}, ${start.year} – ${_shortDate(end)}, ${end.year}';
  }
  return '${_longDate(start)} – ${_longDate(end)}';
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool _isHigh(int systolic, int diastolic) => systolic >= 140 || diastolic >= 90;

String _bpError(Object error) {
  try {
    return UserRepository.instance.messageFor(error);
  } catch (_) {
    return 'Could not update blood pressure readings.';
  }
}

class PregnantBpTrackerScreen extends StatefulWidget {
  const PregnantBpTrackerScreen({super.key, this.journeyId});

  final String? journeyId;

  @override
  State<PregnantBpTrackerScreen> createState() =>
      _PregnantBpTrackerScreenState();
}

class _PregnantBpTrackerScreenState extends State<PregnantBpTrackerScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _readings = [];
  late DateTime _day;

  String get _journeyId =>
      widget.journeyId ?? UserPreferences.instance.journeyId ?? 'pregnant';

  bool get _isPregnant => _journeyId == 'pregnant';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final readings = await UserRepository.instance.getBpReadings(
        journeyId: _journeyId,
        limit: 180,
      );
      if (!mounted) return;
      setState(() {
        _readings = readings;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Map<String, dynamic>? get _latestForDay {
    for (final reading in _readings) {
      if (_sameDay(_takenAtOf(reading), _day)) return reading;
    }
    return null;
  }

  List<Map<String, dynamic>> get _last7Days {
    final end = DateTime(_day.year, _day.month, _day.day);
    final start = end.subtract(const Duration(days: 6));
    final byDay = <String, Map<String, dynamic>>{};
    for (final reading in _readings.reversed) {
      final at = _takenAtOf(reading);
      final day = DateTime(at.year, at.month, at.day);
      if (day.isBefore(start) || day.isAfter(end)) continue;
      byDay[UserRepository.dailyTaskDateKey(day)] = reading;
    }
    final keys = byDay.keys.toList()..sort();
    return [for (final key in keys) byDay[key]!];
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _openLog({Map<String, dynamic>? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LogBloodPressureScreen(
          journeyId: _journeyId,
          existing: existing,
          initialDay: _day,
        ),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _openDetails(Map<String, dynamic> reading) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BpReadingDetailsScreen(
          journeyId: _journeyId,
          reading: reading,
          pregnant: _isPregnant,
        ),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BpHistoryScreen(
          journeyId: _journeyId,
          initialEnd: _day,
          pregnant: _isPregnant,
        ),
      ),
    );
    if (mounted) await _load();
  }

  DoctorReport _doctorReport() {
    final latest = _readings.isEmpty ? null : _readings.first;
    return DoctorReport(
      title: 'Home blood pressure log',
      clinicalFocus: 'Home BP self-monitoring',
      pregnancyWeek: _isPregnant
          ? UserPreferences.instance.currentPregnancyWeek
          : null,
      summary: [
        DoctorKv('Total readings', '${_readings.length}'),
        if (latest != null)
          DoctorKv(
            'Latest reading',
            '${latest['systolic']}/${latest['diastolic']} mmHg',
          ),
      ],
      sections: [
        if (_readings.isEmpty)
          const DoctorSection(
            title: 'Data',
            paragraphs: ['No blood pressure readings were saved.'],
          )
        else
          DoctorSection(
            title: 'Readings',
            tableHeaders: const ['When', 'BP', 'Pulse', 'Note'],
            tableRows: [
              for (final reading in _readings.take(40))
                [
                  _recordWhen(_takenAtOf(reading)),
                  '${reading['systolic']}/${reading['diastolic']}',
                  ((reading['pulse'] as num?)?.toInt() ?? 0) > 0
                      ? '${reading['pulse']}'
                      : '—',
                  (reading['note']?.toString().trim().isNotEmpty ?? false)
                      ? reading['note'].toString().trim()
                      : '—',
                ],
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest = _latestForDay;
    final recent = _readings.take(4).toList();
    final pulse = (latest?['pulse'] as num?)?.toInt() ?? 0;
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
                _BpHeader(
                  title: 'Blood pressure',
                  subtitle:
                      'Track your blood pressure during pregnancy and after birth.',
                  onShare: () => DoctorShare.present(
                    context,
                    subject: 'Blood pressure log for my care team',
                    report: _doctorReport(),
                  ),
                ),
                const SizedBox(height: 12),
                _DateChip(label: _dayChip(_day), onTap: _pickDay),
                const SizedBox(height: 16),
                const Text(
                  'Latest reading',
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
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: latest == null
                                      ? '—/—'
                                      : '${latest['systolic']}/${latest['diastolic']}',
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    color: _kText,
                                    height: 1,
                                  ),
                                ),
                                const TextSpan(
                                  text: ' mmHg',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: _kText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (pulse > 0)
                            Row(
                              children: [
                                const Icon(
                                  Icons.favorite_border_rounded,
                                  size: 16,
                                  color: AppColors.magenta,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Pulse $pulse bpm',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _kText,
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 4),
                          Text(
                            latest == null
                                ? 'No reading for this day'
                                : 'Last recorded · ${_formatTime(_takenAtOf(latest))}',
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
                      _kHero,
                      width: 92,
                      height: 78,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _BpChartCard(
                  title: 'Last 7 days',
                  readings: _last7Days,
                  weekdayLabels: true,
                ),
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
                  const _EmptyCard('No blood pressure readings yet.')
                else
                  for (final reading in recent) ...[
                    _BpRecordTile(
                      reading: reading,
                      onTap: () => _openDetails(reading),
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
                      'Log reading',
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
          child: _isPregnant
              ? PregnantDatesGate(
                  message:
                      'Blood pressure tracking keeps your readings by day. Add your date to unlock it.',
                  child: body,
                )
              : body,
        ),
      ),
    );
  }
}

class LogBloodPressureScreen extends StatefulWidget {
  const LogBloodPressureScreen({
    super.key,
    required this.journeyId,
    this.existing,
    this.initialDay,
  });

  final String journeyId;
  final Map<String, dynamic>? existing;
  final DateTime? initialDay;

  @override
  State<LogBloodPressureScreen> createState() => _LogBloodPressureScreenState();
}

class _LogBloodPressureScreenState extends State<LogBloodPressureScreen> {
  late DateTime _date;
  late TimeOfDay _time;
  late final TextEditingController _sysCtrl;
  late final TextEditingController _diaCtrl;
  late final TextEditingController _pulseCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final taken = existing == null ? null : _takenAtOf(existing);
    final now = DateTime.now();
    final day = taken ?? widget.initialDay ?? now;
    _date = DateTime(day.year, day.month, day.day);
    _time = TimeOfDay(
      hour: taken?.hour ?? now.hour,
      minute: taken?.minute ?? now.minute,
    );
    _sysCtrl = TextEditingController(
      text: existing == null ? '' : '${existing['systolic']}',
    );
    _diaCtrl = TextEditingController(
      text: existing == null ? '' : '${existing['diastolic']}',
    );
    final pulse = (existing?['pulse'] as num?)?.toInt() ?? 0;
    _pulseCtrl = TextEditingController(text: pulse > 0 ? '$pulse' : '');
    _notesCtrl = TextEditingController(
      text: existing?['note']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _sysCtrl.dispose();
    _diaCtrl.dispose();
    _pulseCtrl.dispose();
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

  Future<void> _save() async {
    final systolic = int.tryParse(_sysCtrl.text.trim());
    final diastolic = int.tryParse(_diaCtrl.text.trim());
    final pulseText = _pulseCtrl.text.trim();
    final pulse = pulseText.isEmpty ? 0 : int.tryParse(pulseText);
    if (systolic == null || diastolic == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter systolic and diastolic readings')),
      );
      return;
    }
    if (systolic < 70 || systolic > 220 || diastolic < 40 || diastolic > 140) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check the blood pressure numbers')),
      );
      return;
    }
    if (diastolic >= systolic) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Diastolic should be lower than systolic'),
        ),
      );
      return;
    }
    if (pulse == null || (pulse != 0 && (pulse < 30 || pulse > 220))) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Check the pulse number')));
      return;
    }

    final takenAt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    setState(() => _saving = true);
    try {
      await UserRepository.instance.saveBpReading(
        journeyId: widget.journeyId,
        systolic: systolic,
        diastolic: diastolic,
        pulse: pulse,
        note: _notesCtrl.text.trim(),
        takenAt: takenAt,
        readingId: widget.existing?['id']?.toString(),
      );
      if (!mounted) return;
      if (_isHigh(systolic, diastolic)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Reading saved. Contact your care team if you have concerns.',
            ),
          ),
        );
      }
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_bpError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final dateLabel = _sameDay(_date, DateTime.now())
        ? 'Today, ${_shortDate(_date)}, ${_date.year}'
        : _longDate(_date);
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _BpHeader(title: editing ? 'Edit reading' : 'Log blood pressure'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  const _FieldLabel('Date'),
                  _PickerField(
                    icon: Icons.calendar_today_outlined,
                    label: dateLabel,
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 14),
                  const _FieldLabel('Time'),
                  _PickerField(
                    icon: Icons.schedule,
                    label: _time.format(context),
                    onTap: _pickTime,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _NumberField(
                          label: 'Systolic (mmHg)',
                          controller: _sysCtrl,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _NumberField(
                          label: 'Diastolic (mmHg)',
                          controller: _diaCtrl,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _FieldLabel('Pulse (bpm)  Optional'),
                  _NumberField(controller: _pulseCtrl, hint: '72'),
                  const SizedBox(height: 14),
                  const _FieldLabel('Notes  Optional'),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 4,
                    maxLength: 300,
                    decoration: _inputDecoration(
                      'Add a note (e.g., how you were feeling, activity, or anything else you want to remember)',
                    ),
                  ),
                  const SizedBox(height: 8),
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
                        _saving ? 'Saving…' : 'Save reading',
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

class BpHistoryScreen extends StatefulWidget {
  const BpHistoryScreen({
    super.key,
    required this.journeyId,
    required this.initialEnd,
    required this.pregnant,
  });

  final String journeyId;
  final DateTime initialEnd;
  final bool pregnant;

  @override
  State<BpHistoryScreen> createState() => _BpHistoryScreenState();
}

class _BpHistoryScreenState extends State<BpHistoryScreen> {
  late DateTime _end = widget.initialEnd;
  late DateTime _start = widget.initialEnd.subtract(const Duration(days: 6));
  bool _loading = true;
  List<Map<String, dynamic>> _readings = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final readings = await UserRepository.instance.getBpReadings(
        journeyId: widget.journeyId,
        limit: 180,
      );
      if (!mounted) return;
      setState(() {
        _readings = readings;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _visible {
    return [
      for (final reading in _readings)
        if (!_takenAtOf(reading).isBefore(_start) &&
            !_takenAtOf(
              reading,
            ).isAfter(DateTime(_end.year, _end.month, _end.day, 23, 59, 59)))
          reading,
    ];
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _start, end: _end),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = DateTime(
        picked.start.year,
        picked.start.month,
        picked.start.day,
      );
      _end = DateTime(picked.end.year, picked.end.month, picked.end.day);
    });
  }

  Future<void> _openDetails(Map<String, dynamic> reading) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BpReadingDetailsScreen(
          journeyId: widget.journeyId,
          reading: reading,
          pregnant: widget.pregnant,
        ),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    final chart = items.reversed.toList();
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const _BpHeader(title: 'Blood pressure history'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: _DateChip(
                label: _rangeLabel(_start, _end),
                onTap: _pickRange,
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
                        _BpChartCard(title: 'mmHg', readings: chart),
                        const SizedBox(height: 18),
                        const Text(
                          'Readings',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (items.isEmpty)
                          const _EmptyCard('No readings in this range.')
                        else
                          for (final reading in items) ...[
                            _BpRecordTile(
                              reading: reading,
                              onTap: () => _openDetails(reading),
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

class BpReadingDetailsScreen extends StatelessWidget {
  const BpReadingDetailsScreen({
    super.key,
    required this.journeyId,
    required this.reading,
    required this.pregnant,
  });

  final String journeyId;
  final Map<String, dynamic> reading;
  final bool pregnant;

  Future<void> _edit(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LogBloodPressureScreen(journeyId: journeyId, existing: reading),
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
          'Delete reading?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
        ),
        content: const Text('Remove this blood pressure reading.'),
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
      await UserRepository.instance.deleteBpReading(
        journeyId: journeyId,
        readingId: reading['id']?.toString() ?? '',
      );
      if (context.mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_bpError(error))));
    }
  }

  Future<void> _contactCareTeam(BuildContext context) {
    final at = _takenAtOf(reading);
    final pulse = (reading['pulse'] as num?)?.toInt() ?? 0;
    return DoctorShare.present(
      context,
      subject: 'Blood pressure reading for my care team',
      report: DoctorReport(
        title: 'Blood pressure reading',
        clinicalFocus: 'Home BP self-monitoring',
        pregnancyWeek: pregnant
            ? UserPreferences.instance.currentPregnancyWeek
            : null,
        summary: [
          DoctorKv(
            'Reading',
            '${reading['systolic']}/${reading['diastolic']} mmHg',
          ),
          if (pulse > 0) DoctorKv('Pulse', '$pulse bpm'),
          DoctorKv('Taken', _recordWhen(at)),
        ],
        sections: [
          if ((reading['note']?.toString().trim() ?? '').isNotEmpty)
            DoctorSection(
              title: 'Notes',
              paragraphs: [reading['note'].toString().trim()],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final at = _takenAtOf(reading);
    final pulse = (reading['pulse'] as num?)?.toInt() ?? 0;
    final note = reading['note']?.toString().trim() ?? '';
    final systolic = (reading['systolic'] as num?)?.toInt() ?? 0;
    final diastolic = (reading['diastolic'] as num?)?.toInt() ?? 0;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const _BpHeader(title: 'Reading details'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _kBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$systolic/$diastolic mmHg',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        if (pulse > 0) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.favorite_border_rounded,
                                size: 16,
                                color: AppColors.magenta,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Pulse $pulse bpm',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _kText,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 15,
                              color: _kMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _longDate(at),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _kMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule,
                              size: 15,
                              color: _kMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatTime(at),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _kMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Image.asset(
                    _kHero,
                    width: 92,
                    height: 84,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notes',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    note.isEmpty ? 'No notes added.' : note,
                    style: const TextStyle(
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: _kMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (_isHigh(systolic, diastolic)) ...[
              const SizedBox(height: 12),
              Text(
                pregnant
                    ? 'This reading is high for pregnancy. Contact your maternity team, sooner with headache, vision changes, or swelling.'
                    : 'This reading is high. Contact your doctor or midwife.',
                style: const TextStyle(
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: AppColors.burgundy,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.edit_outlined),
                label: const Text(
                  'Edit reading',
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
                  'Delete reading',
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
            const SizedBox(height: 16),
            InkWell(
              onTap: () => _contactCareTeam(context),
              child: const Row(
                children: [
                  Icon(Icons.forum_outlined, size: 18, color: _kMuted),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Contact your care team if you have any concerns.',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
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

class _BpHeader extends StatelessWidget {
  const _BpHeader({required this.title, this.subtitle, this.onShare});

  final String title;
  final String? subtitle;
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
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                  ],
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
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.label, required this.onTap});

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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppColors.magenta,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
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

class _BpChartCard extends StatelessWidget {
  const _BpChartCard({
    required this.title,
    required this.readings,
    this.weekdayLabels = false,
  });

  final String title;
  final List<Map<String, dynamic>> readings;
  final bool weekdayLabels;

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
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
              ),
              const _LegendDot(color: AppColors.magenta, label: 'Systolic'),
              const SizedBox(width: 10),
              const _LegendDot(color: _kDiastolic, label: 'Diastolic'),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 168,
            width: double.infinity,
            child: readings.isEmpty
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
                    painter: _BpChartPainter(
                      readings: readings,
                      weekdayLabels: weekdayLabels,
                    ),
                  ),
          ),
        ],
      ),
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
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _kMuted,
          ),
        ),
      ],
    );
  }
}

class _BpChartPainter extends CustomPainter {
  const _BpChartPainter({required this.readings, required this.weekdayLabels});

  final List<Map<String, dynamic>> readings;
  final bool weekdayLabels;

  @override
  void paint(Canvas canvas, Size size) {
    if (readings.isEmpty) return;
    const left = 28.0;
    const bottom = 22.0;
    final chartWidth = size.width - left;
    final chartHeight = size.height - bottom;
    const minY = 60.0;
    const maxY = 140.0;

    final grid = Paint()
      ..color = _kBorder
      ..strokeWidth = 1;
    for (var value = 60; value <= 140; value += 20) {
      final y = chartHeight - ((value - minY) / (maxY - minY)) * chartHeight;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      final text = TextPainter(
        text: TextSpan(
          text: '$value',
          style: const TextStyle(fontSize: 9, color: _kMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(0, y - text.height / 2));
    }

    void drawSeries(int Function(Map<String, dynamic>) valueOf, Color color) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final dot = Paint()..color = color;
      final path = Path();
      for (var i = 0; i < readings.length; i++) {
        final x = readings.length == 1
            ? left + chartWidth / 2
            : left + i * chartWidth / (readings.length - 1);
        final value = valueOf(readings[i]).clamp(60, 140);
        final y = chartHeight - ((value - minY) / (maxY - minY)) * chartHeight;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
        canvas.drawCircle(Offset(x, y), 3.5, dot);
      }
      canvas.drawPath(path, paint);
    }

    drawSeries((r) => (r['systolic'] as num).toInt(), AppColors.magenta);
    drawSeries((r) => (r['diastolic'] as num).toInt(), _kDiastolic);

    for (var i = 0; i < readings.length; i++) {
      final at = _takenAtOf(readings[i]);
      final label = weekdayLabels
          ? (_sameDay(at, DateTime.now()) ? 'Today' : _weekdays[at.weekday - 1])
          : _shortDate(at);
      final x = readings.length == 1
          ? left + chartWidth / 2
          : left + i * chartWidth / (readings.length - 1);
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(fontSize: 9, color: _kMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(x - text.width / 2, chartHeight + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _BpChartPainter oldDelegate) =>
      oldDelegate.readings != readings ||
      oldDelegate.weekdayLabels != weekdayLabels;
}

class _BpRecordTile extends StatelessWidget {
  const _BpRecordTile({required this.reading, required this.onTap});

  final Map<String, dynamic> reading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF0F5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite_border_rounded,
                  color: AppColors.magenta,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${reading['systolic']}/${reading['diastolic']} mmHg',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _recordWhen(_takenAtOf(reading)),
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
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

class _NumberField extends StatelessWidget {
  const _NumberField({required this.controller, this.label, this.hint});

  final TextEditingController controller;
  final String? label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      textAlign: label == null ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        fontSize: label == null ? 18 : 28,
        fontWeight: FontWeight.w800,
        color: _kText,
      ),
      decoration: _inputDecoration(hint ?? ''),
    );
    if (label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_FieldLabel(label!), field],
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

InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint.isEmpty ? null : hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _kBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _kBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.magenta),
    ),
  );
}
