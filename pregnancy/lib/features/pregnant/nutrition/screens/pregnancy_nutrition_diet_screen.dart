import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_colors.dart';
import '../data/pregnancy_weekly_diet_data.dart';
import '../models/pregnancy_diet_models.dart';
import '../widgets/pregnancy_meal_card.dart';
import '../widgets/pregnancy_nutrition_summary.dart';
import '../widgets/pregnancy_trimester_card.dart';
import 'pregnancy_diet_preferences_screen.dart';
import 'pregnancy_weekly_diet_plan_screen.dart';

/// Nutrition & Diet hub — opens Weekly Diet Plan for the current trimester.
class PregnancyNutritionDietScreen extends StatefulWidget {
  const PregnancyNutritionDietScreen({
    super.key,
    required this.weeksPregnant,
  });

  final int weeksPregnant;

  @override
  State<PregnancyNutritionDietScreen> createState() =>
      _PregnancyNutritionDietScreenState();
}

class _PregnancyNutritionDietScreenState
    extends State<PregnancyNutritionDietScreen> {
  static const _prefsKey = 'preg_diet_completions_v1';
  static const _favKey = 'preg_diet_screen_bookmarked';

  bool _loading = true;
  bool _bookmarked = false;
  late PregnancyTrimester _trimester;
  PregnancyWeeklyDietPlan _plan =
      PregnancyWeeklyDietData.buildForTrimester(PregnancyTrimester.second);

  int get _todayIndex => (DateTime.now().weekday - 1).clamp(0, 6);

  PregnancyDayPlan get _today => _plan.dayAt(_todayIndex);

  List<PregnancyMeal> get _todayPreviewMeals {
    final day = _today;
    PregnancyMeal? breakfast;
    PregnancyMeal? lunch;
    PregnancyMeal? snack;
    PregnancyMeal? dinner;
    for (final m in day.meals) {
      switch (m.type) {
        case PregnancyMealType.breakfast:
          breakfast = m;
        case PregnancyMealType.lunch:
          lunch = m;
        case PregnancyMealType.eveningSnack:
          snack = m;
        case PregnancyMealType.morningSnack:
          snack ??= m;
        case PregnancyMealType.dinner:
          dinner = m;
        case PregnancyMealType.beforeBed:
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
    _trimester = PregnancyTrimester.fromWeek(widget.weeksPregnant);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      _bookmarked = prefs.getBool(_favKey) ?? false;
      var plan = PregnancyWeeklyDietData.buildForTrimester(_trimester);
      final raw = prefs.getString(_prefsKey);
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
        _plan = PregnancyWeeklyDietData.buildForTrimester(_trimester);
        _loading = false;
      });
    }
  }

  PregnancyWeeklyDietPlan _applyPersisted(
    PregnancyWeeklyDietPlan plan,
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
    return PregnancyWeeklyDietPlan(
      id: plan.id,
      title: plan.title,
      trimester: plan.trimester,
      days: days,
    );
  }

  Future<void> _toggleBookmark() async {
    setState(() => _bookmarked = !_bookmarked);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_favKey, _bookmarked);
  }

  Future<void> _openWeekly() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PregnancyWeeklyDietPlanScreen(
          weeksPregnant: widget.weeksPregnant,
          initialDayIndex: _todayIndex,
          trimesterOverride: _trimester,
        ),
      ),
    );
    if (mounted) await _load();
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
                                      children: [
                                        Text(
                                          'Healthy Mom,\nHealthy Baby ❤️',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF3A2A35),
                                            height: 1.15,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Simple, practical meals for your trimester — balanced nutrition, hydration and energy.',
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
                                  width: 110,
                                  height: 110,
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
                          const SizedBox(height: 14),
                          PregnancyTrimesterCard(
                            trimester: _trimester,
                            weeksPregnant: widget.weeksPregnant,
                            onTap: _openWeekly,
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.ringPink),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Today's nutrition targets",
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                PregnancyNutritionSummary(
                                  calories: _today.calories,
                                  protein: _today.protein,
                                  carbs: _today.carbs,
                                  waterLiters: _today.waterLiters,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  "What should I eat today?",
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
                            ...todayMeals.map(
                              (meal) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: PregnancyMealCard(
                                  meal: meal,
                                  onToggleDone: _openWeekly,
                                  showReplaceButton: false,
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: _openWeekly,
                              icon: const Icon(Icons.calendar_view_week_rounded),
                              label: const Text(
                                'Open Weekly Diet Plan',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.magenta,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const PregnancyDietPreferencesScreen(),
                                ),
                              );
                            },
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
