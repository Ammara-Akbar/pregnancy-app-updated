import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../pregnant/pregnant_bp_tracker_screen.dart';
import '../pregnant/pregnant_water_tracker_screen.dart';
import '../pregnant/pregnant_weight_tracker_screen.dart';
import 'bride_article_detail_screen.dart';
import 'bride_articles_screen.dart';
import 'bride_budget_planner_screen.dart';
import 'bride_cycle_ovulation_screen.dart';
import 'bride_daily_tips_data.dart';
import 'bride_diet_nutrition_screen.dart';
import 'bride_diet_planner_screen.dart';
import 'bride_glow_tracker_screen.dart';
import 'bride_haircare_tips_screen.dart';
import 'bride_health_tracker_screen.dart';
import 'bride_skincare_guide_screen.dart';
import 'bride_sleep_tracker_screen.dart';
import 'bride_vitamins_screen.dart';
import 'bride_wedding_checklist_screen.dart';
import 'bride_workout_plan_screen.dart';

abstract final class _ToolsUi {
  // Match bride home: AppColors.softPink
  static const bgTop = AppColors.softPink;
  static const bg = AppColors.softPink;
  static const surface = Colors.white;
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const line = AppColors.mistPink;
}

class BrideToolsScreen extends StatelessWidget {
  const BrideToolsScreen({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _openTool(BuildContext context, String label) {
    switch (label) {
      case 'Nutrition Guide':
        _open(context, const BrideDietNutritionScreen());
      case 'Diet Planner':
        _open(context, const BrideDietNutritionScreen());
      case 'Workout Plans':
        _open(context, const BrideWorkoutPlanScreen());
      case 'Health Trackers':
        _open(context, const BrideHealthTrackerScreen());
      case 'Cycle & Ovulation':
        _open(context, const BrideCycleOvulationScreen());
      case 'Vitamins':
      case 'Vitamins & Supplements':
        _open(context, const BrideVitaminsScreen());
      case 'Sleep Tracker':
        _open(context, const BrideSleepTrackerScreen(journeyId: 'bride'));
      case 'Water Tracker':
        _open(context, const PregnantWaterTrackerScreen());
      case 'Weight Tracker':
        _open(context, const PregnantWeightTrackerScreen());
      case 'BP Tracker':
        _open(context, const PregnantBpTrackerScreen());
      case 'Skin Care Guide':
        _open(context, const BrideSkincareGuideScreen());
      case 'Hair Care Tips':
        _open(context, const BrideHaircareTipsScreen());
      case 'Glow Tracker':
        _open(context, const BrideGlowTrackerScreen());
      case 'Wedding Checklist':
        _open(context, const BrideWeddingChecklistScreen());
      case 'Budget Planner':
        _open(context, const BrideBudgetPlannerScreen());
      default:
        _open(context, const BrideArticlesScreen());
    }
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
                title: 'Health & Wellness',
                subtitle: 'Track your body, energy and daily habits',
                accent: const Color(0xFFD45A8C),
                tools: const [
                  _Tool(
                    Icons.restaurant_menu_rounded,
                    'Nutrition Guide',
                    Color(0xFF6BA84C),
                    Color(0xFFE8F5E0),
                    'assets/images/shared_tool_nutrition.png',
                  ),
                  _Tool(
                    Icons.fitness_center_rounded,
                    'Workout Plans',
                    Color(0xFFD45A8C),
                    Color(0xFFFDEAF1),
                    'assets/images/shared_tool_workout.png',
                  ),
                  _Tool(
                    Icons.favorite_outline_rounded,
                    'Health Trackers',
                    Color(0xFFC24D7F),
                    Color(0xFFFCE7F0),
                    'assets/images/bride_tool_health.png',
                  ),
                  _Tool(
                    Icons.egg_outlined,
                    'Cycle & Ovulation',
                    Color(0xFFD45A8C),
                    Color(0xFFFDEAF1),
                    'assets/images/shared_tool_cycle.png',
                  ),
                  _Tool(
                    Icons.medication_rounded,
                    'Vitamins',
                    Color(0xFFE8913A),
                    Color(0xFFFFF2E3),
                    'assets/images/shared_tool_vitamins.png',
                  ),
                  _Tool(
                    Icons.bedtime_outlined,
                    'Sleep Tracker',
                    Color(0xFF7B6CD9),
                    Color(0xFFEFEBFB),
                    'assets/images/new_mother_tool_sleep.png',
                  ),
                  _Tool(
                    Icons.water_drop_outlined,
                    'Water Tracker',
                    Color(0xFF5BA8D9),
                    Color(0xFFE0F2FE),
                    'assets/images/new_mother_tool_water.png',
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
                ],
                onTap: (title) => _openTool(context, title),
              ),
              _ToolSection(
                title: 'Beauty & Self Care',
                subtitle: 'Glow routines for skin, hair and confidence',
                accent: const Color(0xFF7B6CD9),
                tools: const [
                  _Tool(
                    Icons.spa_outlined,
                    'Skin Care Guide',
                    Color(0xFF5BA8A8),
                    Color(0xFFE0F5F2),
                    'assets/images/bride_tool_skincare.png',
                  ),
                  _Tool(
                    Icons.face_retouching_natural,
                    'Hair Care Tips',
                    Color(0xFFC24D7F),
                    Color(0xFFFCE7F0),
                    'assets/images/bride_tool_hair.png',
                  ),
                  _Tool(
                    Icons.auto_awesome_rounded,
                    'Glow Tracker',
                    Color(0xFFE8913A),
                    Color(0xFFFFF2E3),
                    'assets/images/bride_tool_glow.png',
                  ),
                ],
                onTap: (title) => _openTool(context, title),
              ),
              _ToolSection(
                title: 'Planning & Checklists',
                subtitle: 'Stay organized for the big day',
                accent: const Color(0xFFE8913A),
                tools: const [
                  _Tool(
                    Icons.checklist_rounded,
                    'Wedding Checklist',
                    Color(0xFFD45A8C),
                    Color(0xFFFDEAF1),
                    'assets/images/bride_tool_checklist.png',
                  ),
                  _Tool(
                    Icons.restaurant_rounded,
                    'Diet Planner',
                    Color(0xFF6BA84C),
                    Color(0xFFE8F5E0),
                    'assets/images/shared_tool_nutrition.png',
                  ),
                  _Tool(
                    Icons.account_balance_wallet_outlined,
                    'Budget Planner',
                    Color(0xFF7B6CD9),
                    Color(0xFFEFEBFB),
                    'assets/images/bride_tool_budget.png',
                  ),
                ],
                onTap: (title) => _openTool(context, title),
              ),
              const _DailyTipBanner(),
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
            'Bride Tools',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _ToolsUi.ink,
              letterSpacing: -0.4,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'Everything you need for a healthy and happy you',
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
                    child: Image.asset(
                      tool.imageAsset,
                      fit: BoxFit.cover,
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

class _DailyTipBanner extends StatelessWidget {
  const _DailyTipBanner();

  void _openTodayTip(BuildContext context) {
    final tip = BrideDailyTipsData.tipForDate(DateTime.now());
    final article = tip.article;
    if (article == null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const BrideArticlesScreen()),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BrideArticleDetailScreen(article: article),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tip = BrideDailyTipsData.tipForDate(DateTime.now());
    final tipText = tip.forRegion(isDesi: UserPreferences.instance.isDesi);

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openTodayTip(context),
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: _ToolsUi.surface,
              border: Border.all(color: _ToolsUi.line),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
        children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              'assets/images/bride_tool_daily_tip.png',
                    width: 52,
                    height: 52,
              fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 52,
                      height: 52,
                      color: AppColors.softPink,
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: AppColors.magenta,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                      const Text(
                      'Daily Tip',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                          color: _ToolsUi.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tipText,
                        maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                          color: _ToolsUi.muted,
                        ),
                    ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _ToolsUi.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
