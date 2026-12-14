import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';

/// Baby Tummy Time — simple timer, age-aware goal, Firebase sessions.
class NewMotherTummyTimeTimerScreen extends StatefulWidget {
  const NewMotherTummyTimeTimerScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum,
  });

  final String babyName;
  final int? daysPostpartum;

  @override
  State<NewMotherTummyTimeTimerScreen> createState() =>
      _NewMotherTummyTimeTimerScreenState();
}

class _NewMotherTummyTimeTimerScreenState
    extends State<NewMotherTummyTimeTimerScreen> {
  static const _journeyId = 'new_mother';
  static const _babyDailyTool = 'baby_daily';

  bool _loading = true;
  bool _saving = false;
  bool _forcePop = false;
  int _sessionSeconds = 0;
  int _todaySavedSeconds = 0;
  bool _running = false;
  Timer? _ticker;
  List<Map<String, dynamic>> _todayEntries = [];
  late String _babyName = widget.babyName;
  int _daysPostpartum = 21;

  String get _todayKey => UserRepository.dailyTaskDateKey();

  int get _todayTotal => _todaySavedSeconds + _sessionSeconds;

  bool get _hasUnsaved => _sessionSeconds >= 5;

  /// Soft daily target by age — short early, build toward ~15–20 min.
  int get _targetSeconds {
    final d = _daysPostpartum;
    if (d <= 14) return 3 * 60;
    if (d <= 42) return 8 * 60;
    if (d <= 90) return 15 * 60;
    return 20 * 60;
  }

  String get _targetLabel => _fmt(_targetSeconds);

  int get _suggestedBurstSec {
    final d = _daysPostpartum;
    if (d <= 14) return 60;
    if (d <= 42) return 2 * 60;
    if (d <= 90) return 3 * 60;
    return 5 * 60;
  }

  double get _ringProgress => (_todayTotal / _targetSeconds).clamp(0.0, 1.0);

  bool get _goalReached => _todayTotal >= _targetSeconds;

  String get _tip {
    final name = _babyName.trim().isEmpty ? 'baby' : _babyName.trim();
    if (_running) {
      return 'Stay with $name. Stop anytime they’re done — short bursts count.';
    }
    if (_goalReached) {
      return 'Nice work today. Extra minutes are optional.';
    }
    if (_daysPostpartum <= 14) {
      return 'New necks tire fast. Try tiny bursts (~1 min) while $name is calm. Chest-on-chest counts.';
    }
    if (_daysPostpartum <= 42) {
      return 'Several short sessions beat one long struggle. Aim for $_targetLabel total today.';
    }
    return 'Build toward $_targetLabel in ~${_fmt(_suggestedBurstSec)} bursts. Play to time, or +min if you already did some.';
  }

  String _fmt(int totalSeconds) {
    final safe = totalSeconds.clamp(0, 99 * 60 + 59);
    final m = (safe ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  int _resolveDays(Map<String, dynamic>? journey) {
    if (widget.daysPostpartum != null) {
      return widget.daysPostpartum!.clamp(0, 9999);
    }
    if (journey == null) return 21;
    final raw = journey['daysPostpartum'];
    if (raw is num) return raw.toInt().clamp(0, 9999);
    final personalize = journey['personalize'];
    if (personalize is Map) {
      final p = Map<String, dynamic>.from(personalize);
      final pd = p['daysPostpartum'];
      if (pd is num) return pd.toInt().clamp(0, 9999);
    }
    return 21;
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    if (widget.daysPostpartum != null) {
      _daysPostpartum = widget.daysPostpartum!.clamp(0, 9999);
    }
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final repo = UserRepository.instance;
      final results = await Future.wait([
        repo.getBabyTummyLogs(journeyId: _journeyId),
        repo.hydrateLocalFromJourney(_journeyId),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final journey = results[1];

      var name = widget.babyName.trim().isNotEmpty
          ? widget.babyName.trim()
          : 'Baby';
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final bn = Map<String, dynamic>.from(
            personalize,
          )['babyName']?.toString().trim();
          if (bn != null && bn.isNotEmpty) name = bn;
        }
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) name = jBaby;
      }

      final days = _resolveDays(journey);
      final todayKey = _todayKey;
      final today = <Map<String, dynamic>>[
        for (final e in ((data['entries'] as List?) ?? const []))
          if (e is Map && e['dateKey']?.toString() == todayKey)
            Map<String, dynamic>.from(e),
      ];
      final saved = today.fold<int>(
        0,
        (s, e) => s + ((e['durationSec'] as num?)?.toInt() ?? 0),
      );

      if (!mounted) return;
      setState(() {
        _babyName = name;
        _daysPostpartum = days;
        _todayEntries = today;
        _todaySavedSeconds = saved;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _syncBabyDaily() async {
    try {
      final todayKey = _todayKey;
      final minutes = (_todayTotal / 60).round().clamp(0, 120);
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
      today['tummyMin'] = minutes;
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
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: 'tummy',
        done: minutes > 0,
      );
    } catch (_) {}
  }

  Future<void> _persistSeconds(
    int seconds, {
    bool showSnack = true,
    bool clearSession = false,
  }) async {
    if (seconds < 5) {
      if (showSnack && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Keep going a few more seconds to save'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      await UserRepository.instance.addBabyTummyLog(
        journeyId: _journeyId,
        entry: {
          'durationSec': seconds,
          'createdAtMs': now.millisecondsSinceEpoch,
          'dateKey': UserRepository.dailyTaskDateKey(now),
        },
      );
      setState(() {
        _todaySavedSeconds += seconds;
        if (clearSession) _sessionSeconds = 0;
      });
      await _syncBabyDaily();
      await _load(silent: true);
      if (!mounted) return;
      if (showSnack) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved ${_fmt(seconds)}'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveSession({bool showSnack = true}) async {
    final seconds = _sessionSeconds;
    if (seconds < 5) return;
    await _persistSeconds(seconds, showSnack: showSnack, clearSession: true);
  }

  Future<void> _quickAddMinutes(int minutes) async {
    if (_running || _saving) return;
    await _persistSeconds(minutes * 60);
  }

  Future<void> _deleteEntry(String id) async {
    final previous = List<Map<String, dynamic>>.from(_todayEntries);
    final previousSaved = _todaySavedSeconds;
    Map<String, dynamic>? removed;
    for (final e in previous) {
      if (e['id']?.toString() == id) {
        removed = e;
        break;
      }
    }
    final removedSec = (removed?['durationSec'] as num?)?.toInt() ?? 0;
    setState(() {
      _todayEntries = [
        for (final e in _todayEntries)
          if (e['id']?.toString() != id) e,
      ];
      _todaySavedSeconds = (_todaySavedSeconds - removedSec).clamp(
        0,
        24 * 60 * 60,
      );
      _saving = true;
    });
    try {
      await UserRepository.instance.deleteBabyTummyLog(
        journeyId: _journeyId,
        entryId: id,
      );
      await _syncBabyDaily();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session removed'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _todayEntries = previous;
        _todaySavedSeconds = previousSaved;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toggle() {
    if (_running) {
      _pause();
    } else {
      _start();
    }
  }

  void _start() {
    _ticker?.cancel();
    setState(() => _running = true);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _sessionSeconds += 1;
        if (_todayTotal >= _targetSeconds && _todayTotal - 1 < _targetSeconds) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Daily goal reached — great job!'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      });
    });
  }

  void _pause() {
    _ticker?.cancel();
    _ticker = null;
    if (mounted) setState(() => _running = false);
  }

  Future<void> _reset() async {
    _pause();
    if (_sessionSeconds >= 5) {
      await _saveSession();
    } else {
      setState(() => _sessionSeconds = 0);
    }
  }

  /// Fixed leave flow: never use maybePop while canPop is false.
  Future<void> _leave() async {
    if (_forcePop) return;
    _pause();

    if (_hasUnsaved) {
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Save tummy time?'),
          content: Text('You have ${_fmt(_sessionSeconds)} in this session.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'discard'),
              child: const Text('Discard'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'save'),
              style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      // Dismissed dialog without a choice → stay on screen.
      if (action == null) return;
      if (action == 'save') {
        await _saveSession(showSnack: false);
        if (!mounted) return;
      }
    }

    setState(() => _forcePop = true);
    Navigator.of(context).pop();
  }

  void _showTips() {
    final name = _babyName.trim().isEmpty ? 'your baby' : _babyName.trim();
    final tips = _daysPostpartum <= 14
        ? <String>[
            'Chest-to-chest while you recline',
            'Get face-to-face and talk softly',
            '30–60 seconds is a real win',
          ]
        : _daysPostpartum <= 42
        ? <String>[
            'A toy just out of reach encourages lifts',
            'Lie in front and make silly faces',
            'Stop when $name gets fussy — try again later',
          ]
        : <String>[
            'Mirror or rattle to encourage head lifts',
            'Try tummy time on your lap',
            'End on a happy note — even 1–2 minutes count',
          ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(28),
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
              const SizedBox(height: 16),
              const Text(
                'Quick tips',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Gentle goal today: $_targetLabel · always stay with $name',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              for (final t in tips) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        size: 16,
                        color: AppColors.magenta,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Got it',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showTodayDetails() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            return Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(28),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.65,
                ),
                child: SingleChildScrollView(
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
                      const SizedBox(height: 16),
                      const Text(
                        "Today's sessions",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_fmt(_todayTotal)} of $_targetLabel'
                        '${_goalReached ? ' · goal met' : ''}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (_todayEntries.isEmpty)
                        const Text(
                          'No saved sessions yet. Reset after a burst to save, or use +min below.',
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        )
                      else
                        for (final e in _todayEntries) ...[
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  DoctorShare.clock(
                                    DateTime.fromMillisecondsSinceEpoch(
                                      (e['createdAtMs'] as num?)?.toInt() ?? 0,
                                    ),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              Text(
                                _fmt((e['durationSec'] as num?)?.toInt() ?? 0),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              IconButton(
                                onPressed: _saving
                                    ? null
                                    : () async {
                                        final id = e['id']?.toString() ?? '';
                                        if (id.isEmpty) return;
                                        await _deleteEntry(id);
                                        if (!context.mounted) return;
                                        setSheet(() {});
                                      },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                ),
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ],
                      if (_sessionSeconds >= 5) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton(
                            onPressed: () async {
                              Navigator.pop(context);
                              _pause();
                              await _saveSession();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.magenta,
                              foregroundColor: AppColors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                            child: Text(
                              'Save current ${_fmt(_sessionSeconds)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quickAdds = _daysPostpartum <= 14
        ? const [1, 2]
        : _daysPostpartum <= 42
        ? const [1, 2, 3]
        : const [2, 3, 5];

    return PopScope(
      // Allow system back when nothing to save, or after we choose to leave.
      canPop: !_hasUnsaved || _forcePop,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _leave();
      },
      child: Scaffold(
        backgroundColor: AppColors.softPink,
        body: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.magenta),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: _saving ? null : _leave,
                            icon: const Icon(Icons.arrow_back_rounded),
                            color: AppColors.textDark,
                          ),
                          const Expanded(
                            child: Text(
                              'Tummy Time',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          if (_saving)
                            const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.magenta,
                                ),
                              ),
                            )
                          else
                            IconButton(
                              onPressed: _showTips,
                              icon: const Icon(Icons.info_outline_rounded),
                              color: AppColors.textDark,
                              tooltip: 'Tips',
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.mistPink),
                            ),
                            child: Text(
                              _tip,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            _goalReached
                                ? 'Goal reached!'
                                : _running
                                ? 'You’re doing great'
                                : 'Let’s do tummy time',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _running
                                ? 'Suggested burst ~${_fmt(_suggestedBurstSec)}'
                                : 'Today’s gentle goal · $_targetLabel',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Center(
                            child: SizedBox(
                              width: 220,
                              height: 220,
                              child: CustomPaint(
                                painter: _TimerRingPainter(
                                  progress: _ringProgress,
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _fmt(_sessionSeconds),
                                        style: const TextStyle(
                                          fontSize: 42,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                          height: 1,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Today ${_fmt(_todayTotal)} / $_targetLabel',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(width: 44),
                              Material(
                                color: AppColors.magenta,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _saving ? null : _toggle,
                                  child: SizedBox(
                                    width: 72,
                                    height: 72,
                                    child: Icon(
                                      _running
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: AppColors.white,
                                      size: 36,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 18),
                              IconButton(
                                onPressed: _saving ? null : _reset,
                                icon: const Icon(Icons.refresh_rounded),
                                color: AppColors.textDark,
                                iconSize: 28,
                                tooltip: 'Save & reset',
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Play · Pause · Reset saves this session',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                          if (!_running) ...[
                            const SizedBox(height: 18),
                            const Text(
                              'Already did some?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              children: [
                                for (final m in quickAdds)
                                  ActionChip(
                                    label: Text(
                                      '+$m min',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    onPressed: _saving
                                        ? null
                                        : () => _quickAddMinutes(m),
                                    backgroundColor: AppColors.white,
                                    side: const BorderSide(
                                      color: AppColors.mistPink,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Material(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          onTap: _showTodayDetails,
                          borderRadius: BorderRadius.circular(18),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.magenta.withValues(
                                      alpha: 0.12,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.timer_outlined,
                                    color: AppColors.magenta,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        "Today's total",
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_fmt(_todayTotal)} / $_targetLabel',
                                        style: const TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.textDark,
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

class _TimerRingPainter extends CustomPainter {
  const _TimerRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = AppColors.ringPink
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = AppColors.magenta
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TimerRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
