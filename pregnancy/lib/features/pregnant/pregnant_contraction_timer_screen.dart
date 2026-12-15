import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';

abstract final class _C {
  static const bg = Color(0xFFFFF9F5);
  static const peach = Color(0xFFFFE8DC);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const white = Colors.white;
  static const line = Color(0xFFFFD2C2);
  static const teal = Color(0xFF2F8F8A);
  static const urgent = Color(0xFFD64545);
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
    final startedAtMs = (map['startedAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final secs = (map['durationSeconds'] as num?)?.toInt() ?? 0;
    final intervalSecs = (map['intervalSeconds'] as num?)?.toInt();
    return _Contraction(
      id: map['id']?.toString() ?? 'c_$startedAtMs',
      startedAt: DateTime.fromMillisecondsSinceEpoch(startedAtMs),
      duration: Duration(seconds: secs),
      interval:
          intervalSecs == null ? null : Duration(seconds: intervalSecs),
      intensity: map['intensity']?.toString() ?? _feelFor(Duration(seconds: secs)),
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

  int get count => waves.length;

  Duration? get avgLength {
    if (waves.isEmpty) return null;
    final sum = waves.fold<int>(0, (s, c) => s + c.duration.inSeconds);
    return Duration(seconds: (sum / waves.length).round());
  }

  Duration? get avgApart {
    final gaps = waves.where((c) => c.interval != null).toList();
    if (gaps.isEmpty) return null;
    final sum = gaps.fold<int>(0, (s, c) => s + c.interval!.inSeconds);
    return Duration(seconds: (sum / gaps.length).round());
  }

  factory _SavedSession.fromMap(Map<String, dynamic> map) {
    final startedAtMs = (map['startedAtMs'] as num?)?.toInt() ??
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
}

String _feelFor(Duration d) {
  if (d.inSeconds < 40) return 'Mild';
  if (d.inSeconds < 70) return 'Moderate';
  return 'Strong';
}

String _mmss(Duration d) {
  final total = d.inSeconds.clamp(0, 99 * 60 + 59);
  return '${(total ~/ 60).toString().padLeft(2, '0')}:'
      '${(total % 60).toString().padLeft(2, '0')}';
}

String _friendlyGap(Duration? d) {
  if (d == null) return '—';
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  if (m == 0) return '${s}s apart';
  if (s == 0) return '~$m min apart';
  return '~$m min ${s}s apart';
}

String _clock(DateTime dt) {
  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m ${dt.hour >= 12 ? 'PM' : 'AM'}';
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class PregnantContractionTimerScreen extends StatefulWidget {
  const PregnantContractionTimerScreen({
    super.key,
    this.journeyId,
  });

  final String? journeyId;

  @override
  State<PregnantContractionTimerScreen> createState() =>
      _PregnantContractionTimerScreenState();
}

class _PregnantContractionTimerScreenState
    extends State<PregnantContractionTimerScreen> {
  bool _loading = true;
  bool _saving = false;
  bool _running = false;
  Duration _elapsed = Duration.zero;
  DateTime? _waveStartedAt;
  Timer? _ticker;
  String? _sessionId;
  DateTime? _sessionStartedAt;
  List<_Contraction> _waves = [];
  List<_SavedSession> _pastSessions = [];
  final _listCtrl = ScrollController();

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'pregnant';

  DateTime get _todayDate {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  /// Saved sessions from today only (shown on the timer screen).
  List<_SavedSession> get _todaysSessions => _pastSessions
      .where((s) => _sameDay(s.startedAt, _todayDate))
      .toList();

  List<_Contraction> get _lastHour {
    final cut = DateTime.now().subtract(const Duration(hours: 1));
    return _waves.where((c) => c.startedAt.isAfter(cut)).toList();
  }

  Duration? get _avgLength {
    final list = _lastHour.isNotEmpty ? _lastHour : _waves;
    if (list.isEmpty) return null;
    final sum = list.fold<int>(0, (s, c) => s + c.duration.inSeconds);
    return Duration(seconds: (sum / list.length).round());
  }

  Duration? get _avgApart {
    final list = (_lastHour.isNotEmpty ? _lastHour : _waves)
        .where((c) => c.interval != null)
        .toList();
    if (list.isEmpty) return null;
    final sum = list.fold<int>(0, (s, c) => s + c.interval!.inSeconds);
    return Duration(seconds: (sum / list.length).round());
  }

  String get _tipHeadline {
    if (_running) return 'Breathe through this wave';
    if (_waves.isEmpty) return 'Tap Start when a contraction begins';
    final window = _lastHour;
    final avgDur = _avgLength?.inSeconds ?? 0;
    final avgGap = _avgApart?.inSeconds ?? 99999;
    if (window.length >= 6 &&
        avgGap > 0 &&
        avgGap <= 5 * 60 &&
        avgDur >= 50) {
      return 'Call your care team (5-1-1 pattern)';
    }
    if (window.length >= 4 && avgGap <= 8 * 60 && avgDur >= 45) {
      return 'Getting more regular — keep timing';
    }
    return 'Keep tracking and rest between waves';
  }

  String get _tipBody {
    if (_running) {
      return 'Slow inhale through your nose, longer exhale. Tap Stop when it eases.';
    }
    if (_waves.isEmpty) {
      return 'One tap to start, one tap to stop. We’ll track length and how far apart.';
    }
    final window = _lastHour;
    final avgDur = _avgLength?.inSeconds ?? 0;
    final avgGap = _avgApart?.inSeconds ?? 99999;
    if (window.length >= 6 &&
        avgGap > 0 &&
        avgGap <= 5 * 60 &&
        avgDur >= 50) {
      return 'About every 5 minutes, lasting ~1 minute, for around an hour. Share this log when you call.';
    }
    if (window.length >= 4 && avgGap <= 8 * 60 && avgDur >= 45) {
      return 'Waves are closer and lasting longer. Stay hydrated and be ready to call if this continues.';
    }
    return 'Sip water, change position, and call anytime something feels wrong.';
  }

  bool get _tipUrgent {
    final window = _lastHour;
    final avgDur = _avgLength?.inSeconds ?? 0;
    final avgGap = _avgApart?.inSeconds ?? 99999;
    return !_running &&
        window.length >= 6 &&
        avgGap > 0 &&
        avgGap <= 5 * 60 &&
        avgDur >= 50;
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _listCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getContractionTracker(
        journeyId: _journeyId,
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
        // Stale empty active sessions should not keep resurrecting on refresh.
        if (waves.isEmpty) {
          unawaited(
            UserRepository.instance.clearContractionActiveSession(
              journeyId: _journeyId,
            ),
          );
        } else {
          sessionId = active['id']?.toString();
          final ms = (active['startedAtMs'] as num?)?.toInt();
          if (ms != null) {
            sessionStarted = DateTime.fromMillisecondsSinceEpoch(ms);
          }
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
        // Don't resurrect a running timer from a refresh.
        if (!_running) {
          _elapsed = Duration.zero;
          _waveStartedAt = null;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Map<String, dynamic> _sessionToMap(_SavedSession s) => {
        'id': s.id,
        'startedAtMs': s.startedAt.millisecondsSinceEpoch,
        if (s.endedAt != null) 'endedAtMs': s.endedAt!.millisecondsSinceEpoch,
        'contractions': [for (final c in s.waves) c.toMap()],
      };

  /// Newest-first list → recalc start-to-start intervals.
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

  Future<void> _persistTracker({
    required List<_SavedSession> sessions,
    List<_Contraction>? activeWaves,
    String? activeId,
    DateTime? activeStarted,
  }) async {
    final waves = activeWaves ?? _waves;
    final tracker = <String, dynamic>{
      'sessions': [for (final s in sessions) _sessionToMap(s)],
    };
    if (waves.isNotEmpty) {
      final started = activeStarted ??
          _sessionStartedAt ??
          waves.last.startedAt;
      final id = activeId ??
          _sessionId ??
          'session_${started.millisecondsSinceEpoch}';
      tracker['activeSession'] = {
        'id': id,
        'startedAtMs': started.millisecondsSinceEpoch,
        'contractions': [for (final c in waves) c.toMap()],
      };
    }
    await UserRepository.instance.saveContractionTracker(
      journeyId: _journeyId,
      tracker: tracker,
    );
  }

  Future<void> _persistActive() async {
    if (_waves.isEmpty) {
      _sessionId = null;
      _sessionStartedAt = null;
      await UserRepository.instance.clearContractionActiveSession(
        journeyId: _journeyId,
      );
      return;
    }
    final started = _sessionStartedAt ?? _waves.last.startedAt;
    final id = _sessionId ?? 'session_${started.millisecondsSinceEpoch}';
    _sessionId = id;
    _sessionStartedAt = started;
    await _persistTracker(
      sessions: _pastSessions,
      activeWaves: _waves,
      activeId: id,
      activeStarted: started,
    );
  }

  void _toggle() {
    if (_running) {
      unawaited(_stopWave());
    } else {
      _startWave();
    }
  }

  void _startWave() {
    HapticFeedback.mediumImpact();
    final now = DateTime.now();
    _waveStartedAt = now;
    _elapsed = Duration.zero;
    _sessionId ??= 'session_${now.millisecondsSinceEpoch}';
    _sessionStartedAt ??= now;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted || _waveStartedAt == null) return;
      setState(() => _elapsed = DateTime.now().difference(_waveStartedAt!));
    });
    setState(() => _running = true);
  }

  Future<void> _stopWave() async {
    HapticFeedback.lightImpact();
    _ticker?.cancel();
    _ticker = null;
    final started = _waveStartedAt;
    final elapsed = _elapsed;
    if (started == null) {
      setState(() {
        _running = false;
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
      intensity: _feelFor(elapsed),
    );

    setState(() {
      _waves = [wave, ..._waves];
      _running = false;
      _elapsed = Duration.zero;
      _waveStartedAt = null;
      _saving = true;
    });

    try {
      await _persistActive();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _undoLast() async {
    if (_running || _waves.isEmpty || _saving) return;
    await _deleteActiveWave(_waves.first.id);
  }

  Future<void> _deleteActiveWave(String waveId) async {
    if (_running || _saving) return;
    final next = _withRecalcIntervals(
      _waves.where((w) => w.id != waveId).toList(),
    );
    setState(() {
      _waves = next;
      if (next.isEmpty) {
        _sessionId = null;
        _sessionStartedAt = null;
      }
      _saving = true;
    });
    try {
      await _persistActive();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _discardActiveSession() async {
    if (_running || _saving || (_waves.isEmpty && _sessionId == null)) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _C.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Discard this session?',
          style: TextStyle(color: _C.ink, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Unsaved contractions will be removed and won’t appear in history.',
          style: TextStyle(color: _C.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep', style: TextStyle(color: _C.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Discard',
              style: TextStyle(color: _C.urgent, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    _ticker?.cancel();
    setState(() {
      _waves = [];
      _sessionId = null;
      _sessionStartedAt = null;
      _running = false;
      _elapsed = Duration.zero;
      _waveStartedAt = null;
      _saving = true;
    });
    try {
      await UserRepository.instance.clearContractionActiveSession(
        journeyId: _journeyId,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _endSession() async {
    if (_running || _saving || _waves.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _C.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Save this session?',
          style: TextStyle(color: _C.ink, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'We’ll keep your ${_waves.length} contraction'
          '${_waves.length == 1 ? '' : 's'} in history for this day.',
          style: const TextStyle(color: _C.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep going', style: TextStyle(color: _C.muted)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: _C.magenta),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await _persistActive();
      await UserRepository.instance.archiveContractionActiveSession(
        journeyId: _journeyId,
      );
      await _load();
      if (!mounted) return;
      setState(() {
        _waves = [];
        _sessionId = null;
        _sessionStartedAt = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session saved'),
          behavior: SnackBarBehavior.floating,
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

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ContractionHistoryScreen(journeyId: _journeyId),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _deleteSession(_SavedSession session) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete session?'),
        content: Text(
          'Remove ${session.count} contraction'
          '${session.count == 1 ? '' : 's'} from history?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: _C.urgent)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final next = _pastSessions.where((s) => s.id != session.id).toList();
    setState(() {
      _pastSessions = next;
      _saving = true;
    });
    try {
      await _persistTracker(sessions: next);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteHistoryWave(
    _SavedSession session,
    String waveId,
  ) async {
    final nextWaves = _withRecalcIntervals(
      session.waves.where((w) => w.id != waveId).toList(),
    );
    late final List<_SavedSession> nextSessions;
    if (nextWaves.isEmpty) {
      nextSessions = _pastSessions.where((s) => s.id != session.id).toList();
    } else {
      nextSessions = [
        for (final s in _pastSessions)
          if (s.id == session.id)
            _SavedSession(
              id: s.id,
              startedAt: nextWaves.last.startedAt,
              endedAt: s.endedAt,
              waves: nextWaves,
            )
          else
            s,
      ];
    }
    setState(() {
      _pastSessions = nextSessions;
      _saving = true;
    });
    try {
      await _persistTracker(sessions: nextSessions);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _waves.isEmpty ? null : _waves.first;
    final tipColor = _tipUrgent
        ? _C.urgent
        : _running
            ? _C.coral
            : _C.teal;

    return PregnantDatesGate(
      message:
          'Contraction timing uses your pregnancy week for context. Add your date to unlock it.',
      child: Scaffold(
        backgroundColor: _C.bg,
        appBar: AppBar(
          backgroundColor: _C.bg,
          elevation: 0,
          foregroundColor: _C.ink,
          title: const Text(
            'Contraction Timer',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          centerTitle: true,
          actions: [
            if (_waves.isNotEmpty || _sessionId != null)
              IconButton(
                tooltip: 'Discard session',
                onPressed: _saving || _running ? null : _discardActiveSession,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            IconButton(
              tooltip: 'History',
              onPressed: _loading ? null : _openHistory,
              icon: const Icon(Icons.history_rounded),
            ),
          ],
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _C.magenta),
              )
            : RefreshIndicator(
                color: _C.magenta,
                onRefresh: _load,
                child: ListView(
                  controller: _listCtrl,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    Text(
                      _running
                          ? 'Contraction on — tap STOP when it eases'
                          : 'Tap START when a contraction begins',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _C.muted,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Semantics(
                        button: true,
                        label: _running
                            ? 'Stop contraction'
                            : 'Start contraction',
                        child: GestureDetector(
                          onTap: _saving ? null : _toggle,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: 210,
                            height: 210,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: _running
                                    ? const [Color(0xFFE88A68), _C.coral]
                                    : const [Color(0xFFD66A98), _C.magenta],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (_running ? _C.coral : _C.magenta)
                                      .withValues(alpha: 0.35),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _running ? 'STOP' : 'START',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                    color: _C.white.withValues(alpha: 0.92),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _running ? _mmss(_elapsed) : '00:00',
                                  style: const TextStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w900,
                                    color: _C.white,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _running ? 'Tap when it eases' : 'One tap',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _C.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: _C.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _C.line),
                      ),
                      child: Row(
                        children: [
                          _SnapStat(
                            label: 'Lasted',
                            value: last == null ? '—' : _mmss(last.duration),
                          ),
                          _SnapStat(
                            label: 'Apart',
                            value: last?.interval == null
                                ? '—'
                                : _friendlyGap(last!.interval),
                            small: last?.interval != null,
                          ),
                          _SnapStat(
                            label: 'Count',
                            value: '${_waves.length}',
                          ),
                        ],
                      ),
                    ),
                    if (_waves.isNotEmpty && !_running) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Avg ${_avgLength == null ? '—' : _mmss(_avgLength!)}'
                        ' · ${_friendlyGap(_avgApart)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _C.muted,
                        ),
                      ),
                    ],
                    // Guidance only when it matters (running or urgent)
                    if (_running || _tipUrgent) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _C.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: tipColor.withValues(alpha: 0.45),
                            width: _tipUrgent ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tipHeadline,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: tipColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _tipBody,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                fontWeight: FontWeight.w500,
                                color: _C.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_waves.isNotEmpty && !_running) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: _saving ? null : _endSession,
                          style: FilledButton.styleFrom(
                            backgroundColor: _C.magenta,
                            foregroundColor: _C.white,
                            disabledBackgroundColor:
                                _C.magenta.withValues(alpha: 0.35),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _saving ? 'Saving…' : 'Save session',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: _saving ? null : _undoLast,
                        style: TextButton.styleFrom(
                          foregroundColor: _C.muted,
                        ),
                        child: const Text(
                          'Undo last contraction',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                    if (_waves.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'This session',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: _C.ink,
                              ),
                            ),
                          ),
                          Text(
                            '${_waves.length} logged',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _C.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0;
                          i < _waves.length && i < 3;
                          i++)
                        _WaveTile(
                          number: _waves.length - i,
                          wave: _waves[i],
                          onDelete: _running || _saving
                              ? null
                              : () => _deleteActiveWave(_waves[i].id),
                        ),
                      if (_waves.length > 3)
                        Text(
                          '+ ${_waves.length - 3} more — save to keep them in History',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: _C.muted,
                          ),
                        ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Today",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _C.ink,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _loading ? null : _openHistory,
                          style: TextButton.styleFrom(
                            foregroundColor: _C.magenta,
                          ),
                          child: const Text(
                            'History',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    if (_todaysSessions.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _C.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _C.line),
                        ),
                        child: const Text(
                          'No saved sessions yet. Time a few waves, then tap Save session.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: _C.muted,
                          ),
                        ),
                      )
                    else
                      for (final s in _todaysSessions.take(2)) ...[
                        _HistorySessionCard(
                          session: s,
                          onDeleteSession:
                              _saving ? null : () => _deleteSession(s),
                          onDeleteWave: _saving
                              ? null
                              : (waveId) => _deleteHistoryWave(s, waveId),
                        ),
                        const SizedBox(height: 8),
                      ],
                    if (_todaysSessions.length > 2)
                      TextButton(
                        onPressed: _openHistory,
                        style: TextButton.styleFrom(
                          foregroundColor: _C.magenta,
                        ),
                        child: Text(
                          'View ${_todaysSessions.length - 2} more in History',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Timing help only — not a medical diagnosis. Call your care team anytime you’re unsure.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: _C.muted,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _SnapStat extends StatelessWidget {
  const _SnapStat({
    required this.label,
    required this.value,
    this.small = false,
  });

  final String label;
  final String value;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _C.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: small ? 13 : 18,
              fontWeight: FontWeight.w800,
              color: _C.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _WaveTile extends StatelessWidget {
  const _WaveTile({
    required this.number,
    required this.wave,
    this.onDelete,
  });

  final int number;
  final _Contraction wave;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      decoration: BoxDecoration(
        color: _C.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.line),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _C.peach.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: _C.magenta,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lasted ${_mmss(wave.duration)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _C.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  wave.interval == null
                      ? 'First this session · ${wave.intensity}'
                      : '${_friendlyGap(wave.interval)} · ${wave.intensity}',
                  style: const TextStyle(fontSize: 12, color: _C.muted),
                ),
              ],
            ),
          ),
          Text(
            _clock(wave.startedAt),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _C.muted,
            ),
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Delete contraction',
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            color: _C.muted,
          ),
        ],
      ),
    );
  }
}

class _HistorySessionCard extends StatelessWidget {
  const _HistorySessionCard({
    required this.session,
    this.onDeleteSession,
    this.onDeleteWave,
  });

  final _SavedSession session;
  final VoidCallback? onDeleteSession;
  final ValueChanged<String>? onDeleteWave;

  @override
  Widget build(BuildContext context) {
    final avg = session.avgLength;
    final gap = session.avgApart;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: _C.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${session.count} contraction'
                      '${session.count == 1 ? '' : 's'}'
                      '${avg == null ? '' : ' · avg ${_mmss(avg)}'}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _C.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_clock(session.startedAt)}'
                      '${gap == null ? '' : ' · ${_friendlyGap(gap)}'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _C.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onDeleteSession,
                tooltip: 'Delete session',
                icon: const Icon(Icons.delete_outline_rounded),
                color: _C.muted,
              ),
            ],
          ),
          if (session.waves.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(height: 1, color: _C.line),
            const SizedBox(height: 4),
            for (var i = 0; i < session.waves.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text(
                        '#${session.waves.length - i}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _C.magenta,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${_clock(session.waves[i].startedAt)}  ·  '
                        '${_mmss(session.waves[i].duration)}'
                        '${session.waves[i].interval == null ? '' : '  ·  ${_mmss(session.waves[i].interval!)} apart'}'
                        '  ·  ${session.waves[i].intensity}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: _C.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onDeleteWave == null
                          ? null
                          : () => onDeleteWave!(session.waves[i].id),
                      tooltip: 'Delete contraction',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      color: _C.muted,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
          ],
        ],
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
  bool _saving = false;
  late DateTime _selectedDay;
  List<_SavedSession> _pastSessions = [];

  DateTime get _todayDate {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool get _selectedIsToday => _sameDay(_selectedDay, _todayDate);

  int get _weeks {
    try {
      return UserPreferences.instance.currentPregnancyWeek;
    } catch (_) {
      return 20;
    }
  }

  List<_SavedSession> get _sessionsOnSelectedDay => _pastSessions
      .where((s) => _sameDay(s.startedAt, _selectedDay))
      .toList();

  List<({DateTime day, List<_SavedSession> sessions})> get _recentDays {
    final byDay = <DateTime, List<_SavedSession>>{};
    final cutoff = _todayDate.subtract(const Duration(days: 13));
    for (final s in _pastSessions) {
      final day = _dateOnly(s.startedAt);
      if (day.isBefore(cutoff)) continue;
      byDay.putIfAbsent(day, () => []).add(s);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final d in days) (day: d, sessions: byDay[d]!)];
  }

  List<DateTime> get _historyDayChoices {
    final days = <DateTime>[_todayDate];
    for (final s in _pastSessions) {
      final d = _dateOnly(s.startedAt);
      if (!days.any((x) => _sameDay(x, d))) days.add(d);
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
      setState(() {
        _pastSessions = past;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _dayLabel(DateTime day) {
    if (_sameDay(day, _todayDate)) return 'Today';
    final y = _todayDate.subtract(const Duration(days: 1));
    if (_sameDay(day, y)) return 'Yesterday';
    return DoctorShare.date(day);
  }

  String _chipLabel(DateTime day) {
    if (_sameDay(day, _todayDate)) return 'Today';
    final y = _todayDate.subtract(const Duration(days: 1));
    if (_sameDay(day, y)) return 'Yest';
    return '${day.month}/${day.day}';
  }

  void _selectDay(DateTime day) {
    setState(() => _selectedDay = _dateOnly(day));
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
              primary: _C.magenta,
              onPrimary: _C.white,
              surface: _C.bg,
              onSurface: _C.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    _selectDay(picked);
  }

  Map<String, dynamic> _sessionToMap(_SavedSession s) => {
        'id': s.id,
        'startedAtMs': s.startedAt.millisecondsSinceEpoch,
        if (s.endedAt != null) 'endedAtMs': s.endedAt!.millisecondsSinceEpoch,
        'contractions': [for (final c in s.waves) c.toMap()],
      };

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

  Future<void> _persistSessions(List<_SavedSession> sessions) async {
    final current = await UserRepository.instance.getContractionTracker(
      journeyId: widget.journeyId,
    );
    await UserRepository.instance.saveContractionTracker(
      journeyId: widget.journeyId,
      tracker: {
        if (current['activeSession'] != null)
          'activeSession': current['activeSession'],
        'sessions': [for (final s in sessions) _sessionToMap(s)],
      },
    );
  }

  Future<void> _deleteSession(_SavedSession session) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete session?'),
        content: Text(
          'Remove ${session.count} contraction'
          '${session.count == 1 ? '' : 's'} from history?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: _C.urgent)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final next = _pastSessions.where((s) => s.id != session.id).toList();
    setState(() {
      _pastSessions = next;
      _saving = true;
    });
    try {
      await _persistSessions(next);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteWave(_SavedSession session, String waveId) async {
    final nextWaves = _withRecalcIntervals(
      session.waves.where((w) => w.id != waveId).toList(),
    );
    late final List<_SavedSession> nextSessions;
    if (nextWaves.isEmpty) {
      nextSessions = _pastSessions.where((s) => s.id != session.id).toList();
    } else {
      nextSessions = [
        for (final s in _pastSessions)
          if (s.id == session.id)
            _SavedSession(
              id: s.id,
              startedAt: nextWaves.last.startedAt,
              endedAt: s.endedAt,
              waves: nextWaves,
            )
          else
            s,
      ];
    }
    setState(() {
      _pastSessions = nextSessions;
      _saving = true;
    });
    try {
      await _persistSessions(nextSessions);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  DoctorReport _doctorReport({required bool selectedDayOnly}) {
    final week = _weeks;
    if (selectedDayOnly) {
      final sessions = _sessionsOnSelectedDay;
      if (sessions.isEmpty) {
        return DoctorReport(
          title: 'Contraction Timing Log',
          clinicalFocus: 'Labor contraction timing / pattern',
          pregnancyWeek: week,
          sections: [
            DoctorSection(
              title: 'Selected day',
              paragraphs: [
                'No contraction sessions were saved for ${DoctorShare.date(_selectedDay)}.',
              ],
            ),
          ],
        );
      }
      final allWaves = <_Contraction>[
        for (final s in sessions) ...s.waves,
      ];
      final avgLen = allWaves.isEmpty
          ? null
          : (allWaves.fold<int>(0, (a, w) => a + w.duration.inSeconds) /
                  allWaves.length)
              .round();
      final gaps = allWaves
          .where((w) => w.interval != null)
          .map((w) => w.interval!.inSeconds)
          .toList();
      final avgGap = gaps.isEmpty
          ? null
          : (gaps.reduce((a, b) => a + b) / gaps.length).round();

      return DoctorReport(
        title: 'Contraction Timing Log',
        clinicalFocus: 'Labor contraction timing / pattern',
        pregnancyWeek: week,
        summary: [
          DoctorKv('Date', DoctorShare.date(_selectedDay)),
          DoctorKv('Sessions', '${sessions.length}'),
          DoctorKv('Contractions logged', '${allWaves.length}'),
          if (avgLen != null)
            DoctorKv('Avg duration', _mmss(Duration(seconds: avgLen))),
          if (avgGap != null)
            DoctorKv(
              'Avg frequency (start-to-start)',
              _mmss(Duration(seconds: avgGap)),
            ),
        ],
        sections: [
          for (final s in sessions)
            DoctorSection(
              title:
                  'Session · ${DoctorShare.clock(s.startedAt)}${s.endedAt == null ? '' : ' – ${DoctorShare.clock(s.endedAt!)}'}',
              tableHeaders: const ['Time', 'Duration', 'Frequency', 'Feel'],
              tableRows: [
                for (final w in s.waves.reversed)
                  [
                    DoctorShare.clock(w.startedAt),
                    _mmss(w.duration),
                    w.interval == null ? '—' : _mmss(w.interval!),
                    w.intensity,
                  ],
              ],
            ),
          const DoctorSection(
            title: 'Note for clinician',
            paragraphs: [
              'Frequency is measured start-to-start. Patient-reported timing '
                  'from the Sehat Maa app — not a diagnosis.',
            ],
          ),
        ],
      );
    }

    final days = _recentDays;
    final allSessions = [for (final d in days) ...d.sessions];
    if (allSessions.isEmpty) {
      return DoctorReport(
        title: 'Contraction Timing Log',
        clinicalFocus: 'Labor contraction timing / pattern — last 14 days',
        pregnancyWeek: week,
        sections: const [
          DoctorSection(
            title: 'Data',
            paragraphs: [
              'No contraction sessions were saved when this report was generated.',
            ],
          ),
        ],
      );
    }
    final totalWaves = allSessions.fold<int>(0, (a, s) => a + s.count);
    return DoctorReport(
      title: 'Contraction Timing Log',
      clinicalFocus: 'Labor contraction timing / pattern — last 14 days',
      pregnancyWeek: week,
      summary: [
        DoctorKv('Days with sessions', '${days.length}'),
        DoctorKv('Total sessions', '${allSessions.length}'),
        DoctorKv('Total contractions', '$totalWaves'),
      ],
      sections: [
        for (final d in days)
          for (final s in d.sessions)
            DoctorSection(
              title:
                  '${DoctorShare.date(d.day)} · ${DoctorShare.clock(s.startedAt)}',
              tableHeaders: const ['Time', 'Duration', 'Frequency', 'Feel'],
              tableRows: [
                for (final w in s.waves.reversed)
                  [
                    DoctorShare.clock(w.startedAt),
                    _mmss(w.duration),
                    w.interval == null ? '—' : _mmss(w.interval!),
                    w.intensity,
                  ],
              ],
            ),
        const DoctorSection(
          title: 'Note for clinician',
          paragraphs: [
            'Frequency is measured start-to-start. Patient-reported timing '
                'from the Sehat Maa app — not a diagnosis.',
          ],
        ),
      ],
    );
  }

  Future<void> _shareWithDoctor() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _C.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        final daySessions = _sessionsOnSelectedDay;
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
                      color: _C.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Share contraction history',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _C.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Send a PDF your doctor can review.',
                  style: TextStyle(
                    fontSize: 13,
                    color: _C.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.today_rounded, color: _C.magenta),
                  title: Text(
                    'Selected day · ${_dayLabel(_selectedDay)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _C.ink,
                    ),
                  ),
                  subtitle: Text(
                    '${daySessions.length} session'
                    '${daySessions.length == 1 ? '' : 's'}',
                    style: const TextStyle(color: _C.muted),
                  ),
                  onTap: () => Navigator.pop(context, 'day'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.date_range_rounded, color: _C.magenta),
                  title: const Text(
                    'Last 14 days',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _C.ink,
                    ),
                  ),
                  subtitle: Text(
                    '${_recentDays.length} day'
                    '${_recentDays.length == 1 ? '' : 's'} with sessions',
                    style: const TextStyle(color: _C.muted),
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
      subject: 'Contraction timing log for my care team',
      report: _doctorReport(selectedDayOnly: choice == 'day'),
      emptyMessage:
          'Nothing to share yet — save a session first, then try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.bg,
        elevation: 0,
        foregroundColor: _C.ink,
        title: const Text(
          'Contraction History',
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
              child: CircularProgressIndicator(color: _C.magenta),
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
                          color: _C.ink,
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
                      style: TextButton.styleFrom(foregroundColor: _C.magenta),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _historyDayChoices.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final day = _historyDayChoices[i];
                      final selected = _sameDay(day, _selectedDay);
                      final count = _pastSessions
                          .where((s) => _sameDay(s.startedAt, day))
                          .length;
                      return ChoiceChip(
                        label: Text(
                          count > 0 && !_sameDay(day, _todayDate)
                              ? '${_chipLabel(day)} ($count)'
                              : _chipLabel(day),
                        ),
                        selected: selected,
                        onSelected: (_) => _selectDay(day),
                        selectedColor: _C.magenta.withValues(alpha: 0.18),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: selected ? _C.magenta : _C.ink,
                        ),
                        side: BorderSide(
                          color: selected ? _C.magenta : _C.line,
                        ),
                        backgroundColor: _C.white,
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
                    color: _C.ink,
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
                    foregroundColor: _C.magenta,
                    side: const BorderSide(color: _C.line),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_sessionsOnSelectedDay.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _C.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _C.line),
                    ),
                    child: Text(
                      _selectedIsToday
                          ? 'No sessions saved today yet.'
                          : 'No sessions saved on ${_dayLabel(_selectedDay)}.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _C.muted,
                      ),
                    ),
                  )
                else
                  for (final s in _sessionsOnSelectedDay) ...[
                    _HistorySessionCard(
                      session: s,
                      onDeleteSession:
                          _saving ? null : () => _deleteSession(s),
                      onDeleteWave: _saving
                          ? null
                          : (waveId) => _deleteWave(s, waveId),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
    );
  }
}
