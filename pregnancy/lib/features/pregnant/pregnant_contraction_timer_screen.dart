import 'dart:async';
import 'dart:math' as math;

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
const _kSoft = Color(0xFFFFF0F5);
const _kHero = 'assets/images/contraction_home_hero.png';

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

String _mmss(Duration d) {
  final total = d.inSeconds.clamp(0, 99 * 60 + 59);
  final m = total ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

String _clock(DateTime dt) {
  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m ${dt.hour >= 12 ? 'PM' : 'AM'}';
}

String _dayTitle(DateTime day) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final label = '${_months[day.month - 1]} ${day.day}, ${day.year}';
  if (day.year == today.year &&
      day.month == today.month &&
      day.day == today.day) {
    return 'Today, $label';
  }
  return label;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _contractionError(Object error) {
  try {
    return UserRepository.instance.messageFor(error);
  } catch (_) {
    return 'Could not update contraction timer.';
  }
}

class _Contraction {
  const _Contraction({
    required this.id,
    required this.startedAt,
    required this.duration,
    this.interval,
    this.intensity = 'Moderate',
  });

  final String id;
  final DateTime startedAt;
  final Duration duration;
  final Duration? interval;
  final String intensity;

  Map<String, dynamic> toMap() => {
    'id': id,
    'startedAtMs': startedAt.millisecondsSinceEpoch,
    'durationSeconds': duration.inSeconds,
    if (interval != null) 'intervalSeconds': interval!.inSeconds,
    'intensity': intensity,
  };

  factory _Contraction.fromMap(Map<String, dynamic> map) {
    final startedAtMs =
        (map['startedAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final secs = (map['durationSeconds'] as num?)?.toInt() ?? 0;
    final intervalSecs = (map['intervalSeconds'] as num?)?.toInt();
    return _Contraction(
      id: map['id']?.toString() ?? 'c_$startedAtMs',
      startedAt: DateTime.fromMillisecondsSinceEpoch(startedAtMs),
      duration: Duration(seconds: secs),
      interval: intervalSecs == null ? null : Duration(seconds: intervalSecs),
      intensity: map['intensity']?.toString() ?? 'Moderate',
    );
  }
}

class _SavedSession {
  const _SavedSession({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.waves,
  });

  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final List<_Contraction> waves;

  factory _SavedSession.fromMap(Map<String, dynamic> map) {
    final startedAtMs =
        (map['startedAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final endedAtMs = (map['endedAtMs'] as num?)?.toInt();
    final waves = <_Contraction>[];
    final raw = map['contractions'];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          waves.add(_Contraction.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }
    return _SavedSession(
      id: map['id']?.toString() ?? 'session_$startedAtMs',
      startedAt: DateTime.fromMillisecondsSinceEpoch(startedAtMs),
      endedAt: endedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(endedAtMs),
      waves: waves,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'startedAtMs': startedAt.millisecondsSinceEpoch,
    if (endedAt != null) 'endedAtMs': endedAt!.millisecondsSinceEpoch,
    'contractions': [for (final c in waves) c.toMap()],
  };
}

List<_Contraction> _withRecalcIntervals(List<_Contraction> newestFirst) {
  if (newestFirst.isEmpty) return const [];
  final chrono = newestFirst.reversed.toList();
  final rebuilt = <_Contraction>[];
  for (var i = 0; i < chrono.length; i++) {
    final w = chrono[i];
    rebuilt.add(
      _Contraction(
        id: w.id,
        startedAt: w.startedAt,
        duration: w.duration,
        interval: i == 0
            ? null
            : w.startedAt.difference(chrono[i - 1].startedAt),
        intensity: w.intensity,
      ),
    );
  }
  return rebuilt.reversed.toList();
}

Duration? _avgDuration(List<_Contraction> waves) {
  if (waves.isEmpty) return null;
  final sum = waves.fold<int>(0, (s, c) => s + c.duration.inSeconds);
  return Duration(seconds: (sum / waves.length).round());
}

Duration? _avgInterval(List<_Contraction> waves) {
  final gaps = waves.where((c) => c.interval != null).toList();
  if (gaps.isEmpty) return null;
  final sum = gaps.fold<int>(0, (s, c) => s + c.interval!.inSeconds);
  return Duration(seconds: (sum / gaps.length).round());
}

class PregnantContractionTimerScreen extends StatefulWidget {
  const PregnantContractionTimerScreen({super.key, this.journeyId});

  final String? journeyId;

  @override
  State<PregnantContractionTimerScreen> createState() =>
      _PregnantContractionTimerScreenState();
}

class _PregnantContractionTimerScreenState
    extends State<PregnantContractionTimerScreen> {
  bool _loading = true;
  bool _hasActive = false;

  String get _journeyId =>
      widget.journeyId ?? UserPreferences.instance.journeyId ?? 'pregnant';

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getContractionTracker(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      final active = data['activeSession'];
      var hasActive = false;
      if (active is Map) {
        final raw = active['contractions'];
        hasActive = raw is List && raw.isNotEmpty;
      }
      setState(() {
        _hasActive = hasActive;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openSession({required bool startImmediately}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ContractionSessionScreen(
          journeyId: _journeyId,
          startImmediately: startImmediately,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ContractionHistoryScreen(journeyId: _journeyId),
      ),
    );
    if (mounted) await _load();
  }

  void _openHowItWorks() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const _HowItWorksScreen()));
  }

  void _openContactGuide() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const _ContactCareScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return PregnantDatesGate(
      message:
          'Contraction timing uses your pregnancy week for context. Add your date to unlock it.',
      child: Scaffold(
        backgroundColor: _kBg,
        body: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.magenta),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    const _Header(title: 'Contraction Timer'),
                    const SizedBox(height: 4),
                    const _HomeHero(),
                    const SizedBox(height: 8),
                    _PrimaryButton(
                      label: _hasActive ? 'Resume Timer' : 'Start Timer',
                      icon: Icons.play_arrow_rounded,
                      onTap: () => _openSession(startImmediately: !_hasActive),
                    ),
                    const SizedBox(height: 14),
                    _MenuCard(
                      children: [
                        _MenuRow(
                          icon: Icons.assignment_add,
                          label: 'How it Works',
                          onTap: _openHowItWorks,
                        ),
                        _MenuRow(
                          icon: Icons.phone_outlined,
                          label: 'When to Contact Your Care Team',
                          onTap: _openContactGuide,
                        ),
                        _MenuRow(
                          icon: Icons.edit_calendar_outlined,
                          label: 'My Contraction History',
                          onTap: _openHistory,
                          showDivider: false,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const _CareTeamCard(),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ContractionSessionScreen extends StatefulWidget {
  const _ContractionSessionScreen({
    required this.journeyId,
    required this.startImmediately,
  });

  final String journeyId;
  final bool startImmediately;

  @override
  State<_ContractionSessionScreen> createState() =>
      _ContractionSessionScreenState();
}

class _ContractionSessionScreenState extends State<_ContractionSessionScreen> {
  bool _loading = true;
  bool _saving = false;
  bool _running = false;
  bool _paused = false;
  Duration _elapsed = Duration.zero;
  Duration _pausedElapsed = Duration.zero;
  DateTime? _waveStartedAt;
  Timer? _ticker;
  String? _sessionId;
  DateTime? _sessionStartedAt;
  List<_Contraction> _waves = [];
  List<_SavedSession> _pastSessions = [];
  String _markedIntensity = 'Moderate';

  int get _contractionNumber => _waves.length + (_running ? 1 : 0);

  _Contraction? get _last => _waves.isEmpty ? null : _waves.first;

  Duration? get _timeSinceLast {
    final last = _last;
    if (last == null) return null;
    if (_running && _waveStartedAt != null) {
      return _waveStartedAt!.difference(last.startedAt);
    }
    return DateTime.now().difference(last.startedAt);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getContractionTracker(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      final waves = <_Contraction>[];
      String? sessionId;
      DateTime? sessionStarted;
      final active = data['activeSession'];
      if (active is Map) {
        final raw = active['contractions'];
        if (raw is List) {
          for (final item in raw) {
            if (item is Map) {
              waves.add(_Contraction.fromMap(Map<String, dynamic>.from(item)));
            }
          }
        }
        sessionId = active['id']?.toString();
        final ms = (active['startedAtMs'] as num?)?.toInt();
        if (ms != null) {
          sessionStarted = DateTime.fromMillisecondsSinceEpoch(ms);
        }
      }
      final past = <_SavedSession>[];
      final sessions = data['sessions'];
      if (sessions is List) {
        for (final item in sessions) {
          if (item is Map) {
            past.add(_SavedSession.fromMap(Map<String, dynamic>.from(item)));
          }
        }
      }
      setState(() {
        _waves = waves;
        _sessionId = sessionId;
        _sessionStartedAt = sessionStarted;
        _pastSessions = past;
        _loading = false;
      });
      if (widget.startImmediately && !_running) {
        _startWave();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (widget.startImmediately && !_running) {
        _startWave();
      }
    }
  }

  Future<void> _persistActive() async {
    if (_waves.isEmpty) {
      _sessionId = null;
      _sessionStartedAt = null;
      await UserRepository.instance.clearContractionActiveSession(
        journeyId: widget.journeyId,
      );
      return;
    }
    final started = _sessionStartedAt ?? _waves.last.startedAt;
    final id = _sessionId ?? 'session_${started.millisecondsSinceEpoch}';
    _sessionId = id;
    _sessionStartedAt = started;
    await UserRepository.instance.saveContractionTracker(
      journeyId: widget.journeyId,
      tracker: {
        'sessions': [for (final s in _pastSessions) s.toMap()],
        'activeSession': {
          'id': id,
          'startedAtMs': started.millisecondsSinceEpoch,
          'contractions': [for (final c in _waves) c.toMap()],
        },
      },
    );
  }

  void _tick() {
    if (!mounted || !_running || _paused || _waveStartedAt == null) return;
    setState(() => _elapsed = DateTime.now().difference(_waveStartedAt!));
  }

  void _startWave() {
    HapticFeedback.mediumImpact();
    final now = DateTime.now();
    _waveStartedAt = now;
    _elapsed = Duration.zero;
    _pausedElapsed = Duration.zero;
    _paused = false;
    _markedIntensity = 'Moderate';
    _sessionId ??= 'session_${now.millisecondsSinceEpoch}';
    _sessionStartedAt ??= now;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
    setState(() => _running = true);
  }

  void _togglePause() {
    if (!_running) return;
    HapticFeedback.selectionClick();
    if (_paused) {
      _waveStartedAt = DateTime.now().subtract(_pausedElapsed);
      setState(() {
        _paused = false;
        _elapsed = _pausedElapsed;
      });
      return;
    }
    _pausedElapsed = _elapsed;
    setState(() => _paused = true);
  }

  Future<void> _stopWave() async {
    if (!_running) return;
    HapticFeedback.lightImpact();
    _ticker?.cancel();
    _ticker = null;
    final started = _waveStartedAt;
    final elapsed = _paused ? _pausedElapsed : _elapsed;
    if (started == null) {
      setState(() {
        _running = false;
        _paused = false;
        _elapsed = Duration.zero;
        _waveStartedAt = null;
      });
      return;
    }

    final prevStart = _waves.isEmpty ? null : _waves.first.startedAt;
    final wave = _Contraction(
      id: 'c_${started.millisecondsSinceEpoch}',
      startedAt: started,
      duration: elapsed,
      interval: prevStart == null ? null : started.difference(prevStart),
      intensity: _markedIntensity,
    );

    setState(() {
      _waves = [wave, ..._waves];
      _running = false;
      _paused = false;
      _elapsed = Duration.zero;
      _waveStartedAt = null;
      _saving = true;
    });

    try {
      await _persistActive();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_contractionError(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _markIntensity() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mark this contraction',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose how strong it feels.',
                  style: TextStyle(color: _kMuted),
                ),
                const SizedBox(height: 12),
                for (final label in const ['Mild', 'Moderate', 'Strong'])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _kText,
                      ),
                    ),
                    trailing: _markedIntensity == label
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.magenta,
                          )
                        : null,
                    onTap: () => Navigator.pop(context, label),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (choice == null || !mounted) return;
    setState(() => _markedIntensity = choice);
  }

  Future<void> _finishSession() async {
    if (_running || _saving || _waves.isEmpty) return;
    setState(() => _saving = true);
    try {
      await _persistActive();
      await UserRepository.instance.archiveContractionActiveSession(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_contractionError(error))));
    }
  }

  void _showInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Timing this contraction'),
        content: const Text(
          'Start when the contraction begins. Pause if you need a moment. Stop when it eases. Mark how strong it feels.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_elapsed.inMilliseconds / 120000).clamp(0.0, 1.0);
    final last = _last;
    final avgDur = _avgDuration(_waves);
    final avgGap = _avgInterval(_waves);
    final sessionCount = _waves.length + (_running ? 1 : 0);

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  _Header(
                    title: 'Contraction Timer',
                    trailing: IconButton(
                      onPressed: _showInfo,
                      icon: const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.magenta,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _contractionNumber == 0
                        ? 'Ready to time'
                        : 'Contraction #$_contractionNumber',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: SizedBox(
                      width: 220,
                      height: 220,
                      child: CustomPaint(
                        painter: _RingPainter(
                          progress: _running ? progress : 0,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Contraction',
                              style: TextStyle(
                                color: _kMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _running ? _mmss(_elapsed) : '0:00',
                              style: const TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w800,
                                color: _kText,
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _running
                                  ? (_paused ? 'Paused' : 'In Progress')
                                  : 'Ready',
                              style: const TextStyle(
                                color: AppColors.magenta,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (_running)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _RoundAction(
                          icon: _paused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          label: _paused ? 'Resume' : 'Pause',
                          onTap: _togglePause,
                        ),
                        _RoundAction(
                          icon: Icons.stop_rounded,
                          label: 'Stop',
                          filled: true,
                          onTap: _saving ? null : _stopWave,
                        ),
                        _RoundAction(
                          icon: Icons.flag_outlined,
                          label: 'Mark',
                          onTap: _markIntensity,
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        _PrimaryButton(
                          label: _waves.isEmpty
                              ? 'Start Contraction'
                              : 'Start Next Contraction',
                          icon: Icons.play_arrow_rounded,
                          onTap: _saving ? null : _startWave,
                        ),
                        if (_waves.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _OutlineButton(
                            label: _saving ? 'Saving…' : 'Finish Session',
                            onTap: _saving ? null : _finishSession,
                          ),
                        ],
                      ],
                    ),
                  const SizedBox(height: 18),
                  _StatCard(
                    icon: Icons.schedule_rounded,
                    title: 'Last Contraction',
                    rows: [
                      ('Duration', last == null ? '—' : _mmss(last.duration)),
                      (
                        'Time Since Last',
                        _timeSinceLast == null ? '—' : _mmss(_timeSinceLast!),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    icon: Icons.bar_chart_rounded,
                    title: 'This Session',
                    stacked: true,
                    rows: [
                      ('Total Contractions', '$sessionCount'),
                      ('Avg. Duration', avgDur == null ? '—' : _mmss(avgDur)),
                      (
                        'Avg. Time Between',
                        avgGap == null ? '—' : _mmss(avgGap),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _ContractionHistoryScreen extends StatefulWidget {
  const _ContractionHistoryScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_ContractionHistoryScreen> createState() =>
      _ContractionHistoryScreenState();
}

class _ContractionHistoryScreenState extends State<_ContractionHistoryScreen> {
  bool _loading = true;
  late DateTime _selectedDay;
  List<_SavedSession> _sessions = [];
  _SavedSession? _active;

  @override
  void initState() {
    super.initState();
    _selectedDay = _dateOnly(DateTime.now());
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getContractionTracker(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      final past = <_SavedSession>[];
      final sessions = data['sessions'];
      if (sessions is List) {
        for (final item in sessions) {
          if (item is Map) {
            past.add(_SavedSession.fromMap(Map<String, dynamic>.from(item)));
          }
        }
      }
      _SavedSession? active;
      final activeRaw = data['activeSession'];
      if (activeRaw is Map) {
        active = _SavedSession.fromMap(Map<String, dynamic>.from(activeRaw));
        if (active.waves.isEmpty) active = null;
      }
      setState(() {
        _sessions = past;
        _active = active;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<_Contraction> get _dayWaves {
    final waves = <_Contraction>[
      for (final session in _sessions)
        for (final wave in session.waves)
          if (_sameDay(wave.startedAt, _selectedDay)) wave,
      if (_active != null)
        for (final wave in _active!.waves)
          if (_sameDay(wave.startedAt, _selectedDay)) wave,
    ];
    waves.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return _withRecalcIntervals(waves);
  }

  Future<void> _pickDay() async {
    final today = _dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay.isAfter(today) ? today : _selectedDay,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: _kBg,
              onSurface: _kText,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDay = _dateOnly(picked));
  }

  Future<void> _share() async {
    final waves = _dayWaves.reversed.toList();
    final avgDur = _avgDuration(waves);
    final avgGap = _avgInterval(waves);
    await DoctorShare.present(
      context,
      subject: 'Contraction timing log for my care team',
      report: DoctorReport(
        title: 'Contraction Timing Log',
        clinicalFocus: 'Labor contraction timing / pattern',
        pregnancyWeek: UserPreferences.instance.currentPregnancyWeek,
        summary: [
          DoctorKv('Date', DoctorShare.date(_selectedDay)),
          DoctorKv('Contractions logged', '${waves.length}'),
          if (avgDur != null) DoctorKv('Avg duration', _mmss(avgDur)),
          if (avgGap != null) DoctorKv('Avg interval', _mmss(avgGap)),
        ],
        sections: [
          DoctorSection(
            title: 'Contractions',
            tableHeaders: const ['#', 'Time', 'Duration', 'Interval'],
            tableRows: [
              for (var i = 0; i < waves.length; i++)
                [
                  '${i + 1}',
                  DoctorShare.clock(waves[i].startedAt),
                  _mmss(waves[i].duration),
                  waves[i].interval == null ? '—' : _mmss(waves[i].interval!),
                ],
            ],
          ),
        ],
      ),
      emptyMessage: 'Nothing to share yet. Time a few contractions first.',
    );
  }

  Future<void> _deleteWave(_Contraction wave) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete contraction?'),
        content: const Text('Remove this contraction from history.'),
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
    if (ok != true) return;

    List<_SavedSession> nextSessions = [
      for (final session in _sessions)
        _SavedSession(
          id: session.id,
          startedAt: session.startedAt,
          endedAt: session.endedAt,
          waves: _withRecalcIntervals(
            session.waves.where((w) => w.id != wave.id).toList(),
          ),
        ),
    ].where((s) => s.waves.isNotEmpty).toList();

    _SavedSession? nextActive = _active;
    if (_active != null && _active!.waves.any((w) => w.id == wave.id)) {
      final waves = _withRecalcIntervals(
        _active!.waves.where((w) => w.id != wave.id).toList(),
      );
      nextActive = waves.isEmpty
          ? null
          : _SavedSession(
              id: _active!.id,
              startedAt: waves.last.startedAt,
              endedAt: _active!.endedAt,
              waves: waves,
            );
    }

    try {
      await UserRepository.instance.saveContractionTracker(
        journeyId: widget.journeyId,
        tracker: {
          'sessions': [for (final s in nextSessions) s.toMap()],
          if (nextActive != null) 'activeSession': nextActive.toMap(),
        },
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_contractionError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final waves = _dayWaves;
    final avgDur = _avgDuration(waves);
    final avgGap = _avgInterval(waves);

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: _Header(title: 'Contraction History'),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      children: [
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: _pickDay,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: _kBorder),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_month_outlined,
                                    color: AppColors.magenta,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _dayTitle(_selectedDay),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: _kText,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: _kMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _kBorder),
                          ),
                          child: Row(
                            children: [
                              _HistoryStat(
                                icon: Icons.monitor_heart_outlined,
                                value: '${waves.length}',
                                label: 'Contractions',
                              ),
                              _HistoryStat(
                                icon: Icons.schedule_rounded,
                                value: avgDur == null ? '—' : _mmss(avgDur),
                                label: 'Avg. Duration',
                              ),
                              _HistoryStat(
                                icon: Icons.timelapse_rounded,
                                value: avgGap == null ? '—' : _mmss(avgGap),
                                label: 'Avg. Interval',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (waves.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _kBorder),
                            ),
                            child: const Text(
                              'No contractions saved for this day.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: _kMuted),
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _kBorder),
                            ),
                            child: Column(
                              children: [
                                for (var i = 0; i < waves.length; i++) ...[
                                  InkWell(
                                    onLongPress: () => _deleteWave(waves[i]),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 28,
                                            height: 28,
                                            alignment: Alignment.center,
                                            decoration: const BoxDecoration(
                                              color: _kSoft,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Text(
                                              '${waves.length - i}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.magenta,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _clock(waves[i].startedAt),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: _kText,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: 52,
                                            child: Text(
                                              _mmss(waves[i].duration),
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: _kText,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: 52,
                                            child: Text(
                                              waves[i].interval == null
                                                  ? '—'
                                                  : _mmss(waves[i].interval!),
                                              textAlign: TextAlign.right,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: _kText,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (i < waves.length - 1)
                                    const Divider(height: 1, color: _kBorder),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: _OutlineButton(
                      label: 'Export / Share Report',
                      icon: Icons.ios_share_rounded,
                      onTap: _share,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _HowItWorksScreen extends StatelessWidget {
  const _HowItWorksScreen();

  @override
  Widget build(BuildContext context) {
    return const _GuideScreen(
      title: 'How it Works',
      points: [
        'Tap Start Timer when a contraction begins.',
        'Pause if you need a moment, then resume.',
        'Tap Stop when the contraction eases.',
        'The interval is the time from the start of one contraction to the start of the next.',
        'Finish the session when you want it saved in history.',
      ],
    );
  }
}

class _ContactCareScreen extends StatelessWidget {
  const _ContactCareScreen();

  @override
  Widget build(BuildContext context) {
    return const _GuideScreen(
      title: 'When to Contact Your Care Team',
      points: [
        'Contractions are regular, about 5 minutes apart, for 1 hour (first baby).',
        'Contractions are 3–5 minutes apart for 1 hour (if you’ve had a baby before).',
        'Your water breaks.',
        'You notice bleeding.',
        'You’re concerned at any time.',
      ],
    );
  }
}

class _GuideScreen extends StatelessWidget {
  const _GuideScreen({required this.title, required this.points});

  final String title;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _Header(title: title),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _kBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final point in points) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Icon(
                            Icons.circle,
                            size: 7,
                            color: AppColors.magenta,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            point,
                            style: const TextStyle(
                              height: 1.4,
                              color: _kText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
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

class _Header extends StatelessWidget {
  const _Header({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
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
        trailing ?? const SizedBox(width: 48),
      ],
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 292,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            right: -6,
            top: 18,
            bottom: 0,
            width: 188,
            child: Image(
              image: AssetImage(_kHero),
              fit: BoxFit.contain,
              alignment: Alignment.bottomRight,
            ),
          ),
          const Positioned(
            top: 0,
            right: 108,
            child: Icon(
              Icons.timer_outlined,
              color: AppColors.magenta,
              size: 34,
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 28, 156, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Track Your\nContractions',
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.08,
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Time, record and monitor your contractions to see the pattern.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: _kMuted,
                    fontWeight: FontWeight.w500,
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

class _CareTeamCard extends StatelessWidget {
  const _CareTeamCard();

  @override
  Widget build(BuildContext context) {
    const points = [
      'Contractions are regular, about 5 minutes apart, for 1 hour (first baby).',
      'Contractions are 3–5 minutes apart for 1 hour (if you’ve had a baby before).',
      'Your water breaks.',
      'You notice bleeding.',
      'You’re concerned at any time.',
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.medical_services_outlined, color: AppColors.magenta),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'When to Contact Your\nCare Team',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final point in points) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Icon(Icons.circle, size: 7, color: AppColors.magenta),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    point,
                    style: const TextStyle(
                      height: 1.35,
                      color: _kText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Column(children: children),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          minVerticalPadding: 12,
          leading: Icon(icon, color: AppColors.magenta),
          title: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: _kText,
              fontSize: 15,
            ),
          ),
          trailing: const Icon(Icons.chevron_right_rounded, color: _kMuted),
        ),
        if (showDivider)
          const Divider(height: 1, indent: 56, endIndent: 16, color: _kBorder),
      ],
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
      height: 54,
      child: FilledButton.icon(
        onPressed: onTap,
        icon: Icon(icon ?? Icons.play_arrow_rounded),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.magenta,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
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
      height: 52,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon ?? Icons.check_rounded),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.magenta,
          side: const BorderSide(color: AppColors.magenta),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            Material(
              color: filled ? AppColors.magenta : _kSoft,
              shape: const CircleBorder(),
              child: SizedBox(
                width: filled ? 72 : 58,
                height: filled ? 72 : 58,
                child: Icon(
                  icon,
                  color: filled ? Colors.white : AppColors.magenta,
                  size: filled ? 32 : 26,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.title,
    required this.rows,
    this.stacked = false,
  });

  final IconData icon;
  final String title;
  final List<(String, String)> rows;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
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
              Icon(icon, color: AppColors.magenta, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (stacked)
            for (final row in rows) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row.$1,
                      style: const TextStyle(
                        color: _kMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    row.$2,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ]
          else
            Row(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Container(width: 1, height: 42, color: _kBorder),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          rows[i].$1,
                          style: const TextStyle(
                            color: _kMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rows[i].$2,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _HistoryStat extends StatelessWidget {
  const _HistoryStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.magenta, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _kText,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: _kMuted),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    final track = Paint()
      ..color = const Color(0xFFF8D7E4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    final active = Paint()
      ..color = AppColors.magenta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      active,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
