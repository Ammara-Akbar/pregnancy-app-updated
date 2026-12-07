import 'package:flutter/material.dart';

import '../../../../core/services/user_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../data/nm_nutrition_firebase.dart';
import '../data/weekly_diet_plan_data.dart';
import '../models/diet_plan_model.dart';
import '../models/meal_model.dart';
import '../widgets/diet_tip_card.dart';
import '../widgets/full_plan_meal_card.dart';
import '../widgets/nutrition_summary_card.dart';
import 'diet_preferences_screen.dart';
import 'weekly_diet_plan_screen.dart';

/// Nutrition & Diet hub — matches the design screenshot (pink theme).
class NewMotherNutritionDietScreen extends StatefulWidget {
  const NewMotherNutritionDietScreen({super.key});

  @override
  State<NewMotherNutritionDietScreen> createState() =>
      _NewMotherNutritionDietScreenState();
}

class _NewMotherNutritionDietScreenState
    extends State<NewMotherNutritionDietScreen> {
  bool _loading = true;
  bool _bookmarked = false;
  WeeklyDietPlan _plan = WeeklyDietPlanData.buildDefault();

  int get _todayIndex {
    // Monday = 0 … Sunday = 6
    return (DateTime.now().weekday - 1).clamp(0, 6);
  }

  DayPlan get _today => _plan.dayAt(_todayIndex);

  /// Same meals / order as View Full Plan for today.
  List<Meal> get _todayPreviewMeals =>
      WeeklyDietPlanData.displayMealsForDay(_today);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        NmNutritionFirebase.loadPlan(),
        NmNutritionFirebase.getBookmark(NmNutritionFirebase.hubBookmarkKey),
      ]);
      if (!mounted) return;
      setState(() {
        _plan = results[0] as WeeklyDietPlan;
        _bookmarked = results[1] as bool;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _plan = WeeklyDietPlanData.buildDefault();
        _loading = false;
      });
    }
  }

  Future<void> _toggleBookmark() async {
    final next = !_bookmarked;
    setState(() => _bookmarked = next);
    try {
      await NmNutritionFirebase.setBookmark(
        NmNutritionFirebase.hubBookmarkKey,
        next,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _bookmarked = !next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _toggleMealDone(Meal meal) async {
    final nextDone = !meal.isCompleted;
    final day = _today;
    final meals = day.meals
        .map(
          (m) => m.id == meal.id ? m.copyWith(isCompleted: nextDone) : m,
        )
        .toList();
    setState(() {
      _plan = _plan.copyWithDay(day.copyWith(meals: meals));
    });
    try {
      await NmNutritionFirebase.setMealDone(
        plan: _plan,
        meal: meal,
        done: nextDone,
      );
    } catch (e) {
      if (!mounted) return;
      final rolled = day.meals
          .map(
            (m) =>
                m.id == meal.id ? m.copyWith(isCompleted: !nextDone) : m,
          )
          .toList();
      setState(() {
        _plan = _plan.copyWithDay(day.copyWith(meals: rolled));
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openWeekly() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WeeklyDietPlanScreen(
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Eat Well, Heal Well',
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF3A2A35),
                                            height: 1.15,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Good nutrition fuels your body and supports your recovery.',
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
                                  errorBuilder: (_, __, ___) => Image.asset(
                                    'assets/images/diet_illust_hero.png',
                                    width: 110,
                                    height: 110,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.restaurant_menu_rounded,
                                      size: 56,
                                      color: AppColors.magenta,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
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
                                  'Postpartum nutrition focus',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Aim for steady calories, protein for healing, iron & calcium for recovery and breastfeeding, plus plenty of fluids.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                NutritionSummaryRow(
                                  calories: _today.calories,
                                  protein: _today.protein,
                                  carbs: _today.carbs,
                                  waterLiters: _today.waterLiters,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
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
                                child: FullPlanMealCard(
                                  meal: meal,
                                  onToggleDone: () => _toggleMealDone(meal),
                                ),
                              );
                            }),
                          const SizedBox(height: 8),
                          DietTipCard(
                            title: 'Daily Nutrition Tip',
                            body: _today.tip ??
                                'Include protein, iron and calcium in your diet to heal faster and boost energy.',
                            imageAsset:
                                'assets/images/new_mother_nutrition_tip.png',
                          ),
                          const SizedBox(height: 14),
                          TextButton(
                            onPressed: () => _open(
                              const DietPreferencesScreen(),
                            ),
                            child: const Text(
                              'Edit My Preferences',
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
