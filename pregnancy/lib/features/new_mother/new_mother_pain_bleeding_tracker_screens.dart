import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';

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

/// Postpartum pain areas — same body-map UX as pregnancy Pain Assessment.
const _painLocations = [
  _PainLocation(
    label: 'Lower Abdomen',
    color: Color(0xFFE06A45),
    dotX: 0.28,
    dotY: 0.48,
    imageAsset: 'assets/images/pain_loc_lower_abdomen.png',
    tips: [
      'Afterpains are common, especially while breastfeeding — usually crampy and brief.',
      'Empty your bladder, rest, and use a warm pack if your clinician says it’s okay.',
      'Seek care for severe pain with fever, foul discharge, or soaking a pad hourly.',
    ],
  ),
  _PainLocation(
    label: 'Lower Back',
    color: Color(0xFFC24D7F),
    dotX: 0.72,
    dotY: 0.46,
    imageAsset: 'assets/images/pain_loc_lower_back.png',
    tips: [
      'Feeding posture and lifting baby can strain your back — support with pillows.',
      'Gentle walks and pelvic tilts often help once you feel ready.',
      'Call if back pain comes with fever, calf swelling, or chest pain.',
    ],
  ),
  _PainLocation(
    label: 'Pelvic Area',
    color: Color(0xFFD4783A),
    dotX: 0.28,
    dotY: 0.56,
    imageAsset: 'assets/images/pain_loc_pelvic.png',
    tips: [
      'Pelvic heaviness can linger after birth — rest and avoid heavy lifting early on.',
      'Ask your clinician when gentle pelvic-floor work is safe for you.',
      'Urgent if you can’t walk, have sudden heavy bleeding, or wound opening.',
    ],
  ),
  _PainLocation(
    label: 'Perineum / Incision',
    color: Color(0xFFE06A45),
    dotX: 0.28,
    dotY: 0.62,
    imageAsset: 'assets/images/pain_loc_pelvic.png',
    tips: [
      'Perineal or C-section soreness often eases over weeks with rest and care.',
      'Keep the area clean and dry; follow wound-care instructions you were given.',
      'Seek care for increasing redness, pus, wound separation, or fever.',
    ],
  ),
  _PainLocation(
    label: 'Breast / Other',
    color: Color(0xFF2F8F8A),
    dotX: 0.28,
    dotY: 0.32,
    imageAsset: 'assets/images/pain_loc_others.png',
    tips: [
      'Nipple or breast pain can come from latch, engorgement, or blocked ducts.',
      'Note the exact spot and what eases it — share patterns at your checkup.',
      'Fever with a red, painful breast area needs prompt clinical advice.',
    ],
  ),
];

const _painDurations = [
  ('just_now', 'Just now'),
  ('under_hour', '< 1 hour'),
  ('few_hours', 'Few hours'),
  ('all_day', 'All day'),
  ('days', 'Days'),
];

const _painPatterns = [
  ('constant', 'Constant'),
  ('comes_goes', 'Comes & goes'),
  ('with_movement', 'Worse moving'),
  ('with_feeds', 'With feeds'),
];

const _painSymptoms = [
  ('fever', 'Fever / chills'),
  ('heavy_bleeding', 'Heavy bleeding'),
  ('foul_discharge', 'Foul discharge'),
  ('wound_issue', 'Wound opening / pus'),
  ('chest_pain', 'Chest pain'),
  ('calf_swelling', 'Calf swelling'),
  ('dizziness', 'Dizziness / faint'),
  ('headache', 'Severe headache'),
];

const _painRelievers = [
  ('rest', 'Rest'),
  ('warm_pack', 'Warm pack'),
  ('ibuprofen', 'Pain medicine'),
  ('feeding_position', 'Better latch / position'),
  ('walk', 'Short walk'),
  ('support', 'Belly / pelvic support'),
];

const _painImpacts = [
  ('none', 'Managing okay'),
  ('feeds', 'Harder to feed'),
  ('walk', 'Hard to walk'),
  ('sleep', 'Can’t sleep'),
  ('care', 'Hard to care for baby'),
];

String _labelFor(List<(String, String)> options, String key) {
  for (final o in options) {
    if (o.$1 == key) return o.$2;
  }
  return key;
}
/// Pain Tracker — Firebase log + body-map areas (like Pain Assessment).
class NewMotherPainTrackerScreen extends StatefulWidget {
  const NewMotherPainTrackerScreen({
    super.key,
    this.daysPostpartum,
  });

  final int? daysPostpartum;

  @override
  State<NewMotherPainTrackerScreen> createState() =>
      _NewMotherPainTrackerScreenState();
}

class _NewMotherPainTrackerScreenState extends State<NewMotherPainTrackerScreen> {
  static const _journeyId = 'new_mother';

  static const _levels = [
    (Icons.sentiment_very_satisfied_rounded, 'No Pain', Color(0xFF5BA88A)),
    (Icons.sentiment_satisfied_alt_rounded, 'Mild', Color(0xFFE6B422)),
    (Icons.sentiment_neutral_rounded, 'Moderate', Color(0xFFE07A4A)),
    (Icons.sentiment_dissatisfied_rounded, 'Severe', Color(0xFFE86B4A)),
    (Icons.sentiment_very_dissatisfied_rounded, 'Worst', Color(0xFFE04545)),
  ];

  static const _yLabels = ['Worst', 'Severe', 'Moderate', 'Mild', 'No Pain'];
  static const _months = [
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

  int _tab = 0; // 0 Pain Level, 1 Pain Areas
  int _level = 1;
  int _locationIndex = 0;
  String _durationKey = 'under_hour';
  String _patternKey = 'comes_goes';
  String _impactKey = 'none';
  final Set<String> _symptoms = {};
  final Set<String> _relievers = {};
  final _noteController = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  int? _daysPostpartum;
  List<Map<String, dynamic>> _history = [];

  _PainLocation get _location => _painLocations[_locationIndex];

  bool get _hasRedFlags => _symptoms.isNotEmpty || _level >= 3;

  String get _urgency {
    if (_symptoms.isNotEmpty || _level >= 3) return 'urgent';
    if (_level == 2 || _impactKey == 'care') return 'monitor';
    return 'mild';
  }

  String get _badgeLabel => switch (_urgency) {
        'mild' => 'Mild',
        'monitor' => 'Monitor',
        _ => 'Urgent',
      };

  Color get _badgeColor => switch (_urgency) {
        'mild' => AppColors.iconHealth,
        'monitor' => const Color(0xFFD4783A),
        _ => const Color(0xFFD64545),
      };

  String get _assessmentText {
    final loc = _location.label.toLowerCase();
    final base = switch (_level) {
      0 =>
        'You reported no pain in the $loc. Keep noticing any new changes and rest when you can.',
      1 =>
        'Your pain seems mild in the $loc. Rest, hydrate, and use comfort measures that already help.',
      2 =>
        'Your pain seems moderate in the $loc. Rest, monitor for the next hour, and log again if it rises.',
      3 =>
        'Your pain seems severe in the $loc. Rest now and contact your clinician if it does not ease soon.',
      _ =>
        'Your pain seems at the worst level. Contact your doctor or urgent care promptly for assessment.',
    };
    if (_symptoms.isEmpty) return base;
    return '$base You also marked warning symptoms — treat this as urgent and seek clinical advice today.';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _daysPostpartum = widget.daysPostpartum;
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _daysPostpartum ??= await _resolveDays();
      final data = await UserRepository.instance.getPainAssessments(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      final entries = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() {
        _history = entries;
        if (entries.isNotEmpty) {
          final latest = entries.first;
          _level = ((latest['levelIndex'] as num?)?.toInt() ?? _level)
              .clamp(0, _levels.length - 1);
          _locationIndex =
              ((latest['locationIndex'] as num?)?.toInt() ?? _locationIndex)
                  .clamp(0, _painLocations.length - 1);
          final dk = latest['durationKey']?.toString();
          if (dk != null && dk.isNotEmpty && dk != 'unknown') {
            _durationKey = dk;
          }
          final pk = latest['patternKey']?.toString();
          if (pk != null && pk.isNotEmpty && pk != 'unknown') {
            _patternKey = pk;
          }
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<int?> _resolveDays() async {
    try {
      final journey =
          await UserRepository.instance.hydrateLocalFromJourney(_journeyId);
      if (journey == null) return null;
      final days = journey['daysPostpartum'];
      if (days is num && days >= 0) return days.round();
      final dates = journey['dates'];
      if (dates is Map && dates['deliveryDate'] != null) {
        final raw = dates['deliveryDate'];
        DateTime? d;
        if (raw is Timestamp) {
          d = raw.toDate();
        } else if (raw is DateTime) {
          d = raw;
        } else if (raw is String) {
          d = DateTime.tryParse(raw);
        }
        if (d != null) {
          final today = DateTime.now();
          final a = DateTime(today.year, today.month, today.day);
          final b = DateTime(d.year, d.month, d.day);
          return a.difference(b).inDays.clamp(0, 9999);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _deleteHistoryEntry(Map<String, dynamic> entry) async {
    final id = entry['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final title =
        '${entry['locationLabel'] ?? 'Pain'} · ${entry['levelLabel'] ?? ''}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete pain log?'),
        content: Text('Remove “$title” from your recent logs.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await UserRepository.instance.deletePainAssessment(
        journeyId: _journeyId,
        entryId: id,
      );
      if (!mounted) return;
      setState(() {
        _history = [
          for (final e in _history)
            if ((e['id']?.toString() ?? '') != id) e,
        ];
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _save({bool showGuidance = true}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final entry = <String, dynamic>{
      'id': 'pain_${DateTime.now().millisecondsSinceEpoch}',
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      'weeksPregnant': 0,
      if (_daysPostpartum != null) 'daysPostpartum': _daysPostpartum,
      'locationIndex': _locationIndex,
      'locationLabel': _location.label,
      'levelIndex': _level,
      'levelLabel': _levels[_level].$2,
      'durationKey': _durationKey,
      'patternKey': _patternKey,
      'impactKey': _impactKey,
      'symptoms': _symptoms.toList(),
      'relievers': _relievers.toList(),
      'note': _noteController.text.trim(),
      'urgency': _urgency,
    };

    try {
      await UserRepository.instance.addPainAssessment(
        journeyId: _journeyId,
        entry: entry,
      );
      if (!mounted) return;
      setState(() {
        _history = [entry, ..._history];
        _saving = false;
      });
      if (showGuidance) {
        await _showGuidance(saved: true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pain log saved'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  DoctorReport _doctorReport() {
    final daysLabel =
        _daysPostpartum == null ? '—' : 'Day $_daysPostpartum postpartum';
    if (_history.isEmpty) {
      return DoctorReport(
        title: 'Postpartum Pain Tracker Log',
        clinicalFocus: 'Patient-reported postpartum pain symptoms',
        patientNote: daysLabel,
        summary: [
          DoctorKv('Saved logs', '0'),
          DoctorKv('Postpartum day (app)', daysLabel),
        ],
        sections: const [
          DoctorSection(
            title: 'Data',
            paragraphs: [
              'No saved pain logs were available when this report was generated.',
            ],
          ),
        ],
      );
    }

    final latest = _history.first;
    return DoctorReport(
      title: 'Postpartum Pain Tracker Log',
      clinicalFocus: 'Patient-reported postpartum pain symptoms',
      patientNote: daysLabel,
      summary: [
        DoctorKv('Saved logs', '${_history.length}'),
        DoctorKv('Postpartum day (app)', daysLabel),
        DoctorKv(
          'Latest location',
          latest['locationLabel']?.toString() ?? '—',
        ),
        DoctorKv(
          'Latest intensity',
          latest['levelLabel']?.toString() ?? '—',
        ),
        DoctorKv(
          'Latest urgency flag (app)',
          latest['urgency']?.toString() ?? '—',
        ),
        DoctorKv(
          'Impact on daily care',
          _labelFor(
            _painImpacts,
            latest['impactKey']?.toString() ?? '',
          ),
        ),
      ],
      sections: [
        DoctorSection(
          title: 'Pain log history (newest first)',
          tableHeaders: const [
            'When',
            'Day PP',
            'Location',
            'Intensity',
            'Duration',
            'Pattern',
            'Impact',
            'Urgency',
            'Warnings / helps / note',
          ],
          tableRows: [
            for (final e in _history.take(25))
              [
                () {
                  final ms = (e['createdAtMs'] as num?)?.toInt();
                  if (ms == null) return '—';
                  final d = DateTime.fromMillisecondsSinceEpoch(ms);
                  return '${DoctorShare.date(d)} ${DoctorShare.clock(d)}';
                }(),
                '${e['daysPostpartum'] ?? '—'}',
                e['locationLabel']?.toString() ?? '—',
                e['levelLabel']?.toString() ?? '—',
                _labelFor(
                  _painDurations,
                  e['durationKey']?.toString() ?? '',
                ),
                _labelFor(
                  _painPatterns,
                  e['patternKey']?.toString() ?? '',
                ),
                _labelFor(
                  _painImpacts,
                  e['impactKey']?.toString() ?? '',
                ),
                e['urgency']?.toString() ?? '—',
                () {
                  final parts = <String>[
                    ...(((e['symptoms'] as List?) ?? const [])
                        .map((s) => _labelFor(_painSymptoms, s.toString()))),
                    ...(((e['relievers'] as List?) ?? const []).map(
                      (s) => 'helped: ${_labelFor(_painRelievers, s.toString())}',
                    )),
                    if ((e['note']?.toString().trim() ?? '').isNotEmpty)
                      'note: ${e['note']}',
                  ];
                  return parts.isEmpty ? '—' : parts.join('; ');
                }(),
              ],
          ],
        ),
        const DoctorSection(
          title: 'Clinical note',
          paragraphs: [
            'This is a patient self-tracking summary for conversation support only. '
                'It is not a diagnosis. Please correlate with examination and clinical history.',
          ],
        ),
      ],
    );
  }

  Future<void> _shareWithDoctor() {
    if (_history.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Save at least one pain log first, then share the PDF with your doctor.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return Future.value();
    }
    return DoctorShare.present(
      context,
      subject: 'Postpartum pain log for my care team',
      report: _doctorReport(),
      emptyMessage:
          'Save at least one pain log first, then share the PDF with your doctor.',
    );
  }

  Future<void> _showGuidance({bool saved = false}) async {
    final durationLabel = _labelFor(_painDurations, _durationKey);
    final patternLabel = _labelFor(_painPatterns, _patternKey);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.viewInsetsOf(ctx).bottom;
        final maxH = MediaQuery.sizeOf(ctx).height * 0.9;
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxH),
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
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
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'What to do next',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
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
                                color: AppColors.iconHealth
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Saved',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.iconHealth,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${_location.label} · ${_levels[_level].$2} · $durationLabel · $patternLabel',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _badgeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _badgeColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          _assessmentText,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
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
                              color: const Color(0xFFD64545)
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Text(
                            'Urgent flags or severe pain reported. Contact your clinician or emergency care today — don’t rely on app tips alone.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Text(
                        'Gentle comfort ideas',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final tip in _location.tips) ...[
                        Text(
                          '• $tip',
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _shareWithDoctor();
                          },
                          icon: const Icon(Icons.ios_share_rounded),
                          label: const Text(
                            'Share PDF with doctor',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.magenta,
                            side: const BorderSide(color: AppColors.magenta),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.magenta,
                            foregroundColor: AppColors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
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
              ),
            ),
          ),
        );
      },
    );
  }

  void _toggleSet(Set<String> set, String key) {
    setState(() {
      if (set.contains(key)) {
        set.remove(key);
      } else {
        set.add(key);
      }
    });
  }

  List<double> get _chartValues {
    final recent = _history.take(6).toList().reversed.toList();
    if (recent.isEmpty) return const [];
    return [
      for (final e in recent)
        ((e['levelIndex'] as num?)?.toDouble() ?? 0).clamp(0, 4),
    ];
  }

  List<String> get _chartLabels {
    final recent = _history.take(6).toList().reversed.toList();
    if (recent.isEmpty) return const [];
    final now = DateTime.now();
    return [
      for (final e in recent)
        _shortDayLabel(
          DateTime.fromMillisecondsSinceEpoch(
            (e['createdAtMs'] as num?)?.toInt() ??
                now.millisecondsSinceEpoch,
          ),
          now,
        ),
    ];
  }

  String _shortDayLabel(DateTime d, DateTime now) {
    final a = DateTime(now.year, now.month, now.day);
    final b = DateTime(d.year, d.month, d.day);
    final diff = a.difference(b).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yday';
    return '${_months[d.month - 1]} ${d.day}';
  }

  String _formatWhen(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '${_months[d.month - 1]} ${d.day} · $hour12:$minute $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: AppColors.textDark,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'Pain Tracker',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _daysPostpartum == null
                                    ? 'Track pain and get gentle guidance'
                                    : 'Day $_daysPostpartum · private log for your recovery',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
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
                        else ...[
                          DoctorShare.appBarIcon(
                            onPressed: _loading ? null : _shareWithDoctor,
                            color: AppColors.textDark,
                          ),
                          IconButton(
                            tooltip: 'Refresh',
                            onPressed: _load,
                            icon: const Icon(Icons.refresh_rounded),
                            color: AppColors.textDark,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _TwoTabBar(
                      labels: const ['Pain Level', 'Pain Areas'],
                      index: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                        children: [
                          if (_tab == 0) ...[
                            Row(
                              children: [
                                for (var i = 0; i < _levels.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 6),
                                  Expanded(
                                    child: _LevelChip(
                                      icon: _levels[i].$1,
                                      label: _levels[i].$2,
                                      color: _levels[i].$3,
                                      selected: _level == i,
                                      onTap: () =>
                                          setState(() => _level = i),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 14),
                            _ChipSection(
                              title: 'How long has it lasted?',
                              options: _painDurations,
                              selected: _durationKey,
                              onChanged: (k) =>
                                  setState(() => _durationKey = k),
                            ),
                            const SizedBox(height: 12),
                            _ChipSection(
                              title: 'How does it feel over time?',
                              options: _painPatterns,
                              selected: _patternKey,
                              onChanged: (k) =>
                                  setState(() => _patternKey = k),
                            ),
                            const SizedBox(height: 12),
                            _ChipSection(
                              title: 'How is it affecting you?',
                              options: _painImpacts,
                              selected: _impactKey,
                              onChanged: (k) =>
                                  setState(() => _impactKey = k),
                            ),
                            const SizedBox(height: 14),
                            _MultiChipSection(
                              title: 'Warning symptoms (if any)',
                              subtitle:
                                  'Select anything you’re also noticing — these raise urgency.',
                              options: _painSymptoms,
                              selected: _symptoms,
                              onToggle: (k) => _toggleSet(_symptoms, k),
                            ),
                            const SizedBox(height: 12),
                            _MultiChipSection(
                              title: 'What already helps?',
                              options: _painRelievers,
                              selected: _relievers,
                              onToggle: (k) => _toggleSet(_relievers, k),
                            ),
                          ] else ...[
                            _PainAreaCard(
                              locationIndex: _locationIndex,
                              onChanged: (i) =>
                                  setState(() => _locationIndex = i),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE8F0),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.magenta
                                      .withValues(alpha: 0.28),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tips for ${_location.label}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.magenta,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  for (final tip in _location.tips) ...[
                                    Text(
                                      '• $tip',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        height: 1.4,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _NoteCard(controller: _noteController),
                          const SizedBox(height: 14),
                          _AssessmentCard(
                            badgeLabel: _badgeLabel,
                            badgeColor: _badgeColor,
                            assessmentText: _assessmentText,
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: _saving ? null : () => _save(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.magenta,
                                foregroundColor: AppColors.white,
                                disabledBackgroundColor:
                                    AppColors.magenta.withValues(alpha: 0.4),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              icon: const Icon(Icons.save_rounded),
                              label: Text(
                                _saving
                                    ? 'Saving…'
                                    : 'Save & view guidance',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: _loading ? null : _shareWithDoctor,
                              icon: const Icon(Icons.ios_share_rounded),
                              label: const Text(
                                'Share PDF with doctor',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.magenta,
                                side: const BorderSide(
                                  color: AppColors.magenta,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Pain History',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_chartValues.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.mistPink),
                              ),
                              child: const Text(
                                'No saved logs yet. Complete level + area details, then save to build your doctor-ready history.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          else ...[
                            _HistoryChart(
                              values: _chartValues,
                              maxValue: 4,
                              yLabels: _yLabels,
                              xLabels: _chartLabels,
                            ),
                            const SizedBox(height: 12),
                            for (final e in _history.take(8)) ...[
                              _PainHistoryTile(
                                title:
                                    '${e['locationLabel'] ?? 'Pain'} · ${e['levelLabel'] ?? ''}',
                                meta:
                                    '${_formatWhen((e['createdAtMs'] as num?)?.toInt() ?? 0)}'
                                    '${e['urgency']?.toString() == 'urgent' ? ' · Urgent' : ''}',
                                urgent: e['urgency']?.toString() == 'urgent',
                                note: () {
                                  final parts = <String>[
                                    ...(((e['symptoms'] as List?) ?? const [])
                                        .map(
                                      (s) => _labelFor(
                                        _painSymptoms,
                                        s.toString(),
                                      ),
                                    )),
                                    if ((e['note']?.toString().trim() ?? '')
                                        .isNotEmpty)
                                      e['note'].toString(),
                                  ];
                                  return parts.join(' · ');
                                }(),
                                onDelete: () => _deleteHistoryEntry(e),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                          const SizedBox(height: 16),
                          const _TipBanner(
                            title: 'When to call',
                            body:
                                'Contact your doctor for severe or worsening pain, fever, foul discharge, wound opening, chest pain, calf swelling, or soaking a pad every hour.',
                            imageAsset:
                                'assets/images/new_mother_doctor_tip.png',
                            fallbackIcon: Icons.medical_services_outlined,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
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
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Live assessment',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            assessmentText,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MultiChipSection extends StatelessWidget {
  const _MultiChipSection({
    required this.title,
    required this.options,
    required this.selected,
    required this.onToggle,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<(String, String)> options;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in options)
              Material(
                color: selected.contains(o.$1)
                    ? AppColors.magenta
                    : AppColors.white,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () => onToggle(o.$1),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected.contains(o.$1)
                            ? AppColors.magenta
                            : AppColors.mistPink,
                      ),
                    ),
                    child: Text(
                      o.$2,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected.contains(o.$1)
                            ? AppColors.white
                            : AppColors.textDark,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PainAreaCard extends StatelessWidget {
  const _PainAreaCard({
    required this.locationIndex,
    required this.onChanged,
  });

  final int locationIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Where do you feel the pain?',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap the body map or choose an area — same style as Pain Assessment.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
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
                  color: AppColors.mistPink,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    children: [
                      for (var i = 0; i < _painLocations.length; i++) ...[
                        _LocationOption(
                          location: _painLocations[i],
                          selected: locationIndex == i,
                          onTap: () => onChanged(i),
                        ),
                        if (i < _painLocations.length - 1)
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
      color: selected ? const Color(0xFFFFE8F0) : AppColors.softPink,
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
              color: selected ? AppColors.magenta : AppColors.mistPink,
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
                    color: selected ? AppColors.magenta : AppColors.textDark,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: AppColors.magenta,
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
    for (var i = 0; i < _painLocations.length; i++) {
      final loc = _painLocations[i];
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
    final location = _painLocations[locationIndex];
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
                    errorBuilder: (_, _, _) => Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.softPink,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.accessibility_new_rounded,
                        size: 64,
                        color: AppColors.magenta,
                      ),
                    ),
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
        color: AppColors.magenta.withValues(alpha: 0.16),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.22),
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
          color: AppColors.magenta.withValues(alpha: 0.35),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.magenta,
          ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in options)
              Material(
                color: selected == o.$1
                    ? AppColors.magenta
                    : AppColors.white,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () => onChanged(o.$1),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected == o.$1
                            ? AppColors.magenta
                            : AppColors.mistPink,
                      ),
                    ),
                    child: Text(
                      o.$2,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected == o.$1
                            ? AppColors.white
                            : AppColors.textDark,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PainHistoryTile extends StatelessWidget {
  const _PainHistoryTile({
    required this.title,
    required this.meta,
    required this.urgent,
    required this.note,
    required this.onDelete,
  });

  final String title;
  final String meta;
  final bool urgent;
  final String note;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: urgent
              ? AppColors.magenta.withValues(alpha: 0.55)
              : AppColors.mistPink,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      if (urgent)
                        const Text(
                          'Urgent',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.magenta,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Delete log',
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bleeding Tracker — Firebase lochia log + postpartum guidance.
class NewMotherBleedingTrackerScreen extends StatefulWidget {
  const NewMotherBleedingTrackerScreen({
    super.key,
    this.daysPostpartum,
  });

  final int? daysPostpartum;

  @override
  State<NewMotherBleedingTrackerScreen> createState() =>
      _NewMotherBleedingTrackerScreenState();
}

class _NewMotherBleedingTrackerScreenState
    extends State<NewMotherBleedingTrackerScreen> {
  static const _journeyId = 'new_mother';

  static const _flows = [
    (Icons.water_drop_outlined, 'None', Color(0xFFB0A4AC)),
    (Icons.water_drop_rounded, 'Spotting', Color(0xFFF0A8C0)),
    (Icons.water_drop_rounded, 'Light', Color(0xFFE86B9A)),
    (Icons.water_drop_rounded, 'Moderate', Color(0xFFC24D7F)),
    (Icons.water_drop_rounded, 'Heavy', Color(0xFF8B2E55)),
  ];

  static const _colors = [
    ('Bright red', Color(0xFFE04545)),
    ('Pink', Color(0xFFE86B9A)),
    ('Brown', Color(0xFFA67C5D)),
    ('Dark red', Color(0xFF8B2E55)),
  ];

  static const _clots = [
    ('none', 'No clots'),
    ('small', 'Small clots'),
    ('large', 'Large clots (coin+)'),
  ];

  static const _odors = [
    ('normal', 'Normal / mild'),
    ('foul', 'Foul / unusual'),
  ];

  static const _bleedSymptoms = [
    ('soak_hourly', 'Soaking pad hourly'),
    ('fever', 'Fever / chills'),
    ('dizziness', 'Dizziness / faint'),
    ('foul_smell', 'Foul smell'),
    ('pain_rising', 'Rising belly pain'),
    ('clots_large', 'Passing large clots'),
  ];

  static const _yLabels = ['Heavy', 'Moderate', 'Light', 'Spotting', 'None'];
  static const _months = [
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

  int _tab = 0; // 0 Flow, 1 Color
  int _flow = 2;
  int _color = 0;
  String _clotKey = 'none';
  String _odorKey = 'normal';
  int _padsPerHour = 0;
  final Set<String> _symptoms = {};
  final _noteController = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  int? _daysPostpartum;
  List<Map<String, dynamic>> _history = [];

  bool get _hasRedFlags =>
      _symptoms.isNotEmpty ||
      _flow >= 4 ||
      _padsPerHour >= 1 ||
      _clotKey == 'large' ||
      _odorKey == 'foul';

  String get _urgency {
    if (_symptoms.contains('soak_hourly') ||
        _padsPerHour >= 1 ||
        _flow >= 4 ||
        _clotKey == 'large' ||
        _symptoms.contains('fever') ||
        _symptoms.contains('dizziness') ||
        _odorKey == 'foul') {
      return 'urgent';
    }
    if (_flow >= 3 || _symptoms.isNotEmpty) return 'monitor';
    return 'mild';
  }

  String get _badgeLabel => switch (_urgency) {
        'mild' => 'Typical',
        'monitor' => 'Monitor',
        _ => 'Urgent',
      };

  Color get _badgeColor => switch (_urgency) {
        'mild' => AppColors.iconHealth,
        'monitor' => const Color(0xFFD4783A),
        _ => const Color(0xFFD64545),
      };

  String get _phaseTip {
    final d = _daysPostpartum ?? 14;
    if (d <= 7) {
      return 'Days 1–7: brighter red flow is common and may increase with feeds or activity. Rest and change pads often.';
    }
    if (d <= 14) {
      return 'Week 2: flow often lightens and may turn pink or brown. A sudden return to heavy bright red needs a check-in.';
    }
    if (d <= 42) {
      return 'Weeks 3–6: spotting or brown discharge can linger. Call if bleeding gets heavier again, smells foul, or you feel unwell.';
    }
    return 'After 6 weeks: most bleeding has eased. Any new heavy bleeding, fever, or foul odor deserves clinical advice.';
  }

  String get _assessmentText {
    final flow = _flows[_flow].$2.toLowerCase();
    final color = _colors[_color].$1.toLowerCase();
    final base = switch (_flow) {
      0 =>
        'No bleeding noted right now. Keep watching for new spotting or a return of bright red flow.',
      1 =>
        'Spotting ($color) is often part of normal lochia as healing continues.',
      2 =>
        'Light $color flow is common in recovery. Rest and hydrate; note any sudden increase.',
      3 =>
        'Moderate $color flow — stay home, rest, and monitor pads. Seek care if it becomes heavier or you feel faint.',
      _ =>
        'Heavy flow reported. If you’re soaking a pad an hour or passing large clots, contact care promptly.',
    };
    if (!_hasRedFlags) return base;
    return '$base Warning signs are selected — treat this as urgent and contact your clinician today.';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _daysPostpartum = widget.daysPostpartum;
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _daysPostpartum ??= await _resolveDays();
      final data = await UserRepository.instance.getBleedingLogs(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      final entries = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() {
        _history = entries;
        if (entries.isNotEmpty) {
          final latest = entries.first;
          _flow = ((latest['flowIndex'] as num?)?.toInt() ?? _flow)
              .clamp(0, _flows.length - 1);
          _color = ((latest['colorIndex'] as num?)?.toInt() ?? _color)
              .clamp(0, _colors.length - 1);
          final ck = latest['clotKey']?.toString();
          if (ck != null && ck.isNotEmpty) _clotKey = ck;
          final ok = latest['odorKey']?.toString();
          if (ok != null && ok.isNotEmpty) _odorKey = ok;
          _padsPerHour =
              ((latest['padsPerHour'] as num?)?.toInt() ?? 0).clamp(0, 12);
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<int?> _resolveDays() async {
    try {
      final journey =
          await UserRepository.instance.hydrateLocalFromJourney(_journeyId);
      if (journey == null) return null;
      final days = journey['daysPostpartum'];
      if (days is num && days >= 0) return days.round();
      final dates = journey['dates'];
      if (dates is Map && dates['deliveryDate'] != null) {
        final raw = dates['deliveryDate'];
        DateTime? d;
        if (raw is Timestamp) {
          d = raw.toDate();
        } else if (raw is DateTime) {
          d = raw;
        } else if (raw is String) {
          d = DateTime.tryParse(raw);
        }
        if (d != null) {
          final today = DateTime.now();
          final a = DateTime(today.year, today.month, today.day);
          final b = DateTime(d.year, d.month, d.day);
          return a.difference(b).inDays.clamp(0, 9999);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _deleteHistoryEntry(Map<String, dynamic> entry) async {
    final id = entry['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final title =
        '${entry['flowLabel'] ?? 'Flow'} · ${entry['colorLabel'] ?? ''}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete bleeding log?'),
        content: Text('Remove “$title” from your recent logs.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await UserRepository.instance.deleteBleedingLog(
        journeyId: _journeyId,
        entryId: id,
      );
      if (!mounted) return;
      setState(() {
        _history = [
          for (final e in _history)
            if ((e['id']?.toString() ?? '') != id) e,
        ];
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final entry = <String, dynamic>{
      'id': 'bleed_${DateTime.now().millisecondsSinceEpoch}',
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      if (_daysPostpartum != null) 'daysPostpartum': _daysPostpartum,
      'flowIndex': _flow,
      'flowLabel': _flows[_flow].$2,
      'colorIndex': _color,
      'colorLabel': _colors[_color].$1,
      'clotKey': _clotKey,
      'padsPerHour': _padsPerHour,
      'odorKey': _odorKey,
      'symptoms': _symptoms.toList(),
      'note': _noteController.text.trim(),
      'urgency': _urgency,
    };

    try {
      await UserRepository.instance.addBleedingLog(
        journeyId: _journeyId,
        entry: entry,
      );
      if (!mounted) return;
      setState(() {
        _history = [entry, ..._history];
        _saving = false;
      });
      await _showGuidance(saved: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  DoctorReport _doctorReport() {
    final daysLabel =
        _daysPostpartum == null ? '—' : 'Day $_daysPostpartum postpartum';
    if (_history.isEmpty) {
      return DoctorReport(
        title: 'Postpartum Bleeding (Lochia) Log',
        clinicalFocus: 'Patient-reported postpartum bleeding',
        patientNote: daysLabel,
        summary: [
          DoctorKv('Saved logs', '0'),
          DoctorKv('Postpartum day (app)', daysLabel),
        ],
      );
    }
    final latest = _history.first;
    return DoctorReport(
      title: 'Postpartum Bleeding (Lochia) Log',
      clinicalFocus: 'Patient-reported postpartum bleeding',
      patientNote: daysLabel,
      summary: [
        DoctorKv('Saved logs', '${_history.length}'),
        DoctorKv('Postpartum day (app)', daysLabel),
        DoctorKv('Latest flow', latest['flowLabel']?.toString() ?? '—'),
        DoctorKv('Latest color', latest['colorLabel']?.toString() ?? '—'),
        DoctorKv(
          'Pads soaked / hour (latest)',
          '${latest['padsPerHour'] ?? 0}',
        ),
        DoctorKv(
          'Latest urgency flag (app)',
          latest['urgency']?.toString() ?? '—',
        ),
      ],
      sections: [
        DoctorSection(
          title: 'Bleeding history (newest first)',
          tableHeaders: const [
            'When',
            'Day PP',
            'Flow',
            'Color',
            'Clots',
            'Pads/hr',
            'Odor',
            'Urgency',
            'Warnings / note',
          ],
          tableRows: [
            for (final e in _history.take(25))
              [
                () {
                  final ms = (e['createdAtMs'] as num?)?.toInt();
                  if (ms == null) return '—';
                  final d = DateTime.fromMillisecondsSinceEpoch(ms);
                  return '${DoctorShare.date(d)} ${DoctorShare.clock(d)}';
                }(),
                '${e['daysPostpartum'] ?? '—'}',
                e['flowLabel']?.toString() ?? '—',
                e['colorLabel']?.toString() ?? '—',
                _labelFor(_clots, e['clotKey']?.toString() ?? ''),
                '${e['padsPerHour'] ?? 0}',
                _labelFor(_odors, e['odorKey']?.toString() ?? ''),
                e['urgency']?.toString() ?? '—',
                () {
                  final parts = <String>[
                    ...(((e['symptoms'] as List?) ?? const []).map(
                      (s) => _labelFor(_bleedSymptoms, s.toString()),
                    )),
                    if ((e['note']?.toString().trim() ?? '').isNotEmpty)
                      'note: ${e['note']}',
                  ];
                  return parts.isEmpty ? '—' : parts.join('; ');
                }(),
              ],
          ],
        ),
        const DoctorSection(
          title: 'Clinical note',
          paragraphs: [
            'Patient self-tracking summary for conversation support only. '
                'Not a diagnosis — correlate with examination and clinical history.',
          ],
        ),
      ],
    );
  }

  Future<void> _shareWithDoctor() {
    if (_history.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Save at least one bleeding log first, then share the PDF.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return Future.value();
    }
    return DoctorShare.present(
      context,
      subject: 'Postpartum bleeding log for my care team',
      report: _doctorReport(),
      emptyMessage:
          'Save at least one bleeding log first, then share the PDF with your doctor.',
    );
  }

  Future<void> _showGuidance({bool saved = false}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.viewInsetsOf(ctx).bottom;
        final maxH = MediaQuery.sizeOf(ctx).height * 0.9;
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxH),
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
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
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'What this may mean',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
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
                                color: AppColors.iconHealth
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Saved',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.iconHealth,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${_flows[_flow].$2} · ${_colors[_color].$1} · ${_labelFor(_clots, _clotKey)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _badgeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _badgeColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          _assessmentText,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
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
                              color: const Color(0xFFD64545)
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Text(
                            'Urgent signs selected (heavy soak, large clots, foul odor, fever, or dizziness). Contact your clinician or emergency care today.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        _phaseTip,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _shareWithDoctor();
                          },
                          icon: const Icon(Icons.ios_share_rounded),
                          label: const Text(
                            'Share PDF with doctor',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.magenta,
                            side: const BorderSide(color: AppColors.magenta),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.magenta,
                            foregroundColor: AppColors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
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
              ),
            ),
          ),
        );
      },
    );
  }

  void _toggleSymptom(String key) {
    setState(() {
      if (_symptoms.contains(key)) {
        _symptoms.remove(key);
      } else {
        _symptoms.add(key);
      }
    });
  }

  List<double> get _chartValues {
    final recent = _history.take(6).toList().reversed.toList();
    if (recent.isEmpty) return const [];
    return [
      for (final e in recent)
        ((e['flowIndex'] as num?)?.toDouble() ?? 0).clamp(0, 4),
    ];
  }

  List<String> get _chartLabels {
    final recent = _history.take(6).toList().reversed.toList();
    if (recent.isEmpty) return const [];
    final now = DateTime.now();
    return [
      for (final e in recent)
        _shortDayLabel(
          DateTime.fromMillisecondsSinceEpoch(
            (e['createdAtMs'] as num?)?.toInt() ?? now.millisecondsSinceEpoch,
          ),
          now,
        ),
    ];
  }

  String _shortDayLabel(DateTime d, DateTime now) {
    final a = DateTime(now.year, now.month, now.day);
    final b = DateTime(d.year, d.month, d.day);
    final diff = a.difference(b).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yday';
    return '${_months[d.month - 1]} ${d.day}';
  }

  String _formatWhen(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '${_months[d.month - 1]} ${d.day} · $hour12:$minute $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: AppColors.textDark,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'Bleeding Tracker',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _daysPostpartum == null
                                    ? 'Log lochia & get gentle guidance'
                                    : 'Day $_daysPostpartum · private recovery log',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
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
                        else ...[
                          DoctorShare.appBarIcon(
                            onPressed: _loading ? null : _shareWithDoctor,
                            color: AppColors.textDark,
                          ),
                          IconButton(
                            tooltip: 'Refresh',
                            onPressed: _load,
                            icon: const Icon(Icons.refresh_rounded),
                            color: AppColors.textDark,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _TwoTabBar(
                      labels: const ['Flow', 'Color'],
                      index: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE8F0),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color:
                                    AppColors.magenta.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Text(
                              _phaseTip,
                              style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (_tab == 0) ...[
                            Row(
                              children: [
                                for (var i = 0; i < _flows.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 6),
                                  Expanded(
                                    child: _LevelChip(
                                      icon: _flows[i].$1,
                                      label: _flows[i].$2,
                                      color: _flows[i].$3,
                                      selected: _flow == i,
                                      onTap: () => setState(() => _flow = i),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 14),
                            _ChipSection(
                              title: 'Clots',
                              options: _clots,
                              selected: _clotKey,
                              onChanged: (k) => setState(() => _clotKey = k),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Pads soaked in the last hour',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Soaking 1+ pad per hour is an urgent sign.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                for (var i = 0; i <= 3; i++) ...[
                                  if (i > 0) const SizedBox(width: 8),
                                  Expanded(
                                    child: Material(
                                      color: _padsPerHour == i
                                          ? AppColors.magenta
                                          : AppColors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      child: InkWell(
                                        onTap: () =>
                                            setState(() => _padsPerHour = i),
                                        borderRadius: BorderRadius.circular(14),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: _padsPerHour == i
                                                  ? AppColors.magenta
                                                  : AppColors.mistPink,
                                            ),
                                          ),
                                          child: Text(
                                            i == 3 ? '3+' : '$i',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: _padsPerHour == i
                                                  ? AppColors.white
                                                  : AppColors.textDark,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 14),
                            _MultiChipSection(
                              title: 'Warning signs (if any)',
                              subtitle:
                                  'Select anything you’re also noticing right now.',
                              options: _bleedSymptoms,
                              selected: _symptoms,
                              onToggle: _toggleSymptom,
                            ),
                          ] else ...[
                            Row(
                              children: [
                                for (var i = 0; i < _colors.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 8),
                                  Expanded(
                                    child: _ColorChip(
                                      label: _colors[i].$1,
                                      color: _colors[i].$2,
                                      selected: _color == i,
                                      onTap: () => setState(() => _color = i),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 14),
                            _ChipSection(
                              title: 'Odor',
                              options: _odors,
                              selected: _odorKey,
                              onChanged: (k) => setState(() => _odorKey = k),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding:
                                  const EdgeInsets.fromLTRB(14, 12, 14, 12),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.mistPink),
                              ),
                              child: Text(
                                _color == 0
                                    ? 'Bright red is common early on, especially with activity or breastfeeding. Watch how quickly pads fill.'
                                    : _color == 1
                                        ? 'Pink often appears as flow lightens — a usual part of healing for many women.'
                                        : _color == 2
                                            ? 'Brown or darker discharge often means older blood as lochia tapers.'
                                            : 'Dark red can still be normal, but a sudden jump to heavy bright red after lightening deserves a call.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _NoteCard(controller: _noteController),
                          const SizedBox(height: 14),
                          _AssessmentCard(
                            badgeLabel: _badgeLabel,
                            badgeColor: _badgeColor,
                            assessmentText: _assessmentText,
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: _saving ? null : _save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.magenta,
                                foregroundColor: AppColors.white,
                                disabledBackgroundColor:
                                    AppColors.magenta.withValues(alpha: 0.4),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              icon: const Icon(Icons.save_rounded),
                              label: Text(
                                _saving
                                    ? 'Saving…'
                                    : 'Save & view guidance',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: _loading ? null : _shareWithDoctor,
                              icon: const Icon(Icons.ios_share_rounded),
                              label: const Text(
                                'Share PDF with doctor',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.magenta,
                                side: const BorderSide(
                                  color: AppColors.magenta,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Bleeding History',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_chartValues.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.mistPink),
                              ),
                              child: const Text(
                                'No saved logs yet. Mark flow and color, then save to build your history.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          else ...[
                            _HistoryChart(
                              values: _chartValues,
                              maxValue: 4,
                              yLabels: _yLabels,
                              xLabels: _chartLabels,
                            ),
                            const SizedBox(height: 12),
                            for (final e in _history.take(8)) ...[
                              _PainHistoryTile(
                                title:
                                    '${e['flowLabel'] ?? 'Flow'} · ${e['colorLabel'] ?? ''}',
                                meta:
                                    '${_formatWhen((e['createdAtMs'] as num?)?.toInt() ?? 0)}'
                                    '${e['urgency']?.toString() == 'urgent' ? ' · Urgent' : ''}',
                                urgent: e['urgency']?.toString() == 'urgent',
                                note: () {
                                  final parts = <String>[
                                    if ((e['padsPerHour'] as num?)?.toInt() !=
                                            null &&
                                        ((e['padsPerHour'] as num?)?.toInt() ??
                                                0) >
                                            0)
                                      'Pads/hr: ${e['padsPerHour']}',
                                    ...(((e['symptoms'] as List?) ?? const [])
                                        .map(
                                      (s) => _labelFor(
                                        _bleedSymptoms,
                                        s.toString(),
                                      ),
                                    )),
                                    if ((e['note']?.toString().trim() ?? '')
                                        .isNotEmpty)
                                      e['note'].toString(),
                                  ];
                                  return parts.join(' · ');
                                }(),
                                onDelete: () => _deleteHistoryEntry(e),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                          const SizedBox(height: 16),
                          const _TipBanner(
                            title: 'When to call',
                            body:
                                'Call your doctor for soaking a pad every hour, large clots, foul odor, fever, dizziness, or bleeding that suddenly gets much heavier after it had lightened.',
                            imageAsset:
                                'assets/images/new_mother_recovery_tip_heart.png',
                            fallbackIcon: Icons.favorite_rounded,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _TwoTabBar extends StatelessWidget {
  const _TwoTabBar({
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Material(
                color: i == index ? AppColors.magenta : Colors.transparent,
                borderRadius: BorderRadius.circular(24),
                child: InkWell(
                  onTap: () => onChanged(i),
                  borderRadius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color:
                            i == index ? AppColors.white : AppColors.textDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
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
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.mistPink,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.magenta : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorChip extends StatelessWidget {
  const _ColorChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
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
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.mistPink,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.magenta : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Today's Note (Optional)",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDark,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: 'Add a note…',
                    hintStyle: TextStyle(color: AppColors.textMuted),
                  ),
                ),
              ),
              Icon(
                Icons.edit_note_rounded,
                color: AppColors.skipGrey.withValues(alpha: 0.9),
                size: 26,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryChart extends StatelessWidget {
  const _HistoryChart({
    required this.values,
    required this.maxValue,
    required this.yLabels,
    required this.xLabels,
  });

  final List<double> values;
  final double maxValue;
  final List<String> yLabels;
  final List<String> xLabels;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 14, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink.withValues(alpha: 0.85)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 64,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final label in yLabels)
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CustomPaint(
                    painter: _LineHistoryPainter(
                      values: values,
                      maxValue: maxValue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 72),
              for (var i = 0; i < xLabels.length; i++)
                Expanded(
                  child: Text(
                    xLabels[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: i == xLabels.length - 1
                          ? AppColors.magenta
                          : AppColors.textMuted,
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

class _TipBanner extends StatelessWidget {
  const _TipBanner({
    required this.title,
    required this.body,
    required this.imageAsset,
    required this.fallbackIcon,
  });

  final String title;
  final String body;
  final String imageAsset;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.magenta,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Image.asset(
            imageAsset,
            width: 78,
            height: 78,
            fit: BoxFit.contain,
            errorBuilder: (_, error, stack) => Icon(
              fallbackIcon,
              size: 44,
              color: AppColors.magenta,
            ),
          ),
        ],
      ),
    );
  }
}

class _LineHistoryPainter extends CustomPainter {
  _LineHistoryPainter({required this.values, required this.maxValue});

  final List<double> values;
  final double maxValue;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final grid = Paint()
      ..color = AppColors.mistPink.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final dx = values.length == 1 ? 0.0 : size.width / (values.length - 1);
    Offset pointAt(int i) {
      final t = (values[i] / maxValue).clamp(0.0, 1.0);
      return Offset(dx * i, size.height * (1 - t));
    }

    final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(pointAt(i).dx, pointAt(i).dy);
    }

    final fill = Path.from(path)
      ..lineTo(pointAt(values.length - 1).dx, size.height)
      ..lineTo(pointAt(0).dx, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.magenta.withValues(alpha: 0.22),
            AppColors.magenta.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.magenta,
    );

    final dotFill = Paint()..color = AppColors.white;
    final dotStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = AppColors.magenta;
    for (var i = 0; i < values.length; i++) {
      final p = pointAt(i);
      canvas.drawCircle(p, 5, dotFill);
      canvas.drawCircle(p, 5, dotStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _LineHistoryPainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.maxValue != maxValue;
  }
}
