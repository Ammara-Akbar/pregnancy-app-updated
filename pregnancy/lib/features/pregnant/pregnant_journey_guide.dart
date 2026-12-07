import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum PregnantJourneyActionTarget {
  checkups,
  vitamins,
  diet,
  water,
  gentleMove,
  kicks,
  symptoms,
  hospitalBag,
  birthPlan,
  plan,
}

class PregnantJourneyMilestone {
  const PregnantJourneyMilestone({
    required this.id,
    required this.title,
    required this.weekLabel,
    required this.icon,
  });

  final String id;
  final String title;
  final String weekLabel;
  final IconData icon;
}

class PregnantJourneyAction {
  const PregnantJourneyAction({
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
  final PregnantJourneyActionTarget target;
  final String? milestoneId;
}

class PregnantJourneyPhase {
  const PregnantJourneyPhase({
    required this.id,
    required this.number,
    required this.title,
    required this.minWeek,
    required this.maxWeek,
    required this.windowLabel,
    required this.description,
    required this.guideTitle,
    required this.guideBody,
    required this.icon,
    required this.accent,
    required this.milestones,
    required this.actions,
    required this.quickTips,
  });

  final String id;
  final int number;
  final String title;
  final int minWeek;
  final int maxWeek;
  final String windowLabel;
  final String description;
  final String guideTitle;
  final String guideBody;
  final IconData icon;
  final Color accent;
  final List<PregnantJourneyMilestone> milestones;
  final List<PregnantJourneyAction> actions;
  final List<String> quickTips;
}

/// Shared pregnancy journey content + helpers (trimester phases).
abstract final class PregnantJourneyGuide {
  static Color accentForTarget(PregnantJourneyActionTarget target) {
    return switch (target) {
      PregnantJourneyActionTarget.checkups => AppColors.iconMedicine,
      PregnantJourneyActionTarget.vitamins => AppColors.iconMedicine,
      PregnantJourneyActionTarget.diet => const Color(0xFF66BB6A),
      PregnantJourneyActionTarget.water => AppColors.iconBlue,
      PregnantJourneyActionTarget.gentleMove => AppColors.iconHealth,
      PregnantJourneyActionTarget.kicks => AppColors.magenta,
      PregnantJourneyActionTarget.symptoms => AppColors.iconFamily,
      PregnantJourneyActionTarget.hospitalBag => AppColors.iconBaby,
      PregnantJourneyActionTarget.birthPlan => AppColors.burgundy,
      PregnantJourneyActionTarget.plan => AppColors.magenta,
    };
  }

  static const phases = <PregnantJourneyPhase>[
    PregnantJourneyPhase(
      id: 't1',
      number: 1,
      title: '1st Trimester',
      minWeek: 1,
      maxWeek: 13,
      windowLabel: 'Weeks 1–13',
      description: 'Foundations: prenatal care, rest, and gentle habits.',
      guideTitle: 'Settle into care',
      guideBody:
          'Confirm prenatal vitamins, book early checkups, and keep meals soft and steady. Rest when your body asks.',
      icon: Icons.spa_outlined,
      accent: AppColors.iconHealth,
      milestones: [
        PregnantJourneyMilestone(
          id: 't1_doctor',
          title: 'Book first prenatal visit',
          weekLabel: 'Week 6–10',
          icon: Icons.medical_services_outlined,
        ),
        PregnantJourneyMilestone(
          id: 't1_vitamins',
          title: 'Start prenatal vitamins',
          weekLabel: 'Week 4+',
          icon: Icons.medication_outlined,
        ),
        PregnantJourneyMilestone(
          id: 't1_hydration',
          title: 'Build a water habit',
          weekLabel: 'Daily',
          icon: Icons.water_drop_outlined,
        ),
        PregnantJourneyMilestone(
          id: 't1_nt_scan',
          title: 'Plan NT / early scan',
          weekLabel: 'Week 11–14',
          icon: Icons.health_and_safety_outlined,
        ),
      ],
      actions: [
        PregnantJourneyAction(
          id: 'a1_checkups',
          title: 'Open checkups',
          subtitle: 'Track upcoming visits',
          icon: Icons.medical_services_outlined,
          target: PregnantJourneyActionTarget.checkups,
          milestoneId: 't1_doctor',
        ),
        PregnantJourneyAction(
          id: 'a1_vitamins',
          title: 'Vitamins guide',
          subtitle: 'Ask your doctor first',
          icon: Icons.medication_outlined,
          target: PregnantJourneyActionTarget.vitamins,
          milestoneId: 't1_vitamins',
        ),
        PregnantJourneyAction(
          id: 'a1_water',
          title: 'Log water',
          subtitle: 'Small sips add up',
          icon: Icons.water_drop_outlined,
          target: PregnantJourneyActionTarget.water,
          milestoneId: 't1_hydration',
        ),
        PregnantJourneyAction(
          id: 'a1_diet',
          title: 'Trimester meals',
          subtitle: 'Gentle, nourishing foods',
          icon: Icons.restaurant_rounded,
          target: PregnantJourneyActionTarget.diet,
        ),
      ],
      quickTips: [
        'Nausea often eases with small frequent meals.',
        'Call your clinician for severe pain, bleeding, or fever.',
        'Folate support matters most early — ask your doctor.',
      ],
    ),
    PregnantJourneyPhase(
      id: 't2',
      number: 2,
      title: '2nd Trimester',
      minWeek: 14,
      maxWeek: 27,
      windowLabel: 'Weeks 14–27',
      description: 'Growth season — scans, movement, and energy.',
      guideTitle: 'Grow with comfort',
      guideBody:
          'Many feel better now. Keep checkups, notice early movements, and stay gently active if your clinician agrees.',
      icon: Icons.favorite_outline_rounded,
      accent: AppColors.magenta,
      milestones: [
        PregnantJourneyMilestone(
          id: 't2_anomaly',
          title: 'Anomaly / anatomy scan',
          weekLabel: 'Week 18–22',
          icon: Icons.health_and_safety_outlined,
        ),
        PregnantJourneyMilestone(
          id: 't2_movements',
          title: "Notice baby's movements",
          weekLabel: 'Week 16–22',
          icon: Icons.child_care_rounded,
        ),
        PregnantJourneyMilestone(
          id: 't2_glucose',
          title: 'Glucose screening plan',
          weekLabel: 'Week 24–28',
          icon: Icons.bloodtype_outlined,
        ),
        PregnantJourneyMilestone(
          id: 't2_move',
          title: 'Gentle movement routine',
          weekLabel: 'Weekly',
          icon: Icons.self_improvement_rounded,
        ),
      ],
      actions: [
        PregnantJourneyAction(
          id: 'a2_checkups',
          title: 'Checkup schedule',
          subtitle: 'Keep scans on track',
          icon: Icons.event_available_outlined,
          target: PregnantJourneyActionTarget.checkups,
          milestoneId: 't2_anomaly',
        ),
        PregnantJourneyAction(
          id: 'a2_kicks',
          title: 'Kick awareness',
          subtitle: 'Learn your baby’s pattern',
          icon: Icons.child_care_rounded,
          target: PregnantJourneyActionTarget.kicks,
          milestoneId: 't2_movements',
        ),
        PregnantJourneyAction(
          id: 'a2_move',
          title: 'Gentle movement',
          subtitle: 'Soft stretches & walks',
          icon: Icons.self_improvement_rounded,
          target: PregnantJourneyActionTarget.gentleMove,
          milestoneId: 't2_move',
        ),
        PregnantJourneyAction(
          id: 'a2_symptoms',
          title: 'Symptoms guide',
          subtitle: 'What’s common vs urgent',
          icon: Icons.healing_outlined,
          target: PregnantJourneyActionTarget.symptoms,
        ),
      ],
      quickTips: [
        'A side-lying rest can ease back pressure.',
        'Track movement patterns once you feel them regularly.',
        'Ask about glucose screening timing at your next visit.',
      ],
    ),
    PregnantJourneyPhase(
      id: 't3',
      number: 3,
      title: '3rd Trimester',
      minWeek: 28,
      maxWeek: 36,
      windowLabel: 'Weeks 28–36',
      description: 'Prepare calmly for birth and baby care.',
      guideTitle: 'Prepare with ease',
      guideBody:
          'Pack essentials early, draft a simple birth plan, and keep kick checks. Rest is productive work now.',
      icon: Icons.nightlight_round,
      accent: AppColors.iconBaby,
      milestones: [
        PregnantJourneyMilestone(
          id: 't3_growth',
          title: 'Growth / third-trimester scan',
          weekLabel: 'Week 28–36',
          icon: Icons.monitor_heart_outlined,
        ),
        PregnantJourneyMilestone(
          id: 't3_bag',
          title: 'Start hospital bag list',
          weekLabel: 'Week 30+',
          icon: Icons.luggage_outlined,
        ),
        PregnantJourneyMilestone(
          id: 't3_birth',
          title: 'Draft birth preferences',
          weekLabel: 'Week 32+',
          icon: Icons.edit_note_rounded,
        ),
        PregnantJourneyMilestone(
          id: 't3_kicks',
          title: 'Daily kick checks',
          weekLabel: 'Daily',
          icon: Icons.touch_app_outlined,
        ),
      ],
      actions: [
        PregnantJourneyAction(
          id: 'a3_bag',
          title: 'Hospital bag',
          subtitle: 'Pack a little each week',
          icon: Icons.luggage_outlined,
          target: PregnantJourneyActionTarget.hospitalBag,
          milestoneId: 't3_bag',
        ),
        PregnantJourneyAction(
          id: 'a3_birth',
          title: 'Birth plan',
          subtitle: 'Keep it flexible',
          icon: Icons.edit_note_rounded,
          target: PregnantJourneyActionTarget.birthPlan,
          milestoneId: 't3_birth',
        ),
        PregnantJourneyAction(
          id: 'a3_kicks',
          title: 'Kick counter',
          subtitle: 'Know today’s pattern',
          icon: Icons.touch_app_outlined,
          target: PregnantJourneyActionTarget.kicks,
          milestoneId: 't3_kicks',
        ),
        PregnantJourneyAction(
          id: 'a3_plan',
          title: "Today's plan",
          subtitle: 'Small daily wins',
          icon: Icons.checklist_rounded,
          target: PregnantJourneyActionTarget.plan,
        ),
      ],
      quickTips: [
        'Pack documents and chargers before clothing extras.',
        'Practice slow breathing for practice contractions.',
        'Ask when to call about reduced movements.',
      ],
    ),
    PregnantJourneyPhase(
      id: 'delivery',
      number: 4,
      title: 'Delivery Prep',
      minWeek: 37,
      maxWeek: 42,
      windowLabel: 'Weeks 37–42',
      description: 'Final stretch — calm routines and clear next steps.',
      guideTitle: 'Almost there',
      guideBody:
          'Confirm hospital routes, finalize bag, and rest when you can. Trust your care team for timing decisions.',
      icon: Icons.celebration_outlined,
      accent: AppColors.iconMedicine,
      milestones: [
        PregnantJourneyMilestone(
          id: 'd_bag_ready',
          title: 'Hospital bag ready',
          weekLabel: 'Week 37+',
          icon: Icons.luggage_outlined,
        ),
        PregnantJourneyMilestone(
          id: 'd_contacts',
          title: 'Emergency contacts shared',
          weekLabel: 'Week 37+',
          icon: Icons.contact_phone_outlined,
        ),
        PregnantJourneyMilestone(
          id: 'd_route',
          title: 'Route to hospital planned',
          weekLabel: 'Week 37+',
          icon: Icons.map_outlined,
        ),
        PregnantJourneyMilestone(
          id: 'd_rest',
          title: 'Rest & hydration plan',
          weekLabel: 'Daily',
          icon: Icons.bedtime_outlined,
        ),
      ],
      actions: [
        PregnantJourneyAction(
          id: 'ad_bag',
          title: 'Review hospital bag',
          subtitle: 'Last checks',
          icon: Icons.luggage_outlined,
          target: PregnantJourneyActionTarget.hospitalBag,
          milestoneId: 'd_bag_ready',
        ),
        PregnantJourneyAction(
          id: 'ad_birth',
          title: 'Birth preferences',
          subtitle: 'Share with your partner',
          icon: Icons.edit_note_rounded,
          target: PregnantJourneyActionTarget.birthPlan,
        ),
        PregnantJourneyAction(
          id: 'ad_water',
          title: 'Stay hydrated',
          subtitle: 'Sip through the day',
          icon: Icons.water_drop_outlined,
          target: PregnantJourneyActionTarget.water,
          milestoneId: 'd_rest',
        ),
        PregnantJourneyAction(
          id: 'ad_checkups',
          title: 'Upcoming visits',
          subtitle: 'Know when to go in',
          icon: Icons.medical_services_outlined,
          target: PregnantJourneyActionTarget.checkups,
        ),
      ],
      quickTips: [
        'Keep a packed bag by the door.',
        'Save clinic and hospital numbers on favorites.',
        'Rest counts — naps are part of prep.',
      ],
    ),
  ];

  static PregnantJourneyPhase phaseForWeek(int weeks) {
    final w = weeks.clamp(1, 42);
    for (final phase in phases) {
      if (w >= phase.minWeek && w <= phase.maxWeek) return phase;
    }
    return phases.last;
  }

  static PregnantJourneyPhase? nextPhaseAfter(PregnantJourneyPhase current) {
    final i = phases.indexWhere((p) => p.id == current.id);
    if (i == -1 || i >= phases.length - 1) return null;
    return phases[i + 1];
  }

  static String tipForWeek(int weeks) {
    final phase = phaseForWeek(weeks);
    final tips = phase.quickTips;
    if (tips.isEmpty) return phase.guideBody;
    return tips[weeks % tips.length];
  }

  static List<PregnantJourneyAction> todayActions({
    required PregnantJourneyPhase phase,
    required Map<String, bool> milestones,
    int limit = 3,
  }) {
    final incomplete = <PregnantJourneyAction>[];
    final other = <PregnantJourneyAction>[];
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

  static List<PregnantJourneyMilestone> upcomingMilestones({
    required int weeks,
    required Map<String, bool> done,
    int limit = 4,
  }) {
    final phase = phaseForWeek(weeks);
    final next = nextPhaseAfter(phase);
    final list = <PregnantJourneyMilestone>[
      ...phase.milestones,
      if (next != null) ...next.milestones,
    ];
    final pending = list.where((m) => done[m.id] != true).toList();
    if (pending.isNotEmpty) return pending.take(limit).toList();
    return list.take(limit).toList();
  }
}
