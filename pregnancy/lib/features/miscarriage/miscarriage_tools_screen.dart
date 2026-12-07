import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../bride/bride_cycle_ovulation_screen.dart';
import '../bride/bride_sleep_tracker_screen.dart';
import '../pregnant/pregnant_bp_tracker_screen.dart';
import '../pregnant/pregnant_water_tracker_screen.dart';
import '../pregnant/pregnant_weight_tracker_screen.dart';
import 'miscarriage_emergency_signs_screen.dart';
import 'miscarriage_guide_detail_screen.dart';
import 'miscarriage_guide_resources_data.dart';
import 'miscarriage_medical_guidance_screen.dart';
import 'miscarriage_medications_screen.dart';
import 'miscarriage_nutrition_guide_screen.dart';
import 'miscarriage_prevention_screen.dart';
import 'miscarriage_recovery_workout_screen.dart';
import 'miscarriage_symptom_checker_screen.dart';

abstract final class _ToolsUi {
  static const bgTop = AppColors.softPink;
  static const bg = AppColors.softPink;
  static const surface = Colors.white;
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const line = AppColors.mistPink;
}

class _Tool {
  const _Tool(
    this.icon,
    this.label,
    this.accent,
    this.tileBg,
    this.imageAsset, {
    this.pageBuilder,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final Color tileBg;
  final String imageAsset;
  final WidgetBuilder? pageBuilder;
}

class MiscarriageToolsScreen extends StatelessWidget {
  const MiscarriageToolsScreen({super.key});

  static final _essentialTools = <_Tool>[
    _Tool(
      Icons.health_and_safety_outlined,
      'Miscarriage Prevention',
      const Color(0xFF7B6CD9),
      const Color(0xFFEFEBFB),
      'assets/images/miscarriage_tool_prevention.png',
      pageBuilder: (_) => const MiscarriagePreventionScreen(),
    ),
    _Tool(
      Icons.monitor_heart_outlined,
      'Symptoms Checker',
      const Color(0xFFC24D7F),
      const Color(0xFFFCE7F0),
      'assets/images/miscarriage_tool_symptoms.png',
      pageBuilder: (_) => const MiscarriageSymptomCheckerScreen(),
    ),
    _Tool(
      Icons.egg_outlined,
      'Cycle & Ovulation',
      const Color(0xFFD45A8C),
      const Color(0xFFFDEAF1),
      'assets/images/shared_tool_cycle.png',
      pageBuilder: (_) => const BrideCycleOvulationScreen(),
    ),
    _Tool(
      Icons.medication_rounded,
      'Medicine Reminder',
      const Color(0xFFC24D7F),
      const Color(0xFFFCE7F0),
      'assets/images/new_mother_tool_medication.png',
      pageBuilder: (_) => const MiscarriageMedicationsScreen(),
    ),
    _Tool(
      Icons.water_drop_outlined,
      'Water Tracker',
      const Color(0xFF5BA8D9),
      const Color(0xFFE0F2FE),
      'assets/images/new_mother_tool_water.png',
      pageBuilder: (_) => const PregnantWaterTrackerScreen(),
    ),
    _Tool(
      Icons.monitor_weight_outlined,
      'Weight Tracker',
      const Color(0xFF0891B2),
      const Color(0xFFCFFAFE),
      'assets/images/new_mother_tool_weight.png',
      pageBuilder: (_) => const PregnantWeightTrackerScreen(),
    ),
    _Tool(
      Icons.favorite_border_rounded,
      'BP Tracker',
      const Color(0xFF7B6CD9),
      const Color(0xFFEFEBFB),
      'assets/images/new_mother_tool_bp.png',
      pageBuilder: (_) => const PregnantBpTrackerScreen(),
    ),
    _Tool(
      Icons.bedtime_outlined,
      'Sleep Tracker',
      const Color(0xFF7B6CD9),
      const Color(0xFFEFEBFB),
      'assets/images/new_mother_tool_sleep.png',
      pageBuilder: (_) => const BrideSleepTrackerScreen(),
    ),
    _Tool(
      Icons.medical_services_outlined,
      'Medical Guidance',
      const Color(0xFF5B8FB8),
      const Color(0xFFE0EEF8),
      'assets/images/miscarriage_tool_guidance.png',
      pageBuilder: (_) => const MiscarriageMedicalGuidanceScreen(),
    ),
  ];

  static const _guides = [
    (
      Icons.menu_book_rounded,
      'Miscarriage Prevention Guide',
      'Tips to reduce risks and stay healthy',
    ),
    (
      Icons.favorite_outline,
      'Care After Miscarriage',
      'Physical and emotional recovery tips',
    ),
    (
      Icons.restaurant_rounded,
      'Healthy Diet Plan',
      'Foods that support your healing',
    ),
    (
      Icons.self_improvement_rounded,
      'Exercise & Yoga',
      'Safe exercises for recovery',
    ),
    (
      Icons.event_available_outlined,
      'When Can I Try Again?',
      'Know when your body is ready',
    ),
  ];

  void _openTool(BuildContext context, _Tool tool) {
    if (tool.pageBuilder == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: tool.pageBuilder!),
    );
  }

  void _openGuide(BuildContext context, int index) {
    final Widget page = switch (index) {
      0 => const MiscarriagePreventionScreen(),
      1 => const MiscarriageGuideDetailScreen(
          guide: MiscarriageGuideResources.careAfter,
        ),
      2 => const MiscarriageNutritionGuideScreen(),
      3 => const MiscarriageRecoveryWorkoutScreen(),
      4 => const MiscarriageGuideDetailScreen(
          guide: MiscarriageGuideResources.tryAgain,
        ),
      _ => const MiscarriageMedicalGuidanceScreen(),
    };
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _ToolsUi.bgTop,
        appBar: const _ToolsAppBar(),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _ToolsUi.bgTop,
                _ToolsUi.bg,
                _ToolsUi.bg,
              ],
              stops: [0, 0.2, 1],
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            physics: const BouncingScrollPhysics(),
            children: [
              _ToolSection(
                title: 'Essential Tools',
                subtitle: 'Track recovery and stay supported',
                accent: const Color(0xFFD45A8C),
                tools: _essentialTools,
                onTap: (tool) => _openTool(context, tool),
              ),
              const SizedBox(height: 4),
              const Row(
                children: [
                  _AccentDot(color: Color(0xFF7B6CD9)),
                  SizedBox(width: 8),
                  Text(
                    'Guides & Resources',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _ToolsUi.ink,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Text(
                'Gentle reading for healing and next steps',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _ToolsUi.muted,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: _ToolsUi.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _ToolsUi.line),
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
                    for (var i = 0; i < _guides.length; i++) ...[
                      ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDEAF1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _guides[i].$1,
                            color: const Color(0xFFD45A8C),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          _guides[i].$2,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _ToolsUi.ink,
                          ),
                        ),
                        subtitle: Text(
                          _guides[i].$3,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _ToolsUi.muted,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: _ToolsUi.muted,
                        ),
                        onTap: () => _openGuide(context, i),
                      ),
                      if (i < _guides.length - 1)
                        const Divider(
                          height: 1,
                          indent: 70,
                          color: AppColors.mistPink,
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _ToolsUi.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _ToolsUi.line),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Facing heavy bleeding, severe pain or any emergency?',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _ToolsUi.ink,
                              height: 1.35,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Icons.health_and_safety_rounded,
                          color: AppColors.magenta,
                          size: 36,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const MiscarriageEmergencySignsScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Get Help Now',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

class _ToolsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ToolsAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(70);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: _ToolsUi.bgTop,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      toolbarHeight: 70,
      titleSpacing: 20,
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Tools & Guidance',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _ToolsUi.ink,
              letterSpacing: -0.4,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'Everything you need to take care of yourself',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: _ToolsUi.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolSection extends StatelessWidget {
  const _ToolSection({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.tools,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color accent;
  final List<_Tool> tools;
  final ValueChanged<_Tool> onTap;

  static const _columns = 3;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _ToolsUi.ink,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: _ToolsUi.muted,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < tools.length; i += _columns) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var c = 0; c < _columns; c++) ...[
                  if (c > 0) const SizedBox(width: 10),
                  Expanded(
                    child: i + c < tools.length
                        ? _ToolTile(
                            tool: tools[i + c],
                            onTap: onTap,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
            if (i + _columns < tools.length) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.tool, required this.onTap});

  final _Tool tool;
  final ValueChanged<_Tool> onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onTap(tool),
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: _ToolsUi.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _ToolsUi.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: tool.tileBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Image.asset(
                        tool.imageAsset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(
                            tool.icon,
                            color: tool.accent,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tool.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _ToolsUi.ink,
                    height: 1.2,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
