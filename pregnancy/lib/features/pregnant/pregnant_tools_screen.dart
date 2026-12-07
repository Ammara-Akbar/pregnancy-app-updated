import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../bride/bride_cycle_ovulation_screen.dart';
import '../bride/bride_sleep_tracker_screen.dart';
import 'pregnant_baby_position_assessment_screen.dart';
import 'pregnant_baby_size_guide_screen.dart';
import 'pregnant_birth_plan_screen.dart';
import 'pregnant_bp_tracker_screen.dart';
import 'pregnant_breathing_screen.dart';
import 'pregnant_contraction_timer_screen.dart';
import 'pregnant_diet_screen.dart';
import 'pregnant_hospital_bag_screen.dart';
import 'pregnant_kick_counter_screen.dart';
import 'pregnant_medicine_reminder_screen.dart';
import 'pregnant_pain_assessment_screen.dart';
import 'pregnant_vitamins_screen.dart';
import 'pregnant_water_tracker_screen.dart';
import 'pregnant_weight_tracker_screen.dart';

abstract final class _ToolsUi {
  static const bgTop = AppColors.softPink;
  static const bg = AppColors.softPink;
  static const surface = Colors.white;
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const line = AppColors.mistPink;
}

class PregnantToolsScreen extends StatelessWidget {
  const PregnantToolsScreen({super.key, this.weeksPregnant = 12});

  final int weeksPregnant;

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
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
                title: 'Baby',
                subtitle: 'Growth, kicks & timing',
                accent: const Color(0xFFD45A8C),
                tools: const [
                  _Tool(
                    Icons.tag_faces_outlined,
                    'Kick Counter',
                    Color(0xFFD45A8C),
                    Color(0xFFFDEAF1),
                    'assets/images/preg_tool_kicks.png',
                  ),
                  _Tool(
                    Icons.child_care_rounded,
                    'Size Guide',
                    Color(0xFF7B6CD9),
                    Color(0xFFEFEBFB),
                    'assets/images/preg_tool_growth.png',
                  ),
                  _Tool(
                    Icons.swap_vert_circle_outlined,
                    'Baby Position',
                    Color(0xFF6BA84C),
                    Color(0xFFE8F5E0),
                    'assets/images/preg_tool_position.png',
                  ),
                ],
                onTap: (title) {
                  switch (title) {
                    case 'Kick Counter':
                      _open(context, const PregnantKickCounterScreen());
                    case 'Size Guide':
                      _open(
                        context,
                        PregnantBabySizeGuideScreen(
                          weeksPregnant: weeksPregnant,
                        ),
                      );
                    case 'Baby Position':
                      _open(
                        context,
                        const PregnantBabyPositionAssessmentScreen(),
                      );
                  }
                },
              ),
              _ToolSection(
                title: 'Health',
                subtitle: 'Body checks & daily wellness',
                accent: const Color(0xFF7B6CD9),
                tools: const [
                  _Tool(
                    Icons.accessibility_new_rounded,
                    'Pain Assessment',
                    Color(0xFFE8913A),
                    Color(0xFFFFF2E3),
                    'assets/images/new_mother_tool_pain.png',
                  ),
                  _Tool(
                    Icons.monitor_weight_outlined,
                    'Weight Tracker',
                    Color(0xFF0891B2),
                    Color(0xFFCFFAFE),
                    'assets/images/new_mother_tool_weight.png',
                  ),
                  _Tool(
                    Icons.favorite_border_rounded,
                    'BP Tracker',
                    Color(0xFF7B6CD9),
                    Color(0xFFEFEBFB),
                    'assets/images/new_mother_tool_bp.png',
                  ),
                  _Tool(
                    Icons.egg_outlined,
                    'Cycle & Ovulation',
                    Color(0xFFD45A8C),
                    Color(0xFFFDEAF1),
                    'assets/images/shared_tool_cycle.png',
                  ),
                  _Tool(
                    Icons.bedtime_outlined,
                    'Sleep Tracker',
                    Color(0xFF7B6CD9),
                    Color(0xFFEFEBFB),
                    'assets/images/new_mother_tool_sleep.png',
                  ),
                ],
                onTap: (title) {
                  switch (title) {
                    case 'Pain Assessment':
                      _open(context, const PregnantPainAssessmentScreen());
                    case 'Weight Tracker':
                      _open(context, const PregnantWeightTrackerScreen());
                    case 'BP Tracker':
                      _open(context, const PregnantBpTrackerScreen());
                    case 'Cycle & Ovulation':
                      _open(context, const BrideCycleOvulationScreen());
                    case 'Sleep Tracker':
                      _open(
                        context,
                        const BrideSleepTrackerScreen(journeyId: 'pregnant'),
                      );
                  }
                },
              ),
              _ToolSection(
                title: 'Nutrition',
                subtitle: 'Eat well for you & baby',
                accent: const Color(0xFF6BA84C),
                tools: const [
                  _Tool(
                    Icons.restaurant_rounded,
                    'Diet Plan',
                    Color(0xFF6BA84C),
                    Color(0xFFE8F5E0),
                    'assets/images/shared_tool_nutrition.png',
                  ),
                  _Tool(
                    Icons.brightness_low_rounded,
                    'Vitamins',
                    Color(0xFFE8913A),
                    Color(0xFFFFF2E3),
                    'assets/images/shared_tool_vitamins.png',
                  ),
                  _Tool(
                    Icons.water_drop_outlined,
                    'Water Tracker',
                    Color(0xFF5BA8D9),
                    Color(0xFFE0F2FE),
                    'assets/images/new_mother_tool_water.png',
                  ),
                  _Tool(
                    Icons.medication_rounded,
                    'Medicine Reminder',
                    Color(0xFFC24D7F),
                    Color(0xFFFCE7F0),
                    'assets/images/new_mother_tool_medication.png',
                  ),
                ],
                onTap: (title) {
                  switch (title) {
                    case 'Diet Plan':
                      _open(
                        context,
                        PregnantDietScreen(weeksPregnant: weeksPregnant),
                      );
                    case 'Water Tracker':
                      _open(context, const PregnantWaterTrackerScreen());
                    case 'Vitamins':
                      _open(
                        context,
                        PregnantVitaminsScreen(weeksPregnant: weeksPregnant),
                      );
                    case 'Medicine Reminder':
                      _open(
                        context,
                        const PregnantMedicineReminderScreen(
                          journeyId: 'pregnant',
                        ),
                      );
                  }
                },
              ),
              _ToolSection(
                title: 'Labor & Delivery',
                subtitle: 'Prepare for your big day',
                accent: const Color(0xFFE8913A),
                tools: const [
                  _Tool(
                    Icons.timer_outlined,
                    'Contraction Timer',
                    Color(0xFFE8913A),
                    Color(0xFFFFF2E3),
                    'assets/images/preg_tool_contraction.png',
                  ),
                  _Tool(
                    Icons.work_outline_rounded,
                    'Hospital Bag',
                    Color(0xFF7B6CD9),
                    Color(0xFFEFEBFB),
                    'assets/images/preg_tool_hospitalbag.png',
                  ),
                  _Tool(
                    Icons.description_outlined,
                    'Birth Plan',
                    Color(0xFFD45A8C),
                    Color(0xFFFDEAF1),
                    'assets/images/preg_tool_birthplan.png',
                  ),
                  _Tool(
                    Icons.air_rounded,
                    'Breathing',
                    Color(0xFF5BA8D9),
                    Color(0xFFE0F2FE),
                    'assets/images/preg_tool_breathing.png',
                  ),
                ],
                onTap: (title) {
                  switch (title) {
                    case 'Contraction Timer':
                      _open(
                        context,
                        const PregnantContractionTimerScreen(
                          journeyId: 'pregnant',
                        ),
                      );
                    case 'Hospital Bag':
                      _open(
                        context,
                        const PregnantHospitalBagScreen(
                          journeyId: 'pregnant',
                        ),
                      );
                    case 'Birth Plan':
                      _open(
                        context,
                        const PregnantBirthPlanScreen(journeyId: 'pregnant'),
                      );
                    case 'Breathing':
                      _open(context, const PregnantBreathingScreen());
                  }
                },
              ),
            ],
          ),
        ),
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
            'Pregnancy Tools',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _ToolsUi.ink,
              letterSpacing: -0.4,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'Track, prepare, and care — your way',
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

class _Tool {
  const _Tool(
    this.icon,
    this.label,
    this.accent,
    this.tileBg,
    this.imageAsset,
  );

  final IconData icon;
  final String label;
  final Color accent;
  final Color tileBg;
  final String imageAsset;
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
  final ValueChanged<String> onTap;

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
                        ? _ToolTile(tool: tools[i + c], onTap: onTap)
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
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onTap(tool.label),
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
