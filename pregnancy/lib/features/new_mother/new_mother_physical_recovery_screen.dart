import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../bride/bride_sleep_tracker_screen.dart';
import '../pregnant/pregnant_weight_tracker_screen.dart';
import 'new_mother_pain_bleeding_tracker_screens.dart';
import 'new_mother_postpartum_exercises_screen.dart';
import 'new_mother_pp_tips_screen.dart';

/// Physical Recovery detail — progress, health indicators, tip.
class NewMotherPhysicalRecoveryScreen extends StatelessWidget {
  const NewMotherPhysicalRecoveryScreen({super.key});

  static const _indicators = [
    (
      Icons.water_drop_rounded,
      'Pain Level',
      'Mild',
      AppColors.magenta,
      true,
    ),
    (
      Icons.water_drop_outlined,
      'Bleeding',
      'Light',
      AppColors.magentaBright,
      true,
    ),
    (
      Icons.healing_rounded,
      'Incision / Perineal',
      'Healing well',
      AppColors.magenta,
      true,
    ),
    (
      Icons.bolt_rounded,
      'Energy Level',
      'Good',
      AppColors.iconBaby,
      true,
    ),
    (
      Icons.nightlight_round,
      'Sleep',
      '6.5 hrs',
      AppColors.iconFamily,
      true,
    ),
    (
      Icons.monitor_weight_outlined,
      'Weight',
      '3.0 kg lost',
      AppColors.iconBaby,
      true,
    ),
    (
      Icons.local_florist_rounded,
      'Pelvic Floor',
      'Needs attention',
      AppColors.magenta,
      false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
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
                  const Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Physical Recovery',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Your body is healing beautifully.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.calendar_month_outlined),
                    color: AppColors.textDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 28),
                child: NewMotherPhysicalRecoveryBody(
                  showHeader: false,
                  showHeroCard: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared Physical Recovery body (for pushed screen or Recovery tab).
class NewMotherPhysicalRecoveryBody extends StatelessWidget {
  const NewMotherPhysicalRecoveryBody({
    super.key,
    this.showHeader = true,
    this.showHeroCard = true,
  });

  final bool showHeader;
  final bool showHeroCard;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeroCard) ...[
          const NewMotherRecoveryHeroCard(
            title: 'Physical Recovery',
            subtitle: 'Your body is healing every day.',
            imageAsset: 'assets/images/new_mother_recovery_physical.png',
            fallbackIcon: Icons.self_improvement_rounded,
          ),
          const SizedBox(height: 14),
        ],
        if (showHeader) ...[
          const Text(
            'Physical Recovery',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Your body is healing beautifully.',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.blush,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Physical Recovery Progress',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.magenta,
                      ),
                    ),
                  ),
                  Text(
                    '70%',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: const LinearProgressIndicator(
                  value: 0.70,
                  minHeight: 8,
                  backgroundColor: AppColors.mistPink,
                  color: AppColors.magenta,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Good Progress',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.iconHealth,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Health Indicators',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.mistPink.withValues(alpha: 0.85),
            ),
          ),
          child: Column(
            children: [
              for (var i = 0;
                  i < NewMotherPhysicalRecoveryScreen._indicators.length;
                  i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    color: AppColors.mistPink.withValues(alpha: 0.7),
                  ),
                _IndicatorRow(
                  icon: NewMotherPhysicalRecoveryScreen._indicators[i].$1,
                  label: NewMotherPhysicalRecoveryScreen._indicators[i].$2,
                  value: NewMotherPhysicalRecoveryScreen._indicators[i].$3,
                  iconColor: NewMotherPhysicalRecoveryScreen._indicators[i].$4,
                  positive: NewMotherPhysicalRecoveryScreen._indicators[i].$5,
                  onTap: () {
                    final label =
                        NewMotherPhysicalRecoveryScreen._indicators[i].$2;
                    Widget? page;
                    if (label == 'Pain Level') {
                      page = const NewMotherPainTrackerScreen();
                    } else if (label == 'Bleeding') {
                      page = const NewMotherBleedingTrackerScreen();
                    } else if (label == 'Sleep' || label == 'Energy Level') {
                      page = const BrideSleepTrackerScreen();
                    } else if (label == 'Weight') {
                      page = const PregnantWeightTrackerScreen();
                    } else if (label == 'Pelvic Floor') {
                      page = const NewMotherPostpartumExercisesScreen();
                    } else if (label == 'Incision / Perineal') {
                      page = const NewMotherPpTipsScreen();
                    }
                    if (page != null) {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => page!),
                      );
                    }
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
          decoration: BoxDecoration(
            color: AppColors.blush,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tip',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.magenta,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Drink plenty of water, eat nutritious food and take rest when your body needs.',
                      style: TextStyle(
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
                'assets/images/new_mother_recovery_tip_heart.png',
                width: 72,
                height: 72,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stack) => Icon(
                  Icons.favorite_rounded,
                  size: 40,
                  color: AppColors.magenta.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IndicatorRow extends StatelessWidget {
  const _IndicatorRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
    required this.positive,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;
  final bool positive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: positive ? AppColors.iconHealth : AppColors.magenta,
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.skipGrey,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft blush hero card with title, subtitle, and illustration (mock style).
class NewMotherRecoveryHeroCard extends StatelessWidget {
  const NewMotherRecoveryHeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.fallbackIcon,
  });

  final String title;
  final String subtitle;
  final String imageAsset;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 132,
      padding: const EdgeInsets.fromLTRB(18, 16, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.mistPink, width: 1.3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.only(top: 4, right: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.magenta,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Align(
              alignment: Alignment.bottomRight,
              child: Image.asset(
                imageAsset,
                height: 118,
                fit: BoxFit.contain,
                alignment: Alignment.bottomRight,
                errorBuilder: (_, error, stack) => Icon(
                  fallbackIcon,
                  size: 64,
                  color: AppColors.magenta,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
