import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';
import 'miscarriage_checkup_screen.dart';
import 'miscarriage_daily_plan_data.dart';
import 'miscarriage_emergency_signs_screen.dart';
import 'miscarriage_emotional_support_screen.dart';
import 'miscarriage_medical_guidance_screen.dart';

enum _TriageLevel { emergency, contact, monitor }

class _SymptomOption {
  const _SymptomOption({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bg,
    this.urgent = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bg;
  final bool urgent;
}

class _SavedAssessment {
  const _SavedAssessment({
    required this.id,
    required this.level,
    required this.severity,
    required this.duration,
    required this.symptomIds,
    required this.dateMs,
    this.notes = '',
    this.bleedingAmount = '',
  });

  final String id;
  final _TriageLevel level;
  final String severity;
  final String duration;
  final List<String> symptomIds;
  final int dateMs;
  final String notes;
  final String bleedingAmount;

  factory _SavedAssessment.fromMap(Map<String, dynamic> map) {
    final levelRaw = (map['level'] ?? map['subtitle'] ?? 'monitor')
        .toString()
        .toLowerCase();
    final level = switch (levelRaw) {
      'emergency' => _TriageLevel.emergency,
      'contact' => _TriageLevel.contact,
      _ => _TriageLevel.monitor,
    };
    final symptoms = <String>[];
    final raw = map['symptoms'];
    if (raw is List) {
      for (final s in raw) {
        final t = s.toString().trim();
        if (t.isNotEmpty) symptoms.add(t);
      }
    } else {
      final note = (map['note'] ?? '').toString();
      if (note.isNotEmpty) {
        symptoms.addAll(
          note.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty),
        );
      }
    }
    return _SavedAssessment(
      id: map['id']?.toString() ?? '',
      level: level,
      severity: (map['severity'] ?? '').toString(),
      duration: (map['duration'] ?? '').toString(),
      symptomIds: symptoms,
      dateMs: (map['dateMs'] as num?)?.toInt() ??
          (map['updatedAtMs'] as num?)?.toInt() ??
          0,
      notes: (map['guidance'] ?? '').toString(),
      bleedingAmount: (map['bleedingAmount'] ?? '').toString(),
    );
  }
}

class _AssessmentResult {
  const _AssessmentResult({
    required this.level,
    required this.label,
    required this.body,
    required this.reasons,
    required this.actions,
  });

  final _TriageLevel level;
  final String label;
  final String body;
  final List<String> reasons;
  final List<_ActionItemData> actions;
}

enum _HistoryRange { today, days7, days30, all, pickDate }

/// Guided symptom triage for miscarriage recovery — save, history, next steps.
class MiscarriageSymptomCheckerScreen extends StatefulWidget {
  const MiscarriageSymptomCheckerScreen({super.key});

  @override
  State<MiscarriageSymptomCheckerScreen> createState() =>
      _MiscarriageSymptomCheckerScreenState();
}

class _MiscarriageSymptomCheckerScreenState
    extends State<MiscarriageSymptomCheckerScreen> {
  static const _journeyId = 'miscarriage_support';
  static const _toolType = 'symptom_checker';

  static const _symptoms = <_SymptomOption>[
    _SymptomOption(
      id: 'bleeding',
      title: 'Vaginal bleeding',
      subtitle: 'Spotting, flow, or soaking pads',
      icon: Icons.water_drop_rounded,
      color: Color(0xFFE45A7A),
      bg: Color(0xFFFCE8EF),
      urgent: true,
    ),
    _SymptomOption(
      id: 'clots',
      title: 'Large clots',
      subtitle: 'Clots larger than a golf ball',
      icon: Icons.bubble_chart_outlined,
      color: Color(0xFFE45A7A),
      bg: Color(0xFFFCE8EF),
      urgent: true,
    ),
    _SymptomOption(
      id: 'pain',
      title: 'Abdominal pain / cramps',
      subtitle: 'Mild ache to severe lower pain',
      icon: Icons.bolt_rounded,
      color: Color(0xFFE45A7A),
      bg: Color(0xFFFCE8EF),
      urgent: true,
    ),
    _SymptomOption(
      id: 'fever',
      title: 'Fever / chills',
      subtitle: 'Feeling hot, shivering, or 100.4°F+',
      icon: Icons.thermostat_rounded,
      color: Color(0xFFE07A4A),
      bg: Color(0xFFFFF0E6),
      urgent: true,
    ),
    _SymptomOption(
      id: 'dizziness',
      title: 'Dizziness or fainting',
      subtitle: 'Lightheaded, weak, or nearly passing out',
      icon: Icons.psychology_alt_outlined,
      color: Color(0xFFD45A5A),
      bg: Color(0xFFFCE8E8),
      urgent: true,
    ),
    _SymptomOption(
      id: 'breathing',
      title: 'Shortness of breath / chest pain',
      subtitle: 'Hard to breathe, chest tightness, or pressure',
      icon: Icons.air_rounded,
      color: Color(0xFFD45A5A),
      bg: Color(0xFFFCE8E8),
      urgent: true,
    ),
    _SymptomOption(
      id: 'discharge',
      title: 'Foul-smelling discharge',
      subtitle: 'Unusual odor that may signal infection',
      icon: Icons.coronavirus_outlined,
      color: Color(0xFFC24D7F),
      bg: Color(0xFFFCE7F0),
      urgent: true,
    ),
    _SymptomOption(
      id: 'back',
      title: 'Back pain',
      subtitle: 'Lower back ache or pressure',
      icon: Icons.accessibility_new_rounded,
      color: Color(0xFFD45A8C),
      bg: Color(0xFFFCE8EF),
    ),
    _SymptomOption(
      id: 'fatigue',
      title: 'Fatigue / weakness',
      subtitle: 'Extreme tiredness or low energy',
      icon: Icons.battery_alert_rounded,
      color: Color(0xFF5BA88A),
      bg: Color(0xFFE4F5EC),
    ),
    _SymptomOption(
      id: 'nausea',
      title: 'Nausea / vomiting',
      subtitle: 'Feeling sick or unable to keep fluids down',
      icon: Icons.sick_outlined,
      color: Color(0xFFE45A7A),
      bg: Color(0xFFFCE8EF),
    ),
    _SymptomOption(
      id: 'emotional',
      title: 'Emotional distress',
      subtitle: 'Overwhelm, panic, or grief that feels unmanageable',
      icon: Icons.favorite_outline_rounded,
      color: Color(0xFF8B6BA8),
      bg: Color(0xFFEDE6F8),
    ),
    _SymptomOption(
      id: 'other',
      title: 'Other symptoms',
      subtitle: 'Something else not listed',
      icon: Icons.more_horiz_rounded,
      color: Color(0xFF5B6BA8),
      bg: Color(0xFFE8EAF6),
    ),
  ];

  static const _severities = ['Mild', 'Moderate', 'Severe'];
  static const _durations = [
    'Just started',
    'A few hours',
    'Since yesterday',
    'More than 2 days',
  ];
  static const _bleedingAmounts = [
    'Spotting only',
    'Like a period',
    'Soaking 1+ pads / hour',
  ];

  int _step = 0;
  final Set<String> _selected = {};
  String _severity = 'Moderate';
  String _duration = 'A few hours';
  String _bleedingAmount = 'Like a period';
  final _notesCtrl = TextEditingController();
  bool _saving = false;
  bool _savedThisRun = false;
  List<_SavedAssessment> _history = const [];
  _HistoryRange _historyRange = _HistoryRange.days7;
  DateTime? _historyPickedDate;

  bool get _asksBleedingDetail =>
      _selected.contains('bleeding') || _selected.contains('clots');

  bool get _isHeavyBleed =>
      _asksBleedingDetail && _bleedingAmount == 'Soaking 1+ pads / hour';

  bool get _isSpottingOnly =>
      _asksBleedingDetail && _bleedingAmount == 'Spotting only';

  _AssessmentResult get _assessment {
    final ids = _selected;
    final bleeding = ids.contains('bleeding');
    final clots = ids.contains('clots');
    final pain = ids.contains('pain');
    final fever = ids.contains('fever');
    final dizzy = ids.contains('dizziness');
    final breathing = ids.contains('breathing');
    final foul = ids.contains('discharge');
    final back = ids.contains('back');
    final fatigue = ids.contains('fatigue');
    final nausea = ids.contains('nausea');
    final emotional = ids.contains('emotional');
    final other = ids.contains('other');

    final mild = _severity == 'Mild';
    final moderate = _severity == 'Moderate';
    final severe = _severity == 'Severe';
    final long = _duration == 'More than 2 days' ||
        _duration == 'Since yesterday';
    final veryLong = _duration == 'More than 2 days';
    final brief =
        _duration == 'Just started' || _duration == 'A few hours';

    final triggers = <String>[];
    var level = _TriageLevel.monitor;

    void escalate(_TriageLevel next, String reason) {
      if (next.index < level.index) level = next;
      triggers.add(reason);
    }

    // --- Hard emergency red flags (post-loss complications) ---
    if (breathing) {
      escalate(
        _TriageLevel.emergency,
        'Shortness of breath or chest pain needs urgent medical evaluation.',
      );
    }
    if (fever) {
      escalate(
        _TriageLevel.emergency,
        'Fever after miscarriage can signal infection — seek care now.',
      );
    }
    if (foul) {
      escalate(
        _TriageLevel.emergency,
        'Foul-smelling discharge can be a sign of infection.',
      );
    }
    if (dizzy && (severe || _isHeavyBleed || bleeding || clots || fever)) {
      escalate(
        _TriageLevel.emergency,
        'Dizziness with bleeding or illness can mean you need urgent care.',
      );
    } else if (dizzy && severe) {
      escalate(
        _TriageLevel.emergency,
        'Severe dizziness or near-fainting should be checked urgently.',
      );
    }
    if (_isHeavyBleed) {
      escalate(
        _TriageLevel.emergency,
        'Soaking 1 or more pads an hour is heavy bleeding and needs emergency care.',
      );
    }
    if (clots && (severe || _isHeavyBleed || (moderate && long))) {
      escalate(
        _TriageLevel.emergency,
        'Large clots with heavier or longer bleeding need urgent review.',
      );
    }
    if (severe && pain) {
      escalate(
        _TriageLevel.emergency,
        'Severe abdominal pain that is not settling needs urgent care.',
      );
    }
    if (severe && bleeding && !_isSpottingOnly) {
      escalate(
        _TriageLevel.emergency,
        'Severe bleeding symptoms need emergency evaluation.',
      );
    }

    // --- Same-day clinician contact ---
    if (dizzy && !severe && level != _TriageLevel.emergency) {
      escalate(
        _TriageLevel.contact,
        'Dizziness after loss should be reported to your clinician today.',
      );
    }
    if (clots && level == _TriageLevel.monitor) {
      escalate(
        _TriageLevel.contact,
        'Passing large clots should be reviewed by your care team today.',
      );
    }
    if (bleeding && !_isSpottingOnly && (moderate || severe || long)) {
      escalate(
        _TriageLevel.contact,
        'Period-like or ongoing bleeding after loss should be checked today.',
      );
    }
    if (bleeding && _isSpottingOnly && veryLong) {
      escalate(
        _TriageLevel.contact,
        'Spotting lasting more than 2 days is worth a clinician call.',
      );
    }
    if (pain && (moderate || severe || veryLong)) {
      escalate(
        _TriageLevel.contact,
        'Ongoing or moderate/severe cramps need a same-day clinical check.',
      );
    }
    if (nausea && severe && long) {
      escalate(
        _TriageLevel.contact,
        'Severe vomiting lasting a while can cause dehydration — call your clinician.',
      );
    }
    if (emotional && severe) {
      escalate(
        _TriageLevel.contact,
        'Severe emotional distress deserves prompt professional support.',
      );
    }
    if (fatigue && severe && (bleeding || dizzy || long)) {
      escalate(
        _TriageLevel.contact,
        'Severe weakness with bleeding or lasting fatigue should be assessed.',
      );
    }
    if (other && severe) {
      escalate(
        _TriageLevel.contact,
        'A severe unexplained symptom should be reviewed by your clinician.',
      );
    }

    // Combinations that raise concern even if each alone is milder
    final concernCount = [
      bleeding,
      clots,
      pain,
      fever,
      dizzy,
      foul,
      breathing,
    ].where((e) => e).length;
    if (concernCount >= 3 && level == _TriageLevel.monitor) {
      escalate(
        _TriageLevel.contact,
        'Several concerning symptoms together should be checked today.',
      );
    }
    if (concernCount >= 2 && severe && level == _TriageLevel.monitor) {
      escalate(
        _TriageLevel.contact,
        'More than one symptom marked severe needs clinical advice today.',
      );
    }

    // --- Monitor (expected / lower urgency recovery symptoms) ---
    if (level == _TriageLevel.monitor) {
      if (bleeding && _isSpottingOnly && brief && mild) {
        triggers.add(
          'Light spotting for a short time can happen during recovery — watch for heavier flow.',
        );
      } else if (bleeding && mild && brief) {
        triggers.add(
          'Mild bleeding that just started is common after loss, but track pad changes.',
        );
      }
      if (pain && mild && brief) {
        triggers.add(
          'Mild short-lived cramps are often part of recovery.',
        );
      }
      if (back && !severe) {
        triggers.add(
          'Back ache alone is often manageable with rest — escalate if pain becomes severe.',
        );
      }
      if (fatigue && !severe) {
        triggers.add(
          'Tiredness is common while hormones settle — rest and hydrate.',
        );
      }
      if (nausea && mild) {
        triggers.add(
          'Mild nausea can occur; call your clinician if you cannot keep fluids down.',
        );
      }
      if (emotional && !severe) {
        triggers.add(
          'Grief and overwhelm are valid — support tools can help while you monitor physical symptoms.',
        );
      }
      if (other && !severe) {
        triggers.add(
          'Keep notes on what you feel and re-check if anything worsens.',
        );
      }
      if (triggers.isEmpty) {
        triggers.add(
          'Based on what you selected, urgent complications look less likely right now.',
        );
      }
      triggers.add(
        'Seek urgent care if you soak pads quickly, faint, develop fever, foul discharge, or severe pain.',
      );
    }

    // Deduplicate reasons while keeping order
    final reasons = <String>[];
    final seen = <String>{};
    final summary =
        'You selected ${_selectedSymptoms.map((s) => s.title.toLowerCase()).take(3).join(', ')}'
        '${_selectedSymptoms.length > 3 ? ', and more' : ''} · ${_severity.toLowerCase()} · ${_duration.toLowerCase()}'
        '${_asksBleedingDetail ? ' · ${_bleedingAmount.toLowerCase()}' : ''}.';
    reasons.add(summary);
    for (final t in triggers) {
      if (seen.add(t)) reasons.add(t);
    }

    final label = switch (level) {
      _TriageLevel.emergency => 'Seek care now',
      _TriageLevel.contact => 'Contact your clinician today',
      _TriageLevel.monitor => 'Monitor at home for now',
    };

    final body = switch (level) {
      _TriageLevel.emergency =>
        'Your answers match urgent warning signs after pregnancy loss. Go to ER / urgent care or call emergency services now — do not wait on the app.',
      _TriageLevel.contact =>
        'Your answers suggest you should talk with your doctor, midwife, or clinic triage line today (same day). Do not wait to see if it “just settles.”',
      _TriageLevel.monitor =>
        'Your answers look more like symptoms that can be watched at home for now. Rest, hydrate, and re-check here or call your clinician if anything gets worse.',
    };

    final actions = <_ActionItemData>[
      if (level == _TriageLevel.emergency)
        const _ActionItemData(
          icon: Icons.emergency_rounded,
          text: 'Go to ER / call local emergency services now',
        ),
      if (level == _TriageLevel.emergency || level == _TriageLevel.contact)
        const _ActionItemData(
          icon: Icons.phone_rounded,
          text: 'Call your clinician or triage line and describe these symptoms',
        ),
      if (_asksBleedingDetail || pain)
        const _ActionItemData(
          icon: Icons.water_drop_outlined,
          text: 'Track pad counts, clot size, pain level, and timing',
        ),
      if (fever || foul)
        const _ActionItemData(
          icon: Icons.thermostat_rounded,
          text: 'Note your temperature and any odor or discharge changes',
        ),
      if (emotional)
        const _ActionItemData(
          icon: Icons.favorite_outline_rounded,
          text: 'Use mental wellbeing tools or contact someone you trust',
        ),
      if (level == _TriageLevel.monitor) ...[
        const _ActionItemData(
          icon: Icons.monitor_heart_outlined,
          text: 'Re-check in this tool if symptoms intensify',
        ),
        const _ActionItemData(
          icon: Icons.warning_amber_rounded,
          text: 'Go urgent for soaking pads, fever, fainting, or severe pain',
        ),
      ],
    ];

    return _AssessmentResult(
      level: level,
      label: label,
      body: body,
      reasons: reasons,
      actions: actions,
    );
  }

  // Keep a short alias used by save / share paths.
  _TriageLevel get _level => _assessment.level;

  List<_SymptomOption> get _selectedSymptoms =>
      _symptoms.where((s) => _selected.contains(s.id)).toList();

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _loadHistory();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      final parsed = items
          .map(_SavedAssessment.fromMap)
          .where((a) => a.id.isNotEmpty)
          .toList()
        ..sort((a, b) => b.dateMs.compareTo(a.dateMs));
      if (!mounted) return;
      setState(() => _history = parsed);
    } catch (_) {}
  }

  List<_SavedAssessment> _filteredHistory({
    _HistoryRange? range,
    DateTime? pickedDate,
  }) {
    final useRange = range ?? _historyRange;
    final useDate = pickedDate ?? _historyPickedDate;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (final a in _history)
        if (_matchesHistoryFilter(a, useRange, today, useDate)) a,
    ];
  }

  bool _matchesHistoryFilter(
    _SavedAssessment a,
    _HistoryRange range,
    DateTime today,
    DateTime? pickedDate,
  ) {
    if (a.dateMs <= 0) return range == _HistoryRange.all;
    final d = DateTime.fromMillisecondsSinceEpoch(a.dateMs);
    final day = DateTime(d.year, d.month, d.day);
    switch (range) {
      case _HistoryRange.today:
        return day == today;
      case _HistoryRange.days7:
        return !day.isBefore(today.subtract(const Duration(days: 6)));
      case _HistoryRange.days30:
        return !day.isBefore(today.subtract(const Duration(days: 29)));
      case _HistoryRange.pickDate:
        if (pickedDate == null) return false;
        final p = DateTime(pickedDate.year, pickedDate.month, pickedDate.day);
        return day == p;
      case _HistoryRange.all:
        return true;
    }
  }

  String _symptomTitles(List<String> ids) {
    final titles = <String>[];
    for (final id in ids) {
      final match = _symptoms.where((s) => s.id == id);
      titles.add(match.isEmpty ? id : match.first.title);
    }
    return titles.isEmpty ? 'Symptom check' : titles.join(', ');
  }

  String _levelShort(_TriageLevel level) => switch (level) {
        _TriageLevel.emergency => 'Urgent',
        _TriageLevel.contact => 'Contact clinician',
        _TriageLevel.monitor => 'Monitor',
      };

  Color _levelColor(_TriageLevel level) => switch (level) {
        _TriageLevel.emergency => const Color(0xFFE45A5A),
        _TriageLevel.contact => const Color(0xFFE07A4A),
        _TriageLevel.monitor => AppColors.iconHealth,
      };

  DoctorReport _doctorReportFor(List<_SavedAssessment> items) {
    final rows = <List<String>>[
      for (final a in items)
        [
          a.dateMs <= 0
              ? '—'
              : '${DoctorShare.date(DateTime.fromMillisecondsSinceEpoch(a.dateMs))} ${DoctorShare.clock(DateTime.fromMillisecondsSinceEpoch(a.dateMs))}',
          _symptomTitles(a.symptomIds),
          a.severity.isEmpty ? '—' : a.severity,
          a.bleedingAmount.isEmpty ? '—' : a.bleedingAmount,
          a.duration.isEmpty ? '—' : a.duration,
          _levelShort(a.level),
          a.notes.isEmpty ? '—' : a.notes,
        ],
    ];
    return DoctorReport(
      title: 'Symptom checker log',
      clinicalFocus:
          'Patient-reported symptoms after pregnancy loss. Guidance only — not a diagnosis.',
      summary: [
        DoctorKv('Checks included', '${items.length}'),
        DoctorKv(
          'Latest',
          items.isEmpty
              ? '—'
              : _levelShort(items.first.level),
        ),
        DoctorKv('Shared', DoctorShare.nowStamp()),
      ],
      sections: [
        DoctorSection(
          title: 'Symptom checks',
          tableHeaders: const [
            'When',
            'Symptoms',
            'Severity',
            'Bleeding',
            'Duration',
            'App guidance',
            'Notes',
          ],
          tableRows: rows,
        ),
        const DoctorSection(
          title: 'Note for clinician',
          paragraphs: [
            'This log is parent-reported and for conversation support only. '
            'Please use clinical judgment for urgent symptoms such as heavy bleeding, '
            'fever, fainting, or foul discharge.',
          ],
        ),
      ],
    );
  }

  Future<void> _shareChecks(List<_SavedAssessment> items) async {
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No checks to share for this filter')),
      );
      return;
    }
    await DoctorShare.present(
      context,
      subject: 'Symptom checker log',
      report: _doctorReportFor(items),
    );
  }

  Future<void> _deleteAssessment(_SavedAssessment item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this check?'),
        content: const Text(
          'This removes it from your symptom history. You can’t undo this.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFE45A5A)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final previous = List<_SavedAssessment>.from(_history);
    setState(() {
      _history = [for (final a in _history) if (a.id != item.id) a];
      _saving = true;
    });
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: [
          for (final a in _history)
            {
              'id': a.id,
              'title': _symptomTitles(a.symptomIds),
              'kind': 'assessment',
              'note': a.symptomIds.join(','),
              'symptoms': a.symptomIds,
              'severity': a.severity,
              'duration': a.duration,
              'bleedingAmount': a.bleedingAmount,
              'level': a.level.name,
              'subtitle': a.level.name,
              'guidance': a.notes,
              'done': true,
              'dateKey': a.dateMs <= 0
                  ? UserRepository.dailyTaskDateKey()
                  : UserRepository.dailyTaskDateKey(
                      DateTime.fromMillisecondsSinceEpoch(a.dateMs),
                    ),
              'dateMs': a.dateMs,
              'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
            },
        ],
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _history = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openHistorySheet() async {
    await _loadHistory();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.softPink,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModal) {
            final items = _filteredHistory();
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.82,
              minChildSize: 0.45,
              maxChildSize: 0.95,
              builder: (context, scrollController) {
                return SafeArea(
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.mistPink,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Recent checks',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Share filtered checks',
                              onPressed: items.isEmpty
                                  ? null
                                  : () => _shareChecks(items),
                              icon: const Icon(
                                Icons.ios_share_rounded,
                                color: AppColors.magenta,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close',
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final entry in [
                                (_HistoryRange.today, 'Today'),
                                (_HistoryRange.days7, '7 days'),
                                (_HistoryRange.days30, '30 days'),
                                (_HistoryRange.all, 'All'),
                              ]) ...[
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(entry.$2),
                                    selected: _historyRange == entry.$1,
                                    onSelected: (_) {
                                      setState(
                                        () => _historyRange = entry.$1,
                                      );
                                      setModal(() {});
                                    },
                                    selectedColor: AppColors.blush,
                                    labelStyle: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: _historyRange == entry.$1
                                          ? AppColors.magenta
                                          : AppColors.textDark,
                                    ),
                                  ),
                                ),
                              ],
                              ChoiceChip(
                                label: Text(
                                  _historyRange == _HistoryRange.pickDate &&
                                          _historyPickedDate != null
                                      ? DoctorShare.date(_historyPickedDate!)
                                      : 'Pick date',
                                ),
                                selected:
                                    _historyRange == _HistoryRange.pickDate,
                                onSelected: (_) async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate:
                                        _historyPickedDate ?? DateTime.now(),
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now(),
                                  );
                                  if (picked == null) return;
                                  setState(() {
                                    _historyRange = _HistoryRange.pickDate;
                                    _historyPickedDate = picked;
                                  });
                                  setModal(() {});
                                },
                                selectedColor: AppColors.blush,
                                labelStyle: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color:
                                      _historyRange == _HistoryRange.pickDate
                                          ? AppColors.magenta
                                          : AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            items.isEmpty
                                ? 'No checks in this range'
                                : '${items.length} check${items.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: items.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'Save a symptom check to build your history.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                controller: scrollController,
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  24,
                                ),
                                itemCount: items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final item = items[i];
                                  final when = item.dateMs <= 0
                                      ? ''
                                      : '${DoctorShare.date(DateTime.fromMillisecondsSinceEpoch(item.dateMs))} · ${DoctorShare.clock(DateTime.fromMillisecondsSinceEpoch(item.dateMs))}';
                                  return Material(
                                    color: AppColors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () {
                                        Navigator.pop(sheetContext);
                                        _restoreAssessment(item);
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          12,
                                          4,
                                          12,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                color: _levelColor(item.level),
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _levelShort(item.level),
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: _levelColor(
                                                        item.level,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    _symptomTitles(
                                                      item.symptomIds,
                                                    ),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppColors.textDark,
                                                    ),
                                                  ),
                                                  if (when.isNotEmpty) ...[
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      when,
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: AppColors
                                                            .textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Share with doctor',
                                              onPressed: () =>
                                                  _shareChecks([item]),
                                              icon: const Icon(
                                                Icons.ios_share_rounded,
                                                size: 20,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Delete',
                                              onPressed: () async {
                                                await _deleteAssessment(item);
                                                setModal(() {});
                                              },
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                                size: 20,
                                                color: Color(0xFFE45A5A),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _toggle(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  void _next() {
    if (_step == 0 && _selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one symptom')),
      );
      return;
    }
    if (_step < 2) {
      setState(() {
        _step += 1;
        if (_step == 2) _savedThisRun = false;
      });
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step -= 1);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _startOver() {
    setState(() {
      _step = 0;
      _selected.clear();
      _severity = 'Moderate';
      _duration = 'A few hours';
      _bleedingAmount = 'Like a period';
      _notesCtrl.clear();
      _savedThisRun = false;
    });
  }

  Future<void> _saveResults({bool silent = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final level = _level;
      final now = DateTime.now();
      final dateKey = UserRepository.dailyTaskDateKey(now);
      final id = 'check_${now.millisecondsSinceEpoch}';
      final titles = _selectedSymptoms.map((s) => s.title).join(', ');
      final existing = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      final next = [
        {
          'id': id,
          'title': titles.isEmpty ? 'Symptom check' : titles,
          'kind': 'assessment',
          'note': _selected.join(','),
          'symptoms': _selected.toList(),
          'severity': _severity,
          'duration': _duration,
          'bleedingAmount': _asksBleedingDetail ? _bleedingAmount : '',
          'level': level.name,
          'subtitle': level.name,
          'guidance': _notesCtrl.text.trim(),
          'done': true,
          'dateKey': dateKey,
          'dateMs': now.millisecondsSinceEpoch,
          'updatedAtMs': now.millisecondsSinceEpoch,
        },
        ...existing,
      ].take(40).toList();

      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: next,
      );

      // Also mirror tags into the daily symptom log used elsewhere.
      final log = await UserRepository.instance.getSymptomLog(
        journeyId: _journeyId,
        dateKey: dateKey,
      );
      final merged = <String, bool>{
        ...log,
        for (final id in _selected) id: true,
      };
      await UserRepository.instance.saveSymptomLog(
        journeyId: _journeyId,
        selected: merged,
        dateKey: dateKey,
      );

      await _loadHistory();
      if (!mounted) return;
      setState(() => _savedThisRun = true);
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Assessment saved to your recovery log')),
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

  Future<void> _openEmergency() async {
    if (!_savedThisRun) await _saveResults(silent: true);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MiscarriageEmergencySignsScreen()),
    );
  }

  Future<void> _openMedical() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MiscarriageMedicalGuidanceScreen()),
    );
  }

  Future<void> _openSupport() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MiscarriageEmotionalSupportScreen()),
    );
  }

  Future<void> _openCheckup() async {
    final days = await MiscarriageDailyPlanData.resolveDaysSinceLoss(
      fallback: 18,
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MiscarriageCheckupScreen(daysSinceLoss: days),
      ),
    );
  }

  void _restoreAssessment(_SavedAssessment item) {
    setState(() {
      _selected
        ..clear()
        ..addAll(item.symptomIds);
      _severity = item.severity.isEmpty ? 'Moderate' : item.severity;
      _duration = item.duration.isEmpty ? 'A few hours' : item.duration;
      _bleedingAmount = item.bleedingAmount.isEmpty
          ? 'Like a period'
          : item.bleedingAmount;
      _notesCtrl.text = item.notes;
      _step = 2;
      _savedThisRun = true;
    });
  }

  String get _stepTitle => switch (_step) {
        0 => '1 · Choose symptoms',
        1 => '2 · How bad & how long',
        _ => '3 · What to do next',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        leading: IconButton(
          onPressed: _back,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        centerTitle: true,
        title: const Text(
          'Symptom Checker',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Center(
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
          IconButton(
            tooltip: 'Recent checks',
            onPressed: _openHistorySheet,
            icon: Badge(
              isLabelVisible: _history.isNotEmpty,
              label: Text('${_history.length > 99 ? 99 : _history.length}'),
              backgroundColor: AppColors.magenta,
              child: const Icon(Icons.history_rounded),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _stepTitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (_step + 1) / 3,
                      minHeight: 7,
                      backgroundColor: AppColors.mistPink,
                      color: AppColors.magenta,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: switch (_step) {
                  0 => _SymptomStep(
                      key: const ValueKey('step0'),
                      symptoms: _symptoms,
                      selected: _selected,
                      onToggle: _toggle,
                    ),
                  1 => _DetailsStep(
                      key: const ValueKey('step1'),
                      severity: _severity,
                      duration: _duration,
                      severities: _severities,
                      durations: _durations,
                      askBleeding: _asksBleedingDetail,
                      bleedingAmount: _bleedingAmount,
                      bleedingAmounts: _bleedingAmounts,
                      notesCtrl: _notesCtrl,
                      onSeverity: (value) => setState(() => _severity = value),
                      onDuration: (value) => setState(() => _duration = value),
                      onBleedingAmount: (value) =>
                          setState(() => _bleedingAmount = value),
                    ),
                  _ => Builder(
                      builder: (context) {
                        final result = _assessment;
                        return _ResultStep(
                          key: const ValueKey('step2'),
                          level: result.level,
                          levelLabel: result.label,
                          levelBody: result.body,
                          reasons: result.reasons,
                          actions: result.actions,
                          selectedTitles: _selectedSymptoms
                              .map((s) => s.title)
                              .toList(),
                          severity: _severity,
                          duration: _duration,
                          bleedingAmount:
                              _asksBleedingDetail ? _bleedingAmount : '',
                          notes: _notesCtrl.text.trim(),
                          saving: _saving,
                          saved: _savedThisRun,
                          showSupport: _selected.contains('emotional'),
                          onStartOver: _startOver,
                          onSave: () => _saveResults(),
                          onShare: () async {
                            if (!_savedThisRun) {
                              await _saveResults(silent: true);
                            }
                            if (!mounted) return;
                            final current = _SavedAssessment(
                              id: 'current',
                              level: result.level,
                              severity: _severity,
                              duration: _duration,
                              symptomIds: _selected.toList(),
                              dateMs: DateTime.now().millisecondsSinceEpoch,
                              notes: _notesCtrl.text.trim(),
                              bleedingAmount: _asksBleedingDetail
                                  ? _bleedingAmount
                                  : '',
                            );
                            await _shareChecks([current]);
                          },
                          onEmergency: _openEmergency,
                          onMedical: _openMedical,
                          onSupport: _openSupport,
                          onCheckup: _openCheckup,
                        );
                      },
                    ),
                },
              ),
            ),
            if (_step < 2)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: Text(_step == 0 ? 'Continue' : 'See what to do'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionItemData {
  const _ActionItemData({required this.icon, required this.text});

  final IconData icon;
  final String text;
}

class _SymptomStep extends StatelessWidget {
  const _SymptomStep({
    super.key,
    required this.symptoms,
    required this.selected,
    required this.onToggle,
  });

  final List<_SymptomOption> symptoms;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      children: [
        const Text(
          'What are you feeling?',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tap every symptom that fits. We’ll suggest what to do next.',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF6E8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFFE0B2)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFFB7791F)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Guidance only — not a diagnosis. Red “Watch” tags need extra care.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final symptom in symptoms) ...[
          _SymptomCard(
            symptom: symptom,
            selected: selected.contains(symptom.id),
            onTap: () => onToggle(symptom.id),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _SymptomCard extends StatelessWidget {
  const _SymptomCard({
    required this.symptom,
    required this.selected,
    required this.onTap,
  });

  final _SymptomOption symptom;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.mistPink,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: symptom.bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(symptom.icon, color: symptom.color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            symptom.title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        if (symptom.urgent)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE8E8),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'Watch',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFD45A5A),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      symptom.subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.magenta : Colors.transparent,
                  border: Border.all(
                    color: selected ? AppColors.magenta : AppColors.skipGrey,
                    width: 2,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check, size: 15, color: AppColors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailsStep extends StatelessWidget {
  const _DetailsStep({
    super.key,
    required this.severity,
    required this.duration,
    required this.severities,
    required this.durations,
    required this.askBleeding,
    required this.bleedingAmount,
    required this.bleedingAmounts,
    required this.notesCtrl,
    required this.onSeverity,
    required this.onDuration,
    required this.onBleedingAmount,
  });

  final String severity;
  final String duration;
  final List<String> severities;
  final List<String> durations;
  final bool askBleeding;
  final String bleedingAmount;
  final List<String> bleedingAmounts;
  final TextEditingController notesCtrl;
  final ValueChanged<String> onSeverity;
  final ValueChanged<String> onDuration;
  final ValueChanged<String> onBleedingAmount;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      children: [
        const Text(
          'Tell us how intense it feels',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'These details change the recommendation — answer as accurately as you can.',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Overall, how severe is it?',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 10),
        for (final option in severities) ...[
          _ChoiceCard(
            label: option,
            selected: severity == option,
            onTap: () => onSeverity(option),
          ),
          const SizedBox(height: 10),
        ],
        if (askBleeding) ...[
          const SizedBox(height: 12),
          const Text(
            'How heavy is the bleeding?',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'This is the most important detail for bleeding advice.',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          for (final option in bleedingAmounts) ...[
            _ChoiceCard(
              label: option,
              selected: bleedingAmount == option,
              onTap: () => onBleedingAmount(option),
            ),
            const SizedBox(height: 10),
          ],
        ],
        const SizedBox(height: 12),
        const Text(
          'How long has this lasted?',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 10),
        for (final option in durations) ...[
          _ChoiceCard(
            label: option,
            selected: duration == option,
            onTap: () => onDuration(option),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 12),
        const Text(
          'Anything else to note? (optional)',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: notesCtrl,
          maxLines: 3,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: 'e.g. started after walking, foul smell noticed…',
            filled: true,
            fillColor: AppColors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.mistPink),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.mistPink),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.magenta, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.mistPink,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.magenta : AppColors.textDark,
                  ),
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.magenta : AppColors.skipGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultStep extends StatelessWidget {
  const _ResultStep({
    super.key,
    required this.level,
    required this.levelLabel,
    required this.levelBody,
    required this.reasons,
    required this.actions,
    required this.selectedTitles,
    required this.severity,
    required this.duration,
    required this.bleedingAmount,
    required this.notes,
    required this.saving,
    required this.saved,
    required this.showSupport,
    required this.onStartOver,
    required this.onSave,
    required this.onShare,
    required this.onEmergency,
    required this.onMedical,
    required this.onSupport,
    required this.onCheckup,
  });

  final _TriageLevel level;
  final String levelLabel;
  final String levelBody;
  final List<String> reasons;
  final List<_ActionItemData> actions;
  final List<String> selectedTitles;
  final String severity;
  final String duration;
  final String bleedingAmount;
  final String notes;
  final bool saving;
  final bool saved;
  final bool showSupport;
  final VoidCallback onStartOver;
  final VoidCallback onSave;
  final VoidCallback onShare;
  final VoidCallback onEmergency;
  final VoidCallback onMedical;
  final VoidCallback onSupport;
  final VoidCallback onCheckup;

  Color get _accent => switch (level) {
        _TriageLevel.emergency => const Color(0xFFE45A5A),
        _TriageLevel.contact => const Color(0xFFE07A4A),
        _TriageLevel.monitor => AppColors.magenta,
      };

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      children: [
        const Text(
          'What this means',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Read the recommendation, then save or share with your doctor.',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 14),
          decoration: BoxDecoration(
            color: _accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _accent.withValues(alpha: 0.25)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            levelLabel,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          level == _TriageLevel.emergency
                              ? Icons.warning_amber_rounded
                              : level == _TriageLevel.contact
                                  ? Icons.phone_in_talk_rounded
                                  : Icons.info_outline_rounded,
                          color: _accent,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      levelBody,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      [
                        severity,
                        if (bleedingAmount.isNotEmpty) bleedingAmount,
                        duration,
                        if (selectedTitles.isNotEmpty)
                          '${selectedTitles.length} symptoms',
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Image.asset(
                'assets/images/miscarriage_symptom_doctor.png',
                width: 92,
                height: 110,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stack) => Icon(
                  Icons.medical_services_rounded,
                  size: 64,
                  color: _accent,
                ),
              ),
            ],
          ),
        ),
        if (notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.mistPink.withValues(alpha: 0.8),
              ),
            ),
            child: Text(
              'Note: $notes',
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        const Text(
          'Why this guidance?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 10),
        for (final reason in reasons)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    color: _accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    reason,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        const Text(
          'What to do now',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 10),
        for (final action in actions) ...[
          _ActionItem(icon: action.icon, text: action.text),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        const Text(
          'This tool cannot diagnose or replace emergency services.',
          style: TextStyle(
            fontSize: 12,
            height: 1.35,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            onPressed: onEmergency,
            style: FilledButton.styleFrom(
              backgroundColor: level == _TriageLevel.emergency
                  ? const Color(0xFFE45A5A)
                  : AppColors.magenta,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(
              level == _TriageLevel.emergency
                  ? 'View emergency signs'
                  : 'Review emergency signs',
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: saving ? null : onShare,
            icon: const Icon(Icons.ios_share_rounded),
            label: const Text('Share with doctor'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.magenta,
              side: const BorderSide(color: AppColors.magenta, width: 1.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: saving ? null : onSave,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.magenta,
              side: const BorderSide(color: AppColors.magenta, width: 1.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(saved ? 'Saved to log' : 'Save results'),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _LinkChip(
              label: 'Medical guidance',
              icon: Icons.menu_book_outlined,
              onTap: onMedical,
            ),
            _LinkChip(
              label: 'Checkups',
              icon: Icons.event_available_outlined,
              onTap: onCheckup,
            ),
            if (showSupport)
              _LinkChip(
                label: 'Emotional support',
                icon: Icons.favorite_outline_rounded,
                onTap: onSupport,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: onStartOver,
            child: const Text(
              'Check again',
              style: TextStyle(
                color: AppColors.magenta,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LinkChip extends StatelessWidget {
  const _LinkChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.mistPink.withValues(alpha: 0.85),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppColors.magenta),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionItem extends StatelessWidget {
  const _ActionItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.blush,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.magenta, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}
