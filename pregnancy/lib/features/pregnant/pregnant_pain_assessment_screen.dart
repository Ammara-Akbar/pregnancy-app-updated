import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';
import 'pregnant_tool_log_history_screen.dart';

abstract final class _PainPeach {
  static const bgTop = Color(0xFFFFE8DC);
  static const bgMid = Color(0xFFFFD2C2);
  static const cream = Color(0xFFFFF9F5);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const white = Colors.white;
  static const border = Color(0xFFFFD2C2);
  static const teal = Color(0xFF2F8F8A);
  static const warn = Color(0xFFD4783A);
  static const urgent = Color(0xFFD64545);
}

class _PainLocation {
  const _PainLocation({
    required this.label,
    required this.color,
    required this.dotX,
    required this.dotY,
    required this.imageAsset,
    required this.tips,
  });

  final String label;
  final Color color;
  final double dotX;
  final double dotY;
  final String imageAsset;
  final List<String> tips;
}

class _PainLevel {
  const _PainLevel({
    required this.label,
    required this.emoji,
    required this.color,
  });

  final String label;
  final String emoji;
  final Color color;
}

const _locations = [
  _PainLocation(
    label: 'Lower Abdomen',
    color: Color(0xFFE06A45),
    dotX: 0.28,
    dotY: 0.48,
    imageAsset: 'assets/images/pain_loc_lower_abdomen.png',
    tips: [
      'Round ligament twinges and stretching are common — usually brief.',
      'Rest on your side and try a warm (not hot) compress if comfortable.',
      'Seek care if pain is severe, one-sided with vomiting, or with bleeding.',
    ],
  ),
  _PainLocation(
    label: 'Lower Back',
    color: Color(0xFFC24D7F),
    dotX: 0.72,
    dotY: 0.46,
    imageAsset: 'assets/images/pain_loc_lower_back.png',
    tips: [
      'Posture, pelvic tilt, and side-lying rest often help.',
      'A pregnancy pillow or gentle cat-cow stretches may ease aches.',
      'Call if back pain comes with regular contractions, fever, or reduced movement.',
    ],
  ),
  _PainLocation(
    label: 'Pelvic Area',
    color: Color(0xFFD4783A),
    dotX: 0.28,
    dotY: 0.56,
    imageAsset: 'assets/images/pain_loc_pelvic.png',
    tips: [
      'Pelvic girdle discomfort is common — avoid wide-legged moves if sore.',
      'Support the bump when standing and take smaller steps.',
      'Urgent if sharp pain with bleeding, fluid leak, or pressure you can’t walk with.',
    ],
  ),
  _PainLocation(
    label: 'Upper Abdomen',
    color: Color(0xFFE06A45),
    dotX: 0.28,
    dotY: 0.38,
    imageAsset: 'assets/images/pain_loc_upper_abdomen.png',
    tips: [
      'Heartburn can feel like upper belly discomfort after meals.',
      'Sit upright after eating; ask your clinician about safe antacids.',
      'Right-upper pain with headache, vision changes, or swelling needs same-day care.',
    ],
  ),
  _PainLocation(
    label: 'Others',
    color: Color(0xFF2F8F8A),
    dotX: 0.28,
    dotY: 0.28,
    imageAsset: 'assets/images/pain_loc_others.png',
    tips: [
      'Note the exact spot, what triggers it, and what eases it.',
      'Share the pattern at your next visit — timing helps clinicians.',
      'Any severe pain with bleeding, fever, or fewer kicks: contact care today.',
    ],
  ),
];

const _levels = [
  _PainLevel(label: 'No Pain', emoji: '😀', color: Color(0xFF2F8F8A)),
  _PainLevel(label: 'Mild', emoji: '🙂', color: Color(0xFF5BA88A)),
  _PainLevel(label: 'Moderate', emoji: '😐', color: Color(0xFFD4783A)),
  _PainLevel(label: 'Severe', emoji: '😟', color: Color(0xFFE06A45)),
  _PainLevel(label: 'Very Severe', emoji: '😢', color: Color(0xFFD64545)),
];

const _durations = [
  ('just_now', 'Just now'),
  ('under_hour', '< 1 hour'),
  ('few_hours', 'Few hours'),
  ('all_day', 'All day'),
  ('days', 'Days'),
];

const _patterns = [
  ('constant', 'Constant'),
  ('comes_goes', 'Comes & goes'),
  ('with_movement', 'Worse moving'),
];

const _symptomOptions = [
  ('bleeding', 'Bleeding'),
  ('fever', 'Fever'),
  ('reduced_kicks', 'Fewer kicks'),
  ('fluid_leak', 'Fluid leak'),
  ('headache_vision', 'Headache / vision'),
  ('contractions', 'Contractions'),
];

class PregnantPainAssessmentScreen extends StatefulWidget {
  const PregnantPainAssessmentScreen({
    super.key,
    this.journeyId = 'pregnant',
  });

  final String journeyId;

  @override
  State<PregnantPainAssessmentScreen> createState() =>
      _PregnantPainAssessmentScreenState();
}

class _PregnantPainAssessmentScreenState
    extends State<PregnantPainAssessmentScreen> {
  bool _loading = true;
  bool _saving = false;

  int _locationIndex = 0;
  int _levelIndex = 2;
  String _durationKey = 'under_hour';
  String _patternKey = 'comes_goes';
  final Set<String> _symptoms = {};
  final _noteCtrl = TextEditingController();

  List<Map<String, dynamic>> _history = [];

  _PainLocation get _location => _locations[_locationIndex];
  _PainLevel get _level => _levels[_levelIndex];

  int get _weeks => UserPreferences.instance.currentPregnancyWeek;

  bool get _hasRedFlags => _symptoms.isNotEmpty || _levelIndex >= 3;

  String get _urgency => switch (_levelIndex) {
        0 || 1 => _symptoms.isEmpty ? 'mild' : 'urgent',
        2 => _symptoms.isEmpty ? 'monitor' : 'urgent',
        _ => 'urgent',
      };

  String get _badgeLabel => switch (_urgency) {
        'mild' => 'Mild',
        'monitor' => 'Monitor',
        _ => 'Urgent',
      };

  Color get _badgeColor => switch (_urgency) {
        'mild' => _PainPeach.teal,
        'monitor' => _PainPeach.warn,
        _ => _PainPeach.urgent,
      };

  String get _assessmentText {
    final loc = _location.label.toLowerCase();
    final base = switch (_levelIndex) {
      0 =>
        'You reported no pain in the $loc. Keep listening to your body and note any new changes.',
      1 =>
        'Your pain seems mild in the $loc. Rest, stay hydrated, and continue gentle movement as comfortable.',
      2 =>
        'Your pain seems moderate in the $loc. Rest, hydrate, and monitor whether it eases over the next hour.',
      3 =>
        'Your pain seems severe in the $loc. Rest now and contact your maternity team if it does not ease soon.',
      _ =>
        'Your pain seems very severe. Please contact your doctor or maternity unit promptly for assessment.',
    };
    if (_symptoms.isEmpty) return base;
    return '$base You also marked warning symptoms — treat this as urgent and seek clinical advice today.';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(widget.journeyId);
    _load();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getPainAssessments(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      final entries = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() {
        _history = entries;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _deleteHistoryEntry(Map<String, dynamic> entry) async {
    final id = entry['id']?.toString() ?? '';
    if (id.isEmpty) return;

    final title =
        '${entry['locationLabel'] ?? 'Pain'} · ${entry['levelLabel'] ?? ''}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _PainPeach.white,
        title: const Text(
          'Delete pain log?',
          style: TextStyle(color: _PainPeach.ink),
        ),
        content: Text(
          'Remove “$title” from your recent pain logs.',
          style: const TextStyle(color: _PainPeach.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: _PainPeach.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await UserRepository.instance.deletePainAssessment(
        journeyId: widget.journeyId,
        entryId: id,
      );
      if (!mounted) return;
      setState(() {
        _history = [
          for (final e in _history)
            if ((e['id']?.toString() ?? '') != id) e,
        ];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Pain log deleted'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  Future<void> _saveAndShowGuidance() async {
    if (_saving) return;
    setState(() => _saving = true);

    final entry = <String, dynamic>{
      'id': 'pain_${DateTime.now().millisecondsSinceEpoch}',
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      'weeksPregnant': _weeks,
      'locationIndex': _locationIndex,
      'locationLabel': _location.label,
      'levelIndex': _levelIndex,
      'levelLabel': _level.label,
      'durationKey': _durationKey,
      'patternKey': _patternKey,
      'symptoms': _symptoms.toList(),
      'note': _noteCtrl.text.trim(),
      'urgency': _urgency,
    };

    try {
      await UserRepository.instance.addPainAssessment(
        journeyId: widget.journeyId,
        entry: entry,
      );
      if (!mounted) return;
      setState(() {
        _history = [entry, ..._history];
        _saving = false;
      });
      await _showRecommendations(saved: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  void _showInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _PainPeach.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'About Pain Assessment',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: _PainPeach.ink,
          ),
        ),
        content: const Text(
          'This tool helps you describe where and how strong your pain feels, '
          'and saves a private log for your pregnancy profile. It is general '
          'guidance only — not a diagnosis.',
          style: TextStyle(height: 1.4, color: _PainPeach.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Got it',
              style: TextStyle(
                color: _PainPeach.coral,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  DoctorReport _doctorReport() {
    if (_history.isEmpty) {
      return const DoctorReport(
        title: 'Pregnancy Pain Assessment Log',
        clinicalFocus: 'Patient-reported pain symptoms',
        sections: [
          DoctorSection(
            title: 'Data',
            paragraphs: [
              'No saved pain assessments were available when this report was generated.',
            ],
          ),
        ],
      );
    }
    return DoctorReport(
      title: 'Pregnancy Pain Assessment Log',
      clinicalFocus: 'Patient-reported pain symptoms',
      pregnancyWeek: _weeks,
      summary: [
        DoctorKv('Saved assessments', '${_history.length}'),
        DoctorKv(
          'Latest location',
          _history.first['locationLabel']?.toString() ?? '—',
        ),
        DoctorKv(
          'Latest intensity',
          _history.first['levelLabel']?.toString() ?? '—',
        ),
        DoctorKv(
          'Latest urgency flag (app)',
          _history.first['urgency']?.toString() ?? '—',
        ),
      ],
      sections: [
        DoctorSection(
          title: 'Assessment history (newest first)',
          tableHeaders: const [
            'When',
            'Week',
            'Location',
            'Intensity',
            'Duration',
            'Pattern',
            'Urgency',
            'Symptoms / note',
          ],
          tableRows: [
            for (final e in _history.take(20))
              [
                () {
                  final ms = (e['createdAtMs'] as num?)?.toInt();
                  if (ms == null) return '—';
                  final d = DateTime.fromMillisecondsSinceEpoch(ms);
                  return '${DoctorShare.date(d)} ${DoctorShare.clock(d)}';
                }(),
                '${e['weeksPregnant'] ?? '—'}',
                e['locationLabel']?.toString() ?? '—',
                e['levelLabel']?.toString() ?? '—',
                e['durationKey']?.toString() ?? '—',
                e['patternKey']?.toString() ?? '—',
                e['urgency']?.toString() ?? '—',
                () {
                  final parts = [
                    ...(((e['symptoms'] as List?) ?? const [])
                        .map((s) => s.toString())),
                    if ((e['note']?.toString().trim() ?? '').isNotEmpty)
                      'note: ${e['note']}',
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
      subject: 'Pain assessment log for my care team',
      report: _doctorReport(),
    );
  }

  PregnantToolLogItem _toHistoryItem(Map<String, dynamic> e) {
    final ms = (e['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final urgency = e['urgency']?.toString() ?? 'monitor';
    final symptoms = ((e['symptoms'] as List?) ?? const [])
        .map((s) => s.toString())
        .where((s) => s.isNotEmpty)
        .toList();
    final note = e['note']?.toString().trim() ?? '';
    return PregnantToolLogItem(
      id: e['id']?.toString() ?? 'pain_$ms',
      at: DateTime.fromMillisecondsSinceEpoch(ms),
      title: '${e['locationLabel'] ?? 'Pain'} · ${e['levelLabel'] ?? ''}',
      subtitle: 'Week ${e['weeksPregnant'] ?? '—'}'
          '${urgency == 'urgent' ? ' · Urgent' : ''}',
      badge: urgency == 'urgent'
          ? 'Urgent'
          : urgency == 'mild'
              ? 'Mild'
              : 'Monitor',
      badgeColor: urgency == 'urgent'
          ? _PainPeach.urgent
          : urgency == 'mild'
              ? _PainPeach.teal
              : _PainPeach.warn,
      details: [
        (label: 'Location', value: e['locationLabel']?.toString() ?? '—'),
        (label: 'Level', value: e['levelLabel']?.toString() ?? '—'),
        (label: 'Duration', value: e['durationKey']?.toString() ?? '—'),
        (label: 'Pattern', value: e['patternKey']?.toString() ?? '—'),
        (label: 'Urgency', value: urgency),
        (label: 'Week', value: '${e['weeksPregnant'] ?? '—'}'),
        if (symptoms.isNotEmpty)
          (label: 'Symptoms', value: symptoms.join(', ')),
        if (note.isNotEmpty) (label: 'Note', value: note),
      ],
      raw: e,
    );
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PregnantToolLogHistoryScreen(
          title: 'Pain History',
          accent: _PainPeach.magenta,
          background: _PainPeach.cream,
          ink: _PainPeach.ink,
          muted: _PainPeach.muted,
          border: _PainPeach.border,
          surface: _PainPeach.white,
          emptyMessage: 'No pain logs saved yet.',
          loadLogs: () async {
            final data = await UserRepository.instance.getPainAssessments(
              journeyId: widget.journeyId,
            );
            return [
              for (final item in ((data['entries'] as List?) ?? const []))
                if (item is Map)
                  _toHistoryItem(Map<String, dynamic>.from(item)),
            ];
          },
          onDelete: (item) => UserRepository.instance.deletePainAssessment(
            journeyId: widget.journeyId,
            entryId: item.id,
          ),
          doctorReport: (items) {
            if (items.isEmpty) return _doctorReport();
            return DoctorReport(
              title: 'Pain Assessment Log',
              clinicalFocus: 'Patient-reported pregnancy pain assessments',
              pregnancyWeek: _weeks,
              summary: [
                DoctorKv('Logs included', '${items.length}'),
                DoctorKv('Latest', items.first.title),
              ],
              sections: [
                DoctorSection(
                  title: 'Pain logs',
                  tableHeaders: const [
                    'When',
                    'Week',
                    'Location',
                    'Level',
                    'Urgency',
                  ],
                  tableRows: [
                    for (final item in items)
                      [
                        '${DoctorShare.date(item.at)} ${DoctorShare.clock(item.at)}',
                        '${item.raw?['weeksPregnant'] ?? '—'}',
                        item.raw?['locationLabel']?.toString() ?? '—',
                        item.raw?['levelLabel']?.toString() ?? '—',
                        item.raw?['urgency']?.toString() ?? '—',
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

  Future<void> _showRecommendations({bool saved = false}) async {
    final durationLabel = _durations
        .firstWhere((e) => e.$1 == _durationKey, orElse: () => ('', '—'))
        .$2;
    final patternLabel = _patterns
        .firstWhere((e) => e.$1 == _patternKey, orElse: () => ('', '—'))
        .$2;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _PainPeach.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _PainPeach.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'What to do next',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _PainPeach.ink,
                        ),
                      ),
                    ),
                    if (saved)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _PainPeach.teal.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Saved',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _PainPeach.teal,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${_location.label} · ${_level.label} · $durationLabel · $patternLabel',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _PainPeach.muted,
                  ),
                ),
                if (_hasRedFlags) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0E4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _PainPeach.urgent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Text(
                      'Urgent flags selected or severe pain reported. Contact '
                      'your maternity team or emergency care today — don’t wait '
                      'for this app’s tips alone.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: _PainPeach.ink,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                const Text(
                  'General comfort',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _PainPeach.ink,
                  ),
                ),
                const SizedBox(height: 10),
                const _RecommendationRow(
                  imageAsset: 'assets/images/pain_rec_rest.png',
                  icon: Icons.hotel_rounded,
                  text: 'Rest on your side with pillows supporting your bump.',
                ),
                const SizedBox(height: 10),
                const _RecommendationRow(
                  imageAsset: 'assets/images/pain_rec_water.png',
                  icon: Icons.water_drop_outlined,
                  text: 'Drink water regularly and take slow deep breaths.',
                ),
                const SizedBox(height: 10),
                const _RecommendationRow(
                  imageAsset: 'assets/images/pain_rec_stretch.png',
                  icon: Icons.self_improvement_rounded,
                  text:
                      'Try a short gentle stretch or warm (not hot) compress if comfortable.',
                ),
                const SizedBox(height: 16),
                Text(
                  'Tips for ${_location.label.toLowerCase()}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _PainPeach.ink,
                  ),
                ),
                const SizedBox(height: 8),
                for (final tip in _location.tips) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '•',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _PainPeach.coral,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tip,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: _PainPeach.ink,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 6),
                const _RecommendationRow(
                  imageAsset: 'assets/images/pain_rec_doctor.png',
                  icon: Icons.medical_services_outlined,
                  text:
                      'Call your doctor for severe pain, bleeding, fever, fluid leak, or reduced baby movement.',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: _PainPeach.coral,
                      foregroundColor: _PainPeach.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatWhen(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '${months[d.month - 1]} ${d.day} · $hour12:$minute $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _PainPeach.bgTop,
        appBar: AppBar(
          backgroundColor: _PainPeach.bgTop,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          foregroundColor: _PainPeach.ink,
          centerTitle: true,
          title: const Text(
            'Pain Assessment',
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
              color: _PainPeach.ink,
            ),
            IconButton(
              onPressed: _showInfo,
              icon: const Icon(Icons.info_outline_rounded),
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_PainPeach.bgTop, _PainPeach.cream, _PainPeach.cream],
              stops: [0, 0.2, 1],
            ),
          ),
          child: PregnantDatesGate(
            message:
                'Pain assessment logs your pregnancy week for context. Add your date to unlock it.',
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: _PainPeach.magenta),
                  )
                : SafeArea(
                  top: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      Text(
                        'Week $_weeks · describe your pain, then save a private log with guidance.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: _PainPeach.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _LocationCard(
                        locationIndex: _locationIndex,
                        onChanged: (index) =>
                            setState(() => _locationIndex = index),
                      ),
                      const SizedBox(height: 16),
                      _RatingSection(
                        levelIndex: _levelIndex,
                        onChanged: (index) =>
                            setState(() => _levelIndex = index),
                      ),
                      const SizedBox(height: 16),
                      _ChipSection(
                        title: 'How long has it lasted?',
                        options: _durations,
                        selected: _durationKey,
                        onChanged: (k) => setState(() => _durationKey = k),
                      ),
                      const SizedBox(height: 14),
                      _ChipSection(
                        title: 'How does it feel over time?',
                        options: _patterns,
                        selected: _patternKey,
                        onChanged: (k) => setState(() => _patternKey = k),
                      ),
                      const SizedBox(height: 14),
                      _SymptomsSection(
                        selected: _symptoms,
                        onToggle: (key) {
                          setState(() {
                            if (_symptoms.contains(key)) {
                              _symptoms.remove(key);
                            } else {
                              _symptoms.add(key);
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      _NoteField(controller: _noteCtrl),
                      const SizedBox(height: 16),
                      _AssessmentCard(
                        badgeLabel: _badgeLabel,
                        badgeColor: _badgeColor,
                        assessmentText: _assessmentText,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _saveAndShowGuidance,
                          style: FilledButton.styleFrom(
                            backgroundColor: _PainPeach.coral,
                            foregroundColor: _PainPeach.white,
                            disabledBackgroundColor:
                                _PainPeach.coral.withValues(alpha: 0.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: _PainPeach.white,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(
                            _saving
                                ? 'Saving…'
                                : 'Save & view guidance',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      if (_history.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Recent pain logs',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: _PainPeach.ink,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _openHistory,
                              style: TextButton.styleFrom(
                                foregroundColor: _PainPeach.magenta,
                              ),
                              child: const Text(
                                'View all',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        for (final e in _history.take(5)) ...[
                          _HistoryTile(
                            title:
                                '${e['locationLabel']} · ${e['levelLabel']}',
                            meta:
                                'Week ${e['weeksPregnant'] ?? '—'} · ${_formatWhen((e['createdAtMs'] as num?)?.toInt() ?? 0)}'
                                '${(e['urgency']?.toString() == 'urgent') ? ' · Urgent' : ''}',
                            urgent: e['urgency']?.toString() == 'urgent',
                            onDelete: () => _deleteHistoryEntry(e),
                            onTap: _openHistory,
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ],
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.locationIndex, required this.onChanged});

  final int locationIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PainPeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PainPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Where do you feel the pain?',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _PainPeach.ink,
            ),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _BodyFigure(
                  locationIndex: locationIndex,
                  onSelectNearest: onChanged,
                ),
                const SizedBox(width: 10),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: _PainPeach.border,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    children: [
                      for (var i = 0; i < _locations.length; i++) ...[
                        _LocationOption(
                          location: _locations[i],
                          selected: locationIndex == i,
                          onTap: () => onChanged(i),
                        ),
                        if (i < _locations.length - 1)
                          const SizedBox(height: 8),
                      ],
                    ],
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

class _LocationOption extends StatelessWidget {
  const _LocationOption({
    required this.location,
    required this.selected,
    required this.onTap,
  });

  final _PainLocation location;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _PainPeach.bgTop : _PainPeach.cream,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? _PainPeach.coral : _PainPeach.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.transparent
                      : location.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  location.imageAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    alignment: Alignment.center,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: location.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  location.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: selected ? _PainPeach.coral : _PainPeach.ink,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: _PainPeach.coral,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BodyFigure extends StatelessWidget {
  const _BodyFigure({
    required this.locationIndex,
    required this.onSelectNearest,
  });

  final int locationIndex;
  final ValueChanged<int> onSelectNearest;

  static const _dotSize = 36.0;

  void _handleTap(Offset local, Size size) {
    final fx = (local.dx / size.width).clamp(0.0, 1.0);
    final fy = (local.dy / size.height).clamp(0.0, 1.0);

    var bestIndex = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < _locations.length; i++) {
      final loc = _locations[i];
      final dx = loc.dotX - fx;
      final dy = loc.dotY - fy;
      final distance = dx * dx + dy * dy;
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = i;
      }
    }
    onSelectNearest(bestIndex);
  }

  @override
  Widget build(BuildContext context) {
    final location = _locations[locationIndex];
    return SizedBox(
      width: 128,
      height: 236,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final left = (location.dotX * w) - (_dotSize / 2);
          final top = (location.dotY * h) - (_dotSize / 2);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) =>
                _handleTap(details.localPosition, Size(w, h)),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/pain_body_front_back.png',
                    fit: BoxFit.contain,
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  left: left,
                  top: top,
                  width: _dotSize,
                  height: _dotSize,
                  child: const _PainDot(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PainDot extends StatelessWidget {
  const _PainDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _PainPeach.coral.withValues(alpha: 0.16),
        boxShadow: [
          BoxShadow(
            color: _PainPeach.coral.withValues(alpha: 0.22),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _PainPeach.coral.withValues(alpha: 0.35),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: _PainPeach.coral,
          ),
        ),
      ),
    );
  }
}

class _RatingSection extends StatelessWidget {
  const _RatingSection({required this.levelIndex, required this.onChanged});

  final int levelIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PainPeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PainPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How would you rate your pain?',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _PainPeach.ink,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < _levels.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _FaceOption(
                    level: _levels[i],
                    index: i + 1,
                    selected: levelIndex == i,
                    onTap: () => onChanged(i),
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

class _FaceOption extends StatelessWidget {
  const _FaceOption({
    required this.level,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final _PainLevel level;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        decoration: BoxDecoration(
          color: selected ? _PainPeach.bgTop : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? _PainPeach.coral : Colors.transparent,
            width: 1.6,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: level.color.withValues(alpha: 0.14),
                border: selected
                    ? Border.all(color: _PainPeach.coral, width: 2)
                    : null,
              ),
              alignment: Alignment.center,
              child: Text(level.emoji, style: const TextStyle(fontSize: 24)),
            ),
            const SizedBox(height: 6),
            Text(
              '$index',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: selected ? _PainPeach.coral : _PainPeach.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              level.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: selected ? _PainPeach.coral : _PainPeach.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipSection extends StatelessWidget {
  const _ChipSection({
    required this.title,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final String title;
  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PainPeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PainPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _PainPeach.ink,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final opt in options)
                ChoiceChip(
                  label: Text(opt.$2),
                  selected: selected == opt.$1,
                  onSelected: (_) => onChanged(opt.$1),
                  selectedColor: _PainPeach.bgTop,
                  backgroundColor: _PainPeach.cream,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected == opt.$1
                        ? _PainPeach.coral
                        : _PainPeach.ink,
                  ),
                  side: BorderSide(
                    color: selected == opt.$1
                        ? _PainPeach.coral
                        : _PainPeach.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SymptomsSection extends StatelessWidget {
  const _SymptomsSection({
    required this.selected,
    required this.onToggle,
  });

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PainPeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PainPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Any warning signs with the pain?',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _PainPeach.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Select all that apply — these raise urgency.',
            style: TextStyle(
              fontSize: 12,
              color: _PainPeach.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final opt in _symptomOptions)
                FilterChip(
                  label: Text(opt.$2),
                  selected: selected.contains(opt.$1),
                  onSelected: (_) => onToggle(opt.$1),
                  selectedColor: const Color(0xFFFFF0E4),
                  backgroundColor: _PainPeach.cream,
                  checkmarkColor: _PainPeach.urgent,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected.contains(opt.$1)
                        ? _PainPeach.urgent
                        : _PainPeach.ink,
                  ),
                  side: BorderSide(
                    color: selected.contains(opt.$1)
                        ? _PainPeach.urgent
                        : _PainPeach.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoteField extends StatelessWidget {
  const _NoteField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PainPeach.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PainPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Optional note',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _PainPeach.ink,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            maxLines: 2,
            maxLength: 200,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: _PainPeach.ink,
            ),
            decoration: InputDecoration(
              hintText: 'e.g. worse after walking, eased with rest…',
              hintStyle: const TextStyle(
                color: _PainPeach.muted,
                fontWeight: FontWeight.w500,
              ),
              filled: true,
              fillColor: _PainPeach.bgTop,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              counterStyle: const TextStyle(color: _PainPeach.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssessmentCard extends StatelessWidget {
  const _AssessmentCard({
    required this.badgeLabel,
    required this.badgeColor,
    required this.assessmentText,
  });

  final String badgeLabel;
  final Color badgeColor;
  final String assessmentText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PainPeach.bgTop,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PainPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _PainPeach.magenta.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.health_and_safety_rounded,
                  color: _PainPeach.magenta,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Our assessment',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: _PainPeach.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded, size: 14, color: badgeColor),
                    const SizedBox(width: 3),
                    Text(
                      badgeLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            assessmentText,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: _PainPeach.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: _PainPeach.coral,
                size: 18,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'If pain worsens or you notice concerning symptoms, contact your doctor.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: _PainPeach.ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.title,
    required this.meta,
    required this.urgent,
    required this.onDelete,
    this.onTap,
  });

  final String title;
  final String meta;
  final bool urgent;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _PainPeach.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: urgent
                  ? _PainPeach.urgent.withValues(alpha: 0.35)
                  : _PainPeach.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: urgent
                      ? const Color(0xFFFFF0E4)
                      : _PainPeach.bgTop,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  urgent ? Icons.priority_high_rounded : Icons.history_rounded,
                  color: urgent ? _PainPeach.urgent : _PainPeach.magenta,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _PainPeach.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: _PainPeach.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete log',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: _PainPeach.muted,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendationRow extends StatelessWidget {
  const _RecommendationRow({
    required this.imageAsset,
    required this.icon,
    required this.text,
  });

  final String imageAsset;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _PainPeach.bgTop,
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            imageAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(
              icon,
              color: _PainPeach.magenta,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: _PainPeach.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
