import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'miscarriage_recovery_timeline_screen.dart';

enum _StepStatus { completed, active, locked }

class _JourneyStep {
  const _JourneyStep({
    required this.number,
    required this.title,
    required this.period,
    required this.description,
    required this.icon,
    required this.status,
  });

  final int number;
  final String title;
  final String period;
  final String description;
  final IconData icon;
  final _StepStatus status;
}

/// Recovery journey timeline — gentle healing steps.
class MiscarriageJourneyScreen extends StatelessWidget {
  const MiscarriageJourneyScreen({super.key, this.embedded = false});

  final bool embedded;

  static const _steps = [
    _JourneyStep(
      number: 1,
      title: 'Rest & Care',
      period: 'Weeks 1 - 2',
      description: 'Focus on rest, bleeding care and take medicines.',
      icon: Icons.favorite_rounded,
      status: _StepStatus.completed,
    ),
    _JourneyStep(
      number: 2,
      title: 'Physical Healing',
      period: 'Weeks 3 - 4',
      description: 'Light activities, good nutrition and hydration.',
      icon: Icons.eco_rounded,
      status: _StepStatus.completed,
    ),
    _JourneyStep(
      number: 3,
      title: 'Emotional Healing',
      period: 'Month 2 - 3',
      description: 'Take care of your mind and emotions.',
      icon: Icons.favorite_border_rounded,
      status: _StepStatus.active,
    ),
    _JourneyStep(
      number: 4,
      title: 'Strength & Growth',
      period: 'Month 4 - 6',
      description: 'Rebuild strength and confidence.',
      icon: Icons.local_florist_rounded,
      status: _StepStatus.locked,
    ),
    _JourneyStep(
      number: 5,
      title: 'Future Planning',
      period: "When You're Ready",
      description: 'Prepare for a healthy future.',
      icon: Icons.child_care_rounded,
      status: _StepStatus.locked,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        if (!embedded)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  color: AppColors.textDark,
                ),
                const Expanded(
                  child: Column(
                    children: [
                      Text(
                        'Your Recovery Journey',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Gentle steps to help you heal',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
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
        if (!embedded) const SizedBox(height: 12),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              for (var i = 0; i < _steps.length; i++)
                _JourneyStepTile(
                  step: _steps[i],
                  isLast: i == _steps.length - 1,
                  nextStatus: i < _steps.length - 1
                      ? _steps[i + 1].status
                      : null,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            MiscarriageRecoveryTimelineScreen(initialIndex: i),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 8),
              const _EncouragementCard(),
            ],
          ),
        ),
      ],
    );

    if (embedded) {
      return ColoredBox(color: AppColors.softPink, child: content);
    }

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(child: content),
    );
  }
}

class _JourneyStepTile extends StatelessWidget {
  const _JourneyStepTile({
    required this.step,
    required this.isLast,
    this.nextStatus,
    this.onTap,
  });

  final _JourneyStep step;
  final bool isLast;
  final _StepStatus? nextStatus;
  final VoidCallback? onTap;

  Color get _accent {
    switch (step.status) {
      case _StepStatus.completed:
        return AppColors.iconHealth;
      case _StepStatus.active:
        return AppColors.magenta;
      case _StepStatus.locked:
        return AppColors.skipGrey;
    }
  }

  Color get _lineColor {
    if (step.status == _StepStatus.completed &&
        nextStatus == _StepStatus.active) {
      return AppColors.magenta;
    }
    if (step.status == _StepStatus.completed) {
      return AppColors.iconHealth;
    }
    if (step.status == _StepStatus.active) {
      return AppColors.mistPink;
    }
    return AppColors.mistPink.withValues(alpha: 0.7);
  }

  @override
  Widget build(BuildContext context) {
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 44,
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: step.status == _StepStatus.locked
                      ? AppColors.mistPink.withValues(alpha: 0.45)
                      : _accent.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(step.icon, color: _accent, size: 22),
              ),
              if (!isLast)
                Container(
                  width: 2.5,
                  height: 56,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: _lineColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 8, top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${step.number}. ${step.title}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: step.status == _StepStatus.locked
                        ? AppColors.textMuted
                        : AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  step.period,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  step.description,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: step.status == _StepStatus.locked
                        ? AppColors.skipGrey
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _StatusBadge(status: step.status),
        ),
      ],
    );

    if (step.status == _StepStatus.active) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(16),
            ),
            child: content,
          ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          child: content,
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final _StepStatus status;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case _StepStatus.completed:
        return Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            color: AppColors.iconHealth,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            color: AppColors.white,
            size: 16,
          ),
        );
      case _StepStatus.active:
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.magenta, width: 2.5),
          ),
        );
      case _StepStatus.locked:
        return const Icon(
          Icons.lock_outline_rounded,
          size: 20,
          color: AppColors.skipGrey,
        );
    }
  }
}

class _EncouragementCard extends StatelessWidget {
  const _EncouragementCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [AppColors.blush, AppColors.mistPink.withValues(alpha: 0.55)],
        ),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Every woman heals differently.\nBe kind to yourself.',
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: AppColors.burgundy,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 72,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 4,
                  bottom: 6,
                  child: Icon(
                    Icons.eco_rounded,
                    size: 18,
                    color: AppColors.magenta.withValues(alpha: 0.45),
                  ),
                ),
                Positioned(
                  right: 2,
                  bottom: 8,
                  child: Icon(
                    Icons.local_florist_rounded,
                    size: 16,
                    color: AppColors.magenta.withValues(alpha: 0.4),
                  ),
                ),
                Icon(
                  Icons.favorite_rounded,
                  size: 42,
                  color: AppColors.magenta.withValues(alpha: 0.9),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
