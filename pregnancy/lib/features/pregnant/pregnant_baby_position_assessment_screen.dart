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
const _kHero = 'assets/images/pos_hero_mom.png';
const _kPregnant = 'assets/images/pos_icon_pregnant.png';
const _kBelly = 'assets/images/pos_icon_belly.png';
const _kFeet = 'assets/images/pos_icon_feet.png';
const _kBolt = 'assets/images/pos_icon_bolt.png';
const _kClipboard = 'assets/images/pos_icon_clipboard.png';
const _kHeart = 'assets/images/pos_icon_heart.png';
const _kCalendar = 'assets/images/pos_icon_calendar.png';
const _kChart = 'assets/images/pos_icon_chart.png';
const _kRing = 'assets/images/pos_icon_ring.png';
const _kWarning = 'assets/images/pos_icon_warning.png';
const _kInfo = 'assets/images/pos_icon_info.png';
const _kBellyMap = 'assets/images/pos_belly_map.png';
const _kGuideHead = 'assets/images/pos_guide_head.png';
const _kGuideBreech = 'assets/images/pos_guide_breech.png';
const _kGuideTransverse = 'assets/images/pos_guide_transverse.png';
const _kGuideOblique = 'assets/images/pos_guide_oblique.png';
const _kTipsHero = 'assets/images/pos_tips_hero.png';
const _kTipPelvic = 'assets/images/pos_tip_pelvic.png';
const _kTipOpenKnee = 'assets/images/pos_tip_openknee.png';
const _kTipBall = 'assets/images/pos_tip_ball.png';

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

String _guideAsset(String? key) {
  return switch (key) {
    'breech' => _kGuideBreech,
    'transverse' => _kGuideTransverse,
    'oblique' => _kGuideOblique,
    _ => _kGuideHead,
  };
}

String _guideTitle(String? key) {
  return switch (key) {
    'breech' => 'Breech',
    'transverse' => 'Transverse',
    'oblique' => 'Oblique',
    'cephalic' => 'Head Down (Cephalic)',
    _ => 'Not clear',
  };
}

const _firstPregnancy = ['Yes', 'No'];
const _bellyShapes = ['Round', 'High', 'Low', 'Wide', 'Not sure'];
const _areas = [
  'Upper belly',
  'Lower belly',
  'Left side',
  'Right side',
  'All over',
  'Not sure',
];
const _firmAreas = [
  'Upper belly',
  'Lower belly',
  'Right side',
  'Left side',
  'Middle',
  "Haven't noticed",
];
const _pressureAreas = [
  'Upper belly',
  'Lower belly / pelvis',
  'Left side',
  'Right side',
  'Not sure',
];
const _movementChanges = [
  'Usual pattern (no change)',
  'Less than usual',
  'Stopped (not feeling movement)',
  'Changed (feels different)',
  'Not sure',
];

class _PositionResult {
  const _PositionResult({
    required this.key,
    required this.label,
    required this.confidence,
    required this.headDown,
    required this.breech,
    required this.transverse,
  });

  final String key;
  final String label;
  final int confidence;
  final int headDown;
  final int breech;
  final int transverse;
}

class PregnantBabyPositionAssessmentScreen extends StatefulWidget {
  const PregnantBabyPositionAssessmentScreen({
    super.key,
    this.journeyId = 'pregnant',
  });

  final String journeyId;

  @override
  State<PregnantBabyPositionAssessmentScreen> createState() =>
      _PregnantBabyPositionAssessmentScreenState();
}

class _PregnantBabyPositionAssessmentScreenState
    extends State<PregnantBabyPositionAssessmentScreen> {
  static const _answerCount = 8;

  bool _loading = true;
  bool _started = false;
  bool _showSummary = false;
  bool _saving = false;
  bool _saved = false;
  bool _editing = false;
  int _step = 0;
  final List<int?> _answers = List<int?>.filled(_answerCount, null);
  final _note = TextEditingController();
  List<Map<String, dynamic>> _history = [];
  _PositionResult? _result;

  int get _weeks => UserPreferences.instance.currentPregnancyWeek;

  String get _latestPosition {
    if (_history.isEmpty) return 'Not checked';
    return switch (_history.first['positionKey']?.toString()) {
      'cephalic' => 'Head Down',
      'breech' => 'Breech',
      'transverse' => 'Transverse',
      'oblique' => 'Oblique',
      _ => 'Not clear',
    };
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(widget.journeyId);
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getBabyPositionAssessments(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      final history = ((data['assessments'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final draft = data['draft'];
      if (draft is Map) {
        final answersRaw = draft['answers'];
        if (answersRaw is List) {
          for (var i = 0; i < _answers.length && i < answersRaw.length; i++) {
            final a = answersRaw[i];
            _answers[i] = a is num ? a.toInt() : null;
          }
        }
        _step = ((draft['questionIndex'] as num?)?.toInt() ?? 0).clamp(0, 5);
        _note.text = draft['note']?.toString() ?? '';
      }
      setState(() {
        _history = history;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persistDraft() async {
    try {
      await UserRepository.instance.saveBabyPositionDraft(
        journeyId: widget.journeyId,
        answers: List<int?>.from(_answers),
        questionIndex: _step,
        note: _note.text,
      );
    } catch (_) {}
  }

  void _select(int index, int value) {
    setState(() {
      _answers[index] = value;
      _saved = false;
    });
    _persistDraft();
  }

  bool get _canContinue {
    return switch (_step) {
      0 => _answers[0] != null && _answers[1] != null,
      1 => _answers[2] != null,
      2 => _answers[3] != null,
      3 => _answers[4] != null,
      4 => _answers[5] != null && _answers[6] != null,
      5 => _answers[7] != null,
      _ => false,
    };
  }

  void _next() {
    if (!_canContinue) return;
    if (_step < 5) {
      setState(() => _step++);
      _persistDraft();
      return;
    }
    setState(() {
      _result = _computeResult();
      _showSummary = true;
    });
  }

  void _back() {
    if (_showSummary) {
      setState(() => _showSummary = false);
      return;
    }
    if (_step > 0) {
      setState(() => _step--);
      _persistDraft();
      return;
    }
    setState(() => _started = false);
  }

  void _skip() {
    if (_step < 5) {
      setState(() => _step++);
      _persistDraft();
    }
  }

  _PositionResult _computeResult() {
    final movements = _answers[2];
    final kicks = _answers[3];
    final firm = _answers[4];
    final hiccups = _answers[5];
    final pressure = _answers[6];

    final headDown =
        (kicks == 0 ? 1 : 0) +
        (movements == 1 ? 1 : 0) +
        (firm == 1 ? 1 : 0) +
        (pressure == 1 ? 1 : 0) +
        (hiccups == 1 ? 1 : 0);
    final breech =
        (kicks == 1 ? 1 : 0) +
        (movements == 0 ? 1 : 0) +
        (firm == 0 ? 1 : 0) +
        (pressure == 0 ? 1 : 0) +
        (hiccups == 0 ? 1 : 0);
    final transverse =
        (movements == 2 || movements == 3 ? 1 : 0) +
        (kicks == 2 || kicks == 3 ? 1 : 0) +
        (firm == 2 || firm == 3 ? 1 : 0) +
        (_answers[1] == 3 ? 1 : 0);

    if (headDown >= 2 && headDown >= breech && headDown >= transverse) {
      return _PositionResult(
        key: 'cephalic',
        label: 'Baby may be head-down',
        confidence: (40 + headDown * 12).clamp(40, 88),
        headDown: headDown,
        breech: breech,
        transverse: transverse,
      );
    }
    if (breech >= 2 && breech > headDown && breech >= transverse) {
      return _PositionResult(
        key: 'breech',
        label: 'Baby may be in a breech position',
        confidence: (40 + breech * 12).clamp(40, 85),
        headDown: headDown,
        breech: breech,
        transverse: transverse,
      );
    }
    if (transverse >= 2 && transverse >= headDown && transverse >= breech) {
      return _PositionResult(
        key: 'transverse',
        label: 'Baby may be lying sideways',
        confidence: (38 + transverse * 14).clamp(38, 80),
        headDown: headDown,
        breech: breech,
        transverse: transverse,
      );
    }
    return _PositionResult(
      key: 'unclear',
      label: 'Baby’s position is not clear yet',
      confidence: 30,
      headDown: headDown,
      breech: breech,
      transverse: transverse,
    );
  }

  String _label(List<String> options, int? index) {
    if (index == null || index < 0 || index >= options.length) return '—';
    return options[index];
  }

  Future<void> _saveObservation() async {
    if (_saving) return;
    final result = _result ?? _computeResult();
    setState(() {
      _result = result;
      _saving = true;
    });
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = _editing && _history.isNotEmpty ? _history.first : null;
    final assessment = <String, dynamic>{
      'id': existing?['id']?.toString() ?? 'pos_$now',
      'createdAtMs': (existing?['createdAtMs'] as num?)?.toInt() ?? now,
      'updatedAtMs': now,
      'weeksPregnant': _weeks,
      'answers': List<int?>.from(_answers),
      'positionKey': result.key,
      'positionLabel': result.label,
      'confidence': result.confidence,
      'headDownSignals': result.headDown,
      'breechSignals': result.breech,
      'transverseSignals': result.transverse,
      'note': _note.text.trim(),
    };
    try {
      if (existing != null) {
        await UserRepository.instance.updateBabyPositionAssessment(
          journeyId: widget.journeyId,
          assessment: assessment,
        );
      } else {
        await UserRepository.instance.addBabyPositionAssessment(
          journeyId: widget.journeyId,
          assessment: assessment,
        );
      }
      if (!mounted) return;
      setState(() {
        _history = [
          assessment,
          for (final item in _history)
            if (item['id']?.toString() != assessment['id']) item,
        ];
        _saving = false;
        _saved = true;
        _started = false;
        _showSummary = false;
        _editing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing != null ? 'Position updated' : 'Position saved',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorText(error))));
    }
  }

  String _errorText(Object error) {
    try {
      return UserRepository.instance.messageFor(error);
    } catch (_) {
      return 'Could not save this observation.';
    }
  }

  void _applySavedPosition(Map<String, dynamic> item) {
    _answers.fillRange(0, _answers.length, null);
    final raw = item['answers'];
    if (raw is List) {
      for (var i = 0; i < _answers.length && i < raw.length; i++) {
        final answer = raw[i];
        _answers[i] = answer is num ? answer.toInt() : null;
      }
    }
    _note.text = item['note']?.toString() ?? '';
  }

  Future<void> _beginPosition() async {
    final editing = _history.isNotEmpty;
    setState(() {
      _editing = editing;
      if (editing) {
        _applySavedPosition(_history.first);
      }
      _step = 0;
      _started = true;
      _showSummary = false;
      _saved = false;
      _result = null;
    });
    if (editing) {
      try {
        await UserRepository.instance.clearBabyPositionDraft(
          journeyId: widget.journeyId,
        );
      } catch (_) {}
    }
  }

  DoctorReport _doctorReport() {
    final result = _result;
    return DoctorReport(
      title: 'Baby Position Observation',
      clinicalFocus: 'Home fetal position self-check (not ultrasound)',
      pregnancyWeek: _weeks,
      summary: [
        if (result != null) DoctorKv('Latest impression', result.label),
        DoctorKv('Saved checks', '${_history.length}'),
      ],
      sections: [
        const DoctorSection(
          title: 'Important',
          paragraphs: [
            'This is a patient self-check only. Only a clinician or ultrasound can confirm baby’s position.',
          ],
        ),
        if (_showSummary || result != null)
          DoctorSection(
            title: 'Latest observation',
            paragraphs: [
              'First pregnancy: ${_label(_firstPregnancy, _answers[0])}',
              'Belly shape: ${_label(_bellyShapes, _answers[1])}',
              'Most movement: ${_label(_areas, _answers[2])}',
              'Strongest kicks: ${_label(_areas, _answers[3])}',
              'Firm area: ${_label(_firmAreas, _answers[4])}',
              'Hiccups: ${_label(_areas, _answers[5])}',
              'Most pressure: ${_label(_pressureAreas, _answers[6])}',
              'Movement change: ${_label(_movementChanges, _answers[7])}',
              if (_note.text.trim().isNotEmpty) 'Note: ${_note.text.trim()}',
            ],
          ),
        if (_history.isNotEmpty)
          DoctorSection(
            title: 'Saved checks',
            tableHeaders: const ['When', 'Week', 'Impression'],
            tableRows: [
              for (final h in _history.take(15))
                [
                  () {
                    final ms = (h['createdAtMs'] as num?)?.toInt();
                    if (ms == null) return '—';
                    final d = DateTime.fromMillisecondsSinceEpoch(ms);
                    return '${DoctorShare.date(d)} ${DoctorShare.clock(d)}';
                  }(),
                  '${h['weeksPregnant'] ?? '—'}',
                  h['positionLabel']?.toString() ?? '—',
                ],
            ],
          ),
      ],
    );
  }

  Future<void> _shareWithDoctor() {
    return DoctorShare.present(
      context,
      subject: 'Baby position observation for my care team',
      report: _doctorReport(),
    );
  }

  Future<void> _openGuide() {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PositionGuideScreen(journeyId: widget.journeyId),
      ),
    );
  }

  Future<void> _openTips() {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _TipsScreen(journeyId: widget.journeyId),
      ),
    );
  }

  Future<void> _openHistory() async {
    final action = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => _PositionHistoryScreen(journeyId: widget.journeyId),
      ),
    );
    if (!mounted) return;
    await _load();
    if (action == 'edit' && mounted) await _beginPosition();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _kBg,
        body: PregnantDatesGate(
          message:
              'Baby position tips depend on how far along you are. Add your date to unlock this check.',
          onDatesAdded: () => setState(() {}),
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.magenta),
                )
              : SafeArea(
                  child: !_started
                      ? _Intro(
                          weeks: _weeks,
                          positionLabel: _latestPosition,
                          hasPosition: _history.isNotEmpty,
                          onStart: _beginPosition,
                          onHistory: _openHistory,
                          onGuide: _openGuide,
                          onTips: _openTips,
                        )
                      : _showSummary
                      ? _Summary(
                          answers: _answers,
                          note: _note.text.trim(),
                          result: _result ?? _computeResult(),
                          saving: _saving,
                          saved: _saved,
                          editing: _editing,
                          onBack: _back,
                          onSave: _saveObservation,
                          onDiscuss: _shareWithDoctor,
                        )
                      : _CheckFlow(
                          step: _step,
                          answers: _answers,
                          note: _note,
                          canContinue: _canContinue,
                          onSelect: _select,
                          onNoteChanged: _persistDraft,
                          onBack: _back,
                          onNext: _next,
                          onSkip: _step == 0 ? _skip : null,
                        ),
                ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({
    required this.weeks,
    required this.positionLabel,
    required this.hasPosition,
    required this.onStart,
    required this.onHistory,
    required this.onGuide,
    required this.onTips,
  });

  final int weeks;
  final String positionLabel;
  final bool hasPosition;
  final VoidCallback onStart;
  final VoidCallback onHistory;
  final VoidCallback onGuide;
  final VoidCallback onTips;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const _Header(title: 'Baby Position'),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Know your baby's position",
                    style: TextStyle(
                      fontSize: 26,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Track and understand your baby's position during pregnancy.",
                    style: TextStyle(color: _kMuted, height: 1.35),
                  ),
                ],
              ),
            ),
            Image.asset(_kHero, height: 148, fit: BoxFit.contain),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                asset: _kCalendar,
                label: 'Current Week',
                value: '$weeks Weeks',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                asset: _kPregnant,
                label: 'Baby Position',
                value: positionLabel,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _PrimaryButton(
          label: hasPosition ? 'Edit Position' : 'Add Position',
          icon: Icons.add_rounded,
          onTap: onStart,
        ),
        const SizedBox(height: 14),
        _MenuRow(
          icon: Icons.history_rounded,
          title: 'Position History',
          onTap: onHistory,
        ),
        const SizedBox(height: 10),
        _MenuRow(
          icon: Icons.menu_book_outlined,
          title: 'Position Guide',
          onTap: onGuide,
        ),
        const SizedBox(height: 10),
        _MenuRow(
          icon: Icons.self_improvement_rounded,
          title: 'Tips & Exercises',
          onTap: onTips,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.asset,
    required this.label,
    required this.value,
  });

  final String asset;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Image.asset(asset, width: 28, height: 28),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: _kMuted, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.magenta,
                    fontWeight: FontWeight.w800,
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

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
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
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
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

class _GuideItem {
  const _GuideItem({
    required this.keyName,
    required this.title,
    required this.summary,
    required this.badge,
    required this.meaning,
    required this.whenSeen,
    required this.notices,
    required this.questions,
    required this.asset,
  });

  final String keyName;
  final String title;
  final String summary;
  final String badge;
  final String meaning;
  final String whenSeen;
  final List<String> notices;
  final List<String> questions;
  final String asset;
}

const _guideItems = [
  _GuideItem(
    keyName: 'cephalic',
    title: 'Head Down (Cephalic)',
    summary: "Baby's head is down. The most common and ideal position.",
    badge: 'Most common position',
    meaning:
        'Your baby’s head is down towards your pelvis. This is the most common and ideal position for a vaginal birth. Only a clinician or ultrasound can confirm position.',
    whenSeen: 'Common later in pregnancy.',
    notices: [
      'Stronger kicks higher up, such as around your ribs or upper belly.',
      'A sense of pressure lower in your pelvis as your baby settles lower.',
    ],
    questions: [
      'What is my baby’s current position?',
      'Is this a good position for birth?',
      'Is there anything I should do at this stage?',
    ],
    asset: _kGuideHead,
  ),
  _GuideItem(
    keyName: 'breech',
    title: 'Breech',
    summary: "Baby's bottom or feet are down instead of the head.",
    badge: 'Can still change',
    meaning:
        'In a breech position, the baby’s bottom or feet are lower than the head. This is more common earlier in pregnancy and can still change. Mention it at your next visit so your care team can check.',
    whenSeen: 'More often seen earlier in pregnancy.',
    notices: [
      'Kicks may feel lower in the belly.',
      'A firm, round area may be felt higher up.',
    ],
    questions: [
      'What is my baby’s current position?',
      'Should this be checked again before birth?',
      'Is there anything I should watch for?',
    ],
    asset: _kGuideBreech,
  ),
  _GuideItem(
    keyName: 'transverse',
    title: 'Transverse',
    summary: 'Baby is lying sideways across your belly.',
    badge: 'Needs a clinical check',
    meaning:
        'In a transverse position, the baby is lying sideways across the belly. This often changes and needs a clinical check, especially later in pregnancy.',
    whenSeen: 'Can be noticed when the belly feels wide.',
    notices: [
      'Movements may feel more to the left and right than up and down.',
      'The belly may feel wider than usual.',
    ],
    questions: [
      'What is my baby’s current position?',
      'Does this position need another check?',
      'When should I contact my care team?',
    ],
    asset: _kGuideTransverse,
  ),
  _GuideItem(
    keyName: 'oblique',
    title: 'Oblique',
    summary: 'Baby is at an angle between head down and sideways.',
    badge: 'Can still change',
    meaning:
        'In an oblique position, the baby is lying at an angle, between head-down and sideways. It can change as pregnancy continues. Ask your clinician to confirm what they feel or see.',
    whenSeen: 'Can appear while the baby is still moving into position.',
    notices: [
      'Movements may feel uneven from one side to the other.',
      'Pressure may be felt more on one side of the belly.',
    ],
    questions: [
      'What is my baby’s current position?',
      'Is this likely to change before birth?',
      'Is there anything I should do at this stage?',
    ],
    asset: _kGuideOblique,
  ),
];

class _HelpTip {
  const _HelpTip({
    required this.title,
    required this.summary,
    required this.asset,
  });

  final String title;
  final String summary;
  final String asset;
}

const _helpTips = [
  _HelpTip(
    title: 'Notice your baby’s usual movements',
    summary:
        'Get familiar with your baby’s typical movement patterns, as these can help you understand your baby’s well-being.',
    asset: _kFeet,
  ),
  _HelpTip(
    title: 'Track observations before checkups',
    summary:
        'You can note things like movement patterns or any new sensations to discuss with your maternity team at your next visit.',
    asset: _kCalendar,
  ),
  _HelpTip(
    title: 'Stay comfortable and supported',
    summary:
        'Use good posture, supportive pillows, and rest when you need to. Comfort can make it easier to notice your baby’s movements.',
    asset: _kPregnant,
  ),
  _HelpTip(
    title: 'Call your maternity team if movement changes',
    summary:
        'If you notice a significant decrease or change in your baby’s movements, contact your maternity team for advice.',
    asset: _kHeart,
  ),
];

class _TipItem {
  const _TipItem({
    required this.id,
    required this.title,
    required this.summary,
    required this.steps,
    required this.help,
    required this.avoid,
    required this.asset,
  });

  final String id;
  final String title;
  final String summary;
  final List<String> steps;
  final String help;
  final List<String> avoid;
  final String asset;
}

const _tipItems = [
  _TipItem(
    id: 'pelvic',
    title: 'Pelvic Tilt',
    summary:
        'A simple, gentle exercise that may help your baby move into a more comfortable position and support your posture.',
    steps: [
      'Start on your hands and knees on a comfortable, non-slip surface.',
      'Gently tuck your tailbone under and slightly round your lower back, like a gentle cat stretch.',
      'Hold for a few seconds, then relax. Repeat 5–10 times, if comfortable.',
    ],
    help: 'May help with comfort and posture support during pregnancy.',
    avoid: [
      'You feel pain or discomfort while doing the exercise.',
      'You feel dizzy or lightheaded.',
      'Your clinician has advised against this exercise.',
    ],
    asset: _kTipPelvic,
  ),
  _TipItem(
    id: 'openknee',
    title: 'Open-Knee Chest',
    summary:
        'A gentle resting position that gives more space and may help you feel more comfortable.',
    steps: [
      'Kneel on a comfortable surface with your knees apart.',
      'Rest your chest down and keep your bottom higher than your chest.',
      'Stay only as long as you feel comfortable, then come up slowly.',
    ],
    help: 'May help with comfort and a sense of space in the belly.',
    avoid: [
      'You feel pain, dizziness, or shortness of breath.',
      'You have been advised not to kneel or lower your chest.',
      'Your clinician has advised against this position.',
    ],
    asset: _kTipOpenKnee,
  ),
  _TipItem(
    id: 'ball',
    title: 'Use a Birth Ball',
    summary:
        'Gentle bouncing and circles may help you stay comfortable and supported.',
    steps: [
      'Sit tall on a birth ball with both feet on the floor.',
      'Make small, gentle circles or rocks. Keep a wall or partner nearby.',
      'Stop if you feel unsteady, and rest whenever you need to.',
    ],
    help: 'May help with comfort, posture, and gentle movement.',
    avoid: [
      'You feel pain, dizziness, or reduced balance.',
      'Your baby’s movements have changed or decreased.',
      'Your clinician has advised against using a birth ball.',
    ],
    asset: _kTipBall,
  ),
];

List<String> _stringIds(dynamic raw) {
  if (raw is! List) return <String>[];
  return [
    for (final id in raw)
      if (id != null && id.toString().trim().isNotEmpty) id.toString(),
  ];
}

String _answerText(dynamic answers, int index, List<String> options) {
  if (answers is! List || index < 0 || index >= answers.length) return '—';
  final raw = answers[index];
  final value = raw is num ? raw.toInt() : int.tryParse('$raw');
  if (value == null || value < 0 || value >= options.length) return '—';
  return options[value];
}

class _PositionGuideScreen extends StatelessWidget {
  const _PositionGuideScreen({required this.journeyId});

  final String journeyId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const _Header(title: 'Position Guide'),
            const SizedBox(height: 8),
            for (final item in _guideItems) ...[
              _GuideCard(
                asset: item.asset,
                title: item.title,
                subtitle: item.summary,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        _GuideDetailScreen(journeyId: journeyId, item: item),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuideDetailScreen extends StatefulWidget {
  const _GuideDetailScreen({required this.journeyId, required this.item});

  final String journeyId;
  final _GuideItem item;

  @override
  State<_GuideDetailScreen> createState() => _GuideDetailScreenState();
}

class _GuideDetailScreenState extends State<_GuideDetailScreen> {
  bool _saved = false;
  bool _saving = false;
  List<String> _savedGuides = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getBabyPositionAssessments(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      final saved = _stringIds(data['savedGuides']);
      setState(() {
        _savedGuides = saved;
        _saved = saved.contains(widget.item.keyName);
      });
    } catch (_) {}
  }

  Future<void> _toggleSave() async {
    if (_saving) return;
    setState(() => _saving = true);
    final next = [..._savedGuides];
    if (_saved) {
      next.remove(widget.item.keyName);
    } else if (!next.contains(widget.item.keyName)) {
      next.add(widget.item.keyName);
    }
    try {
      await UserRepository.instance.saveBabyPositionLibrary(
        journeyId: widget.journeyId,
        savedGuides: next,
      );
      if (!mounted) return;
      setState(() {
        _savedGuides = next;
        _saved = !_saved;
        _saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this guide.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: _Header(title: 'Position Guide'),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 26,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                                color: _kText,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE7F6EC),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.check_circle,
                                    size: 16,
                                    color: Color(0xFF3E9B62),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      item.badge,
                                      style: const TextStyle(
                                        color: Color(0xFF2F7A4E),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Image.asset(item.asset, width: 118, height: 118),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _InfoCard(
                    icon: _kInfo,
                    title: 'What it means',
                    child: Text(
                      item.meaning,
                      style: const TextStyle(color: _kText, height: 1.35),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _InfoCard(
                    icon: _kCalendar,
                    title: 'When it is often seen',
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        item.whenSeen,
                        style: const TextStyle(color: _kText),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _InfoCard(
                    icon: _kFeet,
                    title: 'What you may notice',
                    child: Column(
                      children: [
                        for (final notice in item.notices)
                          _BulletLine(text: notice),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _InfoCard(
                    icon: _kClipboard,
                    title: 'Questions for your checkup',
                    child: Column(
                      children: [
                        for (final question in item.questions)
                          _BulletLine(text: question, color: AppColors.magenta),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: _PrimaryButton(
                label: _saved ? 'Saved' : 'Save guide',
                onTap: _saving ? null : _toggleSave,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipsScreen extends StatefulWidget {
  const _TipsScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<_TipsScreen> {
  bool _tipsSaved = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getBabyPositionAssessments(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      setState(() => _tipsSaved = data['tipsSaved'] == true);
    } catch (_) {}
  }

  Future<void> _toggleSave() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await UserRepository.instance.saveBabyPositionLibrary(
        journeyId: widget.journeyId,
        tipsSaved: !_tipsSaved,
      );
      if (!mounted) return;
      setState(() {
        _tipsSaved = !_tipsSaved;
        _saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not save this tip.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: _Header(title: 'Helpful Tips'),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Gentle ways to stay aware of your baby’s position',
                          style: TextStyle(
                            color: AppColors.magenta,
                            fontSize: 22,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Image.asset(_kTipsHero, height: 108, fit: BoxFit.contain),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final tip in _helpTips) ...[
                    _HelpTipCard(
                      tip: tip,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => _HelpTipDetailScreen(tip: tip),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4E8),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Image.asset(_kWarning, width: 22, height: 22),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Reduced or changed fetal movements should be checked promptly.',
                            style: TextStyle(
                              color: Color(0xFFB42318),
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Exercises',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final item in _tipItems) ...[
                    _TipCard(
                      item: item,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => _TipDetailScreen(
                            journeyId: widget.journeyId,
                            item: item,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: _OutlineButton(
                label: _tipsSaved ? 'Saved' : 'Save tip',
                onTap: _saving ? null : _toggleSave,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpTipDetailScreen extends StatelessWidget {
  const _HelpTipDetailScreen({required this.tip});

  final _HelpTip tip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const _Header(title: 'Helpful Tips'),
            const SizedBox(height: 12),
            Image.asset(tip.asset, width: 42, height: 42),
            const SizedBox(height: 12),
            Text(
              tip.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _kText,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              tip.summary,
              style: const TextStyle(color: _kText, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipDetailScreen extends StatefulWidget {
  const _TipDetailScreen({required this.journeyId, required this.item});

  final String journeyId;
  final _TipItem item;

  @override
  State<_TipDetailScreen> createState() => _TipDetailScreenState();
}

class _TipDetailScreenState extends State<_TipDetailScreen> {
  bool _saved = false;
  bool _saving = false;
  List<String> _savedExercises = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getBabyPositionAssessments(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      final saved = _stringIds(data['savedExercises']);
      setState(() {
        _savedExercises = saved;
        _saved = saved.contains(widget.item.id);
      });
    } catch (_) {}
  }

  Future<void> _toggleSave() async {
    if (_saving) return;
    setState(() => _saving = true);
    final next = [..._savedExercises];
    if (_saved) {
      next.remove(widget.item.id);
    } else if (!next.contains(widget.item.id)) {
      next.add(widget.item.id);
    }
    try {
      await UserRepository.instance.saveBabyPositionLibrary(
        journeyId: widget.journeyId,
        savedExercises: next,
      );
      if (!mounted) return;
      setState(() {
        _savedExercises = next;
        _saved = !_saved;
        _saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this exercise.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: _Header(title: 'Exercise Details'),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: _kText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.summary,
                              style: const TextStyle(
                                color: _kMuted,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Image.asset(item.asset, width: 120, height: 96),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _InfoCard(
                    icon: _kClipboard,
                    title: 'How to do it',
                    child: Column(
                      children: [
                        for (var i = 0; i < item.steps.length; i++)
                          _NumberedLine(number: i + 1, text: item.steps[i]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _InfoCard(
                    icon: _kHeart,
                    title: 'What it may help with',
                    child: Text(
                      item.help,
                      style: const TextStyle(color: _kText, height: 1.35),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _InfoCard(
                    icon: _kWarning,
                    title: 'Avoid if',
                    child: Column(
                      children: [
                        for (final line in item.avoid) _BulletLine(text: line),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _InfoCard(
                    icon: _kInfo,
                    title: 'Important note',
                    child: const Text(
                      'Exercises cannot confirm or reliably change your baby’s position. They are general comfort and posture exercises and should be done only if you feel comfortable and in line with your clinician’s advice.',
                      style: TextStyle(color: _kText, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                children: [
                  _PrimaryButton(
                    label: _saved ? 'Saved' : 'Save exercise',
                    onTap: _saving ? null : _toggleSave,
                  ),
                  const SizedBox(height: 10),
                  _OutlineButton(
                    label: 'View more exercises',
                    onTap: () => Navigator.of(context).pop(),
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final String icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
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
              Image.asset(icon, width: 22, height: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.magenta,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.text, this.color = _kText});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color, height: 1.35)),
          ),
        ],
      ),
    );
  }
}

class _NumberedLine extends StatelessWidget {
  const _NumberedLine({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFFFE4EE),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: AppColors.magenta,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: _kText, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpTipCard extends StatelessWidget {
  const _HelpTipCard({required this.tip, required this.onTap});

  final _HelpTip tip;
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
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(tip.asset, width: 28, height: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tip.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tip.summary,
                      style: const TextStyle(color: _kMuted, height: 1.3),
                    ),
                  ],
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

class _PositionHistoryScreen extends StatefulWidget {
  const _PositionHistoryScreen({required this.journeyId});

  final String journeyId;

  @override
  State<_PositionHistoryScreen> createState() => _PositionHistoryScreenState();
}

class _PositionHistoryScreenState extends State<_PositionHistoryScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getBabyPositionAssessments(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      setState(() {
        _items = [
          for (final item in ((data['assessments'] as List?) ?? const []))
            if (item is Map) Map<String, dynamic>.from(item),
        ];
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _open(
    Map<String, dynamic> item,
    bool latestHeadDown,
    bool canEdit,
  ) async {
    final action = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => _HistoryDetailScreen(
          journeyId: widget.journeyId,
          item: item,
          latestHeadDown: latestHeadDown,
          canEdit: canEdit,
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'edit') {
      Navigator.of(context).pop('edit');
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: _Header(title: 'Position History'),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.magenta,
                      ),
                    )
                  : _items.isEmpty
                  ? const Center(
                      child: Text(
                        'No baby position checks saved yet.',
                        style: TextStyle(color: _kMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final key = item['positionKey']?.toString();
                        final ms =
                            (item['updatedAtMs'] as num?)?.toInt() ??
                            (item['createdAtMs'] as num?)?.toInt() ??
                            0;
                        final date = DateTime.fromMillisecondsSinceEpoch(ms);
                        final latestHeadDown = index == 0 && key == 'cephalic';
                        return _GuideCard(
                          asset: _guideAsset(key),
                          title: _guideTitle(key),
                          subtitle:
                              'Week ${item['weeksPregnant'] ?? '—'} · ${_longDate(date)}',
                          trailingCheck: latestHeadDown,
                          onTap: () => _open(item, latestHeadDown, index == 0),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryDetailScreen extends StatelessWidget {
  const _HistoryDetailScreen({
    required this.journeyId,
    required this.item,
    required this.latestHeadDown,
    required this.canEdit,
  });

  final String journeyId;
  final Map<String, dynamic> item;
  final bool latestHeadDown;
  final bool canEdit;

  Future<void> _delete(BuildContext context) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      await UserRepository.instance.deleteBabyPositionAssessment(
        journeyId: journeyId,
        assessmentId: id,
      );
      if (context.mounted) Navigator.pop(context);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete this check.')),
      );
    }
  }

  Future<void> _openMenu(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canEdit)
                ListTile(
                  leading: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.magenta,
                  ),
                  title: const Text('Edit Record'),
                  onTap: () => Navigator.pop(context, 'edit'),
                ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.magenta,
                ),
                title: const Text('Delete'),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
            ],
          ),
        );
      },
    );
    if (!context.mounted) return;
    if (action == 'edit') {
      Navigator.pop(context, 'edit');
    } else if (action == 'delete') {
      await _delete(context);
    }
  }

  String _summary(String? key) {
    return switch (key) {
      'cephalic' =>
        'Your baby’s head is down towards your pelvis, which is the most common and ideal position for birth.',
      'breech' =>
        'Your baby’s bottom or feet are down instead of the head. This can still change and should be checked by your care team.',
      'transverse' =>
        'Your baby is lying sideways across your belly. This often changes and needs a clinical check.',
      'oblique' =>
        'Your baby is at an angle between head down and sideways. This can change as pregnancy continues.',
      _ =>
        'This saved check is only a clue. Only a clinician or ultrasound can confirm position.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final key = item['positionKey']?.toString();
    final ms =
        (item['updatedAtMs'] as num?)?.toInt() ??
        (item['createdAtMs'] as num?)?.toInt() ??
        0;
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    final note = item['note']?.toString() ?? '';
    final answers = item['answers'];
    final observations = [
      (_kBelly, 'Belly shape', _answerText(answers, 1, _bellyShapes)),
      (_kFeet, 'Most movement', _answerText(answers, 2, _areas)),
      (_kBolt, 'Strongest kicks', _answerText(answers, 3, _areas)),
      (_kRing, 'Most pressure', _answerText(answers, 6, _pressureAreas)),
      (_kPregnant, 'Firm area felt', _answerText(answers, 4, _firmAreas)),
      (_kHeart, 'Hiccups', _answerText(answers, 5, _areas)),
    ];
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: _kText,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Position Details',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _openMenu(context),
                    icon: const Icon(Icons.more_horiz_rounded, color: _kText),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE8F0),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Image.asset(_guideAsset(key), width: 108, height: 108),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _guideTitle(key),
                                      style: const TextStyle(
                                        fontSize: 22,
                                        height: 1.1,
                                        fontWeight: FontWeight.w800,
                                        color: _kText,
                                      ),
                                    ),
                                  ),
                                  if (key == 'cephalic' || latestHeadDown)
                                    const Icon(
                                      Icons.check_circle,
                                      color: Color(0xFF3E9B62),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _summary(key),
                                style: const TextStyle(
                                  color: _kText,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Row(
                      children: [
                        _DetailStat(
                          asset: _kCalendar,
                          label: 'Date',
                          value: _longDate(date),
                        ),
                        _DetailStat(
                          asset: _kPregnant,
                          label: 'Pregnancy Week',
                          value: '${item['weeksPregnant'] ?? '—'} Weeks',
                        ),
                        const _DetailStat(
                          asset: _kClipboard,
                          label: 'Source',
                          value: 'Self check',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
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
                            Image.asset(_kClipboard, width: 20, height: 20),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Your Observations (from Self Check)',
                                style: TextStyle(
                                  color: AppColors.magenta,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < observations.length; i += 2)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _ObservationCell(
                                    asset: observations[i].$1,
                                    label: observations[i].$2,
                                    value: observations[i].$3,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _ObservationCell(
                                    asset: observations[i + 1].$1,
                                    label: observations[i + 1].$2,
                                    value: observations[i + 1].$3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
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
                              Image.asset(_kHeart, width: 20, height: 20),
                              const SizedBox(width: 8),
                              const Text(
                                'Your Note',
                                style: TextStyle(
                                  color: AppColors.magenta,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            note,
                            style: const TextStyle(color: _kText, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'This saved check is only a clue. Only a clinician or ultrasound can confirm position.',
                    style: TextStyle(color: _kMuted, height: 1.35),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  if (canEdit) ...[
                    Expanded(
                      child: _OutlineButton(
                        label: 'Edit Record',
                        icon: Icons.edit_outlined,
                        onTap: () => Navigator.pop(context, 'edit'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: _OutlineButton(
                      label: 'Delete',
                      icon: Icons.delete_outline,
                      onTap: () => _delete(context),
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

class _DetailStat extends StatelessWidget {
  const _DetailStat({
    required this.asset,
    required this.label,
    required this.value,
  });

  final String asset;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Image.asset(asset, width: 22, height: 22),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: _kMuted, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _kText,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ObservationCell extends StatelessWidget {
  const _ObservationCell({
    required this.asset,
    required this.label,
    required this.value,
  });

  final String asset;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset(asset, width: 18, height: 18),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: _kMuted, fontSize: 12)),
              Text(
                value,
                style: const TextStyle(
                  color: _kText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.asset,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailingCheck = false,
  });

  final String asset;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool trailingCheck;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(asset, width: 68, height: 68),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: _kMuted,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingCheck)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.check_circle,
                    color: Color(0xFF3E9B62),
                    size: 20,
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

class _TipCard extends StatelessWidget {
  const _TipCard({required this.item, required this.onTap});

  final _TipItem item;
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
          padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                height: 74,
                child: Image.asset(item.asset, fit: BoxFit.contain),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.summary,
                      style: const TextStyle(
                        color: _kMuted,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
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

class _CheckFlow extends StatelessWidget {
  const _CheckFlow({
    required this.step,
    required this.answers,
    required this.note,
    required this.canContinue,
    required this.onSelect,
    required this.onNoteChanged,
    required this.onBack,
    required this.onNext,
    this.onSkip,
  });

  final int step;
  final List<int?> answers;
  final TextEditingController note;
  final bool canContinue;
  final void Function(int index, int value) onSelect;
  final VoidCallback onNoteChanged;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
          child: _Header(
            title: 'Baby Position Check',
            trailing: 'Step ${step + 1} of 7',
            onBack: onBack,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (step + 1) / 7,
              minHeight: 6,
              backgroundColor: const Color(0xFFF8D5E2),
              color: AppColors.magenta,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              if (step == 0) ..._stepOne(),
              if (step == 1)
                ..._mapStep(
                  title: "Where do you feel most of your baby's movements?",
                  subtitle:
                      'Select the area where you usually feel movement the most.',
                  options: _areas,
                  selected: answers[2],
                  onSelect: (value) => onSelect(2, value),
                ),
              if (step == 2)
                ..._mapStep(
                  title: 'Where do you feel the strongest kicks?',
                  subtitle:
                      'Choose the area where you usually feel the strongest or most noticeable kicks.',
                  options: _areas,
                  selected: answers[3],
                  onSelect: (value) => onSelect(3, value),
                ),
              if (step == 3)
                ..._mapStep(
                  title: 'Where do you feel a firm, rounded area?',
                  subtitle:
                      'Some people notice a firmer, rounded area on their belly, which might be their baby’s head or bottom.',
                  options: _firmAreas,
                  selected: answers[4],
                  onSelect: (value) => onSelect(4, value),
                ),
              if (step == 4) ..._stepFive(),
              if (step == 5) ..._stepSix(),
            ],
          ),
        ),
        _BottomBar(
          child: Row(
            children: [
              Expanded(
                child: _OutlineButton(
                  label: step == 0 && onSkip != null ? 'Skip' : 'Back',
                  icon: step == 0 && onSkip != null
                      ? null
                      : Icons.arrow_back_rounded,
                  onTap: step == 0 && onSkip != null ? onSkip : onBack,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PrimaryButton(
                  label: 'Next',
                  icon: Icons.arrow_forward_rounded,
                  onTap: canContinue ? onNext : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _stepOne() {
    return [
      const Text(
        'About your pregnancy',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: _kText,
        ),
      ),
      const SizedBox(height: 14),
      _QuestionCard(
        asset: _kPregnant,
        title: 'Is this your first pregnancy?',
        child: Row(
          children: [
            for (var i = 0; i < _firstPregnancy.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _ChoiceChip(
                  label: _firstPregnancy[i],
                  selected: answers[0] == i,
                  onTap: () => onSelect(0, i),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      _QuestionCard(
        asset: _kBelly,
        title: 'How would you describe your belly?',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _bellyShapes.length; i++)
              _ChoiceChip(
                label: _bellyShapes[i],
                selected: answers[1] == i,
                check: answers[1] == i,
                onTap: () => onSelect(1, i),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _mapStep({
    required String title,
    required String subtitle,
    required List<String> options,
    required int? selected,
    required ValueChanged<int> onSelect,
  }) {
    return [
      Text(
        title,
        style: const TextStyle(
          fontSize: 24,
          height: 1.15,
          fontWeight: FontWeight.w800,
          color: _kText,
        ),
      ),
      const SizedBox(height: 6),
      Text(subtitle, style: const TextStyle(color: _kMuted, height: 1.35)),
      const SizedBox(height: 14),
      Center(
        child: SizedBox(
          width: 168,
          child: _BellyMap(highlight: _highlightFor(options, selected)),
        ),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < options.length; i++) ...[
        _RadioRow(
          label: options[i],
          selected: selected == i,
          wide: true,
          onTap: () => onSelect(i),
        ),
        const SizedBox(height: 8),
      ],
    ];
  }

  List<Widget> _stepFive() {
    return [
      const Text(
        'Hiccups and pressure',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: _kText,
        ),
      ),
      const SizedBox(height: 14),
      _QuestionCard(
        asset: _kFeet,
        title: 'Where do you feel regular hiccups?',
        child: _ChipWrap(
          options: _areas,
          selected: answers[5],
          onSelect: (value) => onSelect(5, value),
        ),
      ),
      const SizedBox(height: 12),
      _QuestionCard(
        asset: _kBolt,
        title: 'Where do you feel the most pressure?',
        child: _ChipWrap(
          options: _pressureAreas,
          selected: answers[6],
          onSelect: (value) => onSelect(6, value),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: note,
        onChanged: (_) => onNoteChanged(),
        maxLines: 2,
        decoration: InputDecoration(
          hintText:
              'Add a note (optional)\ne.g. Pressure feels stronger in the evenings.',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _kBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _kBorder),
          ),
        ),
      ),
    ];
  }

  List<Widget> _stepSix() {
    final reduced = answers[7] == 1 || answers[7] == 2;
    return [
      const Text(
        "Any change in your baby's movements?",
        style: TextStyle(
          fontSize: 24,
          height: 1.15,
          fontWeight: FontWeight.w800,
          color: _kText,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Compared to your usual pattern, have you noticed any change recently?',
        style: TextStyle(color: _kMuted, height: 1.35),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < _movementChanges.length; i++) ...[
        _RadioRow(
          label: _movementChanges[i],
          selected: answers[7] == i,
          wide: true,
          onTap: () => onSelect(7, i),
        ),
        const SizedBox(height: 8),
      ],
      if (reduced) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFE8F0),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(_kWarning, width: 22, height: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'If movements are reduced or changed, contact your maternity care team now — do not wait.',
                  style: TextStyle(color: _kText, height: 1.35),
                ),
              ),
            ],
          ),
        ),
      ],
    ];
  }
}

Set<String> _highlightFor(List<String> options, int? selected) {
  if (selected == null || selected < 0 || selected >= options.length) {
    return {};
  }
  return switch (options[selected]) {
    'Upper belly' => {'ul', 'ur'},
    'Lower belly' => {'ll', 'lr'},
    'Left side' => {'ul', 'll'},
    'Right side' => {'ur', 'lr'},
    'All over' || 'Middle' => {'ul', 'ur', 'll', 'lr'},
    _ => <String>{},
  };
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.answers,
    required this.note,
    required this.result,
    required this.saving,
    required this.saved,
    required this.editing,
    required this.onBack,
    required this.onSave,
    required this.onDiscuss,
  });

  final List<int?> answers;
  final String note;
  final _PositionResult result;
  final bool saving;
  final bool saved;
  final bool editing;
  final VoidCallback onBack;
  final VoidCallback onSave;
  final VoidCallback onDiscuss;

  String _value(List<String> options, int? index) {
    if (index == null || index < 0 || index >= options.length) return '—';
    return options[index];
  }

  @override
  Widget build(BuildContext context) {
    final rows = [
      (_kCalendar, 'First pregnancy?', _value(_firstPregnancy, answers[0])),
      (_kPregnant, 'Belly shape', _value(_bellyShapes, answers[1])),
      (_kFeet, 'Most movement', _value(_areas, answers[2])),
      (_kHeart, 'Strongest kicks', _value(_areas, answers[3])),
      (_kRing, 'Firm area felt', _value(_firmAreas, answers[4])),
      (_kFeet, 'Hiccups', _value(_areas, answers[5])),
      (_kBolt, 'Most pressure', _value(_pressureAreas, answers[6])),
      (_kChart, 'Movement change', _value(_movementChanges, answers[7])),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
          child: _Header(title: 'Baby Position Check', onBack: onBack),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              Image.asset(_kClipboard, width: 52, height: 52),
              const SizedBox(height: 8),
              const Text(
                'Your Observation Summary',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Here's what you've recorded. You can save it and discuss it at your next checkup.",
                textAlign: TextAlign.center,
                style: TextStyle(color: _kMuted, height: 1.35),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _kBorder),
                ),
                child: Column(
                  children: [
                    for (final row in rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Image.asset(row.$1, width: 20, height: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                row.$2,
                                style: const TextStyle(color: _kMuted),
                              ),
                            ),
                            Flexible(
                              child: Text(
                                row.$3,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  color: AppColors.magenta,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (note.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.notes_rounded,
                              size: 18,
                              color: AppColors.magenta,
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Note',
                              style: TextStyle(color: _kMuted),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                note,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  color: AppColors.magenta,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE8F0),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(_kInfo, width: 20, height: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${result.label}. This does not determine your baby’s position. Only a clinician or ultrasound can confirm it.',
                        style: const TextStyle(color: _kText, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _BottomBar(
          child: Column(
            children: [
              _PrimaryButton(
                label: saved
                    ? 'Saved'
                    : (saving
                          ? 'Saving...'
                          : (editing ? 'Update Position' : 'Save Position')),
                icon: Icons.check_rounded,
                onTap: saved || saving ? null : onSave,
              ),
              const SizedBox(height: 10),
              _OutlineButton(
                label: 'Discuss at Checkup',
                icon: Icons.calendar_month_outlined,
                onTap: onDiscuss,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, this.trailing, this.onBack});

  final String title;
  final String? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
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
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(color: _kMuted, fontWeight: FontWeight.w600),
          )
        else
          const SizedBox(width: 48),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.asset,
    required this.title,
    required this.child,
  });

  final String asset;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
              Image.asset(asset, width: 24, height: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.check = false,
  });

  final String label;
  final bool selected;
  final bool check;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.magenta : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: selected ? AppColors.magenta : _kBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : _kText,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (check) ...[
              const SizedBox(width: 4),
              const Icon(Icons.check_rounded, size: 16, color: Colors.white),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<String> options;
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < options.length; i++)
          _ChoiceChip(
            label: options[i],
            selected: selected == i,
            check: selected == i,
            onTap: () => onSelect(i),
          ),
      ],
    );
  }
}

class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.wide = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: wide ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFE8F0) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.magenta : _kBorder),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 18,
              color: selected ? AppColors.magenta : _kMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: _kText,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BellyMap extends StatelessWidget {
  const _BellyMap({required this.highlight});

  final Set<String> highlight;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.82,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          Widget spot(String key, double left, double top) {
            if (!highlight.contains(key)) return const SizedBox.shrink();
            return Positioned(
              left: w * left,
              top: h * top,
              width: w * 0.28,
              height: h * 0.2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.magenta.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            );
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(_kBellyMap, fit: BoxFit.contain),
              spot('ul', 0.2, 0.34),
              spot('ur', 0.52, 0.34),
              spot('ll', 0.2, 0.56),
              spot('lr', 0.52, 0.56),
            ],
          );
        },
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: _kBg,
        border: Border(top: BorderSide(color: _kBorder)),
      ),
      child: child,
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
      height: 50,
      width: double.infinity,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.magenta,
          disabledBackgroundColor: AppColors.magenta.withValues(alpha: 0.4),
          foregroundColor: Colors.white,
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
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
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
      height: 50,
      width: double.infinity,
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
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
