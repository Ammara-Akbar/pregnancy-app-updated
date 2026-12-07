import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../pregnant/pregnant_water_tracker_screen.dart';
import '../data/bride_weekly_diet_data.dart';
import '../models/bride_diet_models.dart';
import 'bride_diet_preferences_screen.dart';
import 'bride_weekly_diet_plan_screen.dart';

/// Nutrition & Diet hub — bridal pink theme matching new mother hub style.
class BrideNutritionDietScreen extends StatefulWidget {
  const BrideNutritionDietScreen({super.key});

  @override
  State<BrideNutritionDietScreen> createState() =>
      _BrideNutritionDietScreenState();
}

class _BrideNutritionDietScreenState extends State<BrideNutritionDietScreen> {
  static const _prefsKey = 'bride_diet_completions_v1';
  static const _favKey = 'bride_diet_screen_bookmarked';

  bool _loading = true;
  bool _bookmarked = false;
  BrideWeeklyDietPlan _plan = BrideWeeklyDietData.buildDefault();

  int get _todayIndex => (DateTime.now().weekday - 1).clamp(0, 6);

  BrideDayPlan get _today => _plan.dayAt(_todayIndex);

  /// Hub: Breakfast, Lunch, Evening Snack, Dinner.
  List<BrideMeal> get _todayPreviewMeals {
    final day = _today;
    BrideMeal? breakfast;
    BrideMeal? lunch;
    BrideMeal? snack;
    BrideMeal? dinner;
    for (final m in day.meals) {
      switch (m.type) {
        case BrideMealType.breakfast:
          breakfast = m;
        case BrideMealType.lunch:
          lunch = m;
        case BrideMealType.eveningSnack:
          snack = m;
        case BrideMealType.midMorningSnack:
          snack ??= m;
        case BrideMealType.dinner:
          dinner = m;
        case BrideMealType.beforeBed:
          break;
      }
    }
    return [
      if (breakfast != null) breakfast,
      if (lunch != null) lunch,
      if (snack != null) snack,
      if (dinner != null) dinner,
    ];
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      _bookmarked = prefs.getBool(_favKey) ?? false;
      final raw = prefs.getString(_prefsKey);
      var plan = BrideWeeklyDietData.buildDefault();
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        plan = _applyPersisted(plan, map);
      }
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _plan = BrideWeeklyDietData.buildDefault();
        _loading = false;
      });
    }
  }

  BrideWeeklyDietPlan _applyPersisted(
    BrideWeeklyDietPlan plan,
    Map<String, dynamic> map,
  ) {
    final days = plan.days.map((day) {
      final meals = day.meals.map((meal) {
        final entry = map[meal.id];
        if (entry is! Map) return meal;
        return meal.copyWith(
          isCompleted: entry['done'] == true,
          isFavorite: entry['fav'] == true,
          name: entry['name']?.toString(),
          description: entry['description']?.toString(),
        );
      }).toList();
      return day.copyWith(meals: meals);
    }).toList();
    return BrideWeeklyDietPlan(id: plan.id, title: plan.title, days: days);
  }

  Future<void> _toggleBookmark() async {
    setState(() => _bookmarked = !_bookmarked);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_favKey, _bookmarked);
  }

  Future<void> _openWeekly() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BrideWeeklyDietPlanScreen(
          initialDayIndex: _todayIndex,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  void _showBeautyBoostSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.spa_rounded, color: AppColors.magenta),
                  SizedBox(width: 8),
                  Text(
                    'Beauty Boost',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              for (final tip in BrideWeeklyDietData.beautyTips) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tip.$1, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tip.$2,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tip.$3,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final todayMeals = _todayPreviewMeals;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          color: AppColors.textDark,
                          iconSize: 18,
                        ),
                        const Expanded(
                          child: Text(
                            'Nutrition & Diet',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _toggleBookmark,
                          icon: Icon(
                            _bookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                          ),
                          color: AppColors.magenta,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE4EC),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(right: 8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Nourish your body.\nFeel your best.',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF3A2A35),
                                            height: 1.15,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Small healthy choices today can help you feel confident and energized for your big day.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            height: 1.4,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFF6B4A5A),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Image.asset(
                                  'assets/images/new_mother_nutrition_hero_bowl.png',
                                  width: 118,
                                  height: 118,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.restaurant_menu_rounded,
                                    size: 56,
                                    color: AppColors.magenta,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.95),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.mistPink,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _QuickLink(
                                  icon: Icons.ramen_dining_rounded,
                                  label: 'Balanced\nMeals',
                                  bg: const Color(0xFFE8F5E0),
                                  fg: const Color(0xFF5BA88A),
                                  onTap: _openWeekly,
                                ),
                                _QuickLink(
                                  icon: Icons.water_drop_rounded,
                                  label: 'Hydration',
                                  bg: const Color(0xFFE0F2FE),
                                  fg: const Color(0xFF4A90C8),
                                  onTap: () => _open(
                                    const PregnantWaterTrackerScreen(
                                      journeyId: 'bride',
                                    ),
                                  ),
                                ),
                                _QuickLink(
                                  icon: Icons.spa_rounded,
                                  label: 'Beauty\nBoost',
                                  bg: const Color(0xFFEFEBFB),
                                  fg: const Color(0xFF8B4F9A),
                                  onTap: _showBeautyBoostSheet,
                                ),
                                _QuickLink(
                                  icon: Icons.tune_rounded,
                                  label: 'Customize',
                                  bg: const Color(0xFFFFE8EF),
                                  fg: const Color(0xFFE45A7A),
                                  onTap: () => _open(
                                    const BrideDietPreferencesScreen(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  "Today's Meal Plan",
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: _openWeekly,
                                child: const Text(
                                  'View Full Plan',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFE8913A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (todayMeals.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                'No meals available for today.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            )
                          else
                            ...todayMeals.map((meal) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _TodayMealCard(
                                  meal: meal,
                                  onTap: _openWeekly,
                                ),
                              );
                            }),
                          const SizedBox(height: 8),
                          _DailyTipCard(
                            title: 'Daily Nutrition Tip',
                            body: _today.tip ??
                                'Stay hydrated and keep your meals colorful today.',
                            imageAsset:
                                'assets/images/new_mother_nutrition_tip.png',
                          ),
                          const SizedBox(height: 14),
                          TextButton(
                            onPressed: () => _open(
                              const BrideDietPreferencesScreen(),
                            ),
                            child: const Text(
                              'Customize My Plan',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: fg, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayMealCard extends StatelessWidget {
  const _TodayMealCard({
    required this.meal,
    this.onTap,
  });

  final BrideMeal meal;
  final VoidCallback? onTap;

  String get _title {
    if (meal.type == BrideMealType.eveningSnack ||
        meal.type == BrideMealType.midMorningSnack) {
      return 'Snack';
    }
    return meal.type.label;
  }

  Color get _color {
    switch (meal.type) {
      case BrideMealType.breakfast:
        return const Color(0xFFE86B6B);
      case BrideMealType.lunch:
        return const Color(0xFFE8A83A);
      case BrideMealType.midMorningSnack:
      case BrideMealType.eveningSnack:
        return const Color(0xFF5BA88A);
      case BrideMealType.dinner:
        return const Color(0xFF5B8FB8);
      case BrideMealType.beforeBed:
        return const Color(0xFF8B4F9A);
    }
  }

  String get _imageAsset {
    if (meal.imageAsset != null && meal.imageAsset!.isNotEmpty) {
      return meal.imageAsset!;
    }
    switch (meal.type) {
      case BrideMealType.breakfast:
        return 'assets/images/nm_meal_breakfast.png';
      case BrideMealType.lunch:
        return 'assets/images/nm_meal_lunch.png';
      case BrideMealType.midMorningSnack:
      case BrideMealType.eveningSnack:
        return 'assets/images/nm_meal_snack.png';
      case BrideMealType.dinner:
        return 'assets/images/nm_meal_dinner.png';
      case BrideMealType.beforeBed:
        return 'assets/images/nm_meal_before_bed.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _title,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2C2430),
                            ),
                          ),
                        ),
                        Text(
                          meal.time,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF9A8A94),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meal.description,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF6B5A62),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ClipOval(
                child: Image.asset(
                  _imageAsset,
                  width: 62,
                  height: 62,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 62,
                    height: 62,
                    color: color.withValues(alpha: 0.12),
                    child: Icon(Icons.restaurant_rounded, color: color),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyTipCard extends StatelessWidget {
  const _DailyTipCard({
    required this.title,
    required this.body,
    this.imageAsset,
  });

  final String title;
  final String body;
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEEAE5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF2E3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.lightbulb_rounded,
              color: Color(0xFFE8913A),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFE8913A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF5A3A4A),
                  ),
                ),
              ],
            ),
          ),
          if (imageAsset != null)
            Image.asset(
              imageAsset!,
              width: 64,
              height: 64,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox(width: 48),
            ),
        ],
      ),
    );
  }
}
