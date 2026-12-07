import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_kick_awareness_screen.dart';
import 'pregnant_needs_dates_gate.dart';

abstract final class _K {
  static const bg = Color(0xFFFFF9F5);
  static const line = Color(0xFFFFD2C2);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const magenta = Color(0xFFC24D7F);
  static const teal = Color(0xFF2F8F8A);
  static const white = Colors.white;
}

class _KickSession {
  const _KickSession({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.kicks,
    required this.durationSeconds,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;
  final int kicks;
  final int durationSeconds;

  bool get reachedTen => kicks >= 10;

  Map<String, dynamic> toMap() => {
        'id': id,
        'startedAtMs': startedAt.millisecondsSinceEpoch,
        'endedAtMs': endedAt.millisecondsSinceEpoch,
        'kicks': kicks,
        'durationSeconds': durationSeconds,
        'reachedTen': reachedTen,
      };

  factory _KickSession.fromMap(Map<String, dynamic> map) {
    final startedAtMs = (map['startedAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final endedAtMs = (map['endedAtMs'] as num?)?.toInt() ?? startedAtMs;
    return _KickSession(
      id: map['id']?.toString() ?? 'kick_$startedAtMs',
      startedAt: DateTime.fromMillisecondsSinceEpoch(startedAtMs),
      endedAt: DateTime.fromMillisecondsSinceEpoch(endedAtMs),
      kicks: ((map['kicks'] as num?)?.toInt() ?? 0).clamp(0, 500),
      durationSeconds:
          ((map['durationSeconds'] as num?)?.toInt() ?? 0).clamp(0, 86400),
    );
  }
}

List<_KickSession> _parseKickSessions(Map<String, dynamic> day) {
  return ((day['sessions'] as List?) ?? const [])
      .whereType<Map>()
      .map((e) => _KickSession.fromMap(Map<String, dynamic>.from(e)))
      .toList();
}

String _kickClock(int totalSeconds) {
  final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final s = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

String _kickTimeOfDay(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  final p = t.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $p';
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class PregnantKickCounterScreen extends StatefulWidget {
  const PregnantKickCounterScreen({
    super.key,
    this.journeyId = 'pregnant',
  });

  final String journeyId;

  @override
  State<PregnantKickCounterScreen> createState() =>
      _PregnantKickCounterScreenState();
}

class _PregnantKickCounterScreenState extends State<PregnantKickCounterScreen> {
  static const _goal = 10;

  bool _loading = true;
  bool _saving = false;
  int _kicks = 0;
  int _elapsed = 0;
  DateTime? _startedAt;
  Timer? _timer;
  Timer? _saveDebounce;
  List<_KickSession> _todaySessions = [];

  bool get _active => _startedAt != null || _kicks > 0;

  DateTime get _todayDate {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  int get _weeks {
    try {
      return UserPreferences.instance.weeksPregnant;
    } catch (_) {
      return 20;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _saveDebounce?.cancel();
    if (_active) unawaited(_persistActive());
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final day = await UserRepository.instance.getKickCounterDay(
        journeyId: widget.journeyId,
      );
      final sessions = _parseKickSessions(day);
      final active = day['activeSession'];
      var kicks = 0;
      var elapsed = 0;
      DateTime? startedAt;
      if (active is Map) {
        kicks = ((active['kicks'] as num?)?.toInt() ?? 0).clamp(0, 500);
        elapsed =
            ((active['elapsedSeconds'] as num?)?.toInt() ?? 0).clamp(0, 86400);
        final ms = (active['startedAtMs'] as num?)?.toInt();
        if (ms != null) startedAt = DateTime.fromMillisecondsSinceEpoch(ms);
      }
      if (!mounted) return;
      setState(() {
        _todaySessions = sessions;
        _kicks = kicks;
        _elapsed = elapsed;
        _startedAt = startedAt;
        _loading = false;
      });
      if (startedAt != null) _ensureTimer();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _ensureTimer() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_active) return;
      setState(() => _elapsed++);
      _scheduleSave();
    });
  }

  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(seconds: 3), () {
      unawaited(_persistActive());
    });
  }

  Future<void> _persistActive() async {
    await UserRepository.instance.saveKickCounterDay(
      journeyId: widget.journeyId,
      sessions: [for (final s in _todaySessions) s.toMap()],
      activeSession: _active
          ? {
              'startedAtMs':
                  (_startedAt ?? DateTime.now()).millisecondsSinceEpoch,
              'kicks': _kicks,
              'elapsedSeconds': _elapsed,
            }
          : null,
    );
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _KickHistoryScreen(journeyId: widget.journeyId),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _tapKick() async {
    HapticFeedback.lightImpact();
    _startedAt ??= DateTime.now();
    _ensureTimer();
    setState(() => _kicks++);
    _scheduleSave();
  }

  Future<void> _undo() async {
    if (_kicks <= 0) return;
    setState(() => _kicks--);
    if (_kicks == 0) {
      _timer?.cancel();
      _timer = null;
      _startedAt = null;
      _elapsed = 0;
    }
    _scheduleSave();
  }

  Future<void> _reset() async {
    if (!_active) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset count?'),
        content: const Text('This clears the current count only.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset', style: TextStyle(color: _K.magenta)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    _timer?.cancel();
    _timer = null;
    setState(() {
      _kicks = 0;
      _elapsed = 0;
      _startedAt = null;
    });
    await _persistActive();
  }

  Future<void> _saveSession() async {
    if (_kicks <= 0 || _saving) return;
    final started =
        _startedAt ?? DateTime.now().subtract(Duration(seconds: _elapsed));
    final ended = DateTime.now();
    final session = _KickSession(
      id: 'kick_${ended.millisecondsSinceEpoch}',
      startedAt: started,
      endedAt: ended,
      kicks: _kicks,
      durationSeconds: _elapsed > 0 ? _elapsed : 1,
    );

    setState(() => _saving = true);
    _timer?.cancel();
    _timer = null;
    _saveDebounce?.cancel();

    try {
      await UserRepository.instance.addKickCounterSession(
        journeyId: widget.journeyId,
        session: session.toMap(),
      );
      if (!mounted) return;
      setState(() {
        _todaySessions = [session, ..._todaySessions];
        _kicks = 0;
        _elapsed = 0;
        _startedAt = null;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            session.reachedTen
                ? 'Saved · 10 in ${_kickClock(session.durationSeconds)}'
                : 'Saved · ${session.kicks} kicks',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _deleteSession(_KickSession session) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete session?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: _K.magenta)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final next = _todaySessions.where((s) => s.id != session.id).toList();
    setState(() => _todaySessions = next);
    try {
      await UserRepository.instance.saveKickCounterDay(
        journeyId: widget.journeyId,
        dateKey: UserRepository.dailyTaskDateKey(_todayDate),
        sessions: [for (final s in next) s.toMap()],
        activeSession: _active
            ? {
                'startedAtMs':
                    (_startedAt ?? DateTime.now()).millisecondsSinceEpoch,
                'kicks': _kicks,
                'elapsedSeconds': _elapsed,
              }
            : null,
      );
    } catch (_) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PregnantDatesGate(
      message:
          'Kick counting works best once your pregnancy week is set. Add your date to continue.',
      child: Scaffold(
        backgroundColor: _K.bg,
      appBar: AppBar(
          backgroundColor: _K.bg,
        elevation: 0,
          foregroundColor: _K.ink,
          title: const Text(
            'Kick counter',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
        centerTitle: true,
          actions: [
            if (_active)
              IconButton(
                tooltip: 'Reset',
                onPressed: _reset,
                icon: const Icon(Icons.refresh_rounded),
              ),
            IconButton(
              tooltip: 'History',
              onPressed: _loading ? null : _openHistory,
              icon: const Icon(Icons.history_rounded),
            ),
            IconButton(
              tooltip: 'Learn more',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PregnantKickAwarenessScreen(
                      weeksPregnant: _weeks,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.info_outline_rounded),
            ),
          ],
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _K.magenta),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const Text(
                    'Tap once for each kick, roll, or flutter. Aim for 10.',
              textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: _K.muted,
                    ),
                  ),
                  const SizedBox(height: 24),
            Center(
                    child: GestureDetector(
                      onTap: _saving ? null : _tapKick,
                      child: SizedBox(
                        width: 220,
                        height: 220,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 220,
                              height: 220,
                              child: CircularProgressIndicator(
                                value: (_kicks / _goal).clamp(0.0, 1.0),
                                strokeWidth: 10,
                                backgroundColor: _K.line,
                                color: _kicks >= _goal ? _K.teal : _K.magenta,
                              ),
                            ),
                            Container(
                              width: 180,
                              height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                                color: _K.white,
                                border: Border.all(color: _K.line, width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: _K.magenta.withValues(alpha: 0.12),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$_kicks',
                                    style: TextStyle(
                                      fontSize: 64,
                                      fontWeight: FontWeight.w900,
                                      height: 1,
                                      color:
                                          _kicks >= _goal ? _K.teal : _K.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'of $_goal',
                      style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: _K.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _active ? 'Tap to count' : 'Tap to start',
                      style: TextStyle(
                        fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: _K.magenta.withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _active ? _kickClock(_elapsed) : '00:00',
              textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: _K.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
            Text(
                    _kicks >= _goal
                        ? 'Goal reached — save to keep in today’s sessions'
                        : _active
                            ? '${_goal - _kicks} more to go'
                            : 'Timer starts on first tap',
              textAlign: TextAlign.center,
              style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _K.muted,
              ),
            ),
            const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _kicks > 0 && !_saving ? _undo : null,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _K.ink,
                            side: const BorderSide(color: _K.line),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Undo',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed:
                              _kicks > 0 && !_saving ? _saveSession : null,
                style: FilledButton.styleFrom(
                            backgroundColor: _K.magenta,
                            foregroundColor: _K.white,
                            disabledBackgroundColor:
                                _K.magenta.withValues(alpha: 0.35),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _saving ? 'Saving…' : 'Save',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _K.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _K.line),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'When to call your doctor',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _K.ink,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'If baby moves much less than usual, or you can’t feel '
                          '10 movements in about 2 hours after resting and a snack, '
                          'contact your care team the same day.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: _K.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    "Today's sessions",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _K.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Open History to review other days and share a PDF with your doctor.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _K.muted.withValues(alpha: 0.95),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_todaySessions.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _K.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _K.line),
                      ),
                      child: const Text(
                        'No sessions saved today yet. Count kicks, then tap Save.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: _K.muted,
                        ),
                      ),
                    )
                  else
                    for (final s in _todaySessions) ...[
                      _HistoryRow(
                        timeLabel: _kickTimeOfDay(s.startedAt),
                        kicks: s.kicks,
                        durationLabel: _kickClock(s.durationSeconds),
                        reachedTen: s.reachedTen,
                        onDelete: () => _deleteSession(s),
                      ),
                      const SizedBox(height: 8),
                    ],
          ],
        ),
      ),
    );
  }
}

class _KickHistoryScreen extends StatefulWidget {
  const _KickHistoryScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_KickHistoryScreen> createState() => _KickHistoryScreenState();
}

class _KickHistoryScreenState extends State<_KickHistoryScreen> {
  bool _loading = true;
  bool _historyLoading = false;
  bool _saving = false;
  late DateTime _selectedDay;
  List<_KickSession> _sessions = [];
  List<({DateTime day, List<_KickSession> sessions})> _recentDays = [];

  DateTime get _todayDate {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool get _selectedIsToday => _sameDay(_selectedDay, _todayDate);

  int get _weeks {
    try {
      return UserPreferences.instance.weeksPregnant;
    } catch (_) {
      return 20;
    }
  }

  List<DateTime> get _dayChoices {
    final days = <DateTime>[_todayDate];
    for (final d in _recentDays) {
      if (!days.any((x) => _sameDay(x, d.day))) days.add(d.day);
    }
    if (!days.any((x) => _sameDay(x, _selectedDay))) {
      days.add(_selectedDay);
    }
    days.sort((a, b) => b.compareTo(a));
    return days.take(14).toList();
  }

  @override
  void initState() {
    super.initState();
    _selectedDay = _todayDate;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      await Future.wait([
        _loadHistoryDay(_selectedDay),
        _loadRecentDays(),
      ]);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadHistoryDay(DateTime day) async {
    setState(() => _historyLoading = true);
    try {
      final key = UserRepository.dailyTaskDateKey(day);
      final data = await UserRepository.instance.getKickCounterDay(
        journeyId: widget.journeyId,
        dateKey: key,
      );
      if (!mounted) return;
      setState(() {
        _sessions = _parseKickSessions(data);
        _historyLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sessions = [];
        _historyLoading = false;
      });
    }
  }

  Future<void> _loadRecentDays() async {
    try {
      final days = await UserRepository.instance.getKickCounterHistory(
        journeyId: widget.journeyId,
        days: 14,
      );
      final parsed = <({DateTime day, List<_KickSession> sessions})>[];
      for (final d in days) {
        final key = d['date']?.toString() ?? '';
        final parts = key.split('-');
        if (parts.length != 3) continue;
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final day = int.tryParse(parts[2]);
        if (y == null || m == null || day == null) continue;
        parsed.add((
          day: DateTime(y, m, day),
          sessions: _parseKickSessions(d),
        ));
      }
      if (!mounted) return;
      setState(() => _recentDays = parsed);
    } catch (_) {}
  }

  String _dayLabel(DateTime d) {
    if (_sameDay(d, _todayDate)) return 'Today';
    final yday = _todayDate.subtract(const Duration(days: 1));
    if (_sameDay(d, yday)) return 'Yesterday';
    return DoctorShare.date(d);
  }

  String _chipLabel(DateTime d) {
    if (_sameDay(d, _todayDate)) return 'Today';
    final yday = _todayDate.subtract(const Duration(days: 1));
    if (_sameDay(d, yday)) return 'Yest';
    return '${d.month}/${d.day}';
  }

  void _selectDay(DateTime day) {
    setState(() => _selectedDay = _dateOnly(day));
    unawaited(_loadHistoryDay(_selectedDay));
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay.isAfter(_todayDate) ? _todayDate : _selectedDay,
      firstDate: _todayDate.subtract(const Duration(days: 365)),
      lastDate: _todayDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _K.magenta,
              onPrimary: _K.white,
              surface: _K.bg,
              onSurface: _K.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    _selectDay(picked);
  }

  Future<void> _deleteSession(_KickSession session) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete session?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: _K.magenta)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final next = _sessions.where((s) => s.id != session.id).toList();
    setState(() {
      _sessions = next;
      _saving = true;
    });
    try {
      await UserRepository.instance.saveKickCounterDay(
        journeyId: widget.journeyId,
        dateKey: UserRepository.dailyTaskDateKey(_selectedDay),
        sessions: [for (final s in next) s.toMap()],
        activeSession: null,
      );
      await _loadRecentDays();
    } catch (_) {
      await _loadHistoryDay(_selectedDay);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  DoctorReport _doctorReport({required bool selectedDayOnly}) {
    final week = _weeks;
    if (selectedDayOnly) {
      if (_sessions.isEmpty) {
        return DoctorReport(
          title: 'Fetal Movement (Kick) Log',
          clinicalFocus: 'Kick counting / fetal movement',
          pregnancyWeek: week,
          sections: [
            DoctorSection(
              title: 'Selected day',
              paragraphs: [
                'No kick sessions were saved for ${DoctorShare.date(_selectedDay)}.',
              ],
            ),
          ],
        );
      }
      final reached = _sessions.where((s) => s.reachedTen).length;
      return DoctorReport(
        title: 'Fetal Movement (Kick) Log',
        clinicalFocus: 'Kick counting / fetal movement',
        pregnancyWeek: week,
        summary: [
          DoctorKv('Date', DoctorShare.date(_selectedDay)),
          DoctorKv('Sessions', '${_sessions.length}'),
          DoctorKv('Reached 10 movements', '$reached of ${_sessions.length}'),
          DoctorKv(
            'Total kicks logged',
            '${_sessions.fold<int>(0, (a, s) => a + s.kicks)}',
          ),
        ],
        sections: [
          DoctorSection(
            title: 'Sessions on ${DoctorShare.date(_selectedDay)}',
            tableHeaders: const [
              'Started',
              'Kicks',
              'Duration',
              'Reached 10',
            ],
            tableRows: [
              for (final s in _sessions)
                [
                  DoctorShare.clock(s.startedAt),
                  '${s.kicks}',
                  _kickClock(s.durationSeconds),
                  s.reachedTen ? 'Yes' : 'No',
                ],
            ],
          ),
          const DoctorSection(
            title: 'Note for clinician',
            paragraphs: [
              'Patient-reported kick counts. Patterns vary; clinical judgment '
                  "should consider the patient's usual movement pattern and "
                  'any reported reduction in fetal movement.',
            ],
          ),
        ],
      );
    }

    final allSessions = <_KickSession>[
      for (final d in _recentDays) ...d.sessions,
    ];
    if (allSessions.isEmpty) {
      return DoctorReport(
        title: 'Fetal Movement (Kick) Log',
        clinicalFocus: 'Kick counting / fetal movement — last 14 days',
        pregnancyWeek: week,
        sections: const [
          DoctorSection(
            title: 'Data',
            paragraphs: [
              'No kick sessions were saved when this report was generated.',
            ],
          ),
        ],
      );
    }

    final daysWithTen =
        _recentDays.where((d) => d.sessions.any((s) => s.reachedTen)).length;
    final withTen = allSessions.where((s) => s.reachedTen).toList();
    final avgToTen = withTen.isEmpty
        ? '—'
        : _kickClock(
            (withTen.fold<int>(0, (a, s) => a + s.durationSeconds) /
                    withTen.length)
                .round(),
          );

    return DoctorReport(
      title: 'Fetal Movement (Kick) Log',
      clinicalFocus: 'Kick counting / fetal movement — last 14 days',
      pregnancyWeek: week,
      summary: [
        DoctorKv('Days with sessions', '${_recentDays.length}'),
        DoctorKv('Days reaching 10 kicks', '$daysWithTen'),
        DoctorKv('Total sessions', '${allSessions.length}'),
        DoctorKv('Avg time to 10 (when reached)', avgToTen),
      ],
      sections: [
        for (final d in _recentDays)
          DoctorSection(
            title: DoctorShare.date(d.day),
            tableHeaders: const [
              'Started',
              'Kicks',
              'Duration',
              'Reached 10',
            ],
            tableRows: [
              for (final s in d.sessions)
                [
                  DoctorShare.clock(s.startedAt),
                  '${s.kicks}',
                  _kickClock(s.durationSeconds),
                  s.reachedTen ? 'Yes' : 'No',
                ],
            ],
          ),
        const DoctorSection(
          title: 'Note for clinician',
          paragraphs: [
            'Patient-reported kick counts from the Sehat Maa app. Please '
                "interpret with the patient's usual fetal movement pattern "
                'and any concerns about reduced movement.',
          ],
        ),
      ],
    );
  }

  Future<void> _shareWithDoctor() async {
    await _loadRecentDays();
    if (!mounted) return;

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _K.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
              mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _K.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Share kick history',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _K.ink,
                  ),
                ),
                const SizedBox(height: 6),
          const Text(
                  'Send a PDF your doctor can review.',
            style: TextStyle(
              fontSize: 13,
                    color: _K.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.today_rounded, color: _K.magenta),
                  title: Text(
                    'Selected day · ${_dayLabel(_selectedDay)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _K.ink,
                    ),
                  ),
                  subtitle: Text(
                    '${_sessions.length} session'
                    '${_sessions.length == 1 ? '' : 's'}',
                    style: const TextStyle(color: _K.muted),
                  ),
                  onTap: () => Navigator.pop(context, 'day'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.date_range_rounded, color: _K.magenta),
                  title: const Text(
                    'Last 14 days',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _K.ink,
                    ),
                  ),
                  subtitle: Text(
                    '${_recentDays.length} day'
                    '${_recentDays.length == 1 ? '' : 's'} with sessions',
                    style: const TextStyle(color: _K.muted),
                  ),
                  onTap: () => Navigator.pop(context, 'range'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (choice == null || !mounted) return;
    await DoctorShare.present(
      context,
      subject: 'Kick / fetal movement log for my care team',
      report: _doctorReport(selectedDayOnly: choice == 'day'),
      emptyMessage:
          'No kick sessions to share yet. Save a count first, then try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _K.bg,
      appBar: AppBar(
        backgroundColor: _K.bg,
        elevation: 0,
        foregroundColor: _K.ink,
        title: const Text(
          'Kick History',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Share with doctor',
            onPressed: _loading ? null : _shareWithDoctor,
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _K.magenta),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Pick a day',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _K.ink,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _pickDay,
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: const Text(
                        'Calendar',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: TextButton.styleFrom(foregroundColor: _K.magenta),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _dayChoices.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final day = _dayChoices[i];
                      final selected = _sameDay(day, _selectedDay);
                      final count = _recentDays
                          .where((d) => _sameDay(d.day, day))
                          .expand((d) => d.sessions)
                          .length;
                      final todayCount =
                          _selectedIsToday && _sameDay(day, _todayDate)
                              ? _sessions.length
                              : count;
                      return ChoiceChip(
                        label: Text(
                          todayCount > 0 && !_sameDay(day, _todayDate)
                              ? '${_chipLabel(day)} ($todayCount)'
                              : _chipLabel(day),
                        ),
                        selected: selected,
                        onSelected: (_) => _selectDay(day),
                        selectedColor: _K.magenta.withValues(alpha: 0.18),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: selected ? _K.magenta : _K.ink,
                        ),
                        side: BorderSide(
                          color: selected ? _K.magenta : _K.line,
                        ),
                        backgroundColor: _K.white,
                        showCheckmark: false,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Sessions on ${_dayLabel(_selectedDay)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _K.ink,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _shareWithDoctor,
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text(
                    'Share PDF with doctor',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _K.magenta,
                    side: const BorderSide(color: _K.line),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_historyLoading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(color: _K.magenta),
                    ),
                  )
                else if (_sessions.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _K.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _K.line),
                    ),
                    child: Text(
                      _selectedIsToday
                          ? 'No sessions saved today yet.'
                          : 'No sessions saved on ${_dayLabel(_selectedDay)}.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _K.muted,
                      ),
                    ),
                  )
                else
                  for (final s in _sessions) ...[
                    _HistoryRow(
                      timeLabel: _kickTimeOfDay(s.startedAt),
                      kicks: s.kicks,
                      durationLabel: _kickClock(s.durationSeconds),
                      reachedTen: s.reachedTen,
                      onDelete: _saving ? null : () => _deleteSession(s),
                    ),
                    const SizedBox(height: 8),
                  ],
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.timeLabel,
    required this.kicks,
    required this.durationLabel,
    required this.reachedTen,
    this.onDelete,
  });

  final String timeLabel;
  final int kicks;
  final String durationLabel;
  final bool reachedTen;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: _K.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _K.line),
      ),
      child: Row(
        children: [
          Icon(
            reachedTen ? Icons.check_circle_rounded : Icons.circle_outlined,
            color: reachedTen ? _K.teal : _K.muted,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
                  '$kicks kicks · $durationLabel',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _K.ink,
                  ),
                ),
          Text(
                  timeLabel,
            style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _K.muted,
                  ),
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              color: _K.muted,
          ),
        ],
      ),
    );
  }
}
