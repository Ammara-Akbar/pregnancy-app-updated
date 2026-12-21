import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

const _kBg = Color(0xFFFFF6F8);
const _kBorder = Color(0xFFF0D5DE);
const _kSelected = Color(0xFFF3E8F8);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kPurple = Color(0xFF8B6BB5);
const _kMoon = 'assets/images/sleep_moon_crop.jpg';
const _kCard = Color(0xFFFEF2F4);
const _kSun = 'assets/images/sleep_icon_sun.png';
const _kMoonIcon = 'assets/images/sleep_icon_moon.png';
const _kCalendar = 'assets/images/sleep_icon_calendar.png';
const _kClock = 'assets/images/sleep_icon_clock.png';
const _kNotes = 'assets/images/sleep_icon_notes.png';
const _kEdit = 'assets/images/sleep_icon_edit.png';
const _kDelete = 'assets/images/sleep_icon_delete.png';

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

String _formatTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  final period = d.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $period';
}

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return 'Today';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return '${_months[d.month - 1]} ${d.day}';
}

String _fmtDuration(int minutes) {
  final safe = minutes < 0 ? 0 : minutes;
  final h = safe ~/ 60;
  final m = safe % 60;
  if (h <= 0) return '${m}m';
  if (m == 0) return '${h}h';
  return '${h}h ${m}m';
}

String _timerFace(int totalSec) {
  final h = (totalSec ~/ 3600).toString().padLeft(2, '0');
  final m = ((totalSec % 3600) ~/ 60).toString().padLeft(2, '0');
  final s = (totalSec % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

String _iconFor(String type) => type == 'night' ? _kMoonIcon : _kSun;

String _historyTitle(String type) => type == 'night' ? 'Night sleep' : 'Nap';

String _detailsTitle(String type) =>
    type == 'night' ? 'Night sleep' : 'Daytime nap';

String _defaultType([DateTime? at]) {
  final hour = (at ?? DateTime.now()).hour;
  return (hour >= 19 || hour < 7) ? 'night' : 'day';
}

DateTime _combine(DateTime day, TimeOfDay time) {
  return DateTime(day.year, day.month, day.day, time.hour, time.minute);
}

int _durationMin(DateTime start, DateTime end) {
  final mins = end.difference(start).inMinutes;
  if (mins <= 0) return 1;
  return mins.clamp(1, 720);
}

Map<String, dynamic> _sleepEntry({
  required String id,
  required DateTime start,
  required DateTime end,
  required String type,
  required String note,
}) {
  return <String, dynamic>{
    'id': id,
    'createdAtMs': end.millisecondsSinceEpoch,
    'dateKey': UserRepository.dailyTaskDateKey(start),
    'type': type,
    'durationMin': _durationMin(start, end),
    'startMs': start.millisecondsSinceEpoch,
    'endMs': end.millisecondsSinceEpoch,
    'note': note.trim(),
  };
}

/// Baby Sleep Tracker — day summary, live session, log, details, Firebase.
class NewMotherBabySleepTrackerScreen extends StatefulWidget {
  const NewMotherBabySleepTrackerScreen({super.key, this.babyName = 'Baby'});

  final String babyName;

  @override
  State<NewMotherBabySleepTrackerScreen> createState() =>
      _NewMotherBabySleepTrackerScreenState();
}

class _NewMotherBabySleepTrackerScreenState
    extends State<NewMotherBabySleepTrackerScreen> {
  static const _journeyId = 'new_mother';
  static const _babyDailyTool = 'baby_daily';

  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _entries = [];
  Map<String, dynamic>? _active;
  late DateTime _day;

  String get _dayKey => UserRepository.dailyTaskDateKey(_day);

  bool get _isToday {
    final now = DateTime.now();
    return _day.year == now.year &&
        _day.month == now.month &&
        _day.day == now.day;
  }

  List<Map<String, dynamic>> get _dayEntries {
    final list = [
      for (final e in _entries)
        if (e['dateKey']?.toString() == _dayKey) e,
    ];
    list.sort((a, b) {
      final aMs = (a['startMs'] as num?)?.toInt() ?? 0;
      final bMs = (b['startMs'] as num?)?.toInt() ?? 0;
      return bMs.compareTo(aMs);
    });
    return list;
  }

  int _sumType(String type) {
    var total = 0;
    for (final e in _dayEntries) {
      if ((e['type']?.toString() ?? 'day') != type) continue;
      total += (e['durationMin'] as num?)?.toInt() ?? 0;
    }
    return total;
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getBabySleepLogs(
        journeyId: _journeyId,
      );
      final list = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final active = data['active'];
      if (!mounted) return;
      setState(() {
        _entries = list;
        _active = active is Map ? Map<String, dynamic>.from(active) : null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _syncBabyDailyHours() async {
    try {
      final todayKey = UserRepository.dailyTaskDateKey();
      final todayMin = _entries
          .where((e) => e['dateKey']?.toString() == todayKey)
          .fold<int>(
            0,
            (s, e) => s + ((e['durationMin'] as num?)?.toInt() ?? 0),
          );
      final hours = (todayMin / 60).round().clamp(0, 24);
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
      );
      Map<String, dynamic>? existing;
      for (final item in items) {
        if (item['id']?.toString() == todayKey) {
          existing = Map<String, dynamic>.from(item);
          break;
        }
      }
      final today =
          existing ??
          <String, dynamic>{
            'id': todayKey,
            'title': 'Baby care $todayKey',
            'note': 'Daily baby care stats',
            'done': false,
            'dateMs': DateTime.now().millisecondsSinceEpoch,
            'feedCount': 0,
            'diaperCount': 0,
            'sleepHours': 0,
            'tummyMin': 0,
          };
      today['sleepHours'] = hours;
      today['updatedAtMs'] = DateTime.now().millisecondsSinceEpoch;
      final next = <Map<String, dynamic>>[
        today,
        ...items.where((e) => e['id']?.toString() != todayKey),
      ];
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
        items: next.take(14).toList(),
      );
    } catch (_) {}
  }

  void _shiftDay(int delta) {
    final next = _day.add(Duration(days: delta));
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);
    if (next.isAfter(todayDay)) return;
    setState(() => _day = DateTime(next.year, next.month, next.day));
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _startSleep() async {
    if (_active != null) {
      await _openInProgress();
      return;
    }
    setState(() => _saving = true);
    try {
      final active = <String, dynamic>{
        'startMs': DateTime.now().millisecondsSinceEpoch,
        'type': _defaultType(),
        'note': '',
      };
      await UserRepository.instance.setBabySleepActive(
        journeyId: _journeyId,
        active: active,
      );
      if (!mounted) return;
      setState(() {
        _active = active;
        _saving = false;
      });
      await _openInProgress();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openInProgress() async {
    final active = _active;
    if (active == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => SleepInProgressScreen(active: active)),
    );
    if (!mounted) return;
    await _load();
    await _syncBabyDailyHours();
  }

  Future<void> _logPastSleep() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => LogSleepScreen(initialDay: _day)),
    );
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await UserRepository.instance.addBabySleepLog(
        journeyId: _journeyId,
        entry: result,
      );
      await _load();
      await _syncBabyDailyHours();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sleep saved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openDetails(Map<String, dynamic> entry) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => SleepDetailsScreen(entry: entry)),
    );
    if (!mounted) return;
    await _load();
    await _syncBabyDailyHours();
  }

  @override
  Widget build(BuildContext context) {
    final history = _dayEntries;
    final dayMin = _sumType('day');
    final nightMin = _sumType('night');
    final totalMin = dayMin + nightMin;

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  _TopBar(title: 'Sleep Tracker', saving: _saving),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        children: [
                          _DateNav(
                            label: _dayLabel(_day),
                            onPrev: () => _shiftDay(-1),
                            onNext: _isToday ? null : () => _shiftDay(1),
                            onPick: _pickDay,
                          ),
                          const SizedBox(height: 16),
                          _SummaryCard(
                            totalMin: totalMin,
                            sessions: history.length,
                            dayMin: dayMin,
                            nightMin: nightMin,
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Sleep history',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (history.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: _kBorder),
                              ),
                              child: Text(
                                _isToday
                                    ? 'No sleep logged yet today.'
                                    : 'No sleep logged for this day.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: _kMuted,
                                ),
                              ),
                            )
                          else
                            for (final entry in history) ...[
                              _HistoryCard(
                                entry: entry,
                                onTap: () => _openDetails(entry),
                              ),
                              const SizedBox(height: 10),
                            ],
                        ],
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: FilledButton(
                              onPressed: _saving ? null : _startSleep,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.magenta,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  ColorFiltered(
                                    colorFilter: const ColorFilter.mode(
                                      Colors.white,
                                      BlendMode.srcIn,
                                    ),
                                    child: Image.asset(
                                      _kMoonIcon,
                                      width: 18,
                                      height: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _active == null
                                        ? 'Start sleep'
                                        : 'Sleep in progress',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _saving ? null : _logPastSleep,
                            child: const Text(
                              'Log past sleep',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class SleepInProgressScreen extends StatefulWidget {
  const SleepInProgressScreen({super.key, required this.active});

  final Map<String, dynamic> active;

  @override
  State<SleepInProgressScreen> createState() => _SleepInProgressScreenState();
}

class _SleepInProgressScreenState extends State<SleepInProgressScreen> {
  static const _journeyId = 'new_mother';

  late DateTime _start;
  late String _type;
  late final TextEditingController _notesCtrl;
  Timer? _timer;
  int _elapsedSec = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final startMs =
        (widget.active['startMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    _start = DateTime.fromMillisecondsSinceEpoch(startMs);
    _type = widget.active['type']?.toString() == 'night' ? 'night' : 'day';
    _notesCtrl = TextEditingController(
      text: (widget.active['note'] ?? '').toString(),
    );
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    setState(() {
      _elapsedSec = DateTime.now().difference(_start).inSeconds.clamp(0, 86400);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _persistActive() async {
    await UserRepository.instance.setBabySleepActive(
      journeyId: _journeyId,
      active: {
        'startMs': _start.millisecondsSinceEpoch,
        'type': _type,
        'note': _notesCtrl.text.trim(),
      },
    );
  }

  Future<void> _setType(String type) async {
    setState(() => _type = type);
    try {
      await _persistActive();
    } catch (_) {}
  }

  Future<void> _endSleep() async {
    setState(() => _saving = true);
    try {
      final end = DateTime.now();
      final entry = _sleepEntry(
        id: 'baby_sleep_${end.millisecondsSinceEpoch}',
        start: _start,
        end: end.isAfter(_start) ? end : _start.add(const Duration(minutes: 1)),
        type: _type,
        note: _notesCtrl.text,
      );
      await UserRepository.instance.addBabySleepLog(
        journeyId: _journeyId,
        entry: entry,
      );
      await UserRepository.instance.clearBabySleepActive(journeyId: _journeyId);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _persistActive();
        }
      },
      child: Scaffold(
        backgroundColor: _kCard,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(title: 'Sleep in progress', saving: _saving),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  children: [
                    Center(
                      child: Image.asset(
                        _kMoon,
                        width: 240,
                        height: 200,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Baby is sleeping',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _timerFace(_elapsedSec),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Started at ${_formatTime(_start)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _TypeChip(
                            icon: _kSun,
                            label: 'Nap',
                            selected: _type == 'day',
                            onTap: () => _setType('day'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TypeChip(
                            icon: _kMoonIcon,
                            label: 'Night sleep',
                            selected: _type == 'night',
                            onTap: () => _setType('night'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _NotesField(controller: _notesCtrl),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: _saving ? null : _endSleep,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.stop_rounded, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'End sleep',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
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

class LogSleepScreen extends StatefulWidget {
  const LogSleepScreen({super.key, this.initialDay, this.existing});

  final DateTime? initialDay;
  final Map<String, dynamic>? existing;

  @override
  State<LogSleepScreen> createState() => _LogSleepScreenState();
}

class _LogSleepScreenState extends State<LogSleepScreen> {
  late DateTime _day;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late String _type;
  final _notesCtrl = TextEditingController();

  bool get _editing => widget.existing != null;

  DateTime get _startAt => _combine(_day, _start);

  DateTime get _endAt {
    var end = _combine(_day, _end);
    if (!end.isAfter(_startAt)) {
      end = end.add(const Duration(days: 1));
    }
    return end;
  }

  int get _mins => _durationMin(_startAt, _endAt);

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      final start = DateTime.fromMillisecondsSinceEpoch(
        (existing['startMs'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      );
      final end = DateTime.fromMillisecondsSinceEpoch(
        (existing['endMs'] as num?)?.toInt() ??
            start.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
      );
      _day = DateTime(start.year, start.month, start.day);
      _start = TimeOfDay.fromDateTime(start);
      _end = TimeOfDay.fromDateTime(end);
      _type = existing['type']?.toString() == 'night' ? 'night' : 'day';
      _notesCtrl.text = (existing['note'] ?? '').toString();
    } else {
      final now = DateTime.now();
      final day = widget.initialDay ?? now;
      _day = DateTime(day.year, day.month, day.day);
      final end = DateTime(
        _day.year,
        _day.month,
        _day.day,
        now.hour,
        now.minute,
      );
      final start = end.subtract(const Duration(minutes: 45));
      _start = TimeOfDay.fromDateTime(start);
      _end = TimeOfDay.fromDateTime(end);
      _type = _defaultType(start);
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _pickTime({required bool start}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  void _save() {
    final existingId = widget.existing?['id']?.toString();
    Navigator.of(context).pop(
      _sleepEntry(
        id: (existingId != null && existingId.isNotEmpty)
            ? existingId
            : 'baby_sleep_${_endAt.millisecondsSinceEpoch}',
        start: _startAt,
        end: _endAt,
        type: _type,
        note: _notesCtrl.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(title: _editing ? 'Edit sleep' : 'Log sleep'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _TypeChip(
                          icon: _kSun,
                          label: 'Nap',
                          selected: _type == 'day',
                          onTap: () => setState(() => _type = 'day'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _TypeChip(
                          icon: _kMoonIcon,
                          label: 'Night sleep',
                          selected: _type == 'night',
                          onTap: () => setState(() => _type = 'night'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _LogRow(
                    icon: _kCalendar,
                    label: 'Date',
                    value: _dayLabel(_day),
                    onTap: _pickDay,
                  ),
                  const SizedBox(height: 10),
                  _LogRow(
                    icon: _kClock,
                    label: 'Start time',
                    value: _formatTime(_startAt),
                    onTap: () => _pickTime(start: true),
                  ),
                  const SizedBox(height: 10),
                  _LogRow(
                    icon: _kClock,
                    label: 'End time',
                    value: _formatTime(_endAt),
                    onTap: () => _pickTime(start: false),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: _kSelected,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Image.asset(_iconFor(_type), width: 20, height: 20),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Duration',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _kText,
                            ),
                          ),
                        ),
                        Text(
                          _fmtDuration(_mins),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _NotesField(controller: _notesCtrl),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: const Text(
                      'Save sleep',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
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

class SleepDetailsScreen extends StatefulWidget {
  const SleepDetailsScreen({super.key, required this.entry});

  final Map<String, dynamic> entry;

  @override
  State<SleepDetailsScreen> createState() => _SleepDetailsScreenState();
}

class _SleepDetailsScreenState extends State<SleepDetailsScreen> {
  static const _journeyId = 'new_mother';

  late Map<String, dynamic> _entry = Map<String, dynamic>.from(widget.entry);
  bool _busy = false;

  String get _type => _entry['type']?.toString() == 'night' ? 'night' : 'day';

  DateTime get _start => DateTime.fromMillisecondsSinceEpoch(
    (_entry['startMs'] as num?)?.toInt() ?? 0,
  );

  DateTime get _end => DateTime.fromMillisecondsSinceEpoch(
    (_entry['endMs'] as num?)?.toInt() ?? 0,
  );

  Future<void> _edit() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => LogSleepScreen(existing: _entry)),
    );
    if (result == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await UserRepository.instance.updateBabySleepLog(
        journeyId: _journeyId,
        entry: result,
      );
      if (!mounted) return;
      setState(() {
        _entry = result;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sleep updated'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _delete() async {
    final id = _entry['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this sleep?'),
        content: const Text(
          'This removes it from your history.',
          style: TextStyle(height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await UserRepository.instance.deleteBabySleepLog(
        journeyId: _journeyId,
        entryId: id,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final note = (_entry['note'] ?? '').toString().trim();
    final mins = (_entry['durationMin'] as num?)?.toInt() ?? 0;

    return Scaffold(
      backgroundColor: _kCard,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(title: 'Sleep details', saving: _busy),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  Center(
                    child: Image.asset(
                      _kMoon,
                      width: 220,
                      height: 180,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _detailsTitle(_type),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _kSelected,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(_iconFor(_type), width: 18, height: 18),
                          const SizedBox(width: 8),
                          Text(
                            _fmtDuration(mins),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _kText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Column(
                      children: [
                        _DetailRow(
                          icon: _kCalendar,
                          label: 'Date',
                          value: _dayLabel(_start),
                        ),
                        _DetailRow(
                          icon: _kClock,
                          label: 'Started',
                          value: _formatTime(_start),
                        ),
                        _DetailRow(
                          icon: _kClock,
                          label: 'Ended',
                          value: _formatTime(_end),
                        ),
                        _DetailRow(
                          icon: _kNotes,
                          label: 'Notes (optional)',
                          value: note.isEmpty ? '—' : note,
                          last: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: _busy ? null : _edit,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ColorFiltered(
                              colorFilter: const ColorFilter.mode(
                                Colors.white,
                                BlendMode.srcIn,
                              ),
                              child: Image.asset(_kEdit, width: 18, height: 18),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Edit sleep',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy ? null : _delete,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(_kDelete, width: 18, height: 18),
                          const SizedBox(width: 8),
                          const Text(
                            'Delete sleep',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.magenta,
                            ),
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
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, this.saving = false});

  final String title;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _kText,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: _kText,
                ),
              ),
            ),
            if (saving)
              const Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.magenta,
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

class _DateNav extends StatelessWidget {
  const _DateNav({
    required this.label,
    required this.onPrev,
    required this.onNext,
    required this.onPick,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback? onNext;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _NavCircle(icon: Icons.chevron_left_rounded, onTap: onPrev),
        Expanded(
          child: Center(
            child: InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(28),
              child: Container(
                height: 44,
                constraints: const BoxConstraints(minWidth: 132),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFF3E4EA)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _kText,
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _kText,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _NavCircle(icon: Icons.chevron_right_rounded, onTap: onNext),
      ],
    );
  }
}

class _NavCircle extends StatelessWidget {
  const _NavCircle({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _kBorder),
          ),
          child: Icon(
            icon,
            color: onTap == null ? const Color(0xFFD0C4CA) : _kText,
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.totalMin,
    required this.sessions,
    required this.dayMin,
    required this.nightMin,
  });

  final int totalMin;
  final int sessions;
  final int dayMin;
  final int nightMin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 12, 14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF0DDE6)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  _kMoon,
                  width: 124,
                  height: 104,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total sleep',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      totalMin <= 0 ? '0m' : _fmtDuration(totalMin),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$sessions ${sessions == 1 ? 'session' : 'sessions'}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(height: 1, color: const Color(0xFFE8DCEC)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: _kSun,
                  label: 'Day sleep',
                  value: dayMin <= 0 ? '0m' : _fmtDuration(dayMin),
                ),
              ),
              Container(width: 1, height: 36, color: const Color(0xFFE8DCEC)),
              Expanded(
                child: _MiniStat(
                  icon: _kMoonIcon,
                  label: 'Night sleep',
                  value: nightMin <= 0 ? '0m' : _fmtDuration(nightMin),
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
  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Image.asset(icon, width: 22, height: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _kMuted,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _kText,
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

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry, required this.onTap});

  final Map<String, dynamic> entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = entry['type']?.toString() == 'night' ? 'night' : 'day';
    final start = DateTime.fromMillisecondsSinceEpoch(
      (entry['startMs'] as num?)?.toInt() ?? 0,
    );
    final end = DateTime.fromMillisecondsSinceEpoch(
      (entry['endMs'] as num?)?.toInt() ?? 0,
    );
    final mins = (entry['durationMin'] as num?)?.toInt() ?? 0;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              children: [
                Image.asset(_iconFor(type), width: 28, height: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _historyTitle(type),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _kText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_formatTime(start)} – ${_formatTime(end)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: _kMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  _fmtDuration(mins),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFB0A4AC),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? _kSelected : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? _kPurple : _kBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(icon, width: 18, height: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? _kPurple : _kText,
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

class _LogRow extends StatelessWidget {
  const _LogRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(icon, width: 20, height: 20),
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
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _kText,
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

class _NotesField extends StatelessWidget {
  const _NotesField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      minLines: 3,
      maxLines: 5,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText: 'Notes (optional)',
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12, right: 8, top: 12),
          child: Image.asset(_kNotes, width: 18, height: 18),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 40,
          minHeight: 40,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(8, 14, 14, 14),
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
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });

  final String icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFF6E4EA))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(icon, width: 20, height: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _kMuted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _kText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
