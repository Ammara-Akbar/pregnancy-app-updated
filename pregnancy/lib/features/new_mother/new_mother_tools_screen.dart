import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../bride/bride_sleep_tracker_screen.dart';
import '../pregnant/pregnant_bp_tracker_screen.dart';
import '../pregnant/pregnant_medicine_reminder_screen.dart';
import '../pregnant/pregnant_water_tracker_screen.dart';
import '../pregnant/pregnant_weight_tracker_screen.dart';
import 'new_mother_baby_sleep_tracker_screen.dart';
import 'new_mother_baby_temperature_screen.dart';
import 'new_mother_diaper_tracker_screen.dart';
import 'new_mother_feeding_tracker_screen.dart';
import 'new_mother_growth_tracker_screen.dart';
import 'new_mother_milestone_tracker_screen.dart';
import 'new_mother_pain_bleeding_tracker_screens.dart';
import 'new_mother_postpartum_exercises_screen.dart';
import 'new_mother_tummy_time_timer_screen.dart';
import 'new_mother_vaccine_tracker_screen.dart';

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

/// New Mother Tools — same layout style as Bride Tools.
class NewMotherToolsScreen extends StatelessWidget {
  const NewMotherToolsScreen({super.key});

  static final _motherTools = <_Tool>[
    _Tool(
      Icons.local_drink_rounded,
      'Water Tracker',
      const Color(0xFF5BA8D9),
      const Color(0xFFE0F2FE),
      'assets/images/new_mother_tool_water.png',
      pageBuilder: (_) => const PregnantWaterTrackerScreen(),
    ),
    _Tool(
      Icons.medication_rounded,
      'Medication Reminder',
      const Color(0xFFC24D7F),
      const Color(0xFFFCE7F0),
      'assets/images/new_mother_tool_medication.png',
      pageBuilder: (_) => const PregnantMedicineReminderScreen(
        journeyId: 'new_mother',
      ),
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
      'Blood Pressure',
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
      Icons.favorite_rounded,
      'Pain Tracker',
      const Color(0xFFD45A8C),
      const Color(0xFFFDEAF1),
      'assets/images/new_mother_tool_pain.png',
      pageBuilder: (_) => const NewMotherPainTrackerScreen(),
    ),
    _Tool(
      Icons.water_drop_outlined,
      'Bleeding Tracker',
      const Color(0xFFC24D7F),
      const Color(0xFFFCE7F0),
      'assets/images/new_mother_tool_bleeding.png',
      pageBuilder: (_) => const NewMotherBleedingTrackerScreen(),
    ),
    _Tool(
      Icons.self_improvement_rounded,
      'Pelvic Floor Exercise',
      const Color(0xFFD45A8C),
      const Color(0xFFFDEAF1),
      'assets/images/new_mother_tool_pelvic.png',
      pageBuilder: (_) => const NewMotherPostpartumExercisesScreen(),
    ),
  ];

  static final _babyTools = <_Tool>[
    _Tool(
      Icons.local_drink_outlined,
      'Feeding Tracker',
      const Color(0xFFD45A8C),
      const Color(0xFFFDEAF1),
      'assets/images/new_mother_tool_feeding.png',
      pageBuilder: (_) => const NewMotherFeedingTrackerScreen(),
    ),
    _Tool(
      Icons.baby_changing_station_rounded,
      'Diaper Tracker',
      const Color(0xFF5BA8D9),
      const Color(0xFFE0F2FE),
      'assets/images/new_mother_tool_diaper.png',
      pageBuilder: (_) => const NewMotherDiaperTrackerScreen(),
    ),
    _Tool(
      Icons.nightlight_round,
      'Sleep Tracker',
      const Color(0xFF7B6CD9),
      const Color(0xFFEFEBFB),
      'assets/images/new_mother_tool_sleep.png',
      pageBuilder: (_) => const NewMotherBabySleepTrackerScreen(),
    ),
    _Tool(
      Icons.show_chart_rounded,
      'Growth Tracker',
      const Color(0xFF6BA84C),
      const Color(0xFFE8F5E0),
      'assets/images/new_mother_tool_growth.png',
      pageBuilder: (_) => const NewMotherGrowthTrackerScreen(),
    ),
    _Tool(
      Icons.vaccines_outlined,
      'Vaccine Reminder',
      const Color(0xFFE8913A),
      const Color(0xFFFFF2E3),
      'assets/images/new_mother_tool_vaccine.png',
      pageBuilder: (_) => const NewMotherVaccineTrackerScreen(),
    ),
    _Tool(
      Icons.child_care_rounded,
      'Milestone Tracker',
      const Color(0xFFC24D7F),
      const Color(0xFFFCE7F0),
      'assets/images/new_mother_tool_milestone.png',
      pageBuilder: (_) => const NewMotherMilestoneTrackerScreen(),
    ),
    _Tool(
      Icons.timer_outlined,
      'Tummy Time Timer',
      const Color(0xFF7B6CD9),
      const Color(0xFFEFEBFB),
      'assets/images/new_mother_tool_tummy.png',
      pageBuilder: (_) => const NewMotherTummyTimeTimerScreen(),
    ),
    _Tool(
      Icons.thermostat_rounded,
      'Baby Temperature',
      const Color(0xFFD45A8C),
      const Color(0xFFFDEAF1),
      'assets/images/new_mother_tool_temp.png',
      pageBuilder: (_) => const NewMotherBabyTemperatureScreen(),
    ),
  ];

  void _openTool(BuildContext context, _Tool tool) {
    if (tool.pageBuilder != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: tool.pageBuilder!),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${tool.label} coming soon'),
        duration: const Duration(seconds: 1),
      ),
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
                title: 'Mother Health',
                subtitle: 'Recovery, rest and daily wellness',
                accent: const Color(0xFFD45A8C),
                tools: _motherTools,
                onTap: (tool) => _openTool(context, tool),
              ),
              _ToolSection(
                title: 'Baby Care',
                subtitle: 'Feeding, growth and everyday care',
                accent: const Color(0xFF7B6CD9),
                tools: _babyTools,
                onTap: (tool) => _openTool(context, tool),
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
            'Mom Tools',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _ToolsUi.ink,
              letterSpacing: -0.4,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'Everything you need for you and baby',
            style: TextStyle(
              fontSize: 11.5,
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
                  fontSize: 15.5,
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
              fontSize: 11.5,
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
                    fontSize: 10.5,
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
