import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum BrideJourneyActionTarget {
  sleep,
  workout,
  nutrition,
  skincare,
  haircare,
  checklist,
  healthReports,
  stress,
  venues,
  budget,
  vitamins,
}

class BrideJourneyMilestone {
  const BrideJourneyMilestone({
    required this.id,
    required this.title,
    required this.icon,
  });

  final String id;
  final String title;
  final IconData icon;
}

class BrideJourneyAction {
  const BrideJourneyAction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.target,
    this.milestoneId,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final BrideJourneyActionTarget target;
  final String? milestoneId;
}

class BrideJourneyPhase {
  const BrideJourneyPhase({
    required this.id,
    required this.number,
    required this.title,
    required this.minDaysLeft,
    required this.maxDaysLeft,
    required this.windowLabel,
    required this.description,
    required this.guideTitle,
    required this.guideBody,
    required this.image,
    required this.icon,
    required this.accent,
    required this.milestones,
    required this.actions,
    required this.quickTips,
  });

  final String id;
  final int number;
  final String title;
  final int minDaysLeft;
  final int maxDaysLeft;
  final String windowLabel;
  final String description;
  final String guideTitle;
  final String guideBody;
  final String image;
  final IconData icon;
  final Color accent;
  final List<BrideJourneyMilestone> milestones;
  final List<BrideJourneyAction> actions;
  final List<String> quickTips;
}

/// Shared bridal journey content + helpers.
abstract final class BrideJourneyGuide {
  static const defaultChecklistTaskCount = 40;

  static Color accentForTarget(BrideJourneyActionTarget target) {
    return switch (target) {
      BrideJourneyActionTarget.sleep => AppColors.iconBaby,
      BrideJourneyActionTarget.workout => AppColors.iconHealth,
      BrideJourneyActionTarget.nutrition => const Color(0xFF66BB6A),
      BrideJourneyActionTarget.skincare => AppColors.iconMedicine,
      BrideJourneyActionTarget.haircare => const Color(0xFFD4A017),
      BrideJourneyActionTarget.checklist => AppColors.magenta,
      BrideJourneyActionTarget.healthReports => AppColors.iconBlue,
      BrideJourneyActionTarget.stress => AppColors.iconFamily,
      BrideJourneyActionTarget.venues => const Color(0xFF5BA8D9),
      BrideJourneyActionTarget.budget => const Color(0xFF5BA88A),
      BrideJourneyActionTarget.vitamins => AppColors.iconMedicine,
    };
  }

  static const phases = <BrideJourneyPhase>[
    BrideJourneyPhase(
      id: 'phase1',
      number: 1,
      title: 'Pre-Wedding Wellness',
      minDaysLeft: 61,
      maxDaysLeft: 9999,
      windowLabel: 'When 61+ days left',
      description: 'Build healthy habits and prepare your body & mind.',
      guideTitle: 'Focus on foundations',
      guideBody:
          'You still have good time. Lock sleep, water, gentle movement, and a health checkup so later weeks feel calmer.',
      image: 'assets/images/bride_journey_phase1.png',
      icon: Icons.favorite_outline_rounded,
      accent: AppColors.iconHealth,
      milestones: [
        BrideJourneyMilestone(
          id: 'p1_sleep',
          title: 'Set a steady sleep routine',
          icon: Icons.bedtime_outlined,
        ),
        BrideJourneyMilestone(
          id: 'p1_water',
          title: 'Drink water daily (6–8 glasses)',
          icon: Icons.water_drop_outlined,
        ),
        BrideJourneyMilestone(
          id: 'p1_move',
          title: 'Start gentle movement 3× / week',
          icon: Icons.self_improvement_rounded,
        ),
        BrideJourneyMilestone(
          id: 'p1_checkup',
          title: 'Book baseline health checkup',
          icon: Icons.health_and_safety_outlined,
        ),
      ],
      actions: [
        BrideJourneyAction(
          id: 'a1_sleep',
          title: 'Log tonight’s sleep plan',
          subtitle: 'Protect 7–8 hours',
          icon: Icons.bedtime_outlined,
          target: BrideJourneyActionTarget.sleep,
          milestoneId: 'p1_sleep',
        ),
        BrideJourneyAction(
          id: 'a1_move',
          title: 'Do a bridal workout',
          subtitle: '15–20 gentle minutes',
          icon: Icons.self_improvement_rounded,
          target: BrideJourneyActionTarget.workout,
          milestoneId: 'p1_move',
        ),
        BrideJourneyAction(
          id: 'a1_health',
          title: 'Review health reports',
          subtitle: 'Know which tests matter',
          icon: Icons.science_outlined,
          target: BrideJourneyActionTarget.healthReports,
          milestoneId: 'p1_checkup',
        ),
        BrideJourneyAction(
          id: 'a1_vitamins',
          title: 'Check vitamins guide',
          subtitle: 'Ask your doctor before starting',
          icon: Icons.medication_outlined,
          target: BrideJourneyActionTarget.vitamins,
        ),
      ],
      quickTips: [
        'Consistency beats intensity — small daily habits win.',
        'Book bloodwork early so there’s time for follow-ups.',
        'Hydration now supports energy and later bridal glow.',
      ],
    ),
    BrideJourneyPhase(
      id: 'phase2',
      number: 2,
      title: 'Beauty & Glow',
      minDaysLeft: 31,
      maxDaysLeft: 60,
      windowLabel: 'When 31–60 days left',
      description: 'Enhance your natural beauty inside and out.',
      guideTitle: 'Glow season',
      guideBody:
          'Best window for skincare consistency, hair care, and bridal nutrition — avoid last-minute product experiments.',
      image: 'assets/images/bride_journey_phase2.png',
      icon: Icons.spa_outlined,
      accent: AppColors.iconMedicine,
      milestones: [
        BrideJourneyMilestone(
          id: 'p2_skincare',
          title: 'Lock a simple skincare routine',
          icon: Icons.spa_outlined,
        ),
        BrideJourneyMilestone(
          id: 'p2_hair',
          title: 'Start weekly hair care habit',
          icon: Icons.face_retouching_natural,
        ),
        BrideJourneyMilestone(
          id: 'p2_nutrition',
          title: 'Follow bridal nutrition basics',
          icon: Icons.restaurant_rounded,
        ),
        BrideJourneyMilestone(
          id: 'p2_spf',
          title: 'Use SPF every morning',
          icon: Icons.wb_sunny_outlined,
        ),
      ],
      actions: [
        BrideJourneyAction(
          id: 'a2_skin',
          title: 'Open skincare guide',
          subtitle: 'Cleanse · moisturize · SPF',
          icon: Icons.spa_outlined,
          target: BrideJourneyActionTarget.skincare,
          milestoneId: 'p2_skincare',
        ),
        BrideJourneyAction(
          id: 'a2_hair',
          title: 'Review hair care tips',
          subtitle: 'Gentle wash + condition',
          icon: Icons.face_retouching_natural,
          target: BrideJourneyActionTarget.haircare,
          milestoneId: 'p2_hair',
        ),
        BrideJourneyAction(
          id: 'a2_food',
          title: 'Follow today’s meal plan',
          subtitle: 'Nourish from the inside',
          icon: Icons.restaurant_rounded,
          target: BrideJourneyActionTarget.nutrition,
          milestoneId: 'p2_nutrition',
        ),
        BrideJourneyAction(
          id: 'a2_workout',
          title: 'Keep a soft workout habit',
          subtitle: 'Posture & stamina',
          icon: Icons.fitness_center_outlined,
          target: BrideJourneyActionTarget.workout,
        ),
      ],
      quickTips: [
        'Patch-test anything new at least 2 weeks before events.',
        'Iron-rich meals help fight bridal-season fatigue.',
        'SPF every morning protects glow under fittings & outdoor functions.',
      ],
    ),
    BrideJourneyPhase(
      id: 'phase3',
      number: 3,
      title: 'Emotional Well-being',
      minDaysLeft: 15,
      maxDaysLeft: 30,
      windowLabel: 'When 15–30 days left',
      description: 'Stay positive, manage stress and feel your best.',
      guideTitle: 'Protect your calm',
      guideBody:
          'Planning peaks now. Use short breathing resets, boundaries, and partner check-ins so stress does not steal sleep.',
      image: 'assets/images/bride_journey_phase3.png',
      icon: Icons.psychology_alt_outlined,
      accent: AppColors.iconBaby,
      milestones: [
        BrideJourneyMilestone(
          id: 'p3_breathe',
          title: 'Practice a 2-min calm breath daily',
          icon: Icons.air_rounded,
        ),
        BrideJourneyMilestone(
          id: 'p3_boundary',
          title: 'Protect one phone-free evening',
          icon: Icons.phonelink_erase_outlined,
        ),
        BrideJourneyMilestone(
          id: 'p3_partner',
          title: 'Weekly check-in with partner',
          icon: Icons.favorite_border_rounded,
        ),
        BrideJourneyMilestone(
          id: 'p3_rest',
          title: 'Plan one full rest block weekly',
          icon: Icons.hotel_outlined,
        ),
      ],
      actions: [
        BrideJourneyAction(
          id: 'a3_stress',
          title: 'Open stress & sleep guide',
          subtitle: 'Calm tools for busy weeks',
          icon: Icons.psychology_alt_outlined,
          target: BrideJourneyActionTarget.stress,
          milestoneId: 'p3_breathe',
        ),
        BrideJourneyAction(
          id: 'a3_sleep',
          title: 'Track your sleep',
          subtitle: 'Notice patterns gently',
          icon: Icons.nightlight_round,
          target: BrideJourneyActionTarget.sleep,
          milestoneId: 'p3_rest',
        ),
        BrideJourneyAction(
          id: 'a3_budget',
          title: 'Review budget calmly',
          subtitle: 'Reduce money stress',
          icon: Icons.account_balance_wallet_outlined,
          target: BrideJourneyActionTarget.budget,
        ),
        BrideJourneyAction(
          id: 'a3_checklist',
          title: 'Trim wedding checklist',
          subtitle: 'One category at a time',
          icon: Icons.checklist_rounded,
          target: BrideJourneyActionTarget.checklist,
        ),
      ],
      quickTips: [
        'Delegate one wedding task this week — you don’t carry everything.',
        'A 4-in / 6-out breath before vendor calls can reset your body.',
        'Protect sleep like an appointment you cannot cancel.',
      ],
    ),
    BrideJourneyPhase(
      id: 'phase4',
      number: 4,
      title: 'Pre-Wedding Prep',
      minDaysLeft: 0,
      maxDaysLeft: 14,
      windowLabel: 'When 0–14 days left',
      description: 'Final preparation for your big day!',
      guideTitle: 'Final stretch',
      guideBody:
          'Keep routines simple. Finish checklist leftovers, beauty trials, day-of timeline, and your emergency kit — then rest.',
      image: 'assets/images/bride_journey_phase4.png',
      icon: Icons.checklist_rounded,
      accent: AppColors.magenta,
      milestones: [
        BrideJourneyMilestone(
          id: 'p4_checklist',
          title: 'Clear remaining wedding checklist items',
          icon: Icons.checklist_rounded,
        ),
        BrideJourneyMilestone(
          id: 'p4_trial',
          title: 'Complete makeup / hair trial',
          icon: Icons.brush_outlined,
        ),
        BrideJourneyMilestone(
          id: 'p4_timeline',
          title: 'Finalize day-of timeline',
          icon: Icons.schedule_outlined,
        ),
        BrideJourneyMilestone(
          id: 'p4_emergency',
          title: 'Pack bridal emergency kit',
          icon: Icons.medical_services_outlined,
        ),
      ],
      actions: [
        BrideJourneyAction(
          id: 'a4_checklist',
          title: 'Finish wedding checklist',
          subtitle: 'Close open categories',
          icon: Icons.checklist_rtl_rounded,
          target: BrideJourneyActionTarget.checklist,
          milestoneId: 'p4_checklist',
        ),
        BrideJourneyAction(
          id: 'a4_venues',
          title: 'Confirm venue notes',
          subtitle: 'Shortlist & logistics',
          icon: Icons.location_city_rounded,
          target: BrideJourneyActionTarget.venues,
        ),
        BrideJourneyAction(
          id: 'a4_skin',
          title: 'Keep skincare boring',
          subtitle: 'No new products now',
          icon: Icons.spa_outlined,
          target: BrideJourneyActionTarget.skincare,
          milestoneId: 'p4_trial',
        ),
        BrideJourneyAction(
          id: 'a4_stress',
          title: 'Use a calm reset',
          subtitle: '2 minutes is enough',
          icon: Icons.self_improvement_rounded,
          target: BrideJourneyActionTarget.stress,
        ),
      ],
      quickTips: [
        'No new skincare experiments in the final week.',
        'Pack snacks, meds, safety pins, and blotting papers early.',
        'Write a simple day-of timeline and share it with one trusted person.',
      ],
    ),
  ];

  static BrideJourneyPhase phaseForDaysLeft(int? daysLeft) {
    if (daysLeft == null) return phases.first;
    for (final phase in phases) {
      if (daysLeft >= phase.minDaysLeft && daysLeft <= phase.maxDaysLeft) {
        return phase;
      }
    }
    return phases.last;
  }

  static BrideJourneyPhase? nextPhaseAfter(BrideJourneyPhase current) {
    final i = phases.indexWhere((p) => p.id == current.id);
    if (i == -1 || i >= phases.length - 1) return null;
    return phases[i + 1];
  }

  static String tipForDaysLeft(int? daysLeft) {
    if (daysLeft == null) {
      return 'Add your wedding date to unlock countdown-based guidance.';
    }
    final phase = phaseForDaysLeft(daysLeft);
    final tips = phase.quickTips;
    if (tips.isEmpty) return phase.guideBody;
    return tips[daysLeft % tips.length];
  }

  /// Prioritize incomplete milestone-linked actions, then other phase actions.
  static List<BrideJourneyAction> todayActions({
    required BrideJourneyPhase phase,
    required Map<String, bool> milestones,
    int limit = 3,
  }) {
    final incomplete = <BrideJourneyAction>[];
    final other = <BrideJourneyAction>[];
    for (final action in phase.actions) {
      final mid = action.milestoneId;
      if (mid != null && milestones[mid] != true) {
        incomplete.add(action);
      } else {
        other.add(action);
      }
    }
    return [...incomplete, ...other].take(limit).toList();
  }

  static int readinessPercent({
    required Map<String, bool> milestones,
    required int checklistDone,
    required int checklistTotal,
    required int healthPercent,
  }) {
    var milestoneDone = 0;
    var milestoneTotal = 0;
    for (final phase in phases) {
      for (final m in phase.milestones) {
        milestoneTotal++;
        if (milestones[m.id] == true) milestoneDone++;
      }
    }
    final milestonePct =
        milestoneTotal == 0 ? 0.0 : milestoneDone / milestoneTotal;
    final checklistPct = checklistTotal <= 0
        ? 0.0
        : (checklistDone / checklistTotal).clamp(0.0, 1.0);
    final healthPct = (healthPercent.clamp(0, 100)) / 100.0;
    final combined =
        (milestonePct * 0.45) + (checklistPct * 0.35) + (healthPct * 0.20);
    return (combined.clamp(0.0, 1.0) * 100).round();
  }
}
