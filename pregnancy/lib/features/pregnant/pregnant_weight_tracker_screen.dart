import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';

abstract final class _WtPeach {
  static const bgTop = AppColors.softPink;
  static const cream = AppColors.softPink;
  static const magenta = AppColors.magenta;
  static const coral = AppColors.magenta;
  static const ink = AppColors.textDark;
  static const muted = AppColors.textMuted;
  static const white = AppColors.white;
  static const border = AppColors.ringPink;
  static const teal = AppColors.iconHealth;
  static const warn = AppColors.iconMedicine;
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
  bool _saving = false;

  double _startingWeight = 0;
  double _goalMin = 5.0;
  double _goalMax = 11.5;
  List<Map<String, dynamic>> _logs = [];

  /// Draft for today's quick update (±0.1).
  double _draftWeight = 60.0;

  String get _journeyId =>
      widget.journeyId ?? UserPreferences.instance.journeyId ?? 'pregnant';

  bool get _isPregnantJourney => _journeyId == 'pregnant';

  int get _weeks => UserPreferences.instance.currentPregnancyWeek;

  String get _todayKey => UserRepository.dailyTaskDateKey();

  Map<String, dynamic>? get _todayLog {
    for (final log in _logs.reversed) {
      if (log['date']?.toString() == _todayKey) return log;
    }
    return null;
  }

  Map<String, dynamic>? get _latestLog => _logs.isEmpty ? null : _logs.last;

  double? get _currentWeight {
    final w = (_latestLog?['weightKg'] as num?)?.toDouble();
    if (w != null && w > 0) return w;
    if (_startingWeight > 0) return _startingWeight;
    return null;
  }

  double get _gain {
    final current = _currentWeight;
    if (current == null || _startingWeight <= 0) return 0;
    return current - _startingWeight;
  }

  bool get _isHealthy {
    if (_startingWeight <= 0 || _currentWeight == null) return false;
    return _gain >= _goalMin && _gain <= _goalMax;
  }

  bool get _loggedToday => _todayLog != null;

  bool get _draftDirty {
    final saved = (_todayLog?['weightKg'] as num?)?.toDouble();
    if (saved != null) return (saved - _draftWeight).abs() > 0.001;
    return true;
  }

  String get _changeSinceLast {
    if (_logs.length < 2) return '';
    final latest = (_logs.last['weightKg'] as num).toDouble();
    final prev = (_logs[_logs.length - 2]['weightKg'] as num).toDouble();
    final delta = latest - prev;
    final sign = delta >= 0 ? '+' : '';
    return '$sign${delta.toStringAsFixed(1)} kg since last log';
  }

  int? get _daysSinceLastLog {
    if (_logs.isEmpty) return null;
    final key = _logs.last['date']?.toString() ?? '';
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final d = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);
    return todayDay.difference(d).inDays;
  }

  /// Approximate kg/week from last two spaced logs.
  String get _weeklyRateLabel {
    if (_logs.length < 2) return '—';
    final a = _logs[_logs.length - 1];
    final b = _logs[_logs.length - 2];
    final wa = (a['weightKg'] as num).toDouble();
    final wb = (b['weightKg'] as num).toDouble();
    final da = _parseKey(a['date']?.toString() ?? '');
    final db = _parseKey(b['date']?.toString() ?? '');
    if (da == null || db == null) return '—';
    final days = da.difference(db).inDays.abs();
    if (days < 1) return '—';
    final perWeek = (wa - wb) / days * 7;
    final sign = perWeek >= 0 ? '+' : '';
    return '$sign${perWeek.toStringAsFixed(2)} kg/wk';
  }

  DateTime? _parseKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  String get _trimesterTip {
    if (!_isPregnantJourney) {
      return 'Weigh at a similar time of day when you can — consistency matters more than perfect numbers.';
    }
    if (_weeks < 14) {
      return '1st trimester: little or no gain is common. Focus on nourishment; swings from nausea are normal.';
    }
    if (_weeks < 28) {
      return '2nd trimester: many people gain more steadily. Aim for gradual change — not daily perfection.';
    }
    return '3rd trimester: gain may slow or plateau near the end. Sudden big jumps with swelling deserve a clinician check.';
  }

  String get _statusTitle {
    if (_currentWeight == null) return 'Let’s get started';
    if (_startingWeight <= 0) return 'Almost there';
    if (_isHealthy) return 'Within your target range';
    if (_gain < _goalMin) return 'Below your target range';
    return 'Above your target range';
  }

  String get _statusBody {
    if (_currentWeight == null) {
      return 'Add today’s weight — it only takes a second. Your first log can set your starting weight.';
    }
    if (_startingWeight <= 0) {
      return 'Your first log becomes your starting weight. You can change it anytime in settings.';
    }
    if (_isHealthy) {
      return 'You’re within ${_goalMin.toStringAsFixed(1)}–${_goalMax.toStringAsFixed(1)} kg of your start. Keep the gentle pace that feels right for you.';
    }
    if (_gain < _goalMin) {
      return 'Change is ${_gain.toStringAsFixed(1)} kg so far. Target starts at ${_goalMin.toStringAsFixed(1)} kg — talk with your clinician if you’re unsure.';
    }
    return 'Change is ${_gain.toStringAsFixed(1)} kg. Target tops out at ${_goalMax.toStringAsFixed(1)} kg. Ranges are guides, not rules.';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  void _syncDraftFromData() {
    final today = (_todayLog?['weightKg'] as num?)?.toDouble();
    final latest = _currentWeight;
    _draftWeight = (today ?? latest ?? 60.0).clamp(20.0, 250.0);
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final settings = await UserRepository.instance.getWeightSettings(
        journeyId: _journeyId,
      );
      final logs = await UserRepository.instance.getWeightLogs(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      setState(() {
        _startingWeight =
            (settings['startingWeightKg'] as num?)?.toDouble() ?? 0;
        _goalMin = (settings['goalMinGainKg'] as num?)?.toDouble() ?? 5.0;
        _goalMax = (settings['goalMaxGainKg'] as num?)?.toDouble() ?? 11.5;
        _logs = [
          for (final log in logs)
            if (((log['weightKg'] as num?)?.toDouble() ?? 0) > 0) log,
        ];
        _syncDraftFromData();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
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
        title: 'Pregnancy Weight Tracking Log',
        clinicalFocus: 'Weight self-monitoring',
        pregnancyWeek: UserPreferences.instance.currentPregnancyWeek,
        sections: const [
          DoctorSection(
            title: 'Data',
            paragraphs: [
              'No weight entries were saved when this report was generated.',
            ],
          ),
        ],
      );
    }
    final latest = (_latestLog?['weightKg'] as num?)?.toDouble();
    return DoctorReport(
      title: 'Pregnancy Weight Tracking Log',
      clinicalFocus: 'Weight self-monitoring',
      pregnancyWeek: UserPreferences.instance.currentPregnancyWeek,
      summary: [
        if (_startingWeight > 0)
          DoctorKv(
            'Baseline weight',
            '${_startingWeight.toStringAsFixed(1)} kg',
          ),
        if (latest != null)
          DoctorKv('Latest weight', '${latest.toStringAsFixed(1)} kg'),
        if (latest != null && _startingWeight > 0)
          DoctorKv(
            'Change from baseline',
            '${(latest - _startingWeight) >= 0 ? '+' : ''}'
                '${(latest - _startingWeight).toStringAsFixed(1)} kg',
          ),
        DoctorKv(
          'App goal gain range',
          '${_goalMin.toStringAsFixed(1)}–${_goalMax.toStringAsFixed(1)} kg',
        ),
        DoctorKv('Logged days', '${_logs.length}'),
      ],
      sections: [
        DoctorSection(
          title: 'Entries (oldest → newest)',
          tableHeaders: const ['Date', 'Weight (kg)', 'Note'],
          tableRows: [
            for (final log in _logs)
              [
                log['date']?.toString() ?? '—',
                ((log['weightKg'] as num?)?.toDouble())?.toStringAsFixed(1) ??
                    '—',
                (log['note']?.toString().trim().isNotEmpty ?? false)
                    ? log['note'].toString().trim()
                    : '—',
              ],
          ],
        ),
      ],
    );
  }

  Future<void> _shareWithDoctor() {
    return DoctorShare.present(
      context,
      subject: 'Weight log for my care team',
      report: _doctorReport(),
    );
  }

  void _nudgeDraft(double delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _draftWeight = (_draftWeight + delta).clamp(20.0, 250.0);
      _draftWeight = double.parse(_draftWeight.toStringAsFixed(1));
    });
  }

  Future<void> _saveDraftAsToday() async {
    if (_saving) return;
    await _persistWeight(
      weightKg: _draftWeight,
      date: DateTime.now(),
      note: _todayLog?['note']?.toString() ?? '',
    );
  }

  Future<void> _persistWeight({
    required double weightKg,
    required DateTime date,
    String note = '',
  }) async {
    if (weightKg <= 0) return;
    final key = UserRepository.dailyTaskDateKey(date);
    setState(() => _saving = true);
    try {
      if (_startingWeight <= 0) {
        await UserRepository.instance.saveWeightSettings(
          journeyId: _journeyId,
          settings: {
            'startingWeightKg': weightKg,
            'goalMinGainKg': _goalMin,
            'goalMaxGainKg': _goalMax,
            'unit': 'kg',
          },
        );
      }
      await UserRepository.instance.saveWeightLog(
        journeyId: _journeyId,
        weightKg: weightKg,
        dateKey: key,
        note: note,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _WtPeach.ink,
          content: Text('Saved ${weightKg.toStringAsFixed(1)} kg'),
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

  Future<void> _openLogSheet({Map<String, dynamic>? existing}) async {
    if (_saving) return;

    var initialDate = DateTime.now();
    final existingDate = existing?['date']?.toString();
    if (existingDate != null && existingDate.length >= 10) {
      final p = existingDate.split('-');
      if (p.length == 3) {
        initialDate = DateTime(
          int.parse(p[0]),
          int.parse(p[1]),
          int.parse(p[2]),
        );
      }
    }

    final initialWeight = existing != null
        ? ((existing['weightKg'] as num?)?.toDouble() ?? _draftWeight)
        : _draftWeight;

    final result = await showModalBottomSheet<_WeightLogDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _WtPeach.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return _WeightLogSheet(
          title: existing == null ? 'Log weight' : 'Edit entry',
          initialDate: initialDate,
          initialWeight: initialWeight,
          initialNote: existing?['note']?.toString() ?? '',
          prettyDate: _prettyDate,
        );
      },
    );

    if (result == null || !mounted) return;
    await _persistWeight(
      weightKg: result.weightKg,
      date: result.date,
      note: result.note,
    );
  }

  Future<void> _editSettings() async {
    final result = await showModalBottomSheet<_WeightSettingsDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _WtPeach.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return _WeightSettingsSheet(
          startingWeight: _startingWeight > 0
              ? _startingWeight
              : (_currentWeight ?? 60),
          goalMin: _goalMin,
          goalMax: _goalMax,
          isPregnant: _isPregnantJourney,
        );
      },
    );

    if (result == null || !mounted) return;
    if (result.startingWeight <= 0 || result.goalMax < result.goalMin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check starting weight and range')),
      );
      return;
    }

    try {
      await UserRepository.instance.saveWeightSettings(
        journeyId: _journeyId,
        settings: {
          'startingWeightKg': result.startingWeight,
          'goalMinGainKg': result.goalMin,
          'goalMaxGainKg': result.goalMax,
          'unit': 'kg',
        },
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Settings saved'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  Future<void> _deleteLog(String dateKey) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _WtPeach.cream,
        title: const Text(
          'Delete this entry?',
          style: TextStyle(color: _WtPeach.ink),
        ),
        content: Text(
          'Remove ${_prettyDate(dateKey)} from your history.',
          style: const TextStyle(color: _WtPeach.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: _WtPeach.coral),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await UserRepository.instance.deleteWeightLog(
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

  List<double> get _chartWeights {
    if (_logs.isEmpty) return const [];
    final recent = _logs.length > 8 ? _logs.sublist(_logs.length - 8) : _logs;
    return [for (final log in recent) (log['weightKg'] as num).toDouble()];
  }

  List<String> get _chartLabels {
    if (_logs.isEmpty) return const [];
    final recent = _logs.length > 8 ? _logs.sublist(_logs.length - 8) : _logs;
    return [
      for (final log in recent) _prettyDate(log['date']?.toString() ?? ''),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentWeight;
    final gain = _gain;
    final recent = _logs.reversed.take(8).toList();
    final empty = current == null;
    final daysSince = _daysSinceLastLog;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _WtPeach.bgTop,
        appBar: AppBar(
          backgroundColor: _WtPeach.bgTop,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          foregroundColor: _WtPeach.ink,
          centerTitle: true,
          title: const Text(
            'Weight Tracker',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          actions: [
            DoctorShare.appBarIcon(
              onPressed: _loading ? null : _shareWithDoctor,
              color: _WtPeach.ink,
            ),
            IconButton(
              tooltip: 'Goals & starting weight',
              onPressed: _loading ? null : _editSettings,
              icon: const Icon(Icons.tune_rounded),
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_WtPeach.bgTop, _WtPeach.cream, _WtPeach.cream],
              stops: [0, 0.2, 1],
            ),
          ),
          child: PregnantDatesGate(
            message:
                'Weight tracking shows trimester tips by week. Add your date to unlock it.',
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: _WtPeach.magenta),
                  )
                : SafeArea(
                    top: false,
                    child: RefreshIndicator(
                      color: _WtPeach.coral,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                        children: [
                          Text(
                            _isPregnantJourney
                                ? 'Week $_weeks · gentle tracking, no pressure'
                                : 'Log when you like. Small check-ins are enough.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                              color: _WtPeach.muted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _TipBanner(text: _trimesterTip),
                          if (daysSince != null && daysSince >= 3) ...[
                            const SizedBox(height: 10),
                            _TipBanner(
                              text: daysSince == 1
                                  ? 'Last log was yesterday — a quick weigh-in keeps your trend useful.'
                                  : 'It’s been $daysSince days since your last log. A check-in helps spot sudden changes.',
                              icon: Icons.schedule_rounded,
                            ),
                          ],
                          const SizedBox(height: 14),

                          // Hero / quick update
                          Container(
                            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                            decoration: BoxDecoration(
                              color: _WtPeach.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: _WtPeach.border),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        empty
                                            ? 'Your weight'
                                            : 'Today’s weight',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: _WtPeach.muted,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _loggedToday
                                            ? _WtPeach.teal.withValues(
                                                alpha: 0.14,
                                              )
                                            : AppColors.blush,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _loggedToday
                                            ? 'Logged today'
                                            : 'Not logged',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: _loggedToday
                                              ? _WtPeach.teal
                                              : _WtPeach.warn,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _RoundBtn(
                                      icon: Icons.remove_rounded,
                                      onTap: _saving
                                          ? null
                                          : () => _nudgeDraft(-0.1),
                                    ),
                                    const SizedBox(width: 18),
                                    Column(
                                      children: [
                                        Text(
                                          _draftWeight.toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontSize: 48,
                                            fontWeight: FontWeight.w800,
                                            color: _WtPeach.ink,
                                            height: 1,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'kg',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: _WtPeach.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 18),
                                    _RoundBtn(
                                      icon: Icons.add_rounded,
                                      filled: true,
                                      onTap: _saving
                                          ? null
                                          : () => _nudgeDraft(0.1),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Tap − / + to adjust by 0.1 kg',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: _WtPeach.muted,
                                  ),
                                ),
                                if (_changeSinceLast.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    _changeSinceLast,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: _WtPeach.coral,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: FilledButton(
                                    onPressed:
                                        _saving ||
                                            (!_draftDirty && _loggedToday)
                                        ? null
                                        : _saveDraftAsToday,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _WtPeach.coral,
                                      foregroundColor: _WtPeach.white,
                                      disabledBackgroundColor: _WtPeach.coral
                                          .withValues(alpha: 0.35),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: _saving
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.4,
                                              color: _WtPeach.white,
                                            ),
                                          )
                                        : Text(
                                            empty
                                                ? 'Save my first weight'
                                                : (_loggedToday && !_draftDirty
                                                      ? 'Saved for today'
                                                      : (_loggedToday
                                                            ? 'Update today’s weight'
                                                            : 'Save for today')),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _openLogSheet(),
                                  style: TextButton.styleFrom(
                                    foregroundColor: _WtPeach.magenta,
                                  ),
                                  child: const Text(
                                    'Log a different day',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (!empty) ...[
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Latest',
                                    value: '${current.toStringAsFixed(1)} kg',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Change',
                                    value: _startingWeight <= 0
                                        ? '—'
                                        : '${gain >= 0 ? '+' : ''}${gain.toStringAsFixed(1)} kg',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Rate',
                                    value: _weeklyRateLabel,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Start',
                                    value: _startingWeight > 0
                                        ? '${_startingWeight.toStringAsFixed(1)} kg'
                                        : '—',
                                    onTap: _editSettings,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Target',
                                    value:
                                        '${_goalMin.toStringAsFixed(0)}–${_goalMax.toStringAsFixed(0)} kg',
                                    onTap: _editSettings,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Logs',
                                    value: '${_logs.length}',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.blush,
                                    AppColors.softPink,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: _WtPeach.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        _isHealthy
                                            ? Icons.check_circle_rounded
                                            : Icons.info_outline_rounded,
                                        color: _isHealthy
                                            ? _WtPeach.teal
                                            : _WtPeach.coral,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _statusTitle,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: _WtPeach.ink,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _statusBody,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      fontWeight: FontWeight.w500,
                                      color: _WtPeach.muted,
                                    ),
                                  ),
                                  if (_startingWeight > 0) ...[
                                    const SizedBox(height: 14),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        minHeight: 8,
                                        value: _goalMax <= 0
                                            ? 0
                                            : (gain / _goalMax).clamp(0.0, 1.0),
                                        backgroundColor: _WtPeach.white
                                            .withValues(alpha: 0.7),
                                        valueColor: AlwaysStoppedAnimation(
                                          _isHealthy
                                              ? _WtPeach.teal
                                              : _WtPeach.coral,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Progress toward max target (${_goalMax.toStringAsFixed(1)} kg)',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: _WtPeach.muted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                16,
                                16,
                                14,
                              ),
                              decoration: BoxDecoration(
                                color: _WtPeach.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: _WtPeach.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Your trend',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: _WtPeach.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Recent weigh-ins',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _WtPeach.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    height: 160,
                                    width: double.infinity,
                                    child: _chartWeights.length < 2
                                        ? Center(
                                            child: Text(
                                              _chartWeights.isEmpty
                                                  ? 'Save a few entries to see a chart'
                                                  : 'Add one more entry to see your trend',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: _WtPeach.muted,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          )
                                        : CustomPaint(
                                            painter: _WeightChartPainter(
                                              weights: _chartWeights,
                                              labels: _chartLabels,
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          if (recent.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'History',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: _WtPeach.ink,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _openLogSheet(),
                                  style: TextButton.styleFrom(
                                    foregroundColor: _WtPeach.coral,
                                  ),
                                  child: const Text(
                                    'Add past day',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            for (final log in recent) ...[
                              Dismissible(
                                key: ValueKey(log['date']?.toString() ?? ''),
                                direction: DismissDirection.endToStart,
                                confirmDismiss: (_) async {
                                  await _deleteLog(
                                    log['date']?.toString() ?? '',
                                  );
                                  return false;
                                },
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 18),
                                  decoration: BoxDecoration(
                                    color: AppColors.mistPink,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.magenta,
                                  ),
                                ),
                                child: Material(
                                  color: _WtPeach.white,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => _openLogSheet(existing: log),
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                        14,
                                        12,
                                        12,
                                        12,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: _WtPeach.border,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: _WtPeach.bgTop,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              ((log['weightKg'] as num?)
                                                          ?.toDouble() ??
                                                      0)
                                                  .toStringAsFixed(1),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: _WtPeach.coral,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _prettyDate(
                                                    log['date']?.toString() ??
                                                        '',
                                                  ),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    color: _WtPeach.ink,
                                                  ),
                                                ),
                                                if ((log['note']?.toString() ??
                                                        '')
                                                    .isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    log['note'].toString(),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: _WtPeach.muted,
                                                    ),
                                                  ),
                                                ] else
                                                  const Text(
                                                    'Tap to edit · swipe to delete',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: _WtPeach.muted,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            color: _WtPeach.muted,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                          const SizedBox(height: 8),
                          const Text(
                            'Weight guidance is educational. Your clinician’s advice comes first — especially with sudden swelling or rapid gain.',
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.35,
                              color: _WtPeach.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _TipBanner extends StatelessWidget {
  const _TipBanner({
    required this.text,
    this.icon = Icons.lightbulb_outline_rounded,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _WtPeach.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _WtPeach.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: _WtPeach.coral),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: _WtPeach.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: _WtPeach.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _WtPeach.border),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _WtPeach.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: _WtPeach.ink,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: child,
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? _WtPeach.coral : _WtPeach.bgTop,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(
            icon,
            color: filled ? _WtPeach.white : _WtPeach.coral,
            size: 26,
          ),
        ),
      ),
    );
  }
}

class _WeightLogDraft {
  const _WeightLogDraft({
    required this.date,
    required this.weightKg,
    required this.note,
  });

  final DateTime date;
  final double weightKg;
  final String note;
}

class _WeightSettingsDraft {
  const _WeightSettingsDraft({
    required this.startingWeight,
    required this.goalMin,
    required this.goalMax,
  });

  final double startingWeight;
  final double goalMin;
  final double goalMax;
}

class _WeightLogSheet extends StatefulWidget {
  const _WeightLogSheet({
    required this.title,
    required this.initialDate,
    required this.initialWeight,
    required this.initialNote,
    required this.prettyDate,
  });

  final String title;
  final DateTime initialDate;
  final double initialWeight;
  final String initialNote;
  final String Function(String dateKey) prettyDate;

  @override
  State<_WeightLogSheet> createState() => _WeightLogSheetState();
}

class _WeightLogSheetState extends State<_WeightLogSheet> {
  late DateTime _date;
  late double _weight;
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
    _weight = double.parse(widget.initialWeight.toStringAsFixed(1));
    _noteCtrl = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _nudge(double delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _weight = (_weight + delta).clamp(20.0, 250.0);
      _weight = double.parse(_weight.toStringAsFixed(1));
    });
  }

  void _save() {
    Navigator.pop(
      context,
      _WeightLogDraft(
        date: _date,
        weightKg: _weight,
        note: _noteCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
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
                color: _WtPeach.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            widget.title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _WtPeach.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Use + / − or pick another day',
            style: TextStyle(fontSize: 12.5, color: _WtPeach.muted),
          ),
          const SizedBox(height: 14),
          Material(
            color: _WtPeach.bgTop,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now(),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: _WtPeach.coral,
                          onPrimary: _WtPeach.white,
                          surface: _WtPeach.cream,
                          onSurface: _WtPeach.ink,
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (picked != null) {
                  setState(() {
                    _date = DateTime(picked.year, picked.month, picked.day);
                  });
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_rounded, color: _WtPeach.coral),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Date',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      widget.prettyDate(UserRepository.dailyTaskDateKey(_date)),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _WtPeach.coral,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundBtn(icon: Icons.remove_rounded, onTap: () => _nudge(-0.1)),
              const SizedBox(width: 20),
              Text(
                '${_weight.toStringAsFixed(1)} kg',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: _WtPeach.ink,
                ),
              ),
              const SizedBox(width: 20),
              _RoundBtn(
                icon: Icons.add_rounded,
                filled: true,
                onTap: () => _nudge(0.1),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'Morning, after meal…',
              filled: true,
              fillColor: _WtPeach.bgTop,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _WtPeach.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _WtPeach.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _WtPeach.coral),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: _WtPeach.coral,
                foregroundColor: _WtPeach.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Save',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightSettingsSheet extends StatefulWidget {
  const _WeightSettingsSheet({
    required this.startingWeight,
    required this.goalMin,
    required this.goalMax,
    required this.isPregnant,
  });

  final double startingWeight;
  final double goalMin;
  final double goalMax;
  final bool isPregnant;

  @override
  State<_WeightSettingsSheet> createState() => _WeightSettingsSheetState();
}

class _WeightSettingsSheetState extends State<_WeightSettingsSheet> {
  late double _start;
  late double _min;
  late double _max;

  static const _presets = [
    ('Typical', 5.0, 11.5),
    ('Lower', 3.0, 9.0),
    ('Higher', 7.0, 16.0),
  ];

  @override
  void initState() {
    super.initState();
    _start = double.parse(widget.startingWeight.toStringAsFixed(1));
    _min = double.parse(widget.goalMin.toStringAsFixed(1));
    _max = double.parse(widget.goalMax.toStringAsFixed(1));
  }

  void _nudgeStart(double d) {
    setState(() {
      _start = (_start + d).clamp(20.0, 250.0);
      _start = double.parse(_start.toStringAsFixed(1));
    });
  }

  void _nudgeMin(double d) {
    setState(() {
      _min = (_min + d).clamp(0.0, 40.0);
      _min = double.parse(_min.toStringAsFixed(1));
      if (_max < _min) _max = _min;
    });
  }

  void _nudgeMax(double d) {
    setState(() {
      _max = (_max + d).clamp(_min, 50.0);
      _max = double.parse(_max.toStringAsFixed(1));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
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
                color: _WtPeach.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Goals & starting weight',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _WtPeach.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.isPregnant
                ? 'Set your pre-pregnancy or early weight, plus a healthy change range. Confirm ranges with your clinician.'
                : 'Starting weight is your baseline. Range is your target change.',
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: _WtPeach.muted,
            ),
          ),
          if (widget.isPregnant) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in _presets)
                  ActionChip(
                    label: Text(
                      '${p.$1} ${p.$2.toStringAsFixed(0)}–${p.$3.toStringAsFixed(0)}',
                    ),
                    onPressed: () => setState(() {
                      _min = p.$2;
                      _max = p.$3;
                    }),
                    backgroundColor: _WtPeach.bgTop,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: _WtPeach.ink,
                    ),
                    side: const BorderSide(color: _WtPeach.border),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          _StepperRow(
            label: 'Starting weight',
            valueLabel: '${_start.toStringAsFixed(1)} kg',
            onMinus: () => _nudgeStart(-0.1),
            onPlus: () => _nudgeStart(0.1),
          ),
          const SizedBox(height: 12),
          _StepperRow(
            label: 'Target change (min)',
            valueLabel: '${_min.toStringAsFixed(1)} kg',
            onMinus: () => _nudgeMin(-0.5),
            onPlus: () => _nudgeMin(0.5),
          ),
          const SizedBox(height: 12),
          _StepperRow(
            label: 'Target change (max)',
            valueLabel: '${_max.toStringAsFixed(1)} kg',
            onMinus: () => _nudgeMax(-0.5),
            onPlus: () => _nudgeMax(0.5),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  _WeightSettingsDraft(
                    startingWeight: _start,
                    goalMin: _min,
                    goalMax: _max,
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: _WtPeach.coral,
                foregroundColor: _WtPeach.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Save settings',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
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
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: _WtPeach.bgTop,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _WtPeach.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _WtPeach.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  valueLabel,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _WtPeach.ink,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onMinus,
            icon: const Icon(Icons.remove_circle_outline),
            color: _WtPeach.coral,
          ),
          IconButton(
            onPressed: onPlus,
            icon: const Icon(Icons.add_circle_outline),
            color: _WtPeach.coral,
          ),
        ],
      ),
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  const _WeightChartPainter({required this.weights, required this.labels});

  final List<double> weights;
  final List<String> labels;

  @override
  void paint(Canvas canvas, Size size) {
    if (weights.isEmpty) return;

    final grid = Paint()
      ..color = _WtPeach.border
      ..strokeWidth = 1;
    final line = Paint()
      ..color = _WtPeach.coral
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()..color = _WtPeach.coral;

    const left = 4.0;
    final chartBottom = size.height - 22;

    for (var i = 0; i < 4; i++) {
      final y = i * chartBottom / 3;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
    }

    final minW = weights.reduce((a, b) => a < b ? a : b);
    final maxW = weights.reduce((a, b) => a > b ? a : b);
    final span = (maxW - minW).abs() < 0.5 ? 2.0 : (maxW - minW);
    final padMin = minW - span * 0.2;
    final padMax = maxW + span * 0.2;
    final range = (padMax - padMin).clamp(1.0, 200.0);

    final path = Path();
    final count = weights.length;
    for (var i = 0; i < count; i++) {
      final x = count == 1
          ? size.width / 2
          : left + i * (size.width - left) / (count - 1);
      final normalized = ((weights[i] - padMin) / range).clamp(0.0, 1.0);
      final y = chartBottom - normalized * (chartBottom - 8);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 4, dot);
      if (i < labels.length) {
        final text = TextPainter(
          text: TextSpan(
            text: labels[i],
            style: const TextStyle(fontSize: 9, color: _WtPeach.muted),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, Offset(x - text.width / 2, chartBottom + 6));
      }
    }
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) =>
      oldDelegate.weights != weights || oldDelegate.labels != labels;
}
