import 'package:flutter/material.dart';

import '../../../../core/services/user_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../new_mother/nutrition/widgets/diet_tip_card.dart';
import '../data/ms_nutrition_firebase.dart';
import '../data/recovery_weekly_diet_data.dart';
import '../models/recovery_diet_models.dart';
import '../widgets/recovery_meal_card.dart';
import 'recovery_diet_preferences_screen.dart';
import 'recovery_weekly_diet_plan_screen.dart';

/// Recovery Nutrition hub — Firebase-backed, same day meals as View Full Plan.
class RecoveryNutritionScreen extends StatefulWidget {
  const RecoveryNutritionScreen({super.key});

  @override
  State<RecoveryNutritionScreen> createState() =>
      _RecoveryNutritionScreenState();
}

class _RecoveryNutritionScreenState extends State<RecoveryNutritionScreen> {
  bool _loading = true;
  bool _bookmarked = false;
  RecoveryWeeklyDietPlan _plan = RecoveryWeeklyDietData.buildDefault();

  int get _todayIndex => (DateTime.now().weekday - 1).clamp(0, 6);

  RecoveryDayPlan get _today => _plan.dayAt(_todayIndex);

  /// Same meals / order as View Full Plan for today.
  List<RecoveryMeal> get _todayPreviewMeals =>
      RecoveryWeeklyDietData.displayMealsForDay(_today);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        MsNutritionFirebase.loadPlan(),
        MsNutritionFirebase.getBookmark(MsNutritionFirebase.hubBookmarkKey),
      ]);
      if (!mounted) return;
      setState(() {
        _plan = results[0] as RecoveryWeeklyDietPlan;
        _bookmarked = results[1] as bool;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _plan = RecoveryWeeklyDietData.buildDefault();
        _loading = false;
      });
    }
  }

  Future<void> _toggleBookmark() async {
    final next = !_bookmarked;
    setState(() => _bookmarked = next);
    try {
      await MsNutritionFirebase.setBookmark(
        MsNutritionFirebase.hubBookmarkKey,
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

  Future<void> _toggleMealDone(RecoveryMeal meal) async {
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
      await MsNutritionFirebase.setMealDone(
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
        builder: (_) => RecoveryWeeklyDietPlanScreen(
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

  static const _focusItems = [
    (
      Icons.water_drop_rounded,
      Color(0xFFE0F2FE),
      Color(0xFF4A90C8),
      'Hydration',
      'Keep water nearby and take regular sips.',
    ),
    (
      Icons.eco_rounded,
      Color(0xFFE8F5E0),
      Color(0xFF4CAF70),
      'Iron-rich foods',
      'Lentils, beans, leafy greens or meat where appropriate.',
    ),
    (
      Icons.restaurant_rounded,
      Color(0xFFFFF2E3),
      Color(0xFFE8913A),
      'Protein & balanced meals',
      'Include protein, vegetables and whole grains.',
    ),
    (
      Icons.spa_rounded,
      Color(0xFFFCEBEF),
      Color(0xFFC24D7F),
      'Rest & self-care',
      'Give yourself permission to rest and go gently.',
    ),
  ];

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
                            'Recovery Nutrition',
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
                                          'Nourish your body.\nGive yourself time to heal. ❤️',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF3A2A35),
                                            height: 1.2,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Your body and emotions both deserve care. Take things one day at a time.',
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
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => Image.asset(
                                    'assets/images/diet_illust_hero.png',
                                    width: 100,
                                    height: 100,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.local_cafe_rounded,
                                      size: 56,
                                      color: AppColors.magenta,
                                    ),
                                  ),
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
                                    fontSize: 16,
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
                          const SizedBox(height: 6),
                          Text(
                            'Focus: ${_today.focusTitle}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.magenta,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (todayMeals.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'No meals for today yet.',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          else
                            ...todayMeals.map(
                              (meal) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: RecoveryMealCard(
                                  meal: meal,
                                  onToggleDone: () => _toggleMealDone(meal),
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          DietTipCard(
                            title: 'Daily Nutrition Tip',
                            body: _today.focusBody,
                            imageAsset:
                                'assets/images/new_mother_nutrition_tip.png',
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            "This Week's Focus",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final item in _focusItems)
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: item.$2,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      item.$1,
                                      color: item.$3,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.$4,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.$5,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            height: 1.3,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => _open(
                              const RecoveryDietPreferencesScreen(),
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
