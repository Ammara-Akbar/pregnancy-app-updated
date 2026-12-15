import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';
import 'pregnant_tool_log_history_screen.dart';

abstract final class _PosPeach {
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
}

enum _TorsoHighlight { lower, upper, left, right, all, none, round, oval }

class _AssessmentQuestion {
  const _AssessmentQuestion(this.prompt, this.options, this.highlights);

  final String prompt;
  final List<String> options;
  final List<_TorsoHighlight> highlights;
}

class _PositionResult {
  const _PositionResult({
    required this.key,
    required this.label,
    required this.confidence,
    required this.headDown,
    required this.breech,
    required this.transverse,
    required this.summary,
    required this.tips,
    required this.whenToCall,
  });

  final String key;
  final String label;
  final int confidence;
  final int headDown;
  final int breech;
  final int transverse;
  final String summary;
  final List<String> tips;
  final String whenToCall;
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
  static const _questions = [
    _AssessmentQuestion(
      'Is this your first pregnancy?',
      ['Yes', 'No', 'Not sure'],
      [_TorsoHighlight.none, _TorsoHighlight.none, _TorsoHighlight.none],
    ),
    _AssessmentQuestion(
      'How would you describe your belly?',
      ['Round', 'Oval / longer', 'Wide across sides', 'Not sure'],
      [
        _TorsoHighlight.round,
        _TorsoHighlight.oval,
        _TorsoHighlight.all,
        _TorsoHighlight.none,
      ],
    ),
    _AssessmentQuestion(
      "Where do you feel most of your baby's movements?",
      ['Lower abdomen', 'Upper abdomen', 'Left side', 'Right side', 'All over'],
      [
        _TorsoHighlight.lower,
        _TorsoHighlight.upper,
        _TorsoHighlight.left,
        _TorsoHighlight.right,
        _TorsoHighlight.all,
      ],
    ),
    _AssessmentQuestion(
      'Where do you feel the strongest kicks?',
      [
        'High near the ribs',
        'Low in the pelvis',
        'Mostly on the left',
        'Mostly on the right',
        'All over',
      ],
      [
        _TorsoHighlight.upper,
        _TorsoHighlight.lower,
        _TorsoHighlight.left,
        _TorsoHighlight.right,
        _TorsoHighlight.all,
      ],
    ),
    _AssessmentQuestion(
      'Where do you feel a firm, rounded area (possible head or bottom)?',
      ['Upper abdomen', 'Lower abdomen', 'Left side', 'Right side', 'Not sure'],
      [
        _TorsoHighlight.upper,
        _TorsoHighlight.lower,
        _TorsoHighlight.left,
        _TorsoHighlight.right,
        _TorsoHighlight.none,
      ],
    ),
    _AssessmentQuestion(
      'Where do you feel regular hiccups?',
      [
        'Low in the abdomen',
        'High in the abdomen',
        'Left side',
        'Right side',
        'I have not noticed',
      ],
      [
        _TorsoHighlight.lower,
        _TorsoHighlight.upper,
        _TorsoHighlight.left,
        _TorsoHighlight.right,
        _TorsoHighlight.none,
      ],
    ),
    _AssessmentQuestion(
      'Where do you feel the most pressure?',
      [
        'Deep in the pelvis',
        'Under the ribs',
        'Across the abdomen',
        'Mostly on one side',
        'No strong pressure',
      ],
      [
        _TorsoHighlight.lower,
        _TorsoHighlight.upper,
        _TorsoHighlight.all,
        _TorsoHighlight.right,
        _TorsoHighlight.none,
      ],
    ),
    _AssessmentQuestion(
      'In the last week, has baby’s movement pattern felt consistent?',
      ['Yes, mostly consistent', 'It changes day to day', 'Not sure yet'],
      [_TorsoHighlight.none, _TorsoHighlight.none, _TorsoHighlight.none],
    ),
  ];

  bool _loading = true;
  bool _saving = false;
  final List<int?> _answers = List<int?>.filled(_questions.length, null);
  int _questionIndex = 0;
  bool _showResult = false;
  List<Map<String, dynamic>> _history = [];
  _PositionResult? _savedResult;

  int get _weeks => UserPreferences.instance.currentPregnancyWeek;

  bool get _hasDates => UserPreferences.instance.hasPregnancyDates;

  double get _progress => (_questionIndex + 1) / _questions.length;

  String get _weekBanner {
    if (_weeks < 28) {
      return 'Before ~28 weeks, baby still has lots of room — position often changes. Use this as practice awareness.';
    }
    if (_weeks < 32) {
      return 'Around weeks 28–32, noticing patterns gets more useful. Position can still change.';
    }
    return 'From ~32 weeks, many babies settle head-down. This check is still only a hint — confirm with your clinician.';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(widget.journeyId);
    _load();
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
        final qi = (draft['questionIndex'] as num?)?.toInt() ?? 0;
        _questionIndex = qi.clamp(0, _questions.length - 1);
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
        questionIndex: _questionIndex,
      );
    } catch (_) {}
  }

  void _selectAnswer(int optionIndex) {
    setState(() => _answers[_questionIndex] = optionIndex);
    _persistDraft();
  }

  void _next() {
    if (_answers[_questionIndex] == null) return;
    if (_questionIndex < _questions.length - 1) {
      setState(() => _questionIndex++);
      _persistDraft();
    } else {
      _finishAndSave();
    }
  }

  void _previous() {
    if (_showResult) {
      setState(() {
        _showResult = false;
        _savedResult = null;
      });
      return;
    }
    if (_questionIndex > 0) {
      setState(() => _questionIndex--);
      _persistDraft();
    }
  }

  void _jumpToQuestion(int index) {
    setState(() {
      _showResult = false;
      _savedResult = null;
      _questionIndex = index;
    });
    _persistDraft();
  }

  _PositionResult _computeResult() {
    final movements = _answers[2];
    final kicks = _answers[3];
    final firm = _answers[4];
    final hiccups = _answers[5];
    final pressure = _answers[6];

    final headDown = (kicks == 0 ? 1 : 0) +
        (movements == 1 ? 1 : 0) +
        (firm == 1 ? 1 : 0) +
        (pressure == 0 ? 1 : 0) +
        (hiccups == 0 ? 1 : 0);
    final breech = (kicks == 1 ? 1 : 0) +
        (movements == 0 ? 1 : 0) +
        (firm == 0 ? 1 : 0) +
        (pressure == 1 ? 1 : 0) +
        (hiccups == 1 ? 1 : 0);
    final transverse =
        (movements == 2 || movements == 3 ? 1 : 0) +
        (pressure == 3 ? 1 : 0) +
        (firm == 2 || firm == 3 ? 1 : 0);

    if (headDown >= 2 && headDown >= breech && headDown >= transverse) {
      final confidence = (40 + headDown * 12).clamp(40, 88);
      return _PositionResult(
        key: 'cephalic',
        label: 'Baby may be head-down (cephalic)',
        confidence: confidence,
        headDown: headDown,
        breech: breech,
        transverse: transverse,
        summary:
            'Several of your answers line up with a head-down pattern — common '
            'later in pregnancy. Sensation alone cannot confirm this.',
        tips: const [
          'Many people feel stronger kicks up near the ribs when baby is head-down.',
          'Pelvic pressure or needing the toilet more can also show up.',
          'Keep daily kick awareness — pattern still matters most.',
          'Ask your clinician to check position at your next visit.',
        ],
        whenToCall:
            'Call same day for fewer movements than usual, leaking fluid, '
            'regular strong contractions, or severe pain.',
      );
    }

    if (breech >= 2 && breech > headDown && breech >= transverse) {
      final confidence = (40 + breech * 12).clamp(40, 85);
      return _PositionResult(
        key: 'breech',
        label: 'Baby may be in a breech position',
        confidence: confidence,
        headDown: headDown,
        breech: breech,
        transverse: transverse,
        summary:
            'Your answers hint that the head may be higher and kicks lower. '
            'Breech is more common earlier and can still change before birth.',
        tips: const [
          'Don’t try DIY turning techniques without clinical advice.',
          'Ask your care team about position checks after ~36 weeks.',
          'They may discuss options like ECV or birth planning if breech persists.',
          'Retake this check weekly if it helps you notice changes.',
        ],
        whenToCall:
            'Seek care for reduced movements, bleeding, fluid leak, or pain. '
            'Position concerns belong in a clinic visit — not emergency DIY fixes.',
      );
    }

    if (transverse >= 2 && transverse >= headDown && transverse >= breech) {
      final confidence = (38 + transverse * 14).clamp(38, 80);
      return _PositionResult(
        key: 'transverse',
        label: 'Baby may be lying sideways',
        confidence: confidence,
        headDown: headDown,
        breech: breech,
        transverse: transverse,
        summary:
            'Sideways (transverse) hints can show as width across the belly or '
            'one-sided pressure. This often changes and needs clinical confirmation.',
        tips: const [
          'Avoid interpreting this as a final birth position.',
          'Mention it at your next antenatal appointment.',
          'Continue noticing kick patterns day to day.',
          'If you feel sudden sharp pain or reduced movements, contact care.',
        ],
        whenToCall:
            'Contact your clinician for reduced movements, bleeding, or severe pain.',
      );
    }

    return _PositionResult(
      key: 'unclear',
      label: 'Baby’s position is not clear yet',
      confidence: 30,
      headDown: headDown,
      breech: breech,
      transverse: transverse,
      summary:
          'Your answers don’t strongly point one way — common when baby is active, '
          'or when sensations are hard to map. That’s okay.',
      tips: const [
        'Try again after a quiet rest on your left side.',
        'Note kick location for a couple of days.',
        'Ask your clinician to check at a routine visit.',
        'Before ~32 weeks, unclear results are especially common.',
      ],
      whenToCall:
          'Always call for reduced movements vs your usual pattern — don’t wait for a “clear” position result.',
    );
  }

  Future<void> _finishAndSave() async {
    final result = _computeResult();
    setState(() {
      _savedResult = result;
      _showResult = true;
      _saving = true;
    });

    final assessment = <String, dynamic>{
      'id': 'pos_${DateTime.now().millisecondsSinceEpoch}',
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      'weeksPregnant': _weeks,
      'answers': List<int?>.from(_answers),
      'positionKey': result.key,
      'positionLabel': result.label,
      'confidence': result.confidence,
      'headDownSignals': result.headDown,
      'breechSignals': result.breech,
      'transverseSignals': result.transverse,
    };

    try {
      await UserRepository.instance.addBabyPositionAssessment(
        journeyId: widget.journeyId,
        assessment: assessment,
      );
      if (!mounted) return;
      setState(() {
        _history = [assessment, ..._history];
        _saving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  Future<void> _deleteHistoryEntry(Map<String, dynamic> entry) async {
    final id = entry['id']?.toString() ?? '';
    if (id.isEmpty) return;

    final label = entry['positionLabel']?.toString() ?? 'this check';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _PosPeach.white,
        title: const Text(
          'Delete check?',
          style: TextStyle(color: _PosPeach.ink),
        ),
        content: Text(
          'Remove “$label” from your recent baby position logs.',
          style: const TextStyle(color: _PosPeach.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: _PosPeach.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await UserRepository.instance.deleteBabyPositionAssessment(
        journeyId: widget.journeyId,
        assessmentId: id,
      );
      if (!mounted) return;
      setState(() {
        _history = [
          for (final h in _history)
            if ((h['id']?.toString() ?? '') != id) h,
        ];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Check deleted'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  Future<void> _retake() async {
    setState(() {
      _answers.fillRange(0, _answers.length, null);
      _questionIndex = 0;
      _showResult = false;
      _savedResult = null;
    });
    try {
      await UserRepository.instance.clearBabyPositionDraft(
        journeyId: widget.journeyId,
      );
    } catch (_) {}
  }

  void _showInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _PosPeach.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'About this assessment',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: _PosPeach.ink,
          ),
        ),
        content: const Text(
          'These questions give a general idea only. Baby position can change '
          'often and should always be confirmed by your healthcare professional. '
          'Your results are saved privately to your pregnancy profile.',
          style: TextStyle(height: 1.4, color: _PosPeach.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Got it',
              style: TextStyle(
                color: _PosPeach.coral,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatWhen(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day} · ${d.hour % 12 == 0 ? 12 : d.hour % 12}:${d.minute.toString().padLeft(2, '0')} ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  DoctorReport _doctorReport() {
    if (_history.isEmpty && _savedResult == null) {
      return DoctorReport(
        title: 'Baby Position Self-Check Log',
        clinicalFocus: 'Home fetal position self-assessment (not ultrasound)',
        pregnancyWeek: _weeks,
        sections: const [
          DoctorSection(
            title: 'Data',
            paragraphs: [
              'No baby-position self-checks were saved when this report was generated.',
            ],
          ),
        ],
      );
    }
    return DoctorReport(
      title: 'Baby Position Self-Check Log',
      clinicalFocus: 'Home fetal position self-assessment (not ultrasound)',
      pregnancyWeek: _weeks,
      summary: [
        if (_savedResult != null) ...[
          DoctorKv('Latest impression', _savedResult!.label),
          DoctorKv('App confidence', '${_savedResult!.confidence}%'),
          DoctorKv(
            'Signal counts',
            'Head-down ${_savedResult!.headDown}, breech ${_savedResult!.breech}, transverse ${_savedResult!.transverse}',
          ),
        ],
        DoctorKv('Saved checks', '${_history.length}'),
      ],
      sections: [
        const DoctorSection(
          title: 'Important',
          paragraphs: [
            'This is a patient self-check only and is not an ultrasound diagnosis.',
          ],
        ),
        if (_history.isNotEmpty)
          DoctorSection(
            title: 'Saved checks (newest first)',
            tableHeaders: const [
              'When',
              'Week',
              'Impression',
              'Confidence',
            ],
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
                  '${h['confidence'] ?? '—'}%',
                ],
            ],
          ),
      ],
    );
  }

  Future<void> _shareWithDoctor() {
    return DoctorShare.present(
      context,
      subject: 'Baby position self-check for my care team',
      report: _doctorReport(),
    );
  }

  PregnantToolLogItem _toHistoryItem(Map<String, dynamic> h) {
    final ms = (h['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final confidence = (h['confidence'] as num?)?.toInt();
    return PregnantToolLogItem(
      id: h['id']?.toString() ?? 'pos_$ms',
      at: DateTime.fromMillisecondsSinceEpoch(ms),
      title: h['positionLabel']?.toString() ?? 'Saved check',
      subtitle: 'Week ${h['weeksPregnant'] ?? '—'}'
          '${confidence != null ? ' · $confidence% confidence' : ''}',
      badge: confidence != null ? '$confidence%' : null,
      badgeColor: _PosPeach.teal,
      details: [
        (label: 'Impression', value: h['positionLabel']?.toString() ?? '—'),
        (label: 'Week', value: '${h['weeksPregnant'] ?? '—'}'),
        if (confidence != null) (label: 'Confidence', value: '$confidence%'),
        (
          label: 'Signals',
          value:
              'Head-down ${h['headDownSignals'] ?? 0}, breech ${h['breechSignals'] ?? 0}, transverse ${h['transverseSignals'] ?? 0}',
        ),
      ],
      raw: h,
    );
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PregnantToolLogHistoryScreen(
          title: 'Position History',
          accent: _PosPeach.magenta,
          background: _PosPeach.cream,
          ink: _PosPeach.ink,
          muted: _PosPeach.muted,
          border: _PosPeach.border,
          surface: _PosPeach.white,
          emptyMessage: 'No baby position checks saved yet.',
          loadLogs: () async {
            final data =
                await UserRepository.instance.getBabyPositionAssessments(
              journeyId: widget.journeyId,
            );
            return [
              for (final item in ((data['assessments'] as List?) ?? const []))
                if (item is Map)
                  _toHistoryItem(Map<String, dynamic>.from(item)),
            ];
          },
          onDelete: (item) =>
              UserRepository.instance.deleteBabyPositionAssessment(
            journeyId: widget.journeyId,
            assessmentId: item.id,
          ),
          doctorReport: (items) {
            if (items.isEmpty) return _doctorReport();
            return DoctorReport(
              title: 'Baby Position Self-Check Log',
              clinicalFocus:
                  'Home fetal position self-assessment (not ultrasound)',
              pregnancyWeek: _weeks,
              summary: [
                DoctorKv('Checks included', '${items.length}'),
                DoctorKv(
                  'Latest',
                  items.first.title,
                ),
              ],
              sections: [
                DoctorSection(
                  title: 'Checks',
                  tableHeaders: const [
                    'When',
                    'Week',
                    'Impression',
                    'Confidence',
                  ],
                  tableRows: [
                    for (final item in items)
                      [
                        '${DoctorShare.date(item.at)} ${DoctorShare.clock(item.at)}',
                        '${item.raw?['weeksPregnant'] ?? '—'}',
                        item.title,
                        item.badge ?? '—',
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

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _PosPeach.bgTop,
      appBar: AppBar(
          backgroundColor: _PosPeach.bgTop,
        elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          foregroundColor: _PosPeach.ink,
        centerTitle: true,
        title: const Text(
            'Baby Position',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
            if (_hasDates) ...[
              IconButton(
                tooltip: 'History',
                onPressed: _loading ? null : _openHistory,
                icon: const Icon(Icons.history_rounded),
              ),
              DoctorShare.appBarIcon(
                onPressed: _loading ? null : _shareWithDoctor,
                color: _PosPeach.ink,
              ),
          IconButton(
            onPressed: _showInfo,
            icon: const Icon(Icons.info_outline_rounded),
          ),
            ],
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_PosPeach.bgTop, _PosPeach.cream, _PosPeach.cream],
              stops: [0, 0.2, 1],
            ),
          ),
          child: PregnantDatesGate(
            message:
                'Baby position tips depend on how far along you are. Add your date to unlock this check.',
            onDatesAdded: () => setState(() {}),
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: _PosPeach.magenta,
                    ),
                  )
                : SafeArea(
                    top: false,
                    child:
                        _showResult ? _buildResult() : _buildQuestionFlow(),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionFlow() {
    final question = _questions[_questionIndex];
    final answeredBefore = <int>[
      for (var i = 0; i <= _questionIndex; i++)
        if (_answers[i] != null) i,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      physics: const BouncingScrollPhysics(),
      children: [
        Text(
          'Week $_weeks · answer a few questions for a gentle position hint.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.35,
            color: _PosPeach.muted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        _WeekBanner(text: _weekBanner),
        const SizedBox(height: 12),
        const _DisclaimerBanner(),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _PosPeach.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _PosPeach.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Question ${_questionIndex + 1} of ${_questions.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _PosPeach.muted,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${(_progress * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _PosPeach.coral,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 8,
                  backgroundColor: _PosPeach.bgMid,
                  color: _PosPeach.coral,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                question.prompt,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _PosPeach.ink,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < question.options.length; i++) ...[
                _AnswerTile(
                  label: question.options[i],
                  highlight: question.highlights[i],
                  selected: _answers[_questionIndex] == i,
                  onTap: () => _selectAnswer(i),
                ),
                if (i < question.options.length - 1) const SizedBox(height: 8),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _questionIndex == 0 ? null : _previous,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _PosPeach.ink,
                        disabledForegroundColor: _PosPeach.muted,
                        side: const BorderSide(color: _PosPeach.border),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Previous',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _answers[_questionIndex] == null || _saving
                          ? null
                          : _next,
                      style: FilledButton.styleFrom(
                        backgroundColor: _PosPeach.coral,
                        disabledBackgroundColor:
                            _PosPeach.coral.withValues(alpha: 0.35),
                        foregroundColor: _PosPeach.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _questionIndex == _questions.length - 1
                            ? 'See & save result'
                            : 'Next',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (answeredBefore.isNotEmpty) ...[
          const SizedBox(height: 16),
          _PreviousAnswersCard(
            questions: _questions,
            answers: _answers,
            visibleIndexes: answeredBefore,
            currentIndex: _questionIndex,
            onEdit: _jumpToQuestion,
          ),
        ],
        if (_history.isNotEmpty) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent checks',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _PosPeach.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: _openHistory,
                style: TextButton.styleFrom(foregroundColor: _PosPeach.magenta),
                child: const Text(
                  'View all',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final h in _history.take(3)) ...[
            _HistoryTile(
              label: h['positionLabel']?.toString() ?? 'Saved check',
              meta:
                  'Week ${h['weeksPregnant'] ?? '—'} · ${_formatWhen((h['createdAtMs'] as num?)?.toInt() ?? 0)}'
                  '${h['confidence'] != null ? ' · ${h['confidence']}% confidence' : ''}',
              onDelete: () => _deleteHistoryEntry(h),
              onTap: () => _openHistory(),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  Widget _buildResult() {
    final result = _savedResult ?? _computeResult();
    final previous = _history.length > 1 ? _history[1] : null;
    final changed = previous != null &&
        previous['positionKey']?.toString() != result.key;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      physics: const BouncingScrollPhysics(),
      children: [
        const _DisclaimerBanner(),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [Color(0xFFFFD2C2), Color(0xFFFFE8DC)],
            ),
            border: Border.all(color: _PosPeach.border),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset(
                  'assets/images/baby_position_fetus.png',
                  width: 96,
                  height: 96,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.child_care_rounded,
                    size: 64,
                    color: _PosPeach.magenta,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _PosPeach.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _saving
                          ? 'Saving…'
                          : 'Saved · Week $_weeks · ${result.confidence}% hint',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _PosPeach.magenta,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                result.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _PosPeach.ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                result.summary,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: _PosPeach.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (changed) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _PosPeach.white.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Different from your last saved check '
                    '(${previous['positionLabel']}). Position often shifts — '
                    'mention both at your next visit if you’re unsure.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: _PosPeach.ink,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SignalBars(
          headDown: result.headDown,
          breech: result.breech,
          transverse: result.transverse,
        ),
        const SizedBox(height: 14),
        _TipsCard(title: 'What may help', tips: result.tips),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF0E4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _PosPeach.warn.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.phone_in_talk_rounded, color: _PosPeach.warn),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.whenToCall,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: _PosPeach.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _PreviousAnswersCard(
          questions: _questions,
          answers: _answers,
          visibleIndexes: [
            for (var i = 0; i < _questions.length; i++)
              if (_answers[i] != null) i,
          ],
          currentIndex: -1,
          onEdit: _jumpToQuestion,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: _retake,
            style: FilledButton.styleFrom(
              backgroundColor: _PosPeach.coral,
              foregroundColor: _PosPeach.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Retake assessment',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

class _WeekBanner extends StatelessWidget {
  const _WeekBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _PosPeach.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _PosPeach.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.calendar_today_outlined,
              size: 18, color: _PosPeach.coral),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: _PosPeach.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DisclaimerBanner extends StatelessWidget {
  const _DisclaimerBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFCE8EE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _PosPeach.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _PosPeach.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.health_and_safety_outlined,
              color: _PosPeach.magenta,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Not a medical diagnosis. Confirm position with your healthcare professional.',
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: _PosPeach.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/images/baby_position_fetus.png',
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(width: 48, height: 48),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.label,
    required this.highlight,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final _TorsoHighlight highlight;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _PosPeach.bgTop : _PosPeach.cream,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _PosPeach.coral : _PosPeach.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              _TorsoIcon(highlight: highlight, selected: selected),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? _PosPeach.coral : _PosPeach.ink,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: _PosPeach.coral,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TorsoIcon extends StatelessWidget {
  const _TorsoIcon({required this.highlight, required this.selected});

  final _TorsoHighlight highlight;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: selected ? _PosPeach.white : _PosPeach.bgTop,
        borderRadius: BorderRadius.circular(10),
      ),
      child: CustomPaint(
        painter: _TorsoPainter(
          highlight: highlight,
          accent: selected ? _PosPeach.coral : _PosPeach.magenta,
        ),
      ),
    );
  }
}

class _TorsoPainter extends CustomPainter {
  _TorsoPainter({required this.highlight, required this.accent});

  final _TorsoHighlight highlight;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = accent.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final fill = Paint()
      ..color = accent.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.28,
        size.height * 0.18,
        size.width * 0.44,
        size.height * 0.62,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(body, outline);

    late Rect hotspot;
    switch (highlight) {
      case _TorsoHighlight.lower:
        hotspot = Rect.fromLTWH(
          size.width * 0.34,
          size.height * 0.48,
          size.width * 0.32,
          size.height * 0.22,
        );
      case _TorsoHighlight.upper:
        hotspot = Rect.fromLTWH(
          size.width * 0.34,
          size.height * 0.24,
          size.width * 0.32,
          size.height * 0.2,
        );
      case _TorsoHighlight.left:
        hotspot = Rect.fromLTWH(
          size.width * 0.28,
          size.height * 0.32,
          size.width * 0.18,
          size.height * 0.34,
        );
      case _TorsoHighlight.right:
        hotspot = Rect.fromLTWH(
          size.width * 0.54,
          size.height * 0.32,
          size.width * 0.18,
          size.height * 0.34,
        );
      case _TorsoHighlight.all:
      case _TorsoHighlight.round:
      case _TorsoHighlight.oval:
        hotspot = Rect.fromLTWH(
          size.width * 0.32,
          size.height * 0.28,
          size.width * 0.36,
          size.height * 0.42,
        );
      case _TorsoHighlight.none:
        return;
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(hotspot, const Radius.circular(6)),
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _TorsoPainter oldDelegate) {
    return oldDelegate.highlight != highlight || oldDelegate.accent != accent;
  }
}

class _SignalBars extends StatelessWidget {
  const _SignalBars({
    required this.headDown,
    required this.breech,
    required this.transverse,
  });

  final int headDown;
  final int breech;
  final int transverse;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PosPeach.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _PosPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How your answers lined up',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: _PosPeach.ink,
            ),
          ),
          const SizedBox(height: 12),
          _Bar(label: 'Head-down signals', value: headDown, max: 5),
          const SizedBox(height: 8),
          _Bar(label: 'Breech signals', value: breech, max: 5),
          const SizedBox(height: 8),
          _Bar(label: 'Sideways signals', value: transverse, max: 3),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.label, required this.value, required this.max});

  final String label;
  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final t = (value / max).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _PosPeach.muted,
                ),
              ),
            ),
            Text(
              '$value/$max',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: _PosPeach.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: t,
            minHeight: 7,
            backgroundColor: _PosPeach.bgTop,
            color: _PosPeach.coral,
          ),
        ),
      ],
    );
  }
}

class _TipsCard extends StatelessWidget {
  const _TipsCard({required this.title, required this.tips});

  final String title;
  final List<String> tips;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PosPeach.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _PosPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: _PosPeach.ink,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < tips.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i + 1}.',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _PosPeach.coral,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tips[i],
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: _PosPeach.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            if (i < tips.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.label,
    required this.meta,
    required this.onDelete,
    this.onTap,
  });

  final String label;
  final String meta;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _PosPeach.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _PosPeach.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _PosPeach.bgTop,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.history_rounded,
                  color: _PosPeach.magenta,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _PosPeach.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: _PosPeach.muted,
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
                  color: _PosPeach.muted,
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

class _PreviousAnswersCard extends StatelessWidget {
  const _PreviousAnswersCard({
    required this.questions,
    required this.answers,
    required this.visibleIndexes,
    required this.currentIndex,
    required this.onEdit,
  });

  final List<_AssessmentQuestion> questions;
  final List<int?> answers;
  final List<int> visibleIndexes;
  final int currentIndex;
  final ValueChanged<int> onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PosPeach.bgTop,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PosPeach.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Your answers',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _PosPeach.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: visibleIndexes.isEmpty
                    ? null
                    : () => onEdit(visibleIndexes.first),
                style: TextButton.styleFrom(
                  foregroundColor: _PosPeach.coral,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Edit',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var n = 0; n < visibleIndexes.length; n++) ...[
            Builder(
              builder: (context) {
                final i = visibleIndexes[n];
                final answerIndex = answers[i];
                if (answerIndex == null) return const SizedBox.shrink();
                final isCurrent = i == currentIndex;
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: n == visibleIndexes.length - 1 ? 0 : 8,
                  ),
                  child: InkWell(
                    onTap: () => onEdit(i),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${n + 1}.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _PosPeach.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: isCurrent
                                      ? '(Current) ${questions[i].prompt}'
                                      : questions[i].prompt,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
                                    color: _PosPeach.ink,
                                  ),
                                ),
                                const TextSpan(text: '  —  '),
                                TextSpan(
                                  text: questions[i].options[answerIndex],
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
                                    fontWeight: FontWeight.w800,
                                    color: _PosPeach.coral,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
