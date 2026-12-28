import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';

abstract final class _PainPeach {
  static const bgTop = Color(0xFFFFF5F7);
  static const cream = Color(0xFFFFF5F7);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFC24D7F);
  static const ink = Color(0xFF2C2430);
  static const muted = Color(0xFF8A7A84);
  static const white = Colors.white;
  static const border = Color(0xFFF0D5DE);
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

class _PainGuide {
  const _PainGuide({
    required this.summary,
    required this.steps,
    required this.watchFor,
  });

  final String summary;
  final List<String> steps;
  final String watchFor;
}

String _optionLabel(List<(String, String)> options, String? key) {
  for (final option in options) {
    if (option.$1 == key) return option.$2;
  }
  return key == null || key.isEmpty ? '—' : key;
}

String _painWhen(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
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
  final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  final ampm = d.hour >= 12 ? 'PM' : 'AM';
  return '${months[d.month - 1]} ${d.day}, ${d.year} · $hour12:$minute $ampm';
}

Set<String> _symptomKeys(dynamic raw) {
  if (raw is! List) return <String>{};
  return {
    for (final item in raw)
      if (item != null && item.toString().trim().isNotEmpty) item.toString(),
  };
}

_PainGuide _buildPainGuide({
  required int locationIndex,
  required int levelIndex,
  required String durationKey,
  required String patternKey,
  required Set<String> symptoms,
  required String note,
  required int weeks,
}) {
  final location = _locations[locationIndex.clamp(0, _locations.length - 1)];
  final level = _levels[levelIndex.clamp(0, _levels.length - 1)];
  final urgent = symptoms.isNotEmpty || levelIndex >= 3;
  final locationName = location.label.toLowerCase();
  final levelName = level.label.toLowerCase();
  final duration = switch (durationKey) {
    'just_now' => 'just now',
    'under_hour' => 'less than 1 hour',
    'few_hours' => 'a few hours',
    'all_day' => 'all day',
    _ => 'several days',
  };
  final pattern = switch (patternKey) {
    'constant' => 'constant',
    'comes_goes' => 'like it comes and goes',
    _ => 'worse when moving',
  };
  final symptomLabels = [
    for (final option in _symptomOptions)
      if (symptoms.contains(option.$1)) option.$2,
  ];
  final longLasting = durationKey == 'all_day' || durationKey == 'days';
  final timing = durationKey == 'just_now'
      ? 'It started just now'
      : 'It has lasted $duration';
  final summary = symptomLabels.isEmpty
      ? 'You selected $levelName pain in the $locationName. $timing and feels $pattern.'
      : 'You selected $levelName pain in the $locationName. $timing and feels $pattern. You also marked ${symptomLabels.join(', ').toLowerCase()}.';

  final steps = <String>[];
  if (urgent) {
    steps.add(
      'Contact your maternity team or doctor now. Do not wait for home tips if the pain is severe or a warning symptom is present.',
    );
  }

  for (final symptom in symptoms) {
    steps.add(switch (symptom) {
      'bleeding' =>
        'Bleeding with pain needs prompt advice from your maternity team, even if the pain itself feels mild.',
      'fever' => 'Fever with pain should be checked by your care team today.',
      'reduced_kicks' =>
        'Fewer kicks need prompt contact with your maternity team. Do not wait to see if movements return.',
      'fluid_leak' =>
        'Fluid leaking needs urgent maternity advice. Note the time it started and use a pad, not a tampon.',
      'headache_vision' =>
        'Headache or vision changes with pain should be checked the same day.',
      'contractions' =>
        weeks < 37
            ? 'Tightenings before 37 weeks should be reported to your maternity team, especially if they are regular or painful.'
            : 'Time the tightenings. Contact your maternity team if they become regular, stronger, or closer together.',
      _ => 'Mention this warning symptom when you contact your care team.',
    });
  }

  if (locationIndex == 3 && symptoms.contains('headache_vision')) {
    steps.add(
      'Upper belly pain with headache or vision changes needs same-day clinical advice.',
    );
  }

  if (!urgent) {
    steps.add(switch (locationIndex) {
      0 =>
        'Rest on your side and use a warm, not hot, compress on the lower belly if that feels comfortable.',
      1 =>
        'Try side-lying rest, a pillow between your knees, and gentle posture changes for lower back pain.',
      2 =>
        'Support your bump when you stand, take smaller steps, and avoid wide-legged movements if the pelvic area is sore.',
      3 =>
        'Sit upright after meals and notice whether the upper belly discomfort follows eating.',
      _ => 'Note the exact spot, what brings the pain on, and what eases it.',
    });
    steps.add(switch (durationKey) {
      'just_now' =>
        'Because this started just now, rest and see whether it settles over the next little while.',
      'under_hour' =>
        'Because it has lasted under an hour, rest, drink water, and check again soon to see if it is easing.',
      'few_hours' =>
        'Because it has lasted a few hours, keep resting and contact your care team if it is not easing.',
      'all_day' =>
        'Because it has lasted all day, tell your maternity team today if it is still present or getting worse.',
      _ =>
        'Because it has lasted for days, mention this at your next visit, or sooner if it is getting worse.',
    });
    steps.add(switch (patternKey) {
      'constant' =>
        'Constant pain is worth watching closely. Note whether it stays the same, eases, or gets stronger.',
      'comes_goes' =>
        'Because it comes and goes, note how long each episode lasts and how far apart they are.',
      _ =>
        'Because it is worse when you move, slow down, support your bump, and avoid movements that sharpen the pain.',
    });
  } else if (longLasting) {
    steps.add(
      'This pain has lasted $duration, so include that timing when you speak with your care team.',
    );
  }

  final trimmedNote = note.trim();
  if (trimmedNote.isNotEmpty) {
    steps.add('Your note will help your care team: $trimmedNote');
  }

  steps.add(
    'This guide uses only what you selected. It is not a diagnosis. Only a clinician can assess the cause.',
  );

  final watchFor = urgent
      ? 'Seek care now for severe pain, bleeding, fever, fluid leak, fewer kicks, headache with vision changes, or regular contractions.'
      : 'Contact your doctor if the pain worsens, lasts longer, or any warning symptom appears.';

  return _PainGuide(summary: summary, steps: steps, watchFor: watchFor);
}

class PregnantPainAssessmentScreen extends StatefulWidget {
  const PregnantPainAssessmentScreen({super.key, this.journeyId = 'pregnant'});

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

  _PainGuide get _guide => _buildPainGuide(
    locationIndex: _locationIndex,
    levelIndex: _levelIndex,
    durationKey: _durationKey,
    patternKey: _patternKey,
    symptoms: _symptoms,
    note: _noteCtrl.text,
    weeks: _weeks,
  );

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
      await _showAssessmentDialog(saved: true);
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
          style: TextStyle(fontWeight: FontWeight.w800, color: _PainPeach.ink),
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
                    ...(((e['symptoms'] as List?) ?? const []).map(
                      (s) => s.toString(),
                    )),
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

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PainHistoryScreen(journeyId: widget.journeyId),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _showAssessmentDialog({bool saved = false}) async {
    final guide = _guide;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: _PainPeach.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.82,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 8, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Our assessment',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _PainPeach.ink,
                          ),
                        ),
                      ),
                      if (saved)
                        Container(
                          margin: const EdgeInsets.only(right: 4),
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
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: _PainPeach.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _AssessmentCard(
                          badgeLabel: _badgeLabel,
                          badgeColor: _badgeColor,
                          guide: guide,
                        ),
                        const SizedBox(height: 16),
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
                          text:
                              'Rest on your side with pillows supporting your bump.',
                        ),
                        const SizedBox(height: 10),
                        const _RecommendationRow(
                          imageAsset: 'assets/images/pain_rec_water.png',
                          icon: Icons.water_drop_outlined,
                          text:
                              'Drink water regularly and take slow deep breaths.',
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
                        const _RecommendationRow(
                          imageAsset: 'assets/images/pain_rec_doctor.png',
                          icon: Icons.medical_services_outlined,
                          text:
                              'Call your doctor for severe pain, bleeding, fever, fluid leak, or reduced baby movement.',
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: _PainPeach.magenta,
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
                ),
              ],
            ),
          ),
        );
      },
    );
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
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          decoration: BoxDecoration(
                            color: _PainPeach.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _PainPeach.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Week $_weeks',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: _PainPeach.magenta,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Answer the questions below. Your assessment is generated from these answers and shown in a dialog.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: _PainPeach.ink,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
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
                        Container(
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
                                'Next',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: _PainPeach.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Save this check-in, or open the generated assessment first.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  color: _PainPeach.muted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _ActionButton(
                                label: _saving ? 'Saving…' : 'Save',
                                icon: Icons.save_rounded,
                                filled: true,
                                onTap: _saving ? null : _saveAndShowGuidance,
                              ),
                              const SizedBox(height: 10),
                              _ActionButton(
                                label: 'View guidance',
                                icon: Icons.menu_book_outlined,
                                onTap: () => _showAssessmentDialog(),
                              ),
                              const SizedBox(height: 10),
                              _ActionButton(
                                label: 'History',
                                icon: Icons.history_rounded,
                                onTap: _openHistory,
                              ),
                              const SizedBox(height: 10),
                              _ActionButton(
                                label: 'Share with our care team',
                                icon: Icons.ios_share_rounded,
                                onTap: _shareWithDoctor,
                              ),
                            ],
                          ),
                        ),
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
  const _SymptomsSection({required this.selected, required this.onToggle});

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
    required this.guide,
  });

  final String badgeLabel;
  final Color badgeColor;
  final _PainGuide guide;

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
            guide.summary,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: _PainPeach.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'What to do now',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _PainPeach.ink,
            ),
          ),
          const SizedBox(height: 8),
          for (final step in guide.steps) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Icon(Icons.circle, size: 6, color: _PainPeach.magenta),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    step,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: _PainPeach.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: _PainPeach.coral,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  guide.watchFor,
                  style: const TextStyle(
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

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? _PainPeach.magenta : _PainPeach.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: filled ? _PainPeach.magenta : _PainPeach.border,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: filled ? _PainPeach.white : _PainPeach.magenta),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: filled ? _PainPeach.white : _PainPeach.ink,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: filled ? _PainPeach.white : _PainPeach.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PainHistoryScreen extends StatefulWidget {
  const _PainHistoryScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_PainHistoryScreen> createState() => _PainHistoryScreenState();
}

class _PainHistoryScreenState extends State<_PainHistoryScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getPainAssessments(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      final items = [
        for (final item in ((data['entries'] as List?) ?? const []))
          if (item is Map) Map<String, dynamic>.from(item),
      ];
      items.sort(
        (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
          (a['createdAtMs'] as num?)?.toInt() ?? 0,
        ),
      );
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _share() {
    return DoctorShare.present(
      context,
      subject: 'Pain assessment log for my care team',
      report: DoctorReport(
        title: 'Pregnancy Pain Assessment Log',
        clinicalFocus: 'Patient-reported pregnancy pain assessments',
        summary: [DoctorKv('Saved assessments', '${_items.length}')],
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
              for (final item in _items)
                [
                  _painWhen((item['createdAtMs'] as num?)?.toInt() ?? 0),
                  '${item['weeksPregnant'] ?? '—'}',
                  item['locationLabel']?.toString() ?? '—',
                  item['levelLabel']?.toString() ?? '—',
                  item['urgency']?.toString() ?? '—',
                ],
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _PainPeach.bgTop,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: _PainPeach.ink,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Pain History',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _PainPeach.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: _PainPeach.magenta,
                      ),
                    )
                  : _items.isEmpty
                  ? const Center(
                      child: Text(
                        'No pain logs saved yet.',
                        style: TextStyle(color: _PainPeach.muted),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      children: [
                        const Text(
                          'Tap a log to see the saved details and guidance.',
                          style: TextStyle(
                            color: _PainPeach.muted,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final item in _items) ...[
                          _PainHistoryCard(
                            item: item,
                            onTap: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => _PainHistoryDetailScreen(
                                    journeyId: widget.journeyId,
                                    item: item,
                                  ),
                                ),
                              );
                              await _load();
                            },
                          ),
                          const SizedBox(height: 10),
                        ],
                        const SizedBox(height: 6),
                        _ActionButton(
                          label: 'Share with our care team',
                          icon: Icons.ios_share_rounded,
                          onTap: _share,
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

class _PainHistoryCard extends StatelessWidget {
  const _PainHistoryCard({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final urgency = item['urgency']?.toString() ?? 'monitor';
    final ms = (item['createdAtMs'] as num?)?.toInt() ?? 0;
    final badge = urgency == 'urgent'
        ? 'Urgent'
        : urgency == 'mild'
        ? 'Mild'
        : 'Monitor';
    final badgeColor = urgency == 'urgent'
        ? _PainPeach.urgent
        : urgency == 'mild'
        ? _PainPeach.teal
        : _PainPeach.warn;
    return Material(
      color: _PainPeach.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _PainPeach.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item['locationLabel'] ?? 'Pain'} · ${item['levelLabel'] ?? ''}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _PainPeach.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _painWhen(ms),
                      style: const TextStyle(
                        color: _PainPeach.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Week ${item['weeksPregnant'] ?? '—'} · ${_optionLabel(_durations, item['durationKey']?.toString())} · ${_optionLabel(_patterns, item['patternKey']?.toString())}',
                      style: const TextStyle(
                        color: _PainPeach.muted,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _PainPeach.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _PainHistoryDetailScreen extends StatelessWidget {
  const _PainHistoryDetailScreen({required this.journeyId, required this.item});

  final String journeyId;
  final Map<String, dynamic> item;

  Future<void> _delete(BuildContext context) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _PainPeach.white,
        title: const Text('Delete pain log?'),
        content: const Text('Remove this pain log from history.'),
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
    try {
      await UserRepository.instance.deletePainAssessment(
        journeyId: journeyId,
        entryId: id,
      );
      if (context.mounted) Navigator.pop(context);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete this pain log.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final symptoms = _symptomKeys(item['symptoms']);
    final guide = _buildPainGuide(
      locationIndex: (item['locationIndex'] as num?)?.toInt() ?? 0,
      levelIndex: (item['levelIndex'] as num?)?.toInt() ?? 0,
      durationKey: item['durationKey']?.toString() ?? 'under_hour',
      patternKey: item['patternKey']?.toString() ?? 'comes_goes',
      symptoms: symptoms,
      note: item['note']?.toString() ?? '',
      weeks: (item['weeksPregnant'] as num?)?.toInt() ?? 0,
    );
    final urgency = item['urgency']?.toString() ?? 'monitor';
    final symptomText = [
      for (final option in _symptomOptions)
        if (symptoms.contains(option.$1)) option.$2,
    ].join(', ');
    return Scaffold(
      backgroundColor: _PainPeach.bgTop,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: _PainPeach.ink,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Pain Log',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _PainPeach.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Text(
                    _painWhen((item['createdAtMs'] as num?)?.toInt() ?? 0),
                    style: const TextStyle(color: _PainPeach.muted),
                  ),
                  const SizedBox(height: 12),
                  _AssessmentCard(
                    badgeLabel: urgency == 'urgent'
                        ? 'Urgent'
                        : urgency == 'mild'
                        ? 'Mild'
                        : 'Monitor',
                    badgeColor: urgency == 'urgent'
                        ? _PainPeach.urgent
                        : urgency == 'mild'
                        ? _PainPeach.teal
                        : _PainPeach.warn,
                    guide: guide,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _PainPeach.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _PainPeach.border),
                    ),
                    child: Column(
                      children: [
                        _HistoryDetailRow(
                          label: 'Location',
                          value: item['locationLabel']?.toString() ?? '—',
                        ),
                        _HistoryDetailRow(
                          label: 'Pain level',
                          value: item['levelLabel']?.toString() ?? '—',
                        ),
                        _HistoryDetailRow(
                          label: 'Duration',
                          value: _optionLabel(
                            _durations,
                            item['durationKey']?.toString(),
                          ),
                        ),
                        _HistoryDetailRow(
                          label: 'Pattern',
                          value: _optionLabel(
                            _patterns,
                            item['patternKey']?.toString(),
                          ),
                        ),
                        _HistoryDetailRow(
                          label: 'Week',
                          value: '${item['weeksPregnant'] ?? '—'}',
                        ),
                        _HistoryDetailRow(
                          label: 'Symptoms',
                          value: symptomText.isEmpty
                              ? 'None marked'
                              : symptomText,
                        ),
                        if ((item['note']?.toString().trim() ?? '').isNotEmpty)
                          _HistoryDetailRow(
                            label: 'Note',
                            value: item['note'].toString().trim(),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ActionButton(
                    label: 'Delete',
                    icon: Icons.delete_outline_rounded,
                    onTap: () => _delete(context),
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

class _HistoryDetailRow extends StatelessWidget {
  const _HistoryDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                color: _PainPeach.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: _PainPeach.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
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
            errorBuilder: (_, _, _) =>
                Icon(icon, color: _PainPeach.magenta, size: 20),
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
