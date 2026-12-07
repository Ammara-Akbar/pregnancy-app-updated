import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';
import '../pregnant/pregnant_sleep_recovery_screen.dart';
import 'bride_log_sleep_data_screen.dart';

/// Sleep tracker — Firebase-backed score, week bars, and sleep log.
/// Theme colors stay soft pink / magenta (do not retint).
class BrideSleepTrackerScreen extends StatefulWidget {
  const BrideSleepTrackerScreen({
    super.key,
    this.journeyId,
  });

  /// When null, uses [UserPreferences.journeyId], then `'bride'`.
  final String? journeyId;

  @override
  State<BrideSleepTrackerScreen> createState() =>
      _BrideSleepTrackerScreenState();
}

class _BrideSleepTrackerScreenState extends State<BrideSleepTrackerScreen> {
  static const _bg = Color(0xFFFFF5F7);
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _targetHours = 8.0;

  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _logs = [];

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'bride';

  bool get _isPregnant => _journeyId == 'pregnant';

  int get _pregnancyWeek => UserPreferences.instance.currentPregnancyWeek;

  String get _todayKey => UserRepository.dailyTaskDateKey();

  Map<String, Map<String, dynamic>> get _logsByDate => {
        for (final log in _logs)
          if ((log['date']?.toString() ?? '').isNotEmpty)
            log['date'].toString(): log,
      };

  Map<String, dynamic>? get _latestLog {
    if (_logs.isEmpty) return null;
    return _logs.last;
  }

  Map<String, dynamic>? get _todayLog => _logsByDate[_todayKey];

  bool get _loggedToday => _todayLog != null;

  int get _score =>
      (_latestLog?['score'] as num?)?.toInt() ??
      (_todayLog?['score'] as num?)?.toInt() ??
      0;

  String get _status {
    final label = _latestLog?['statusLabel']?.toString();
    if (label != null && label.isNotEmpty) return label;
    if (_logs.isEmpty) return 'Log your first night';
    return 'Sleep logged';
  }

  /// Monday–Sunday hours for the current calendar week.
  List<double> get _weekHours {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return [
      for (var i = 0; i < 7; i++)
        _hoursFor(
          UserRepository.dailyTaskDateKey(monday.add(Duration(days: i))),
        ),
    ];
  }

  double _hoursFor(String dateKey) {
    final log = _logsByDate[dateKey];
    if (log == null) return 0;
    final minutes = (log['durationMinutes'] as num?)?.toInt() ?? 0;
    return minutes / 60.0;
  }

  List<Map<String, dynamic>> get _last7Logs {
    final now = DateTime.now();
    final out = <Map<String, dynamic>>[];
    for (var i = 6; i >= 0; i--) {
      final key = UserRepository.dailyTaskDateKey(
        now.subtract(Duration(days: i)),
      );
      final log = _logsByDate[key];
      if (log != null) out.add(log);
    }
    return out;
  }

  double? get _avgHours7d {
    final logs = _last7Logs;
    if (logs.isEmpty) return null;
    final total = logs.fold<int>(
      0,
      (s, l) => s + ((l['durationMinutes'] as num?)?.toInt() ?? 0),
    );
    return total / logs.length / 60.0;
  }

  int? get _avgScore7d {
    final logs = _last7Logs;
    if (logs.isEmpty) return null;
    final total = logs.fold<int>(
      0,
      (s, l) => s + ((l['score'] as num?)?.toInt() ?? 0),
    );
    return (total / logs.length).round();
  }

  /// Consecutive nights with a log ending today or yesterday.
  int get _streak {
    if (_logs.isEmpty) return 0;
    var streak = 0;
    var day = DateTime.now();
    final todayKey = _todayKey;
    if (_logsByDate[todayKey] == null) {
      day = day.subtract(const Duration(days: 1));
    }
    for (var i = 0; i < 60; i++) {
      final key = UserRepository.dailyTaskDateKey(
        day.subtract(Duration(days: i)),
      );
      if (_logsByDate[key] == null) break;
      streak++;
    }
    return streak;
  }

  /// Hours short of [_targetHours] over the last 7 logged nights (if under).
  double get _sleepDebtHours {
    final logs = _last7Logs;
    if (logs.isEmpty) return 0;
    var debt = 0.0;
    for (final log in logs) {
      final h = ((log['durationMinutes'] as num?)?.toInt() ?? 0) / 60.0;
      if (h < _targetHours) debt += _targetHours - h;
    }
    return debt;
  }

  String get _weekSummary {
    final hours = _weekHours.where((h) => h > 0).toList();
    if (hours.isEmpty) {
      return 'Log nights this week to see your pattern.';
    }
    final avg = hours.reduce((a, b) => a + b) / hours.length;
    final avgLabel = avg.toStringAsFixed(1);
    if (_isPregnant) {
      if (avg >= 7 && avg <= 9) {
        return 'Solid week — averaging ${avgLabel}h. Rest supports you and baby.';
      }
      if (avg < 7) {
        return 'Averaging ${avgLabel}h. Short naps + earlier wind-down can help.';
      }
      return 'Averaging ${avgLabel}h. Long nights are fine if you feel rested.';
    }
    if (avg >= 7 && avg <= 9) {
      return 'Nice rhythm — averaging ${avgLabel}h on logged nights.';
    }
    if (avg < 7) {
      return 'Averaging ${avgLabel}h. Aim closer to 7–8 hours when you can.';
    }
    return 'Averaging ${avgLabel}h. Slightly long nights — keep a steady bedtime.';
  }

  String get _pregnancyTip {
    final w = _pregnancyWeek;
    if (w <= 13) {
      return 'First trimester: naps and earlier bedtimes are normal. '
          'Prioritize rest over a perfect schedule.';
    }
    if (w <= 27) {
      return 'Second trimester: left-side sleeping and a body pillow often '
          'ease pressure and improve comfort.';
    }
    return 'Third trimester: bathroom trips and baby kicks are common. '
        'Short rests during the day count toward recovery.';
  }

  String get _insightBody {
    if (_logs.isEmpty) {
      return _isPregnant
          ? 'Log bedtime and wake time for a few nights to spot patterns — '
              'pregnancy sleep shifts by trimester.'
          : 'Track bedtime and wake time for a few nights to spot patterns.';
    }
    final latest = _latestLog!;
    final score = (latest['score'] as num?)?.toInt() ?? 0;
    final caffeine = latest['caffeine'] == true;
    final awakenings = (latest['awakenings'] as num?)?.toInt() ?? 0;
    final napped = latest['napped'] == true;
    final before = latest['beforeBed'];
    final usedPhone =
        before is List && before.map((e) => e.toString()).contains('Used Phone');
    final heartburn = before is List &&
        before.map((e) => e.toString()).contains('Heartburn');
    final bathroom = before is List &&
        before.map((e) => e.toString()).contains('Bathroom trips');

    if (score >= 85) {
      return _isPregnant
          ? 'Strong night! Keep your wind-down and pillow setup consistent.'
          : 'Strong night! Keep your wind-down routine consistent.';
    }
    if (_isPregnant && (heartburn || bathroom)) {
      return heartburn
          ? 'Heartburn showed up. Smaller evening meals and elevating your '
              'upper body can help tonight.'
          : 'Night bathroom trips are common in pregnancy. Limit fluids 1–2 '
              'hours before bed (stay hydrated earlier).';
    }
    if (awakenings >= 3) {
      return _isPregnant
          ? 'Several awakenings last night. A side-lying rest or calm breathing '
              'can ease you back to sleep.'
          : 'Several awakenings. Try a quieter wind-down and cooler room tonight.';
    }
    if (usedPhone) {
      return 'Phone before bed showed up in your last log. Try screens-off 30 minutes earlier.';
    }
    if (caffeine) {
      return _isPregnant
          ? 'Caffeine was noted. Earlier cut-off (before mid-afternoon) often '
              'helps pregnancy sleep.'
          : 'Caffeine was noted last night. Earlier cut-off can help deeper sleep.';
    }
    if (napped && score < 70) {
      return 'You napped but night score was low. Keep daytime rests to 20 minutes '
          'when you can.';
    }
    if (score < 60) {
      return _isPregnant
          ? 'A restless night is okay in pregnancy. Be gentle today and aim for '
              'an earlier wind-down tonight.'
          : 'A restless night is okay. Prioritize a calmer wind-down tonight.';
    }
    return _isPregnant
        ? 'Keep it up — steady habits help more than perfect nights.'
        : 'Keep it up! Small, steady habits improve sleep week by week.';
  }

  bool get _showRecoveryCta {
    if (!_isPregnant || _latestLog == null) return false;
    final score = (_latestLog!['score'] as num?)?.toInt() ?? 100;
    return score < 65;
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final logs = await UserRepository.instance.getSleepLogs(
        journeyId: _journeyId,
        days: 30,
      );
      if (!mounted) return;
      setState(() {
        _logs = logs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openLog({Map<String, dynamic>? existing}) async {
    if (_saving) return;
    final dateKey = existing?['date']?.toString();
    DateTime? initialDate;
    if (dateKey != null && dateKey.length >= 10) {
      final parts = dateKey.split('-');
      if (parts.length == 3) {
        initialDate = DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }
    }

    final result = await Navigator.of(context).push<SleepLogResult>(
      MaterialPageRoute(
        builder: (_) => BrideLogSleepDataScreen(
          initialDate: initialDate,
          initialLog: existing,
          forPregnancy: _isPregnant,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final key = UserRepository.dailyTaskDateKey(result.nightDate);
    setState(() => _saving = true);
    try {
      await UserRepository.instance.saveSleepLog(
        journeyId: _journeyId,
        dateKey: key,
        log: result.toFirestoreMap(key),
      );
      await _load();
      if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
            'Sleep saved — ${result.durationLabel} · score ${result.score}',
          ),
        duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteLog(String dateKey) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete sleep log?'),
        content: Text('Remove the entry for $dateKey from your account.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await UserRepository.instance.deleteSleepLog(
        journeyId: _journeyId,
        dateKey: dateKey,
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  String _fmtHours(double hours) {
    if (hours <= 0) return '—';
    final h = hours.floor();
    final m = ((hours - h) * 60).round();
    if (m == 0) return '${h}h';
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  String _fmtClock(int hour, int minute) {
    final tod = TimeOfDay(hour: hour, minute: minute);
    final h = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final m = tod.minute.toString().padLeft(2, '0');
    final p = tod.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  String _prettyDate(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) return dateKey;
    final d = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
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
    if (dateKey == _todayKey) return 'Today';
    final yesterday = UserRepository.dailyTaskDateKey(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    if (dateKey == yesterday) return 'Yesterday';
    return '${months[d.month - 1]} ${d.day}';
  }

  DoctorReport _doctorReport() {
    if (_logs.isEmpty) {
      return DoctorReport(
        title: 'Sleep Tracking Log',
        clinicalFocus: 'Sleep self-monitoring',
        sections: const [
          DoctorSection(
            title: 'Data',
            paragraphs: [
              'No sleep nights were logged when this report was generated.',
            ],
          ),
        ],
      );
    }
    final avgH = _avgHours7d;
    final avgS = _avgScore7d;
    return DoctorReport(
      title: 'Sleep Tracking Log',
      clinicalFocus: 'Sleep self-monitoring',
      summary: [
        DoctorKv('Nights logged', '${_logs.length}'),
        if (avgH != null)
          DoctorKv('7-day average duration', '${avgH.toStringAsFixed(1)} h'),
        if (avgS != null) DoctorKv('7-day average score (app)', '$avgS'),
        DoctorKv('Current streak', '$_streak night(s)'),
      ],
      sections: [
        DoctorSection(
          title: 'Recent nights (newest first)',
          tableHeaders: const [
            'Date',
            'Bed → Wake',
            'Duration',
            'Score',
            'Awakenings',
            'Habits / notes',
          ],
          tableRows: [
            for (final log in _logs.reversed.take(21))
              [
                log['date']?.toString() ?? '—',
                '${_fmtClock((log['bedHour'] as num?)?.toInt() ?? 22, (log['bedMinute'] as num?)?.toInt() ?? 0)} → '
                    '${_fmtClock((log['wakeHour'] as num?)?.toInt() ?? 6, (log['wakeMinute'] as num?)?.toInt() ?? 0)}',
                _fmtHours(((log['durationMinutes'] as num?)?.toInt() ?? 0) / 60.0),
                '${(log['score'] as num?)?.toInt() ?? 0}',
                '${(log['awakenings'] as num?)?.toInt() ?? 0}',
                () {
                  final parts = [
                    ...(((log['beforeBed'] as List?) ?? const [])
                        .map((e) => e.toString())),
                    if (log['caffeine'] == true) 'caffeine noted',
                    if ((log['notes']?.toString().trim() ?? '').isNotEmpty)
                      'note: ${log['notes']}',
                  ];
                  return parts.isEmpty ? '—' : parts.join('; ');
                }(),
              ],
          ],
        ),
      ],
    );
  }

  Future<void> _shareWithDoctor() {
    return DoctorShare.present(
      context,
      subject: 'Sleep log for my care team',
      report: _doctorReport(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recent = _logs.reversed.take(10).toList();
    final avgH = _avgHours7d;
    final avgS = _avgScore7d;
    final debt = _sleepDebtHours;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'Sleep Tracker',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          DoctorShare.appBarIcon(
            onPressed: _loading ? null : _shareWithDoctor,
            color: AppColors.magenta,
          ),
          Stack(
            children: [
              IconButton(
                onPressed: _loading || _saving
                    ? null
                    : () => _openLog(existing: _todayLog),
                icon: const Icon(Icons.calendar_month_outlined),
                color: AppColors.magenta,
              ),
              if (!_loggedToday && !_loading)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE53935),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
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
            padding: const EdgeInsets.fromLTRB(18, 16, 8, 10),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.mistPink),
              boxShadow: [
                BoxShadow(
                  color: AppColors.magenta.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                                Text(
                                  _isPregnant
                                      ? 'Sleep Score · Week $_pregnancyWeek'
                                      : 'Sleep Score',
                                  style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                                  _logs.isEmpty ? '—' : '$_score',
                          style: const TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                                  _status,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.magenta,
                          ),
                        ),
                                if (_latestLog != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '${_fmtHours(((_latestLog!['durationMinutes'] as num?)?.toInt() ?? 0) / 60.0)} · ${_prettyDate(_latestLog!['date']?.toString() ?? '')}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                      ],
                    ),
                  ),
                ),
                Image.asset(
                  'assets/images/bride_sleep_bed.png',
                  width: 118,
                  height: 118,
                  fit: BoxFit.contain,
                  errorBuilder: (_, error, stack) => Image.asset(
                    'assets/images/bride_sleep_moon.png',
                    width: 100,
                    height: 100,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),
                  if (_logs.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _StatChip(
                            label: 'Streak',
                            value: _streak == 0 ? '—' : '$_streak',
                            hint: _streak == 1 ? 'night' : 'nights',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatChip(
                            label: '7-day avg',
                            value: avgH == null
                                ? '—'
                                : '${avgH.toStringAsFixed(1)}h',
                            hint: avgS == null ? 'hours' : 'score $avgS',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatChip(
                            label: 'Sleep debt',
                            value: debt < 0.4
                                ? '0h'
                                : '${debt.toStringAsFixed(1)}h',
                            hint: 'vs ${_targetHours.toInt()}h goal',
                          ),
                        ),
                      ],
                    ),
                  ],
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This Week Overview',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                        Text(
                          _weekSummary,
                          style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 140,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(
                        width: 28,
                        child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                          children: [
                            _AxisLabel('12h'),
                            _AxisLabel('8h'),
                            _AxisLabel('4h'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: CustomPaint(
                          painter: _WeekBarsPainter(hours: _weekHours),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const SizedBox(width: 28),
                    for (final d in _days)
                      Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
                  if (_isPregnant) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.mistPink),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.softPink,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.pregnant_woman_rounded,
                              color: AppColors.magenta,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pregnancy tip · week $_pregnancyWeek',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _pregnancyTip,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.4,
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
                  ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.softPink,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.mistPink),
            ),
                    child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                        const Text(
                  'Sleep Insights',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                        const SizedBox(height: 6),
                Text(
                          _insightBody,
                          style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                        if (_showRecoveryCta) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const PregnantSleepRecoveryScreen(),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.magenta,
                                side: const BorderSide(
                                  color: AppColors.magenta,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Gentle recovery plan for today',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
              ],
            ),
          ),
                  if (recent.isNotEmpty) ...[
          const SizedBox(height: 22),
                    const Text(
                      'Recent logs',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final log in recent) ...[
                      _SleepLogTile(
                        title: _prettyDate(log['date']?.toString() ?? ''),
                        subtitle:
                            '${_fmtClock((log['bedHour'] as num?)?.toInt() ?? 22, (log['bedMinute'] as num?)?.toInt() ?? 0)} → ${_fmtClock((log['wakeHour'] as num?)?.toInt() ?? 6, (log['wakeMinute'] as num?)?.toInt() ?? 0)} · ${_fmtHours(((log['durationMinutes'] as num?)?.toInt() ?? 0) / 60.0)}',
                        score: (log['score'] as num?)?.toInt() ?? 0,
                        status: log['statusLabel']?.toString() ?? '',
                        onTap: () => _openLog(existing: log),
                        onDelete: () =>
                            _deleteLog(log['date']?.toString() ?? ''),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                  const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
                      onPressed: _saving
                          ? null
                          : () => _openLog(existing: _todayLog),
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : const Icon(Icons.add_rounded),
                      label: Text(
                        _loggedToday ? 'Update today’s sleep' : 'Log Sleep',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Saved to your account. Not a medical sleep study — '
                    'talk to your care team if sleep problems persist.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.hint,
  });

  final String label;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SleepLogTile extends StatelessWidget {
  const _SleepLogTile({
    required this.title,
    required this.subtitle,
    required this.score,
    required this.status,
    required this.onTap,
    required this.onDelete,
  });

  final String title;
  final String subtitle;
  final int score;
  final String status;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.softPink,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$score',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.magenta,
                  ),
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
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (status.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        status,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.magenta,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AxisLabel extends StatelessWidget {
  const _AxisLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: AppColors.skipGrey,
      ),
    );
  }
}

class _WeekBarsPainter extends CustomPainter {
  _WeekBarsPainter({required this.hours});

  final List<double> hours;

  @override
  void paint(Canvas canvas, Size size) {
    if (hours.isEmpty) return;
    const maxH = 12.0;
    const gap = 8.0;
    final barW = (size.width - gap * (hours.length - 1)) / hours.length;

    for (var i = 0; i < hours.length; i++) {
      final value = hours[i] <= 0 ? 0.35 : hours[i];
      final h = size.height * (value / maxH).clamp(0.04, 1.0);
      final x = i * (barW + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - h, barW, h),
        const Radius.circular(8),
      );
      final paint = Paint();
      if (hours[i] <= 0) {
        paint.color = AppColors.mistPink;
      } else {
        paint.shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.magentaBright, AppColors.magenta],
        ).createShader(Rect.fromLTWH(x, size.height - h, barW, h));
      }
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WeekBarsPainter oldDelegate) =>
      oldDelegate.hours != hours;
}
