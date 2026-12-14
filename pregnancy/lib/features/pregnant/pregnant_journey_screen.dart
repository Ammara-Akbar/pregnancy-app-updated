import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'pregnant_baby_size.dart';
import 'pregnant_birth_plan_screen.dart';
import 'pregnant_checkups_screen.dart';
import 'pregnant_diet_screen.dart';
import 'pregnant_gentle_movement_screen.dart';
import 'pregnant_hospital_bag_screen.dart';
import 'pregnant_journey_guide.dart';
import 'pregnant_kick_awareness_screen.dart';
import 'pregnant_symptoms_screen.dart';
import 'pregnant_todays_plan_screen.dart';
import 'pregnant_update_pregnancy_date_sheet.dart';
import 'pregnant_vitamins_screen.dart';
import 'pregnant_water_tracker_screen.dart';

/// Pregnancy My Journey — trimester phases with Firebase-backed milestones.
class PregnantJourneyScreen extends StatefulWidget {
  const PregnantJourneyScreen({
    super.key,
    required this.weeksPregnant,
    this.userName = 'Friend',
    this.journeyId = 'pregnant',
    this.onBack,
  });

  final int weeksPregnant;
  final String userName;
  final String journeyId;
  final VoidCallback? onBack;

  @override
  State<PregnantJourneyScreen> createState() => _PregnantJourneyScreenState();
}

class _PregnantJourneyScreenState extends State<PregnantJourneyScreen> {
  bool _loading = true;
  Map<String, bool> _milestones = {};
  String _note = '';

  int get _weeks => UserPreferences.instance.weeksPregnant;

  DateTime get _dueDate => UserPreferences.instance.dueDate;

  PregnantBabySize get _babySize => PregnantBabySize.forWeek(_weeks);

  PregnantJourneyPhase get _currentPhase =>
      PregnantJourneyGuide.phaseForWeek(_weeks);

  String get _trimesterLabel => _currentPhase.title;

  int get _trimesterIndex {
    if (_weeks <= 13) return 0;
    if (_weeks <= 27) return 1;
    if (_weeks <= 36) return 2;
    return 3;
  }

  int get _weeksToGo => (40 - _weeks).clamp(0, 40);

  int get _dayOfWeek {
    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final due = DateTime(_dueDate.year, _dueDate.month, _dueDate.day);
    final daysToGo = due.difference(a).inDays.clamp(0, 280);
    final daysPregnant = (280 - daysToGo).clamp(0, 280);
    return (daysPregnant % 7) + 1;
  }

  String get _displayName {
    final n = widget.userName.trim();
    return n.isEmpty ? 'Friend' : n.split(' ').first;
  }

  int get _milestoneDoneCount {
    var n = 0;
    for (final phase in PregnantJourneyGuide.phases) {
      for (final m in phase.milestones) {
        if (_milestones[m.id] == true) n++;
      }
    }
    return n;
  }

  int get _milestoneTotalCount {
    var n = 0;
    for (final phase in PregnantJourneyGuide.phases) {
      n += phase.milestones.length;
    }
    return n;
  }

  double get _overallProgress {
    final weekPct = (_weeks / 40).clamp(0.0, 1.0);
    final milestonePct = _milestoneTotalCount == 0
        ? 0.0
        : _milestoneDoneCount / _milestoneTotalCount;
    return ((weekPct * 0.65) + (milestonePct * 0.35)).clamp(0.0, 1.0);
  }

  _PhaseStatus _statusFor(PregnantJourneyPhase phase) {
    if (_weeks < phase.minWeek) return _PhaseStatus.upcoming;
    if (_weeks > phase.maxWeek) return _PhaseStatus.completed;
    return _PhaseStatus.active;
  }

  String _formatDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(widget.journeyId);
    UserPreferences.instance.ensureWeeksPregnant(widget.weeksPregnant);
    UserPreferences.instance.addListener(_onPrefs);
    _load();
  }

  @override
  void dispose() {
    UserPreferences.instance.removeListener(_onPrefs);
    super.dispose();
  }

  void _onPrefs() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _load() async {
    try {
      final repo = UserRepository.instance;
      await repo.hydrateLocalFromJourney(widget.journeyId);
      final data = await repo.getPregnantJourneyProgress(
        journeyId: widget.journeyId,
      );

      final rawStart = data['startDate']?.toString();
      if (rawStart == null || rawStart.isEmpty) {
        final now = DateTime.now();
        await repo.savePregnantJourneyStartDate(
          journeyId: widget.journeyId,
          date: DateTime(now.year, now.month, now.day),
        );
      }

      if (!mounted) return;
      setState(() {
        _milestones = _parseMilestones(data['milestones']);
        _note = data['note']?.toString() ?? '';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Map<String, bool> _parseMilestones(dynamic raw) {
    if (raw is! Map) return {};
    final out = <String, bool>{};
    raw.forEach((key, value) {
      if (value == true || value == false) {
        out[key.toString()] = value as bool;
      } else if (value is num) {
        out[key.toString()] = value != 0;
      }
    });
    return out;
  }

  Future<void> _openDates() async {
    await showUpdatePregnancyDateSheet(context);
    if (mounted) setState(() {});
  }

  Future<void> _toggleMilestone(String id, bool done) async {
    setState(() => _milestones[id] = done);
    try {
      await UserRepository.instance.setPregnantJourneyMilestoneDone(
        journeyId: widget.journeyId,
        milestoneId: id,
        done: done,
      );
    } catch (_) {}
  }

  Future<void> _openTarget(PregnantJourneyActionTarget target) async {
    final weeks = _weeks;
    final Widget page = switch (target) {
      PregnantJourneyActionTarget.checkups => PregnantCheckupsScreen(
        weeksPregnant: weeks,
      ),
      PregnantJourneyActionTarget.vitamins => PregnantVitaminsScreen(
        weeksPregnant: weeks,
      ),
      PregnantJourneyActionTarget.diet => PregnantDietScreen(
        weeksPregnant: weeks,
      ),
      PregnantJourneyActionTarget.water => const PregnantWaterTrackerScreen(
        journeyId: 'pregnant',
      ),
      PregnantJourneyActionTarget.gentleMove => PregnantGentleMovementScreen(
        weeksPregnant: weeks,
      ),
      PregnantJourneyActionTarget.kicks => PregnantKickAwarenessScreen(
        weeksPregnant: weeks,
      ),
      PregnantJourneyActionTarget.symptoms => PregnantSymptomsScreen(
        weeksPregnant: weeks,
      ),
      PregnantJourneyActionTarget.hospitalBag =>
        const PregnantHospitalBagScreen(journeyId: 'pregnant'),
      PregnantJourneyActionTarget.birthPlan => const PregnantBirthPlanScreen(
        journeyId: 'pregnant',
      ),
      PregnantJourneyActionTarget.plan => PregnantTodaysPlanScreen(
        weeksPregnant: weeks,
      ),
    };

    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) await _load();
  }

  Future<void> _openPhase(PregnantJourneyPhase phase) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _PhaseDetailScreen(
          phase: phase,
          status: _statusFor(phase),
          weeks: _weeks,
          initialDone: {
            for (final m in phase.milestones) m.id: _milestones[m.id] == true,
          },
          onToggle: _toggleMilestone,
          onOpenTarget: _openTarget,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _editNote() async {
    final saved = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _JourneyNoteSheet(initialNote: _note),
    );
    if (saved == null || !mounted) return;
    setState(() => _note = saved);
    try {
      await UserRepository.instance.savePregnantJourneyNote(
        journeyId: widget.journeyId,
        note: saved,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_overallProgress * 100).round();
    final phase = _currentPhase;
    final tip = PregnantJourneyGuide.tipForWeek(_weeks);
    final actions = PregnantJourneyGuide.todayActions(
      phase: phase,
      milestones: _milestones,
    );
    final upcoming = PregnantJourneyGuide.upcomingMilestones(
      weeks: _weeks,
      done: _milestones,
    );

    return SafeArea(
      child: _loading
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.magenta,
              ),
            )
          : RefreshIndicator(
              color: AppColors.magenta,
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  Row(
                    children: [
                      const Text(
                        'My Journey',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2C3A55),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Update pregnancy dates',
                        onPressed: _openDates,
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          color: Color(0xFF2C3A55),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF0F5), Color(0xFFF8D7E4)],
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(
                                TextSpan(
                                  text: 'You are ',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2C3A55),
                                  ),
                                  children: [
                                    TextSpan(
                                      text: '$_weeks weeks pregnant',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.magenta,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.magenta.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _trimesterLabel,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.magenta,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Due date: ${_formatDate(_dueDate)}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Text(
                                '$_weeksToGo weeks to go · $percent% ready',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2C3A55),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: _overallProgress,
                                  minHeight: 7,
                                  backgroundColor: const Color(0xFFF0C8D8),
                                  color: AppColors.magenta,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$_milestoneDoneCount of $_milestoneTotalCount milestones done',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.burgundy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 84,
                          height: 100,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(42),
                            border: Border.all(
                              color: AppColors.ringPink,
                              width: 2,
                            ),
                            color: AppColors.white,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            PregnantBabySize.fetusAssetForWeek(_weeks),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Text(
                        'Journey Progress',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2C3A55),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$_weeks / 40 weeks',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _TrimesterTimeline(activeIndex: _trimesterIndex),
                  const SizedBox(height: 18),
                  for (final p in PregnantJourneyGuide.phases) ...[
                    _PhaseCard(
                      phase: p,
                      status: _statusFor(p),
                      doneCount: p.milestones
                          .where((m) => _milestones[m.id] == true)
                          .length,
                      onTap: () => _openPhase(p),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 10),
                  const Text(
                    'Today in Your Journey',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2C3A55),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Week $_weeks · Day $_dayOfWeek',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.magenta,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _babySize.blurb,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                tip,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.burgundy,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            _babySize.imageAsset,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Text(
                      'Suggested today',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2C3A55),
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final action in actions) ...[
                      _ActionTile(
                        action: action,
                        onTap: () => _openTarget(action.target),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Upcoming Milestones',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2C3A55),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < upcoming.length; i++) ...[
                          _MilestoneTile(
                            milestone: upcoming[i],
                            done: _milestones[upcoming[i].id] == true,
                            onToggle: () => _toggleMilestone(
                              upcoming[i].id,
                              !(_milestones[upcoming[i].id] == true),
                            ),
                          ),
                          if (i < upcoming.length - 1)
                            const Divider(
                              height: 1,
                              indent: 56,
                              color: Color(0xFFF3E8ED),
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Journey note',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2C3A55),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      onTap: _editNote,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.ringPink),
                        ),
                        child: Text(
                          _note.trim().isEmpty
                              ? 'Tap to add a personal note for this pregnancy…'
                              : _note,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: _note.trim().isEmpty
                                ? AppColors.textMuted
                                : AppColors.textDark,
                            fontStyle: _note.trim().isEmpty
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCE8EF),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            "You're doing great, $_displayName! Every day brings you closer to meeting your little one.",
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2C3A55),
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            'assets/images/pregnant_body_week.png',
                            width: 64,
                            height: 72,
                            fit: BoxFit.cover,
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

enum _PhaseStatus { upcoming, active, completed }

class _TrimesterTimeline extends StatelessWidget {
  const _TrimesterTimeline({required this.activeIndex});

  final int activeIndex;

  static const _labels = ['1st', '2nd', '3rd', 'Delivery'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= activeIndex ? AppColors.magenta : AppColors.white,
                  border: Border.all(
                    color: i <= activeIndex
                        ? AppColors.magenta
                        : AppColors.ringPink,
                    width: 2,
                  ),
                ),
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: i <= activeIndex
                        ? Colors.white
                        : const Color(0xFF2C3A55),
                  ),
                ),
              ),
              if (i < 3)
                Expanded(
                  child: Container(
                    height: 3,
                    color: i < activeIndex
                        ? AppColors.magenta
                        : AppColors.ringPink,
                  ),
                ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Text(
                  _labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: i == activeIndex
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: i == activeIndex
                        ? AppColors.magenta
                        : AppColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PhaseCard extends StatelessWidget {
  const _PhaseCard({
    required this.phase,
    required this.status,
    required this.doneCount,
    required this.onTap,
  });

  final PregnantJourneyPhase phase;
  final _PhaseStatus status;
  final int doneCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = status == _PhaseStatus.active;
    final completed = status == _PhaseStatus.completed;
    final label = switch (status) {
      _PhaseStatus.active => 'Current',
      _PhaseStatus.completed => 'Done',
      _PhaseStatus.upcoming => 'Upcoming',
    };

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active
                  ? phase.accent.withValues(alpha: 0.45)
                  : AppColors.ringPink,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: phase.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(phase.icon, color: phase.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      phase.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2C3A55),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${phase.windowLabel} · $doneCount/${phase.milestones.length} milestones',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: completed
                      ? AppColors.iconHealth.withValues(alpha: 0.14)
                      : active
                      ? AppColors.magenta.withValues(alpha: 0.12)
                      : AppColors.softPink,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: completed
                        ? AppColors.iconHealth
                        : active
                        ? AppColors.magenta
                        : AppColors.textMuted,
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

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.action, required this.onTap});

  final PregnantJourneyAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = PregnantJourneyGuide.accentForTarget(action.target);
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(action.icon, color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2C3A55),
                      ),
                    ),
                    Text(
                      action.subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _MilestoneTile extends StatelessWidget {
  const _MilestoneTile({
    required this.milestone,
    required this.done,
    required this.onToggle,
  });

  final PregnantJourneyMilestone milestone;
  final bool done;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: done
                    ? AppColors.iconHealth.withValues(alpha: 0.14)
                    : AppColors.blush,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                milestone.icon,
                color: done ? AppColors.iconHealth : AppColors.magenta,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    milestone.weekLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: done ? AppColors.iconHealth : AppColors.magenta,
                    ),
                  ),
                  Text(
                    milestone.title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF2C3A55),
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? AppColors.iconHealth : Colors.transparent,
                border: Border.all(
                  color: done ? AppColors.iconHealth : AppColors.ringPink,
                  width: 1.6,
                ),
              ),
              child: done
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _JourneyNoteSheet extends StatefulWidget {
  const _JourneyNoteSheet({required this.initialNote});

  final String initialNote;

  @override
  State<_JourneyNoteSheet> createState() => _JourneyNoteSheetState();
}

class _JourneyNoteSheetState extends State<_JourneyNoteSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialNote,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.ringPink,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Journey note',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2C3A55),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'How are you feeling this week?',
                filled: true,
                fillColor: AppColors.softPink,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_controller.text),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.magenta,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Save note',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhaseDetailScreen extends StatefulWidget {
  const _PhaseDetailScreen({
    required this.phase,
    required this.status,
    required this.weeks,
    required this.initialDone,
    required this.onToggle,
    required this.onOpenTarget,
  });

  final PregnantJourneyPhase phase;
  final _PhaseStatus status;
  final int weeks;
  final Map<String, bool> initialDone;
  final Future<void> Function(String id, bool done) onToggle;
  final Future<void> Function(PregnantJourneyActionTarget target) onOpenTarget;

  @override
  State<_PhaseDetailScreen> createState() => _PhaseDetailScreenState();
}

class _PhaseDetailScreenState extends State<_PhaseDetailScreen> {
  late final Map<String, bool> _done = Map.of(widget.initialDone);

  @override
  Widget build(BuildContext context) {
    final phase = widget.phase;
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        title: Text(
          phase.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            phase.windowLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: phase.accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            phase.guideTitle,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2C3A55),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            phase.guideBody,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Milestones',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2C3A55),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                for (var i = 0; i < phase.milestones.length; i++) ...[
                  _MilestoneTile(
                    milestone: phase.milestones[i],
                    done: _done[phase.milestones[i].id] == true,
                    onToggle: () async {
                      final id = phase.milestones[i].id;
                      final next = !(_done[id] == true);
                      setState(() => _done[id] = next);
                      await widget.onToggle(id, next);
                    },
                  ),
                  if (i < phase.milestones.length - 1)
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: Color(0xFFF3E8ED),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Actions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2C3A55),
            ),
          ),
          const SizedBox(height: 10),
          for (final action in phase.actions) ...[
            _ActionTile(
              action: action,
              onTap: () => widget.onOpenTarget(action.target),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
          const Text(
            'Quick tips',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2C3A55),
            ),
          ),
          const SizedBox(height: 8),
          for (final tip in phase.quickTips)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.tips_and_updates_outlined,
                    size: 18,
                    color: phase.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tip,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.textDark,
                      ),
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
