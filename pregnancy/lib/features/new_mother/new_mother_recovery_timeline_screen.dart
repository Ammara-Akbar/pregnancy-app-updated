import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'new_mother_recovery_timeline_details_screen.dart';

enum _TimelineSubject { mother, baby }

class _TimelineMilestone {
  const _TimelineMilestone({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
    this.dayRange,
  });

  final String id;
  final String title;
  final String subtitle;
  final _MilestoneStatus status;
  final String? dayRange;
}

enum _MilestoneStatus { done, active, upcoming }

/// Recovery Timeline — Mother / Baby weekly milestones.
class NewMotherRecoveryTimelineScreen extends StatefulWidget {
  const NewMotherRecoveryTimelineScreen({
    super.key,
    required this.daysPostpartum,
  });

  final int daysPostpartum;

  @override
  State<NewMotherRecoveryTimelineScreen> createState() =>
      _NewMotherRecoveryTimelineScreenState();
}

class _NewMotherRecoveryTimelineScreenState
    extends State<NewMotherRecoveryTimelineScreen> {
  _TimelineSubject _subject = _TimelineSubject.mother;

  int get _currentWeek => ((widget.daysPostpartum - 1) ~/ 7) + 1;

  List<_TimelineMilestone> get _motherMilestones => [
        const _TimelineMilestone(
          id: 'w1',
          title: 'Week 1',
          subtitle: 'Rest, bleeding care, and bonding with baby.',
          status: _MilestoneStatus.done,
          dayRange: '1–7 Days',
        ),
        const _TimelineMilestone(
          id: 'w2',
          title: 'Week 2',
          subtitle: 'Gentle recovery and short walks as you feel ready.',
          status: _MilestoneStatus.done,
          dayRange: '8–14 Days',
        ),
        _TimelineMilestone(
          id: 'w3',
          title: 'Week 3',
          subtitle: 'Body healing, light activity and strength building.',
          status: _currentWeek >= 3
              ? (_currentWeek == 3
                  ? _MilestoneStatus.active
                  : _MilestoneStatus.done)
              : _MilestoneStatus.upcoming,
          dayRange: '15–21 Days',
        ),
        _TimelineMilestone(
          id: 'w4',
          title: 'Week 4',
          subtitle: 'More energy, continued pelvic floor work.',
          status: _currentWeek > 4
              ? _MilestoneStatus.done
              : (_currentWeek == 4
                  ? _MilestoneStatus.active
                  : _MilestoneStatus.upcoming),
          dayRange: '22–28 Days',
        ),
        _TimelineMilestone(
          id: 'm2',
          title: 'Month 2',
          subtitle: 'Rebuild strength and follow your checkup plan.',
          status: _currentWeek >= 8
              ? _MilestoneStatus.active
              : _MilestoneStatus.upcoming,
        ),
        const _TimelineMilestone(
          id: 'm3',
          title: 'Month 3',
          subtitle: 'Steady recovery and return to longer activity.',
          status: _MilestoneStatus.upcoming,
        ),
      ];

  List<_TimelineMilestone> get _babyMilestones => [
        const _TimelineMilestone(
          id: 'bw1',
          title: 'Week 1',
          subtitle: 'Feeding rhythm, sleep clusters, frequent diapers.',
          status: _MilestoneStatus.done,
          dayRange: '1–7 Days',
        ),
        const _TimelineMilestone(
          id: 'bw2',
          title: 'Week 2',
          subtitle: 'Growth spurts and longer wake windows.',
          status: _MilestoneStatus.done,
          dayRange: '8–14 Days',
        ),
        _TimelineMilestone(
          id: 'bw3',
          title: 'Week 3',
          subtitle: 'More alert periods and stronger feeding cues.',
          status: _currentWeek >= 3
              ? (_currentWeek == 3
                  ? _MilestoneStatus.active
                  : _MilestoneStatus.done)
              : _MilestoneStatus.upcoming,
          dayRange: '15–21 Days',
        ),
        _TimelineMilestone(
          id: 'bw4',
          title: 'Week 4',
          subtitle: 'Social smiles may begin; track growth steadily.',
          status: _currentWeek > 4
              ? _MilestoneStatus.done
              : (_currentWeek == 4
                  ? _MilestoneStatus.active
                  : _MilestoneStatus.upcoming),
          dayRange: '22–28 Days',
        ),
        const _TimelineMilestone(
          id: 'bm2',
          title: 'Month 2',
          subtitle: 'Vaccinations and developmental check-in.',
          status: _MilestoneStatus.upcoming,
        ),
        const _TimelineMilestone(
          id: 'bm3',
          title: 'Month 3',
          subtitle: 'Stronger head control and longer play time.',
          status: _MilestoneStatus.upcoming,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final milestones =
        _subject == _TimelineSubject.mother ? _motherMilestones : _babyMilestones;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppColors.textDark,
                  ),
                  const Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Recovery Timeline',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Know what to expect and follow your plan',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SubjectToggle(
                subject: _subject,
                onChanged: (s) => setState(() => _subject = s),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  for (var i = 0; i < milestones.length; i++)
                    _TimelineTile(
                      milestone: milestones[i],
                      index: i,
                      isLast: i == milestones.length - 1,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NewMotherRecoveryTimelineDetailsScreen(
                              milestoneId: milestones[i].id,
                              title: milestones[i].title,
                              dayRange: milestones[i].dayRange,
                              subtitle: milestones[i].subtitle,
                              isBaby: _subject == _TimelineSubject.baby,
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.mistPink),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: Color(0xFFE04545),
                          size: 22,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Note: Every mother’s journey is unique. Listen to your body and take small steps.',
                            style: TextStyle(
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectToggle extends StatelessWidget {
  const _SubjectToggle({
    required this.subject,
    required this.onChanged,
  });

  final _TimelineSubject subject;
  final ValueChanged<_TimelineSubject> onChanged;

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
          Expanded(
            child: _ToggleChip(
              label: 'Mother',
              selected: subject == _TimelineSubject.mother,
              onTap: () => onChanged(_TimelineSubject.mother),
            ),
          ),
          Expanded(
            child: _ToggleChip(
              label: 'Baby',
              selected: subject == _TimelineSubject.baby,
              onTap: () => onChanged(_TimelineSubject.baby),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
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
      color: selected ? AppColors.magenta : Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({
    required this.milestone,
    required this.index,
    required this.isLast,
    required this.onTap,
  });

  final _TimelineMilestone milestone;
  final int index;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = milestone.status == _MilestoneStatus.active;
    final done = milestone.status == _MilestoneStatus.done;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                _TimelineNode(
                  index: index,
                  status: milestone.status,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      color: done || active
                          ? AppColors.magenta.withValues(alpha: 0.55)
                          : AppColors.mistPink,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: Material(
                color: active ? AppColors.blush : AppColors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: active
                            ? AppColors.magenta
                            : AppColors.mistPink.withValues(alpha: 0.85),
                        width: active ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          milestone.dayRange == null
                              ? milestone.title
                              : '${milestone.title} (${milestone.dayRange})',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: done || active
                                ? AppColors.textDark
                                : AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          milestone.subtitle,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                            color: done || active
                                ? AppColors.textDark
                                : AppColors.textMuted,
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

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.index,
    required this.status,
  });

  final int index;
  final _MilestoneStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == _MilestoneStatus.done) {
      return Container(
        width: 28,
        height: 28,
        decoration: const BoxDecoration(
          color: AppColors.magenta,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, color: AppColors.white, size: 16),
      );
    }

    if (status == _MilestoneStatus.active) {
      return Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.magenta,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.magenta.withValues(alpha: 0.35),
              blurRadius: 8,
            ),
          ],
        ),
        child: Center(
          child: Text(
            '${index + 1}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
            ),
          ),
        ),
      );
    }

    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.mistPink, width: 2),
      ),
      child: Center(
        child: Text(
          '${index + 1}',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.skipGrey,
          ),
        ),
      ),
    );
  }
}
