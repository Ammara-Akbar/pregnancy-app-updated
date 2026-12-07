import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum PregnantWeekFocusTarget {
  water,
  gentleMove,
  kickAwareness,
  kickCounter,
  breathing,
  vitamins,
  hospitalBag,
  diet,
}

class PregnantWeekFocusItem {
  const PregnantWeekFocusItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.icon,
    required this.imageAsset,
    required this.color,
    required this.background,
    required this.target,
  });

  final String id;
  final String title;
  final String subtitle;
  final String detail;
  final IconData icon;
  final String imageAsset;
  final Color color;
  final Color background;
  final PregnantWeekFocusTarget target;
}

class PregnantWeekFocusSet {
  const PregnantWeekFocusSet({
    required this.weekLabel,
    required this.headline,
    required this.items,
  });

  final String weekLabel;
  final String headline;
  final List<PregnantWeekFocusItem> items;
}

/// Week-aware “This week” focus cards for pregnancy home.
abstract final class PregnantWeekFocus {
  static PregnantWeekFocusSet forWeek(int weeks) {
    final w = weeks.clamp(1, 42);
    if (w <= 13) return _trimester1(w);
    if (w <= 19) return _earlySecond(w);
    if (w <= 27) return _lateSecond(w);
    if (w <= 36) return _earlyThird(w);
    return _lateThird(w);
  }

  static PregnantWeekFocusSet _trimester1(int w) {
    return PregnantWeekFocusSet(
      weekLabel: 'Week $w · 1st trimester',
      headline: 'Keep things soft — rest, water, and light movement.',
      items: const [
        PregnantWeekFocusItem(
          id: 't1_rest',
          title: 'Rest & hydrate',
          subtitle: 'Sip through the day',
          detail:
              'In early pregnancy, nausea and fatigue are common. Aim for '
              'steady sips of water and short rests instead of long gaps.',
          icon: Icons.water_drop_outlined,
          imageAsset: 'assets/images/week_focus_hydrate.png',
          color: AppColors.iconBlue,
          background: Color(0xFFE8F2FA),
          target: PregnantWeekFocusTarget.water,
        ),
        PregnantWeekFocusItem(
          id: 't1_move',
          title: 'Soft stretch',
          subtitle: '5–10 calm minutes',
          detail:
              'Short walks and neck/shoulder rolls help energy without '
              'overdoing it. Stop if you feel dizzy or unwell.',
          icon: Icons.self_improvement_rounded,
          imageAsset: 'assets/images/week_focus_stretch.png',
          color: AppColors.iconHealth,
          background: Color(0xFFE8F5EE),
          target: PregnantWeekFocusTarget.gentleMove,
        ),
      ],
    );
  }

  static PregnantWeekFocusSet _earlySecond(int w) {
    return PregnantWeekFocusSet(
      weekLabel: 'Week $w · early 2nd trimester',
      headline: 'Energy often rises — notice early flutters and keep moving gently.',
      items: const [
        PregnantWeekFocusItem(
          id: 't2e_kick',
          title: 'Early flutters',
          subtitle: 'Learn the feeling',
          detail:
              'Between weeks 16–22 many people feel early movements. Quieter '
              'moments after meals are a good time to notice them.',
          icon: Icons.favorite_outline,
          imageAsset: 'assets/images/week_focus_flutters.png',
          color: AppColors.magenta,
          background: AppColors.blush,
          target: PregnantWeekFocusTarget.kickAwareness,
        ),
        PregnantWeekFocusItem(
          id: 't2e_move',
          title: 'Gentle move',
          subtitle: 'Walk or stretch',
          detail:
              'A comfortable walk or prenatal stretch supports mood and '
              'circulation. Keep a pace where you can still talk easily.',
          icon: Icons.self_improvement_rounded,
          imageAsset: 'assets/images/week_focus_stretch.png',
          color: AppColors.iconHealth,
          background: Color(0xFFE8F5EE),
          target: PregnantWeekFocusTarget.gentleMove,
        ),
      ],
    );
  }

  static PregnantWeekFocusSet _lateSecond(int w) {
    return PregnantWeekFocusSet(
      weekLabel: 'Week $w · 2nd trimester',
      headline: 'Movements get clearer — build a gentle daily rhythm.',
      items: const [
        PregnantWeekFocusItem(
          id: 't2_kick',
          title: 'Kick awareness',
          subtitle: 'Notice patterns',
          detail:
              'Getting familiar with your baby’s usual pattern now makes it '
              'easier to spot changes later in pregnancy.',
          icon: Icons.favorite_outline,
          imageAsset: 'assets/images/week_focus_kicks.png',
          color: AppColors.magenta,
          background: AppColors.blush,
          target: PregnantWeekFocusTarget.kickAwareness,
        ),
        PregnantWeekFocusItem(
          id: 't2_move',
          title: 'Strength & stretch',
          subtitle: 'Support your back',
          detail:
              'Pelvic tilts and side stretches can ease back pressure as your '
              'bump grows. Avoid long flat-on-back holds.',
          icon: Icons.self_improvement_rounded,
          imageAsset: 'assets/images/week_focus_stretch.png',
          color: AppColors.iconHealth,
          background: Color(0xFFE8F5EE),
          target: PregnantWeekFocusTarget.gentleMove,
        ),
      ],
    );
  }

  static PregnantWeekFocusSet _earlyThird(int w) {
    return PregnantWeekFocusSet(
      weekLabel: 'Week $w · 3rd trimester',
      headline: 'Daily kick checks and calm breathing help you feel ready.',
      items: const [
        PregnantWeekFocusItem(
          id: 't3_kick',
          title: 'Daily kick check',
          subtitle: 'Know today’s pattern',
          detail:
              'From around week 28, many clinicians suggest noticing movements '
              'daily. Count when baby is usually active.',
          icon: Icons.touch_app_outlined,
          imageAsset: 'assets/images/week_focus_kicks.png',
          color: AppColors.magenta,
          background: AppColors.blush,
          target: PregnantWeekFocusTarget.kickCounter,
        ),
        PregnantWeekFocusItem(
          id: 't3_breathe',
          title: 'Calm breathing',
          subtitle: 'Practice for labor',
          detail:
              'Short breathing practice now builds a familiar calm tool for '
              'practice contractions and busy nights.',
          icon: Icons.air_rounded,
          imageAsset: 'assets/images/week_focus_breathing.png',
          color: AppColors.iconBaby,
          background: Color(0xFFF0E8F7),
          target: PregnantWeekFocusTarget.breathing,
        ),
      ],
    );
  }

  static PregnantWeekFocusSet _lateThird(int w) {
    return PregnantWeekFocusSet(
      weekLabel: 'Week $w · final stretch',
      headline: 'Keep kick checks, rest often, and finish simple prep.',
      items: const [
        PregnantWeekFocusItem(
          id: 't3l_kick',
          title: 'Kick counting',
          subtitle: 'Same time daily',
          detail:
              'Choose a quiet time each day. Call your care team if movements '
              'feel fewer than your usual pattern.',
          icon: Icons.favorite_outline,
          imageAsset: 'assets/images/week_focus_kicks.png',
          color: AppColors.magenta,
          background: AppColors.blush,
          target: PregnantWeekFocusTarget.kickCounter,
        ),
        PregnantWeekFocusItem(
          id: 't3l_bag',
          title: 'Hospital bag',
          subtitle: 'Pack a little more',
          detail:
              'Finish essentials: documents, chargers, comfort items. A ready '
              'bag reduces last-minute stress.',
          icon: Icons.luggage_outlined,
          imageAsset: 'assets/images/week_focus_hospital_bag.png',
          color: AppColors.iconMedicine,
          background: Color(0xFFFFF0E8),
          target: PregnantWeekFocusTarget.hospitalBag,
        ),
      ],
    );
  }
}
