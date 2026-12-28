import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kHero = 'assets/images/kick_hero_mom.png';
const _kFoot = 'assets/images/kick_icon_foot.png';
const _kCheck = 'assets/images/kick_icon_check.png';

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

String _longDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String _formatTime(DateTime at) {
  final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final m = at.minute.toString().padLeft(2, '0');
  final period = at.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $period';
}

String _clock(int totalSeconds) {
  final safe = totalSeconds.clamp(0, 99 * 3600);
  final m = (safe ~/ 60).toString().padLeft(2, '0');
  final s = (safe % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

String _durationLabel(int seconds) {
  if (seconds < 60) return '$seconds sec';
  final minutes = (seconds / 60).round().clamp(1, 24 * 60);
  return '$minutes min';
}

String _durationWords(int seconds) {
  if (seconds < 60) return '$seconds seconds';
  final minutes = (seconds / 60).round().clamp(1, 24 * 60);
  return minutes == 1 ? '1 minute' : '$minutes minutes';
}

String _kickError(Object error) {
  try {
    return UserRepository.instance.messageFor(error);
  } catch (_) {
    return 'Could not update kick counter.';
  }
}

class KickSession {
  const KickSession({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.kicks,
    required this.durationSeconds,
    required this.note,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;
  final int kicks;
  final int durationSeconds;
  final String note;

  Map<String, dynamic> toMap() => {
    'id': id,
    'startedAtMs': startedAt.millisecondsSinceEpoch,
    'endedAtMs': endedAt.millisecondsSinceEpoch,
    'kicks': kicks,
    'durationSeconds': durationSeconds,
    'reachedTen': kicks >= 10,
    'note': note,
  };

  factory KickSession.fromMap(Map<String, dynamic> map) {
    final startedAtMs =
        (map['startedAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final endedAtMs = (map['endedAtMs'] as num?)?.toInt() ?? startedAtMs;
    return KickSession(
      id: map['id']?.toString() ?? 'kick_$startedAtMs',
      startedAt: DateTime.fromMillisecondsSinceEpoch(startedAtMs),
      endedAt: DateTime.fromMillisecondsSinceEpoch(endedAtMs),
      kicks: (map['kicks'] as num?)?.toInt() ?? 0,
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
      note: map['note']?.toString() ?? '',
    );
  }

  KickSession copyWith({int? kicks, String? note}) {
    return KickSession(
      id: id,
      startedAt: startedAt,
      endedAt: endedAt,
      kicks: kicks ?? this.kicks,
      durationSeconds: durationSeconds,
      note: note ?? this.note,
    );
  }
}

class KickSettings {
  const KickSettings({
    required this.targetKicks,
    required this.reminderEnabled,
    required this.reminderHour,
    required this.reminderMinute,
  });

  final int targetKicks;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;

  TimeOfDay get reminderTime =>
      TimeOfDay(hour: reminderHour, minute: reminderMinute);

  Map<String, dynamic> toMap() => {
    'targetKicks': targetKicks,
    'reminderEnabled': reminderEnabled,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
  };

  factory KickSettings.fromMap(Map<String, dynamic> map) {
    return KickSettings(
      targetKicks: ((map['targetKicks'] as num?)?.toInt() ?? 10).clamp(1, 50),
      reminderEnabled: map['reminderEnabled'] == true,
      reminderHour: ((map['reminderHour'] as num?)?.toInt() ?? 21).clamp(0, 23),
      reminderMinute: ((map['reminderMinute'] as num?)?.toInt() ?? 0).clamp(
        0,
        59,
      ),
    );
  }

  KickSettings copyWith({
    int? targetKicks,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return KickSettings(
      targetKicks: targetKicks ?? this.targetKicks,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }
}

Future<KickSettings> _loadSettings(String journeyId) async {
  try {
    final data = await UserRepository.instance.getKickCounterSettings(
      journeyId: journeyId,
    );
    return KickSettings.fromMap(data);
  } catch (_) {
    return KickSettings.fromMap(const {});
  }
}

Future<void> _saveSettings(String journeyId, KickSettings settings) async {
  await UserRepository.instance.saveKickCounterSettings(
    journeyId: journeyId,
    settings: settings.toMap(),
  );
  try {
    await ReminderNotificationService.instance.syncFromRepository(
      journeyId: journeyId,
    );
  } catch (_) {}
}

Future<Map<String, dynamic>> _loadDay(String journeyId, [DateTime? day]) async {
  try {
    return await UserRepository.instance.getKickCounterDay(
      journeyId: journeyId,
      dateKey: day == null ? null : UserRepository.dailyTaskDateKey(day),
    );
  } catch (_) {
    return <String, dynamic>{'sessions': const [], 'activeSession': null};
  }
}

List<KickSession> _sessionsOf(Map<String, dynamic> day) {
  return [
    for (final item in ((day['sessions'] as List?) ?? const []))
      if (item is Map) KickSession.fromMap(Map<String, dynamic>.from(item)),
  ];
}

Future<List<KickSession>> _loadHistory(String journeyId, int days) async {
  try {
    final history = await UserRepository.instance.getKickCounterHistory(
      journeyId: journeyId,
      days: days,
    );
    final sessions = <KickSession>[];
    for (final day in history) {
      sessions.addAll(_sessionsOf(day));
    }
    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return sessions;
  } catch (_) {
    return const [];
  }
}

Future<void> _persistDay({
  required String journeyId,
  required DateTime day,
  required List<KickSession> sessions,
  Map<String, dynamic>? activeSession,
}) {
  return UserRepository.instance.saveKickCounterDay(
    journeyId: journeyId,
    dateKey: UserRepository.dailyTaskDateKey(day),
    sessions: [for (final s in sessions) s.toMap()],
    activeSession: activeSession,
  );
}

class PregnantKickCounterScreen extends StatefulWidget {
  const PregnantKickCounterScreen({super.key, this.journeyId = 'pregnant'});

  final String journeyId;

  @override
  State<PregnantKickCounterScreen> createState() =>
      _PregnantKickCounterScreenState();
}

class _PregnantKickCounterScreenState extends State<PregnantKickCounterScreen> {
  bool _loading = true;
  List<KickSession> _today = const [];
  Map<String, dynamic>? _active;
  KickSettings _settings = KickSettings.fromMap(const {});

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final day = await _loadDay(widget.journeyId);
    final settings = await _loadSettings(widget.journeyId);
    if (!mounted) return;
    final active = day['activeSession'];
    setState(() {
      _today = _sessionsOf(day);
      _active = active is Map ? Map<String, dynamic>.from(active) : null;
      _settings = settings;
      _loading = false;
    });
  }

  int get _totalKicks => _today.fold<int>(0, (sum, s) => sum + s.kicks);

  String get _lastSession {
    if (_today.isEmpty) return '—';
    return _durationLabel(_today.first.durationSeconds);
  }

  Future<void> _openCounting() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _CountingScreen(
          journeyId: widget.journeyId,
          targetKicks: _settings.targetKicks,
          active: _active,
        ),
      ),
    );
    await _load();
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _HistoryScreen(journeyId: widget.journeyId),
      ),
    );
    await _load();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            _SettingsScreen(journeyId: widget.journeyId, settings: _settings),
      ),
    );
    await _load();
  }

  DoctorReport _doctorReport() {
    return DoctorReport(
      title: 'Kick counter',
      sections: [
        DoctorSection(
          title: 'Today',
          paragraphs: [
            'Sessions: ${_today.length}',
            'Total kicks: $_totalKicks',
            'Daily target: ${_settings.targetKicks}',
          ],
          tableHeaders: const ['Time', 'Kicks', 'Duration', 'Note'],
          tableRows: [
            for (final s in _today)
              [
                _formatTime(s.startedAt),
                '${s.kicks}',
                _durationLabel(s.durationSeconds),
                s.note.isEmpty ? '—' : s.note,
              ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PregnantDatesGate(
      message:
          'Kick counting works best once your pregnancy week is set. Add your date to continue.',
      child: Scaffold(
        backgroundColor: _kBg,
        body: SafeArea(
          child: _loading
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
                      _Header(
                        title: 'Kick Counter',
                        onShare: () => DoctorShare.present(
                          context,
                          subject: 'Kick counter for my care team',
                          report: _doctorReport(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _HeroCard(),
                      const SizedBox(height: 14),
                      _StatsCard(
                        sessions: _today.length,
                        kicks: _totalKicks,
                        lastSession: _lastSession,
                      ),
                      const SizedBox(height: 16),
                      _PrimaryButton(
                        label: _active == null
                            ? 'Start Kick Count'
                            : 'Resume Kick Count',
                        icon: Icons.play_arrow_rounded,
                        onTap: _openCounting,
                      ),
                      const SizedBox(height: 12),
                      _LinkRow(
                        asset: _kFoot,
                        title: 'Kick History',
                        onTap: _openHistory,
                      ),
                      const SizedBox(height: 10),
                      _LinkRow(
                        icon: Icons.track_changes_rounded,
                        title: 'Settings & Target',
                        onTap: _openSettings,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _CountingScreen extends StatefulWidget {
  const _CountingScreen({
    required this.journeyId,
    required this.targetKicks,
    this.active,
  });

  final String journeyId;
  final int targetKicks;
  final Map<String, dynamic>? active;

  @override
  State<_CountingScreen> createState() => _CountingScreenState();
}

class _CountingScreenState extends State<_CountingScreen> {
  late DateTime _startedAt;
  late int _kicks;
  late int _elapsed;
  bool _paused = false;
  bool _finishing = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final active = widget.active;
    if (active != null) {
      _startedAt = DateTime.fromMillisecondsSinceEpoch(
        (active['startedAtMs'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      );
      _kicks = (active['kicks'] as num?)?.toInt() ?? 0;
      _elapsed = (active['elapsedSeconds'] as num?)?.toInt() ?? 0;
    } else {
      _startedAt = DateTime.now();
      _kicks = 0;
      _elapsed = 0;
    }
    _startTimer();
    _persistActive();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _paused || _finishing) return;
      setState(() => _elapsed += 1);
      if (_elapsed % 5 == 0) _persistActive();
    });
  }

  Future<void> _persistActive() async {
    try {
      final day = await _loadDay(widget.journeyId);
      await _persistDay(
        journeyId: widget.journeyId,
        day: DateTime.now(),
        sessions: _sessionsOf(day),
        activeSession: {
          'startedAtMs': _startedAt.millisecondsSinceEpoch,
          'kicks': _kicks,
          'elapsedSeconds': _elapsed,
        },
      );
    } catch (_) {}
  }

  Future<void> _clearActive() async {
    try {
      final day = await _loadDay(widget.journeyId);
      await _persistDay(
        journeyId: widget.journeyId,
        day: DateTime.now(),
        sessions: _sessionsOf(day),
      );
    } catch (_) {}
  }

  void _addKick() {
    if (_paused || _finishing) return;
    HapticFeedback.lightImpact();
    setState(() => _kicks += 1);
    _persistActive();
    if (_kicks >= widget.targetKicks) {
      _finish();
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    if (_kicks <= 0) {
      await _clearActive();
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() => _finishing = true);
    _timer?.cancel();
    final endedAt = DateTime.now();
    final session = KickSession(
      id: 'kick_${_startedAt.millisecondsSinceEpoch}',
      startedAt: _startedAt,
      endedAt: endedAt,
      kicks: _kicks,
      durationSeconds: _elapsed < 1 ? 1 : _elapsed,
      note: '',
    );
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            _CompleteScreen(journeyId: widget.journeyId, session: session),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      await _clearActive();
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() => _finishing = false);
    if (!_paused) _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_kicks / widget.targetKicks).clamp(0.0, 1.0);
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _persistActive();
      },
      child: Scaffold(
        backgroundColor: _kBg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              children: [
                const _Header(title: 'Kick Counter'),
                const SizedBox(height: 18),
                SizedBox(
                  width: 220,
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 220,
                        height: 220,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 12,
                          backgroundColor: const Color(0xFFF8D5E2),
                          color: AppColors.magenta,
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(_kFoot, width: 36, height: 36),
                          const SizedBox(height: 6),
                          const Text(
                            'Counting Kicks',
                            style: TextStyle(
                              color: _kMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '$_kicks',
                            style: const TextStyle(
                              fontSize: 52,
                              height: 1.05,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                            ),
                          ),
                          Text(
                            'of ${widget.targetKicks} kicks',
                            style: const TextStyle(color: _kMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _kBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 18,
                        color: AppColors.magenta,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Session Time   ${_clock(_elapsed)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _kText,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _addKick,
                  child: Container(
                    width: 148,
                    height: 148,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: _kBorder, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22C24D7F),
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Image.asset(_kFoot, width: 78, height: 78),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tap when you feel a kick',
                  style: TextStyle(color: _kMuted, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: _OutlineButton(
                        label: _paused ? 'Resume' : 'Pause',
                        icon: _paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        onTap: () {
                          setState(() => _paused = !_paused);
                          _persistActive();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _OutlineButton(
                        label: 'End',
                        icon: Icons.stop_rounded,
                        onTap: _finish,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompleteScreen extends StatefulWidget {
  const _CompleteScreen({required this.journeyId, required this.session});

  final String journeyId;
  final KickSession session;

  @override
  State<_CompleteScreen> createState() => _CompleteScreenState();
}

class _CompleteScreenState extends State<_CompleteScreen> {
  late KickSession _session;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _session = widget.session;
  }

  Future<void> _addNote() async {
    final note = await showDialog<String>(
      context: context,
      builder: (context) => _NoteDialog(
        title: 'Add Note',
        initial: _session.note,
        hint: 'How did the kicks feel?',
      ),
    );
    if (note == null || !mounted) return;
    setState(() => _session = _session.copyWith(note: note));
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await UserRepository.instance.addKickCounterSession(
        journeyId: widget.journeyId,
        session: _session.toMap(),
        dateKey: UserRepository.dailyTaskDateKey(_session.startedAt),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_kickError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            children: [
              const _Header(title: 'Kick Counter', close: true),
              const SizedBox(height: 18),
              Image.asset(_kCheck, width: 84, height: 84),
              const SizedBox(height: 14),
              const Text(
                'Session Complete',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'You counted ${_session.kicks} kicks\nin ${_durationWords(_session.durationSeconds)}.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _kMuted, height: 1.35),
              ),
              const SizedBox(height: 18),
              _InfoCard(
                rows: [
                  _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: _longDate(_session.startedAt),
                  ),
                  _InfoRow(
                    icon: Icons.schedule_rounded,
                    label: 'Duration',
                    value: _durationWords(_session.durationSeconds),
                  ),
                  _InfoRow(
                    asset: _kFoot,
                    label: 'Total Kicks',
                    value: '${_session.kicks}',
                  ),
                  if (_session.note.isNotEmpty)
                    _InfoRow(
                      icon: Icons.notes_rounded,
                      label: 'Note',
                      value: _session.note,
                    ),
                ],
              ),
              const Spacer(),
              _PrimaryButton(
                label: _saving ? 'Saving...' : 'Save Session',
                onTap: _saving ? null : _save,
              ),
              const SizedBox(height: 10),
              _OutlineButton(
                label: 'Add Note',
                icon: Icons.edit_outlined,
                onTap: _addNote,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryScreen extends StatefulWidget {
  const _HistoryScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<_HistoryScreen> {
  String _range = 'week';
  bool _loading = true;
  List<KickSession> _sessions = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  int get _days => switch (_range) {
    'month' => 31,
    'all' => 180,
    _ => 7,
  };

  Future<void> _load() async {
    final sessions = await _loadHistory(widget.journeyId, _days);
    if (!mounted) return;
    setState(() {
      _sessions = sessions;
      _loading = false;
    });
  }

  Future<void> _open(KickSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            _DetailsScreen(journeyId: widget.journeyId, session: session),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final kicks = _sessions.fold<int>(0, (sum, s) => sum + s.kicks);
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: _Header(title: 'Kick History'),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  _RangeChip(
                    label: 'This Week',
                    selected: _range == 'week',
                    onTap: () {
                      setState(() {
                        _range = 'week';
                        _loading = true;
                      });
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  _RangeChip(
                    label: 'This Month',
                    selected: _range == 'month',
                    onTap: () {
                      setState(() {
                        _range = 'month';
                        _loading = true;
                      });
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  _RangeChip(
                    label: 'All',
                    selected: _range == 'all',
                    onTap: () {
                      setState(() {
                        _range = 'all';
                        _loading = true;
                      });
                      _load();
                    },
                  ),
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
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        _SummaryCard(
                          sessions: _sessions.length,
                          kicks: kicks,
                          bars: _weekBars(_sessions),
                        ),
                        const SizedBox(height: 12),
                        if (_sessions.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 28),
                            child: Text(
                              'No kick sessions yet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: _kMuted),
                            ),
                          )
                        else
                          for (final session in _sessions) ...[
                            _SessionTile(
                              session: session,
                              onTap: () => _open(session),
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

List<int> _weekBars(List<KickSession> sessions) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(Duration(days: today.weekday - 1));
  final bars = List<int>.filled(7, 0);
  for (final session in sessions) {
    final day = DateTime(
      session.startedAt.year,
      session.startedAt.month,
      session.startedAt.day,
    );
    final index = day.difference(start).inDays;
    if (index >= 0 && index < 7) bars[index] += session.kicks;
  }
  return bars;
}

class _DetailsScreen extends StatefulWidget {
  const _DetailsScreen({required this.journeyId, required this.session});

  final String journeyId;
  final KickSession session;

  @override
  State<_DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<_DetailsScreen> {
  late KickSession _session;

  @override
  void initState() {
    super.initState();
    _session = widget.session;
  }

  Future<void> _edit() async {
    final note = await showDialog<String>(
      context: context,
      builder: (context) => _NoteDialog(
        title: 'Edit note',
        initial: _session.note,
        hint: 'Add a note',
      ),
    );
    if (note == null) return;
    final updated = _session.copyWith(note: note);
    try {
      final day = await _loadDay(widget.journeyId, _session.startedAt);
      final sessions = [
        for (final item in _sessionsOf(day))
          if (item.id == updated.id) updated else item,
      ];
      await _persistDay(
        journeyId: widget.journeyId,
        day: _session.startedAt,
        sessions: sessions,
        activeSession: day['activeSession'] is Map
            ? Map<String, dynamic>.from(day['activeSession'] as Map)
            : null,
      );
      if (mounted) setState(() => _session = updated);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_kickError(error))));
    }
  }

  Future<void> _delete() async {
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
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.magenta),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final day = await _loadDay(widget.journeyId, _session.startedAt);
      final sessions = _sessionsOf(
        day,
      ).where((item) => item.id != _session.id).toList();
      await _persistDay(
        journeyId: widget.journeyId,
        day: _session.startedAt,
        sessions: sessions,
        activeSession: day['activeSession'] is Map
            ? Map<String, dynamic>.from(day['activeSession'] as Map)
            : null,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_kickError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            children: [
              const _Header(title: 'Session Details'),
              const SizedBox(height: 18),
              Image.asset(_kFoot, width: 72, height: 72),
              const SizedBox(height: 8),
              Text(
                '${_session.kicks} Kicks',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
              const SizedBox(height: 16),
              _InfoCard(
                rows: [
                  _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: _longDate(_session.startedAt),
                  ),
                  _InfoRow(
                    icon: Icons.schedule_rounded,
                    label: 'Duration',
                    value: _durationLabel(_session.durationSeconds),
                  ),
                  _InfoRow(
                    icon: Icons.access_time_rounded,
                    label: 'Time',
                    value: _formatTime(_session.startedAt),
                  ),
                  _InfoRow(
                    icon: Icons.notes_rounded,
                    label: 'Note',
                    value: _session.note.isEmpty ? 'No note' : _session.note,
                  ),
                ],
              ),
              const Spacer(),
              _OutlineButton(
                label: 'Edit',
                icon: Icons.edit_outlined,
                onTap: _edit,
              ),
              const SizedBox(height: 10),
              _OutlineButton(
                label: 'Delete',
                icon: Icons.delete_outline_rounded,
                onTap: _delete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsScreen extends StatefulWidget {
  const _SettingsScreen({required this.journeyId, required this.settings});

  final String journeyId;
  final KickSettings settings;

  @override
  State<_SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<_SettingsScreen> {
  late KickSettings _settings;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _settings = widget.settings;
  }

  Future<void> _persist(KickSettings next) async {
    setState(() {
      _settings = next;
      _saving = true;
    });
    try {
      await _saveSettings(widget.journeyId, next);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_kickError(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickTarget() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Daily Target',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
              ),
              for (final value in const [6, 8, 10, 12, 15])
                ListTile(
                  title: Text('$value kicks'),
                  trailing: value == _settings.targetKicks
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppColors.magenta,
                        )
                      : null,
                  onTap: () => Navigator.pop(context, value),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null) return;
    await _persist(_settings.copyWith(targetKicks: picked));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _settings.reminderTime,
    );
    if (picked == null) return;
    await _persist(
      _settings.copyWith(
        reminderHour: picked.hour,
        reminderMinute: picked.minute,
      ),
    );
  }

  String get _timeLabel {
    final now = DateTime.now();
    return _formatTime(
      DateTime(
        now.year,
        now.month,
        now.day,
        _settings.reminderHour,
        _settings.reminderMinute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const _Header(title: 'Settings & Target'),
            const SizedBox(height: 16),
            _SettingsTile(
              icon: Icons.track_changes_rounded,
              title: 'Daily Target',
              subtitle: 'Typical recommendation is\n10 kicks in 2 hours',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_settings.targetKicks} kicks',
                    style: const TextStyle(
                      color: AppColors.magenta,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _kMuted),
                ],
              ),
              onTap: _saving ? null : _pickTarget,
            ),
            const SizedBox(height: 10),
            _SettingsTile(
              icon: Icons.notifications_none_rounded,
              title: 'Reminder',
              subtitle: 'A gentle reminder to do\nyour kick count.',
              trailing: Switch(
                value: _settings.reminderEnabled,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.magenta,
                onChanged: _saving
                    ? null
                    : (value) =>
                          _persist(_settings.copyWith(reminderEnabled: value)),
              ),
            ),
            const SizedBox(height: 10),
            _SettingsTile(
              icon: Icons.schedule_rounded,
              title: 'Reminder Time',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _timeLabel,
                    style: const TextStyle(
                      color: AppColors.magenta,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _kMuted),
                ],
              ),
              onTap: _saving ? null : _pickTime,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFE8F0),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: AppColors.magenta),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tip',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'You can count kicks when your baby is usually active, often after a meal or during rest.',
                          style: TextStyle(color: _kMuted, height: 1.35),
                        ),
                      ],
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

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({
    required this.title,
    required this.initial,
    required this.hint,
  });

  final String title;
  final String initial;
  final String hint;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        maxLines: 3,
        decoration: InputDecoration(hintText: widget.hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, this.onShare, this.close = false});

  final String title;
  final VoidCallback? onShare;
  final bool close;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Icon(
            close ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _kText,
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _kText,
            ),
          ),
        ),
        if (onShare != null)
          IconButton(
            onPressed: onShare,
            icon: const Icon(Icons.ios_share_rounded, color: _kText),
          )
        else
          const SizedBox(width: 48),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 168,
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          const Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(4, 8, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Track your baby's movements",
                    style: TextStyle(
                      fontSize: 22,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Count your baby\'s kicks and keep a daily record for peace of mind.',
                    style: TextStyle(color: _kMuted, height: 1.3),
                  ),
                ],
              ),
            ),
          ),
          Image.asset(_kHero, height: 168, fit: BoxFit.cover),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({
    required this.sessions,
    required this.kicks,
    required this.lastSession,
  });

  final int sessions;
  final int kicks;
  final String lastSession;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          _Stat(
            icon: Icons.calendar_today_outlined,
            label: 'Today',
            value: sessions == 1 ? '1 session' : '$sessions sessions',
          ),
          _Stat(asset: _kFoot, label: 'Total Kicks', value: '$kicks'),
          _Stat(
            icon: Icons.schedule_rounded,
            label: 'Last Session',
            value: lastSession,
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    this.icon,
    this.asset,
  });

  final String label;
  final String value;
  final IconData? icon;
  final String? asset;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          if (asset != null)
            Image.asset(asset!, width: 22, height: 22)
          else
            Icon(icon, size: 20, color: AppColors.magenta),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: _kMuted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.title,
    required this.onTap,
    this.icon,
    this.asset,
  });

  final String title;
  final VoidCallback onTap;
  final IconData? icon;
  final String? asset;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              if (asset != null)
                Image.asset(asset!, width: 28, height: 28)
              else
                Icon(icon, color: AppColors.magenta),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _kText,
                  ),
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

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.magenta,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 6),
            ],
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.magenta,
          side: const BorderSide(color: _kBorder),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18),
              const SizedBox(width: 6),
            ],
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});

  final List<_InfoRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kBorder),
      ),
      child: Column(children: rows),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.icon,
    this.asset,
  });

  final String label;
  final String value;
  final IconData? icon;
  final String? asset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          if (asset != null)
            Image.asset(asset!, width: 22, height: 22)
          else
            Icon(icon, size: 18, color: AppColors.magenta),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: _kMuted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.magenta : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? AppColors.magenta : _kBorder),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : _kText,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.sessions,
    required this.kicks,
    required this.bars,
  });

  final int sessions;
  final int kicks;
  final List<int> bars;

  @override
  Widget build(BuildContext context) {
    final maxBar = bars.fold<int>(1, (m, v) => v > m ? v : m);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Image.asset(_kFoot, width: 36, height: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Weekly Summary',
                  style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
                ),
                Text(
                  '$sessions sessions · $kicks kicks',
                  style: const TextStyle(color: _kMuted),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 72,
            height: 36,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final value in bars)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: Container(
                        height: 8 + (28 * value / maxBar),
                        decoration: BoxDecoration(
                          color: AppColors.magenta.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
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

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, required this.onTap});

  final KickSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(_kFoot, width: 34, height: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _longDate(session.startedAt),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    Text(
                      '${session.kicks} kicks · ${_durationLabel(session.durationSeconds)}',
                      style: const TextStyle(color: _kMuted),
                    ),
                  ],
                ),
              ),
              Text(
                _formatTime(session.startedAt),
                style: const TextStyle(
                  color: _kMuted,
                  fontWeight: FontWeight.w600,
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

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.trailing,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.magenta),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: const TextStyle(color: _kMuted, height: 1.3),
                      ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}
