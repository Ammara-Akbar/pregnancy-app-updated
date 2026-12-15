import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';
import 'pregnant_tool_log_history_screen.dart';

abstract final class _BpPeach {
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
  static const urgent = AppColors.burgundy;
  static const softBlue = AppColors.iconBlue;
}

enum _BpCategory { low, normal, elevated, high }

_BpCategory _categorize(int systolic, int diastolic) {
  if (systolic < 90 || diastolic < 60) return _BpCategory.low;
  if (systolic >= 140 || diastolic >= 90) return _BpCategory.high;
  if (systolic >= 120 || diastolic >= 80) return _BpCategory.elevated;
  return _BpCategory.normal;
}

extension on _BpCategory {
  String get label => switch (this) {
    _BpCategory.low => 'Low',
    _BpCategory.normal => 'Normal',
    _BpCategory.elevated => 'Elevated',
    _BpCategory.high => 'High',
  };

  String get range => switch (this) {
    _BpCategory.low => 'Below 90/60',
    _BpCategory.normal => '90/60 – 119/79',
    _BpCategory.elevated => '120/80 – 139/89',
    _BpCategory.high => '140/90 or higher',
  };

  Color get color => switch (this) {
    _BpCategory.low => _BpPeach.softBlue,
    _BpCategory.normal => _BpPeach.teal,
    _BpCategory.elevated => _BpPeach.warn,
    _BpCategory.high => _BpPeach.urgent,
  };

  String advice({required bool pregnant}) => switch (this) {
    _BpCategory.low =>
      'Slightly low. Rest, drink fluids, and rise slowly from sitting.',
    _BpCategory.normal =>
      pregnant
          ? 'In a typical range. Keep logging — patterns matter more than one number.'
          : 'Your blood pressure is in a healthy range.',
    _BpCategory.elevated =>
      pregnant
          ? 'A little high. Rest 5–10 minutes and re-check. Mention it at your next visit.'
          : 'A little high. Rest and re-check; mention it at your next visit.',
    _BpCategory.high =>
      pregnant
          ? 'High for pregnancy (≥140/90). Contact your maternity team today — sooner with headache, vision changes, swelling, or upper-belly pain.'
          : 'High reading. Contact your doctor or midwife promptly.',
  };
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
  bool _saving = false;
  List<Map<String, dynamic>> _readings = [];

  String get _journeyId =>
      widget.journeyId ?? UserPreferences.instance.journeyId ?? 'pregnant';

  bool get _isPregnant => _journeyId == 'pregnant';

  int get _weeks => UserPreferences.instance.currentPregnancyWeek;

  Map<String, dynamic>? get _latest =>
      _readings.isEmpty ? null : _readings.first;

  int get _highCount7d {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    var n = 0;
    for (final r in _readings) {
      final t = _takenAtOf(r);
      if (t.isBefore(cutoff)) continue;
      final cat = _categorize(
        (r['systolic'] as num).toInt(),
        (r['diastolic'] as num).toInt(),
      );
      if (cat == _BpCategory.high || cat == _BpCategory.elevated) n++;
    }
    return n;
  }

  String get _avgLabel {
    if (_readings.isEmpty) return '—';
    final recent = _readings.take(7).toList();
    final sys =
        recent
            .map((r) => (r['systolic'] as num).toDouble())
            .fold<double>(0, (a, b) => a + b) /
        recent.length;
    final dia =
        recent
            .map((r) => (r['diastolic'] as num).toDouble())
            .fold<double>(0, (a, b) => a + b) /
        recent.length;
    return '${sys.round()}/${dia.round()}';
  }

  int? get _hoursSinceLast {
    final latest = _latest;
    if (latest == null) return null;
    return DateTime.now().difference(_takenAtOf(latest)).inHours;
  }

  List<int> get _chartSystolic {
    final recent = _readings.reversed.take(8).toList();
    return [for (final r in recent) (r['systolic'] as num).toInt()];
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
      final readings = await UserRepository.instance.getBpReadings(
        journeyId: _journeyId,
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

  DateTime _takenAtOf(Map<String, dynamic> reading) {
    final ms = (reading['takenAtMs'] as num?)?.toInt();
    if (ms != null && ms > 0) {
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    return DateTime.tryParse(reading['takenAt']?.toString() ?? '') ??
        DateTime.now();
  }

  String _timeLabel(DateTime takenAt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(takenAt.year, takenAt.month, takenAt.day);
    final difference = today.difference(day).inDays;
    final h = takenAt.hour % 12 == 0 ? 12 : takenAt.hour % 12;
    final m = takenAt.minute.toString().padLeft(2, '0');
    final period = takenAt.hour >= 12 ? 'PM' : 'AM';
    final time = '$h:$m $period';
    return switch (difference) {
      0 => 'Today · $time',
      1 => 'Yesterday · $time',
      _ => '${difference}d ago · $time',
    };
  }

  DoctorReport _doctorReport() {
    if (_readings.isEmpty) {
      return DoctorReport(
        title: 'Home Blood Pressure Log',
        clinicalFocus: 'Home BP self-monitoring',
        pregnancyWeek: _weeks,
        sections: const [
          DoctorSection(
            title: 'Data',
            paragraphs: [
              'No blood pressure readings were saved when this report was generated.',
            ],
          ),
        ],
      );
    }
    final latest = _latest;
    final latestBits = <DoctorKv>[];
    if (latest != null) {
      final sys = (latest['systolic'] as num).toInt();
      final dia = (latest['diastolic'] as num).toInt();
      final cat = _categorize(sys, dia);
      latestBits.addAll([
        DoctorKv('Latest reading', '$sys/$dia mmHg (${cat.label})'),
        DoctorKv(
          'Latest time',
          '${DoctorShare.date(_takenAtOf(latest))} ${DoctorShare.clock(_takenAtOf(latest))}',
        ),
        if ((latest['pulse'] as num?) != null)
          DoctorKv('Latest pulse', '${(latest['pulse'] as num).toInt()} bpm'),
      ]);
    }
    return DoctorReport(
      title: 'Home Blood Pressure Log',
      clinicalFocus: 'Home BP self-monitoring',
      pregnancyWeek: _weeks,
      summary: [
        DoctorKv('Total readings', '${_readings.length}'),
        DoctorKv('High readings (last 7 days)', '$_highCount7d'),
        ...latestBits,
      ],
      sections: [
        DoctorSection(
          title: 'Readings (newest first)',
          tableHeaders: const [
            'When',
            'BP (mmHg)',
            'Pulse',
            'Context',
            'Category',
            'Symptoms / notes',
          ],
          tableRows: [
            for (final r in _readings.take(40))
              [
                () {
                  final at = _takenAtOf(r);
                  return '${DoctorShare.date(at)} ${DoctorShare.clock(at)}';
                }(),
                '${(r['systolic'] as num?)?.toInt() ?? '—'}/'
                    '${(r['diastolic'] as num?)?.toInt() ?? '—'}',
                '${(r['pulse'] as num?)?.toInt() ?? '—'}',
                r['context']?.toString() ?? '—',
                _categorize(
                  (r['systolic'] as num?)?.toInt() ?? 0,
                  (r['diastolic'] as num?)?.toInt() ?? 0,
                ).label,
                () {
                  final parts = [
                    ...(((r['symptoms'] as List?) ?? const []).map(
                      (e) => e.toString(),
                    )),
                    if ((r['note']?.toString().trim() ?? '').isNotEmpty)
                      'note: ${r['note']}',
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
      subject: 'Blood pressure log for my care team',
      report: _doctorReport(),
    );
  }

  PregnantToolLogItem _toHistoryItem(Map<String, dynamic> reading) {
    final at = _takenAtOf(reading);
    final sys = (reading['systolic'] as num?)?.toInt() ?? 0;
    final dia = (reading['diastolic'] as num?)?.toInt() ?? 0;
    final pulse = (reading['pulse'] as num?)?.toInt() ?? 0;
    final note = reading['note']?.toString().trim() ?? '';
    final cat = _categorize(sys, dia);
    return PregnantToolLogItem(
      id: reading['id']?.toString() ??
          'bp_${at.millisecondsSinceEpoch}',
      at: at,
      title: '$sys/$dia mmHg',
      subtitle: pulse > 0
          ? '${_timeLabel(at)} · Pulse $pulse'
          : _timeLabel(at),
      badge: cat.label,
      badgeColor: cat.color,
      details: [
        (label: 'Reading', value: '$sys/$dia mmHg'),
        (label: 'Category', value: cat.label),
        if (pulse > 0) (label: 'Pulse', value: '$pulse bpm'),
        (
          label: 'Taken',
          value: '${DoctorShare.date(at)} ${DoctorShare.clock(at)}',
        ),
        if (note.isNotEmpty) (label: 'Note', value: note),
      ],
      raw: reading,
    );
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PregnantToolLogHistoryScreen(
          title: 'BP History',
          accent: _BpPeach.magenta,
          background: _BpPeach.cream,
          ink: _BpPeach.ink,
          muted: _BpPeach.muted,
          border: _BpPeach.border,
          surface: _BpPeach.white,
          emptyMessage: 'No blood pressure readings saved yet.',
          loadLogs: () async {
            final readings = await UserRepository.instance.getBpReadings(
              journeyId: _journeyId,
              limit: 120,
            );
            return [for (final r in readings) _toHistoryItem(r)];
          },
          onDelete: (item) => UserRepository.instance.deleteBpReading(
            journeyId: _journeyId,
            readingId: item.id,
          ),
          doctorReport: (items) {
            if (items.isEmpty) return _doctorReport();
            return DoctorReport(
              title: 'Blood Pressure Log',
              clinicalFocus: 'Patient-reported blood pressure readings',
              pregnancyWeek: UserPreferences.instance.currentPregnancyWeek,
              summary: [
                DoctorKv('Readings included', '${items.length}'),
                DoctorKv('Latest', items.first.title),
              ],
              sections: [
                DoctorSection(
                  title: 'Readings',
                  tableHeaders: const [
                    'When',
                    'BP',
                    'Pulse',
                    'Category',
                    'Note',
                  ],
                  tableRows: [
                    for (final item in items)
                      [
                        '${DoctorShare.date(item.at)} ${DoctorShare.clock(item.at)}',
                        item.title,
                        '${(item.raw?['pulse'] as num?)?.toInt() ?? '—'}',
                        item.badge ?? '—',
                        (item.raw?['note']?.toString().trim().isNotEmpty ??
                                false)
                            ? item.raw!['note'].toString().trim()
                            : '—',
                      ],
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openReadingSheet({Map<String, dynamic>? existing}) async {
    if (_saving) return;

    final result = await showModalBottomSheet<_BpDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _BpPeach.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return _BpReadingSheet(
          title: existing == null ? 'Add reading' : 'Edit reading',
          initialSystolic: (existing?['systolic'] as num?)?.toInt() ?? 110,
          initialDiastolic: (existing?['diastolic'] as num?)?.toInt() ?? 70,
          initialPulse: (existing?['pulse'] as num?)?.toInt() ?? 72,
          initialNote: existing?['note']?.toString() ?? '',
          initialTakenAt: existing == null
              ? DateTime.now()
              : _takenAtOf(existing),
          initialContext: existing?['context']?.toString() ?? 'resting',
          initialSymptoms: ((existing?['symptoms'] as List?) ?? const [])
              .map((e) => e.toString())
              .toSet(),
          pregnant: _isPregnant,
        );
      },
    );

    if (result == null || !mounted) return;

    setState(() => _saving = true);
    try {
      final noteParts = <String>[
        if (result.note.isNotEmpty) result.note,
        if (result.context != 'resting') 'Context: ${result.context}',
        if (result.symptoms.isNotEmpty)
          'Symptoms: ${result.symptoms.join(', ')}',
      ];
      await UserRepository.instance.saveBpReading(
        journeyId: _journeyId,
        systolic: result.systolic,
        diastolic: result.diastolic,
        pulse: result.pulse,
        note: noteParts.join(' · '),
        takenAt: result.takenAt,
        readingId: existing?['id']?.toString(),
      );
      await _load();
      if (!mounted) return;

      final cat = _categorize(result.systolic, result.diastolic);
      final urgent = cat == _BpCategory.high || result.symptoms.isNotEmpty;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: urgent ? _BpPeach.urgent : _BpPeach.ink,
          content: Text(
            urgent
                ? 'Saved ${result.systolic}/${result.diastolic} — seek care if symptoms continue'
                : 'Saved ${result.systolic}/${result.diastolic} mmHg',
          ),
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

  Future<void> _deleteReading(Map<String, dynamic> reading) async {
    final id = reading['id']?.toString() ?? '';
    if (id.isEmpty) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _BpPeach.cream,
        title: const Text(
          'Delete reading?',
          style: TextStyle(color: _BpPeach.ink),
        ),
        content: Text(
          'Remove ${reading['systolic']}/${reading['diastolic']} mmHg from history.',
          style: const TextStyle(color: _BpPeach.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: _BpPeach.coral),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await UserRepository.instance.deleteBpReading(
        journeyId: _journeyId,
        readingId: id,
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final latest = _latest;
    final category = latest == null
        ? null
        : _categorize(
            (latest['systolic'] as num).toInt(),
            (latest['diastolic'] as num).toInt(),
          );
    final hoursSince = _hoursSinceLast;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _BpPeach.bgTop,
        appBar: AppBar(
          backgroundColor: _BpPeach.bgTop,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          foregroundColor: _BpPeach.ink,
          centerTitle: true,
          title: const Text(
            'BP Tracker',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          actions: [
            IconButton(
              tooltip: 'History',
              onPressed: _loading ? null : _openHistory,
              icon: const Icon(Icons.history_rounded),
            ),
            DoctorShare.appBarIcon(
              onPressed: _loading ? null : _shareWithDoctor,
              color: _BpPeach.ink,
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_BpPeach.bgTop, _BpPeach.cream, _BpPeach.cream],
              stops: [0, 0.2, 1],
            ),
          ),
          child: PregnantDatesGate(
            message:
                'BP tracking shows your pregnancy week for context. Add your date to unlock it.',
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: _BpPeach.magenta),
                  )
                : SafeArea(
                    top: false,
                    child: RefreshIndicator(
                      color: _BpPeach.coral,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                        children: [
                          Text(
                            _isPregnant
                                ? 'Week $_weeks · home readings help you spot changes early'
                                : 'Keep an eye on your blood pressure',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: _BpPeach.muted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const _TipBanner(
                            icon: Icons.tips_and_updates_outlined,
                            text:
                                'Sit quietly 5 minutes, feet flat, arm supported at heart level. Avoid caffeine just before measuring.',
                          ),
                          if (hoursSince != null && hoursSince >= 48) ...[
                            const SizedBox(height: 10),
                            _TipBanner(
                              icon: Icons.schedule_rounded,
                              text: hoursSince >= 72
                                  ? 'It’s been ${hoursSince ~/ 24} days since your last reading. A check-in keeps your trend useful.'
                                  : 'Last reading was about $hoursSince hours ago — log when you next check.',
                            ),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _BpPeach.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: _BpPeach.border),
                            ),
                            child: Row(
                              children: [
                                Image.asset(
                                  'assets/images/bp_tracker_hero.png',
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.monitor_heart_outlined,
                                    size: 72,
                                    color: _BpPeach.coral,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: latest == null
                                      ? const Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'No readings yet',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                                color: _BpPeach.ink,
                                              ),
                                            ),
                                            SizedBox(height: 6),
                                            Text(
                                              'Add your first BP reading to start tracking.',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                height: 1.35,
                                                color: _BpPeach.muted,
                                              ),
                                            ),
                                          ],
                                        )
                                      : Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Latest reading',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: _BpPeach.muted,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text.rich(
                                              TextSpan(
                                                text:
                                                    '${latest['systolic']}/${latest['diastolic']}',
                                                style: const TextStyle(
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.w800,
                                                  color: _BpPeach.ink,
                                                ),
                                                children: const [
                                                  TextSpan(
                                                    text: ' mmHg',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _timeLabel(_takenAtOf(latest)),
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: _BpPeach.muted,
                                              ),
                                            ),
                                            if (((latest['pulse'] as num?)
                                                        ?.toInt() ??
                                                    0) >
                                                0) ...[
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.favorite_rounded,
                                                    size: 13,
                                                    color: _BpPeach.magenta,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Pulse ${latest['pulse']} bpm',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color: _BpPeach.muted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                            if (category != null) ...[
                                              const SizedBox(height: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: category.color
                                                      .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  category.label,
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: category.color,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                ),
                              ],
                            ),
                          ),
                          if (_readings.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Avg (recent)',
                                    value: _avgLabel,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Elevated 7d',
                                    value: '$_highCount7d',
                                    accent: _highCount7d > 0
                                        ? _BpPeach.warn
                                        : _BpPeach.teal,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Saved',
                                    value: '${_readings.length}',
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (category != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: category.color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: category.color.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    category == _BpCategory.high
                                        ? Icons.priority_high_rounded
                                        : Icons.info_outline_rounded,
                                    size: 20,
                                    color: category.color,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      category.advice(pregnant: _isPregnant),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        height: 1.4,
                                        fontWeight: FontWeight.w600,
                                        color: category.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_chartSystolic.length >= 2) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                16,
                                16,
                                12,
                              ),
                              decoration: BoxDecoration(
                                color: _BpPeach.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: _BpPeach.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Systolic trend',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: _BpPeach.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Recent readings (oldest → newest)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _BpPeach.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    height: 120,
                                    width: double.infinity,
                                    child: CustomPaint(
                                      painter: _BpTrendPainter(
                                        values: _chartSystolic,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _BpPeach.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: _BpPeach.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'What readings mean',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: _BpPeach.ink,
                                  ),
                                ),
                                if (_isPregnant) ...[
                                  const SizedBox(height: 6),
                                  const Text(
                                    'In pregnancy, 140/90 or higher often needs same-day clinical advice.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: _BpPeach.muted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                for (final item in _BpCategory.values)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: item.color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 72,
                                          child: Text(
                                            item.label,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: item == category
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: item == category
                                                  ? item.color
                                                  : _BpPeach.ink,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            item.range,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: _BpPeach.muted,
                                            ),
                                          ),
                                        ),
                                        if (item == category)
                                          Icon(
                                            Icons.check_circle_rounded,
                                            size: 16,
                                            color: item.color,
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            decoration: BoxDecoration(
                              color: _BpPeach.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: _BpPeach.border),
                            ),
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    14,
                                    8,
                                    4,
                                  ),
                                  child: Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'History',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: _BpPeach.ink,
                                          ),
                                        ),
                                      ),
                                      if (_readings.isNotEmpty)
                                        Text(
                                          '${_readings.length} saved',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: _BpPeach.muted,
                                          ),
                                        ),
                                      TextButton(
                                        onPressed: _openHistory,
                                        style: TextButton.styleFrom(
                                          foregroundColor: _BpPeach.magenta,
                                        ),
                                        child: const Text(
                                          'View all',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_readings.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      16,
                                      12,
                                      16,
                                      20,
                                    ),
                                    child: Text(
                                      'Your readings will show up here after you save one.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: _BpPeach.muted,
                                      ),
                                    ),
                                  )
                                else
                                  for (
                                    var i = 0;
                                    i < _readings.length;
                                    i++
                                  ) ...[
                                    _BpHistoryTile(
                                      reading: _readings[i],
                                      timeLabel: _timeLabel(
                                        _takenAtOf(_readings[i]),
                                      ),
                                      onTap: () => _openReadingSheet(
                                        existing: _readings[i],
                                      ),
                                      onDelete: () =>
                                          _deleteReading(_readings[i]),
                                    ),
                                    if (i < _readings.length - 1)
                                      const Divider(
                                        height: 1,
                                        indent: 70,
                                        color: _BpPeach.border,
                                      ),
                                  ],
                                const SizedBox(height: 6),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 52,
                            child: FilledButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () => _openReadingSheet(),
                              style: FilledButton.styleFrom(
                                backgroundColor: _BpPeach.coral,
                                foregroundColor: _BpPeach.white,
                                disabledBackgroundColor: _BpPeach.coral
                                    .withValues(alpha: 0.4),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: _saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: _BpPeach.white,
                                      ),
                                    )
                                  : const Icon(Icons.add_rounded),
                              label: Text(
                                latest == null
                                    ? 'Add first reading'
                                    : 'Add reading',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Home BP logs are educational. Follow your clinician’s thresholds — seek urgent care for severe headache, vision changes, sudden swelling, or upper abdominal pain.',
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.35,
                              color: _BpPeach.muted,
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
  const _TipBanner({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _BpPeach.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _BpPeach.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: _BpPeach.coral),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: _BpPeach.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.accent});

  final String label;
  final String value;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: _BpPeach.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _BpPeach.border),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _BpPeach.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: accent ?? _BpPeach.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _BpHistoryTile extends StatelessWidget {
  const _BpHistoryTile({
    required this.reading,
    required this.timeLabel,
    required this.onTap,
    required this.onDelete,
  });

  final Map<String, dynamic> reading;
  final String timeLabel;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final systolic = (reading['systolic'] as num).toInt();
    final diastolic = (reading['diastolic'] as num).toInt();
    final pulse = (reading['pulse'] as num?)?.toInt() ?? 0;
    final category = _categorize(systolic, diastolic);

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: category.color.withValues(alpha: 0.14),
        child: Icon(
          Icons.monitor_heart_outlined,
          size: 20,
          color: category.color,
        ),
      ),
      title: Text(
        '$systolic/$diastolic mmHg',
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: _BpPeach.ink,
        ),
      ),
      subtitle: Text(
        pulse > 0 ? '$timeLabel · Pulse $pulse' : timeLabel,
        style: const TextStyle(fontSize: 11.5, color: _BpPeach.muted),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            category.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: category.color,
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: _BpPeach.muted,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _BpDraft {
  const _BpDraft({
    required this.systolic,
    required this.diastolic,
    required this.pulse,
    required this.note,
    required this.takenAt,
    required this.context,
    required this.symptoms,
  });

  final int systolic;
  final int diastolic;
  final int pulse;
  final String note;
  final DateTime takenAt;
  final String context;
  final Set<String> symptoms;
}

class _BpReadingSheet extends StatefulWidget {
  const _BpReadingSheet({
    required this.title,
    required this.initialSystolic,
    required this.initialDiastolic,
    required this.initialPulse,
    required this.initialNote,
    required this.initialTakenAt,
    required this.initialContext,
    required this.initialSymptoms,
    required this.pregnant,
  });

  final String title;
  final int initialSystolic;
  final int initialDiastolic;
  final int initialPulse;
  final String initialNote;
  final DateTime initialTakenAt;
  final String initialContext;
  final Set<String> initialSymptoms;
  final bool pregnant;

  @override
  State<_BpReadingSheet> createState() => _BpReadingSheetState();
}

class _BpReadingSheetState extends State<_BpReadingSheet> {
  static const _contexts = [
    ('resting', 'Resting'),
    ('after_activity', 'After activity'),
    ('morning', 'Morning'),
    ('evening', 'Evening'),
  ];

  static const _symptomOptions = [
    ('headache', 'Headache'),
    ('vision', 'Vision changes'),
    ('swelling', 'Sudden swelling'),
    ('upper_belly', 'Upper belly pain'),
  ];

  late int _systolic;
  late int _diastolic;
  late int _pulse;
  late DateTime _takenAt;
  late String _context;
  late Set<String> _symptoms;
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _systolic = widget.initialSystolic.clamp(60, 250);
    _diastolic = widget.initialDiastolic.clamp(40, 150);
    _pulse = widget.initialPulse.clamp(0, 220);
    _takenAt = widget.initialTakenAt;
    _context = widget.initialContext;
    _symptoms = {...widget.initialSymptoms};
    _noteCtrl = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  _BpCategory get _liveCategory => _categorize(_systolic, _diastolic);

  void _nudgeSys(int d) {
    HapticFeedback.selectionClick();
    setState(() => _systolic = (_systolic + d).clamp(60, 250));
  }

  void _nudgeDia(int d) {
    HapticFeedback.selectionClick();
    setState(() => _diastolic = (_diastolic + d).clamp(40, 150));
  }

  void _nudgePulse(int d) {
    HapticFeedback.selectionClick();
    setState(() => _pulse = (_pulse + d).clamp(0, 220));
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _takenAt,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _BpPeach.coral,
              onPrimary: _BpPeach.white,
              surface: _BpPeach.cream,
              onSurface: _BpPeach.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_takenAt),
    );
    if (time == null || !mounted) return;
    setState(() {
      _takenAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  String _takenLabel() {
    final h = _takenAt.hour % 12 == 0 ? 12 : _takenAt.hour % 12;
    final m = _takenAt.minute.toString().padLeft(2, '0');
    final p = _takenAt.hour >= 12 ? 'PM' : 'AM';
    return '${_takenAt.day}/${_takenAt.month} · $h:$m $p';
  }

  void _save() {
    if (_systolic <= 0 || _diastolic <= 0) return;
    Navigator.pop(
      context,
      _BpDraft(
        systolic: _systolic,
        diastolic: _diastolic,
        pulse: _pulse,
        note: _noteCtrl.text.trim(),
        takenAt: _takenAt,
        context: _context,
        symptoms: _symptoms,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cat = _liveCategory;
    final showSymptomWarn =
        widget.pregnant && (cat == _BpCategory.high || _symptoms.isNotEmpty);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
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
                  color: _BpPeach.border,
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
                color: _BpPeach.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Use + / − to set values — no typing needed',
              style: TextStyle(fontSize: 12.5, color: _BpPeach.muted),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cat.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$_systolic/$_diastolic mmHg',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: cat.color,
                      ),
                    ),
                  ),
                  Text(
                    cat.label,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: cat.color,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _StepperCard(
              label: 'Systolic (upper)',
              value: '$_systolic',
              unit: 'mmHg',
              onMinus: () => _nudgeSys(-1),
              onPlus: () => _nudgeSys(1),
            ),
            const SizedBox(height: 10),
            _StepperCard(
              label: 'Diastolic (lower)',
              value: '$_diastolic',
              unit: 'mmHg',
              onMinus: () => _nudgeDia(-1),
              onPlus: () => _nudgeDia(1),
            ),
            const SizedBox(height: 10),
            _StepperCard(
              label: 'Pulse (optional)',
              value: '$_pulse',
              unit: 'bpm',
              onMinus: () => _nudgePulse(-1),
              onPlus: () => _nudgePulse(1),
            ),
            const SizedBox(height: 12),
            const Text(
              'When / context',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: _BpPeach.ink,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in _contexts)
                  ChoiceChip(
                    label: Text(c.$2),
                    selected: _context == c.$1,
                    onSelected: (_) => setState(() => _context = c.$1),
                    selectedColor: _BpPeach.bgTop,
                    backgroundColor: _BpPeach.white,
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _context == c.$1 ? _BpPeach.coral : _BpPeach.ink,
                    ),
                    side: BorderSide(
                      color: _context == c.$1
                          ? _BpPeach.coral
                          : _BpPeach.border,
                    ),
                  ),
              ],
            ),
            if (widget.pregnant) ...[
              const SizedBox(height: 14),
              const Text(
                'Any warning symptoms?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _BpPeach.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in _symptomOptions)
                    FilterChip(
                      label: Text(s.$2),
                      selected: _symptoms.contains(s.$1),
                      onSelected: (_) {
                        setState(() {
                          if (_symptoms.contains(s.$1)) {
                            _symptoms.remove(s.$1);
                          } else {
                            _symptoms.add(s.$1);
                          }
                        });
                      },
                      selectedColor: AppColors.blush,
                      checkmarkColor: _BpPeach.urgent,
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _symptoms.contains(s.$1)
                            ? _BpPeach.urgent
                            : _BpPeach.ink,
                      ),
                      side: BorderSide(
                        color: _symptoms.contains(s.$1)
                            ? _BpPeach.urgent
                            : _BpPeach.border,
                      ),
                    ),
                ],
              ),
            ],
            if (showSymptomWarn) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.blush,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _BpPeach.urgent.withValues(alpha: 0.35),
                  ),
                ),
                child: const Text(
                  'High BP and/or warning symptoms in pregnancy need clinical advice today — don’t rely on this log alone.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: _BpPeach.ink,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Material(
              color: _BpPeach.bgTop,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDateTime,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.schedule_rounded, color: _BpPeach.coral),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'When measured',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        _takenLabel(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _BpPeach.coral,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Left arm, after rest…',
                filled: true,
                fillColor: _BpPeach.bgTop,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _BpPeach.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _BpPeach.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _BpPeach.coral),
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
                  backgroundColor: _BpPeach.coral,
                  foregroundColor: _BpPeach.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Save reading',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperCard extends StatelessWidget {
  const _StepperCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final String unit;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: _BpPeach.bgTop,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _BpPeach.border),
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
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _BpPeach.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$value $unit',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _BpPeach.ink,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onMinus,
            icon: const Icon(Icons.remove_circle_outline),
            color: _BpPeach.coral,
          ),
          IconButton(
            onPressed: onPlus,
            icon: const Icon(Icons.add_circle_outline),
            color: _BpPeach.coral,
          ),
        ],
      ),
    );
  }
}

class _BpTrendPainter extends CustomPainter {
  const _BpTrendPainter({required this.values});

  final List<int> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final grid = Paint()
      ..color = _BpPeach.border
      ..strokeWidth = 1;
    final line = Paint()
      ..color = _BpPeach.coral
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final threshold = Paint()
      ..color = _BpPeach.urgent.withValues(alpha: 0.35)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final dot = Paint()..color = _BpPeach.coral;

    for (var i = 0; i < 3; i++) {
      final y = i * size.height / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final minV = values.reduce((a, b) => a < b ? a : b).toDouble();
    final maxV = values.reduce((a, b) => a > b ? a : b).toDouble();
    final lo = (minV - 10).clamp(60, 200);
    final hi = (maxV + 10).clamp(lo + 20, 250);
    final range = hi - lo;

    // 140 line (pregnancy high threshold)
    if (140 >= lo && 140 <= hi) {
      final y140 = size.height - ((140 - lo) / range) * size.height;
      canvas.drawLine(Offset(0, y140), Offset(size.width, y140), threshold);
    }

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : i * size.width / (values.length - 1);
      final y = size.height - ((values[i] - lo) / range) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3.5, dot);
    }
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant _BpTrendPainter oldDelegate) =>
      oldDelegate.values != values;
}
