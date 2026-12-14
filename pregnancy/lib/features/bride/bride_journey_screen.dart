import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../onboarding/log_important_dates_screen.dart';
import 'bride_budget_planner_screen.dart';
import 'bride_haircare_tips_screen.dart';
import 'bride_health_reports_guide_screen.dart';
import 'bride_journey_guide.dart';
import 'bride_nutrition_guide_screen.dart';
import 'bride_skincare_guide_screen.dart';
import 'bride_sleep_tracker_screen.dart';
import 'bride_venues_screen.dart';
import 'bride_vitamins_screen.dart';
import 'bride_wedding_checklist_screen.dart';
import 'bride_wellness_guide_data.dart';
import 'bride_wellness_guide_screen.dart';
import 'bride_workout_plan_screen.dart';

/// Bridal My Journey — guided by days remaining until the wedding.
class BrideJourneyScreen extends StatefulWidget {
  const BrideJourneyScreen({super.key, this.journeyId = 'bride'});

  final String journeyId;

  @override
  State<BrideJourneyScreen> createState() => _BrideJourneyScreenState();
}

class _BrideJourneyScreenState extends State<BrideJourneyScreen> {
  bool _loading = true;

  /// Days remaining when journey progress was first seeded (for %).
  int? _horizonDays;
  Map<String, bool> _milestones = {};
  String _note = '';

  static List<BrideJourneyPhase> get _phases => BrideJourneyGuide.phases;

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime? get _weddingDate {
    final w = UserPreferences.instance.weddingDate;
    if (w == null) return null;
    return DateTime(w.year, w.month, w.day);
  }

  /// Days left until wedding (0 on/after wedding day).
  int? get _daysLeft {
    final wedding = _weddingDate;
    if (wedding == null) return null;
    final diff = wedding.difference(_today).inDays;
    return diff < 0 ? 0 : diff;
  }

  bool get _hasWedding => _daysLeft != null;

  BrideJourneyPhase get _currentPhase =>
      BrideJourneyGuide.phaseForDaysLeft(_daysLeft);

  _PhaseStatus _statusFor(BrideJourneyPhase phase) {
    final left = _daysLeft;
    if (left == null) return _PhaseStatus.upcoming;
    if (left > phase.maxDaysLeft) return _PhaseStatus.upcoming;
    if (left < phase.minDaysLeft) return _PhaseStatus.completed;
    return _PhaseStatus.active;
  }

  /// Progress toward wedding using remaining days vs planning horizon.
  double get _countdownProgress {
    final left = _daysLeft;
    if (left == null) return 0;
    final horizon = math.max(_horizonDays ?? left, left);
    if (horizon <= 0) return 1;
    final elapsed = (horizon - left).clamp(0, horizon);
    return elapsed / horizon;
  }

  int get _milestoneDoneCount {
    var n = 0;
    for (final phase in _phases) {
      for (final m in phase.milestones) {
        if (_milestones[m.id] == true) n++;
      }
    }
    return n;
  }

  int get _milestoneTotalCount {
    var n = 0;
    for (final phase in _phases) {
      n += phase.milestones.length;
    }
    return n;
  }

  int _phaseDone(BrideJourneyPhase phase) =>
      phase.milestones.where((m) => _milestones[m.id] == true).length;

  /// Overall %: mostly countdown, plus milestone completion.
  double get _overallProgress {
    if (!_hasWedding) {
      final milestones = _milestoneTotalCount == 0
          ? 0.0
          : _milestoneDoneCount / _milestoneTotalCount;
      return milestones * 0.35;
    }
    final countdown = _countdownProgress;
    final milestones = _milestoneTotalCount == 0
        ? 0.0
        : _milestoneDoneCount / _milestoneTotalCount;
    return ((countdown * 0.65) + (milestones * 0.35)).clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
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
    _syncHorizonWithWedding();
    setState(() {});
  }

  Future<void> _syncHorizonWithWedding() async {
    final left = _daysLeft;
    if (left == null) return;
    final horizon = _horizonDays;
    if (horizon == null || left > horizon) {
      _horizonDays = left;
      try {
        await UserRepository.instance.saveBridalJourneyHorizonDays(
          journeyId: widget.journeyId,
          horizonDays: left,
        );
      } catch (_) {}
    }
  }

  Future<void> _load() async {
    try {
      final repo = UserRepository.instance;
      final data = await repo.getBridalJourneyProgress(
        journeyId: widget.journeyId,
      );
      var horizon = (data['horizonDays'] as num?)?.toInt();
      final left = _daysLeft;

      if (left != null) {
        if (horizon == null || left > horizon) {
          horizon = left;
          await repo.saveBridalJourneyHorizonDays(
            journeyId: widget.journeyId,
            horizonDays: horizon,
          );
        }
      }

      final rawStart = data['startDate']?.toString();
      if (rawStart == null || rawStart.isEmpty) {
        await repo.saveBridalJourneyStartDate(
          journeyId: widget.journeyId,
          date: _today,
        );
      }

      if (!mounted) return;
      setState(() {
        _horizonDays = horizon;
        _milestones = _parseMilestones(data['milestones']);
        _note = data['note']?.toString() ?? '';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _horizonDays = _daysLeft;
        _loading = false;
      });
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
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LogImportantDatesScreen(
          journeyId: widget.journeyId,
          editMode: true,
        ),
      ),
    );
    if (!mounted) return;
    await _syncHorizonWithWedding();
    setState(() {});
  }

  Future<void> _openTarget(BrideJourneyActionTarget target) async {
    final Widget page = switch (target) {
      BrideJourneyActionTarget.sleep => const BrideSleepTrackerScreen(),
      BrideJourneyActionTarget.workout => const BrideWorkoutPlanScreen(),
      BrideJourneyActionTarget.nutrition => const BrideNutritionGuideScreen(),
      BrideJourneyActionTarget.skincare => const BrideSkincareGuideScreen(),
      BrideJourneyActionTarget.haircare => const BrideHaircareTipsScreen(),
      BrideJourneyActionTarget.checklist => BrideWeddingChecklistScreen(
        journeyId: widget.journeyId,
      ),
      BrideJourneyActionTarget.healthReports => BrideHealthReportsGuideScreen(
        journeyId: widget.journeyId,
      ),
      BrideJourneyActionTarget.stress => BrideWellnessGuideScreen(
        content: BrideWellnessGuideData.stress,
      ),
      BrideJourneyActionTarget.venues => const BrideVenuesScreen(),
      BrideJourneyActionTarget.budget => BrideBudgetPlannerScreen(
        journeyId: widget.journeyId,
      ),
      BrideJourneyActionTarget.vitamins => const BrideVitaminsScreen(),
    };

    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) await _load();
  }

  Future<void> _openPhase(BrideJourneyPhase phase) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _PhaseDetailScreen(
          phase: phase,
          status: _statusFor(phase),
          daysLeft: _daysLeft,
          initialDone: {
            for (final m in phase.milestones) m.id: _milestones[m.id] == true,
          },
          onToggle: (milestoneId, done) async {
            setState(() => _milestones[milestoneId] = done);
            try {
              await UserRepository.instance.setBridalJourneyMilestoneDone(
                journeyId: widget.journeyId,
                milestoneId: milestoneId,
                done: done,
              );
            } catch (_) {}
          },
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
      await UserRepository.instance.saveBridalJourneyNote(
        journeyId: widget.journeyId,
        note: saved,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_overallProgress * 100).round();
    final daysLeft = _daysLeft;
    final current = _currentPhase;
    final nextPhase = BrideJourneyGuide.nextPhaseAfter(current);
    final tip = BrideJourneyGuide.tipForDaysLeft(daysLeft);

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
                      const Expanded(
                        child: Text(
                          'My Journey',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Wedding date',
                        onPressed: _openDates,
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FlowerBadge(),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bride-to-Be',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Your journey adapts to how many days are left until the wedding.',
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (daysLeft == null)
                    _NeedDateCard(onTap: _openDates)
                  else ...[
                    _JourneySummaryCard(
                      daysLeft: daysLeft,
                      horizonDays: math.max(_horizonDays ?? daysLeft, daysLeft),
                      phase: current,
                      tip: tip,
                      percent: percent,
                      progress: _overallProgress,
                      milestoneDone: _milestoneDoneCount,
                      milestoneTotal: _milestoneTotalCount,
                      onOpenPhase: () => _openPhase(current),
                    ),
                    if (nextPhase != null) ...[
                      const SizedBox(height: 14),
                      _NextPhaseCard(
                        phase: nextPhase,
                        onTap: () => _openPhase(nextPhase),
                      ),
                    ],
                    const SizedBox(height: 14),
                    _JourneyNoteCard(note: _note, onEdit: _editNote),
                  ],
                  const SizedBox(height: 22),
                  const Text(
                    'Journey Phases',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    daysLeft == null
                        ? 'Add your wedding date to unlock guided phases'
                        : 'Phases unlock by days remaining — tap to track milestones',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < _phases.length; i++) ...[
                    _PhaseRow(
                      phase: _phases[i],
                      status: _statusFor(_phases[i]),
                      doneCount: _phaseDone(_phases[i]),
                      isLast: i == _phases.length - 1,
                      enabled: daysLeft != null,
                      onTap: () => _openPhase(_phases[i]),
                    ),
                  ],
                  const SizedBox(height: 18),
                  const _MotivationCard(),
                ],
              ),
            ),
    );
  }
}

enum _PhaseStatus { upcoming, active, completed }

/// Owns its [TextEditingController] so dispose happens with the sheet route.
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
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
            const SizedBox(height: 14),
            const Text(
              'Journey note',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Capture priorities, vendor names, or how you’re feeling.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 5,
              minLines: 3,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'e.g. Confirm florist Friday…',
                filled: true,
                fillColor: AppColors.softPink,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop(_controller.text.trim()),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Save note',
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

class _NeedDateCard extends StatelessWidget {
  const _NeedDateCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.softPink,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: const Row(
            children: [
              Icon(Icons.event_outlined, color: AppColors.magenta, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add your wedding date',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'We’ll set your current phase and guide you by days remaining.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.skipGrey),
            ],
          ),
        ),
      ),
    );
  }
}

class _JourneySummaryCard extends StatelessWidget {
  const _JourneySummaryCard({
    required this.daysLeft,
    required this.horizonDays,
    required this.phase,
    required this.tip,
    required this.percent,
    required this.progress,
    required this.milestoneDone,
    required this.milestoneTotal,
    required this.onOpenPhase,
  });

  final int daysLeft;
  final int horizonDays;
  final BrideJourneyPhase phase;
  final String tip;
  final int percent;
  final double progress;
  final int milestoneDone;
  final int milestoneTotal;
  final VoidCallback onOpenPhase;

  @override
  Widget build(BuildContext context) {
    final dayLabel = daysLeft == 0
        ? 'Wedding day'
        : daysLeft == 1
        ? '1 day left'
        : '$daysLeft days left';
    final elapsed = (horizonDays - daysLeft).clamp(0, horizonDays);

    return Material(
      color: AppColors.softPink,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onOpenPhase,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.mistPink),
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Phase ${phase.number}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            dayLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      phase.guideTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phase.title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tip,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$milestoneDone/$milestoneTotal milestones · $elapsed/$horizonDays days',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.magenta,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.05, 1.0),
                        minHeight: 8,
                        backgroundColor: AppColors.ringPink,
                        color: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _ProgressRing(
                percent: percent,
                progress: progress,
                label: 'On track',
                size: 72,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlowerBadge extends StatelessWidget {
  const _FlowerBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.softPink,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(
        Icons.local_florist_rounded,
        color: AppColors.magenta,
        size: 26,
      ),
    );
  }
}

class _NextPhaseCard extends StatelessWidget {
  const _NextPhaseCard({required this.phase, required this.onTap});

  final BrideJourneyPhase phase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.mistPink),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  phase.image,
                  width: 56,
                  height: 56,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Coming next',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: phase.accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(phase.icon, size: 15, color: phase.accent),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            phase.title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phase.windowLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.skipGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JourneyNoteCard extends StatelessWidget {
  const _JourneyNoteCard({required this.note, required this.onEdit});

  final String note;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final empty = note.trim().isEmpty;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Journey note',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Icon(
                    empty ? Icons.add_rounded : Icons.edit_outlined,
                    size: 18,
                    color: AppColors.magenta,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                empty
                    ? 'Tap to save a priority, reminder, or feeling for this week.'
                    : note,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: empty ? AppColors.textMuted : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.percent,
    required this.progress,
    required this.label,
    this.size = 92,
  });

  final int percent;
  final double progress;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fontSize = size < 80 ? 15.0 : 18.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(progress: progress),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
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
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    final track = Paint()
      ..color = AppColors.ringPink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..color = AppColors.magenta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _PhaseRow extends StatelessWidget {
  const _PhaseRow({
    required this.phase,
    required this.status,
    required this.doneCount,
    required this.isLast,
    required this.enabled,
    required this.onTap,
  });

  final BrideJourneyPhase phase;
  final _PhaseStatus status;
  final int doneCount;
  final bool isLast;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = status == _PhaseStatus.active;
    final completed = status == _PhaseStatus.completed;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active || completed ? phase.accent : AppColors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: phase.accent, width: 2),
                  ),
                  child: completed
                      ? const Icon(
                          Icons.check,
                          size: 14,
                          color: AppColors.white,
                        )
                      : Icon(
                          phase.icon,
                          size: 13,
                          color: active ? AppColors.white : phase.accent,
                        ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.mistPink,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Material(
                color: active ? AppColors.softPink : AppColors.white,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: enabled ? onTap : null,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.mistPink),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    phase.icon,
                                    size: 16,
                                    color: phase.accent,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      phase.title,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                phase.windowLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: phase.accent,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$doneCount/${phase.milestones.length} milestones'
                                '${!enabled
                                    ? ''
                                    : active
                                    ? ' · Current'
                                    : completed
                                    ? ' · Done'
                                    : ' · Upcoming'}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                phase.description,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.mistPink),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            phase.image,
                            width: 72,
                            height: 72,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                Center(
                                  child: Icon(
                                    phase.icon,
                                    color: phase.accent,
                                    size: 28,
                                  ),
                                ),
                          ),
                        ),
                      ],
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

class _MotivationCard extends StatelessWidget {
  const _MotivationCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE8EE),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: Opacity(
              opacity: 0.85,
              child: Image.asset(
                'assets/images/bride_journey_floral.png',
                width: 56,
                height: 40,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.local_florist_outlined,
                  color: AppColors.mistPink,
                  size: 28,
                ),
              ),
            ),
          ),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.favorite_rounded, color: AppColors.magenta, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: 48),
                  child: Text(
                    "Every small step today leads to a beautiful tomorrow. You've got this!",
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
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

class _PhaseDetailScreen extends StatefulWidget {
  const _PhaseDetailScreen({
    required this.phase,
    required this.status,
    required this.daysLeft,
    required this.initialDone,
    required this.onToggle,
    required this.onOpenTarget,
  });

  final BrideJourneyPhase phase;
  final _PhaseStatus status;
  final int? daysLeft;
  final Map<String, bool> initialDone;
  final Future<void> Function(String milestoneId, bool done) onToggle;
  final Future<void> Function(BrideJourneyActionTarget target) onOpenTarget;

  @override
  State<_PhaseDetailScreen> createState() => _PhaseDetailScreenState();
}

class _PhaseDetailScreenState extends State<_PhaseDetailScreen> {
  static const _bg = Color(0xFFFFF5F7);
  late final Map<String, bool> _done = Map.of(widget.initialDone);

  int get _doneCount =>
      widget.phase.milestones.where((m) => _done[m.id] == true).length;

  Future<void> _toggle(BrideJourneyMilestone milestone) async {
    final next = !(_done[milestone.id] ?? false);
    setState(() => _done[milestone.id] = next);
    await widget.onToggle(milestone.id, next);
  }

  String _toolLabel(BrideJourneyAction action) {
    return switch (action.target) {
      BrideJourneyActionTarget.sleep => 'Sleep',
      BrideJourneyActionTarget.workout => 'Workout',
      BrideJourneyActionTarget.nutrition => 'Meals',
      BrideJourneyActionTarget.skincare => 'Skincare',
      BrideJourneyActionTarget.haircare => 'Hair',
      BrideJourneyActionTarget.checklist => 'Checklist',
      BrideJourneyActionTarget.healthReports => 'Health',
      BrideJourneyActionTarget.stress => 'Calm',
      BrideJourneyActionTarget.venues => 'Venues',
      BrideJourneyActionTarget.budget => 'Budget',
      BrideJourneyActionTarget.vitamins => 'Vitamins',
    };
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.phase;
    final left = widget.daysLeft;
    final accent = phase.accent;
    final total = phase.milestones.length;
    final tip = phase.quickTips.isNotEmpty ? phase.quickTips.first : null;

    // Unique tools only (by target), keep first 4 for simplicity.
    final tools = <BrideJourneyActionTarget, BrideJourneyAction>{};
    for (final action in phase.actions) {
      tools.putIfAbsent(action.target, () => action);
    }
    final toolList = tools.values.take(4).toList();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        title: Text(
          phase.title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          // Simple welcome card with illustration
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.softPink,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Column(
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    phase.image,
                    width: 120,
                    height: 120,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Center(
                      child: Icon(phase.icon, color: accent, size: 48),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  phase.guideTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  phase.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                if (left != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    left == 0
                        ? 'Your wedding day is here'
                        : '$left days to go · take it one step at a time',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Checklist — the main thing
          Text(
            'Your simple checklist',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$_doneCount of $total done — tap when you’re ready',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          for (final milestone in phase.milestones) ...[
            _MilestoneTile(
              title: milestone.title,
              icon: milestone.icon,
              accent: accent,
              done: _done[milestone.id] ?? false,
              onTap: () => _toggle(milestone),
            ),
            const SizedBox(height: 8),
          ],

          const SizedBox(height: 18),

          // Soft tool shortcuts
          const Text(
            'Need a little help?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Open a guide when you want support',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final action in toolList)
                _SimpleToolChip(
                  label: _toolLabel(action),
                  icon: action.icon,
                  color: BrideJourneyGuide.accentForTarget(action.target),
                  onTap: () => widget.onOpenTarget(action.target),
                ),
            ],
          ),

          if (tip != null) ...[
            const SizedBox(height: 22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.mistPink),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.favorite_rounded, size: 18, color: accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tip,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SimpleToolChip extends StatelessWidget {
  const _SimpleToolChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MilestoneTile extends StatelessWidget {
  const _MilestoneTile({
    required this.title,
    required this.icon,
    required this.accent,
    required this.done,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: done ? accent.withValues(alpha: 0.10) : AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: done ? accent.withValues(alpha: 0.3) : AppColors.mistPink,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: done
                      ? AppColors.iconHealth
                      : accent.withValues(alpha: 0.12),
                ),
                child: Icon(
                  done ? Icons.check_rounded : icon,
                  size: 18,
                  color: done ? AppColors.white : accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    height: 1.3,
                    color: AppColors.textDark,
                    decoration: done ? TextDecoration.lineThrough : null,
                    decorationColor: AppColors.textMuted,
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
