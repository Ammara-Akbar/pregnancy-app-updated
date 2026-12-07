import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../bride/bride_cycle_ovulation_screen.dart';
import 'miscarriage_checkup_screen.dart';
import 'miscarriage_daily_plan_data.dart';
import 'miscarriage_emergency_signs_screen.dart';
import 'miscarriage_emotional_support_screen.dart';
import 'miscarriage_guide_resources_data.dart';
import 'miscarriage_medical_guidance_screen.dart';
import 'miscarriage_nutrition_guide_screen.dart';
import 'miscarriage_prevention_screen.dart';
import 'miscarriage_recovery_timeline_screen.dart';
import 'miscarriage_recovery_workout_screen.dart';

/// Soft-pink article view for Tools → Guides & Resources entries.
class MiscarriageGuideDetailScreen extends StatelessWidget {
  const MiscarriageGuideDetailScreen({super.key, required this.guide});

  final MiscarriageGuideResource guide;

  Future<void> _openAction(
    BuildContext context,
    MiscarriageGuideActionId id,
  ) async {
    Widget page;
    if (id == MiscarriageGuideActionId.checkup) {
      final days = await MiscarriageDailyPlanData.resolveDaysSinceLoss(
        fallback: 18,
      );
      if (!context.mounted) return;
      page = MiscarriageCheckupScreen(daysSinceLoss: days);
    } else {
      page = switch (id) {
        MiscarriageGuideActionId.recoveryTimeline =>
          const MiscarriageRecoveryTimelineScreen(),
        MiscarriageGuideActionId.emotionalSupport =>
          const MiscarriageEmotionalSupportScreen(),
        MiscarriageGuideActionId.medicalGuidance =>
          const MiscarriageMedicalGuidanceScreen(),
        MiscarriageGuideActionId.nutrition =>
          const MiscarriageNutritionGuideScreen(),
        MiscarriageGuideActionId.workout =>
          const MiscarriageRecoveryWorkoutScreen(),
        MiscarriageGuideActionId.cycle => const BrideCycleOvulationScreen(),
        MiscarriageGuideActionId.prevention =>
          const MiscarriagePreventionScreen(),
        MiscarriageGuideActionId.emergency =>
          const MiscarriageEmergencySignsScreen(),
        MiscarriageGuideActionId.checkup =>
          const MiscarriageMedicalGuidanceScreen(),
      };
    }

    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        title: Text(
          guide.title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        physics: const BouncingScrollPhysics(),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: guide.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(guide.icon, color: guide.accent, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            guide.subtitle,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            guide.readTime,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: guide.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  guide.intro,
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.55,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final section in guide.sections) ...[
            _SectionCard(section: section, accent: guide.accent),
            const SizedBox(height: 12),
          ],
          if (guide.takeaway != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: guide.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: guide.accent.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lightbulb_outline_rounded,
                          color: guide.accent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Takeaway',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: guide.accent,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    guide.takeaway!,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (guide.relatedActions.isNotEmpty) ...[
            const Text(
              'Related tools',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 10),
            for (final action in guide.relatedActions) ...[
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () => _openAction(context, action.id),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.mistPink),
                    ),
                    child: Row(
                      children: [
                        Icon(action.icon, color: guide.accent, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            action.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 8),
          const Text(
            'This guide is for education and support. It is not a substitute '
            'for personal medical advice from your clinician.',
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section, required this.accent});

  final MiscarriageGuideSection section;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.heading,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          if (section.body != null) ...[
            const SizedBox(height: 8),
            Text(
              section.body!,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textDark,
              ),
            ),
          ],
          if (section.bullets.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final bullet in section.bullets) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        bullet,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
