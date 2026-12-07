import 'package:flutter/material.dart';

import '../../../../core/services/user_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../data/nm_nutrition_firebase.dart';
import '../data/weekly_diet_plan_data.dart';
import '../models/diet_plan_model.dart';
import '../models/meal_model.dart';
import '../widgets/day_selector.dart';
import '../widgets/full_plan_meal_card.dart';
import '../widgets/nutrition_summary_card.dart';
import 'diet_preferences_screen.dart';

/// View Full Plan — layout matching the design screenshot.
class WeeklyDietPlanScreen extends StatefulWidget {
  const WeeklyDietPlanScreen({
    super.key,
    this.initialDayIndex = 0,
  });

  final int initialDayIndex;

  @override
  State<WeeklyDietPlanScreen> createState() => _WeeklyDietPlanScreenState();
}

class _WeeklyDietPlanScreenState extends State<WeeklyDietPlanScreen> {
  late final PageController _pageController;
  bool _loading = true;
  bool _error = false;
  bool _bookmarked = false;
  WeeklyDietPlan _plan = WeeklyDietPlanData.buildDefault();
  int _selectedIndex = 0;

  int get _todayIndex => (DateTime.now().weekday - 1).clamp(0, 6);

  DayPlan get _day => _plan.dayAt(_selectedIndex);

  List<Meal> _displayMeals(DayPlan day) =>
      WeeklyDietPlanData.displayMealsForDay(day);

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialDayIndex.clamp(0, 6);
    _pageController = PageController(initialPage: _selectedIndex);
    _load();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final results = await Future.wait([
        NmNutritionFirebase.loadPlan(),
        NmNutritionFirebase.getBookmark(
          NmNutritionFirebase.fullPlanBookmarkKey,
        ),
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
        _error = true;
        _loading = false;
      });
    }
  }

  Future<void> _toggleBookmark() async {
    final next = !_bookmarked;
    setState(() => _bookmarked = next);
    try {
      await NmNutritionFirebase.setBookmark(
        NmNutritionFirebase.fullPlanBookmarkKey,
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

  void _selectDay(int index) {
    setState(() => _selectedIndex = index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _updateMeal(Meal updated, {Meal? previous}) async {
    // Only today's meals can be marked done / replaced.
    if (_day.dayIndex != _todayIndex) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can only update today’s meals'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final day = _day;
    final meals =
        day.meals.map((m) => m.id == updated.id ? updated : m).toList();
    setState(() {
      _plan = _plan.copyWithDay(day.copyWith(meals: meals));
    });
    try {
      final doneChanged =
          previous == null || previous.isCompleted != updated.isCompleted;
      final metaChanged = previous == null ||
          previous.name != updated.name ||
          previous.description != updated.description ||
          previous.calories != updated.calories ||
          previous.protein != updated.protein ||
          previous.carbs != updated.carbs ||
          previous.imageAsset != updated.imageAsset ||
          previous.isFavorite != updated.isFavorite;

      if (doneChanged) {
        await NmNutritionFirebase.setMealDone(
          plan: _plan,
          meal: updated,
          done: updated.isCompleted,
        );
      }
      if (metaChanged) {
        await NmNutritionFirebase.persistMealMeta(updated);
      }
    } catch (e) {
      if (!mounted) return;
      if (previous != null) {
        final rolled = day.meals
            .map((m) => m.id == previous.id ? previous : m)
            .toList();
        setState(() {
          _plan = _plan.copyWithDay(day.copyWith(meals: rolled));
        });
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  void _replaceMeal(Meal original, Meal alt) {
    final replaced = original.copyWith(
      name: alt.name,
      description: alt.description,
      calories: alt.calories,
      protein: alt.protein,
      carbs: alt.carbs,
      imageAsset: alt.imageAsset,
      isCompleted: false,
    );
    _updateMeal(replaced, previous: original);
  }

  void _showReplaceSheet(Meal meal) {
    if (_day.dayIndex != _todayIndex) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can only replace today’s meals'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final alts = WeeklyDietPlanData.replacementsFor(meal.type);
    if (alts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No replacements available')),
      );
      return;
    }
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
              const Text(
                'Replace meal',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose an alternative for ${meal.type.label.toLowerCase()}.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              ...alts.map(
                (alt) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ClipOval(
                    child: Image.asset(
                      alt.imageAsset ??
                          'assets/images/nm_meal_breakfast.png',
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 44,
                        height: 44,
                        color: const Color(0xFFFFE4EE),
                        child: const Icon(
                          Icons.restaurant_rounded,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    alt.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    alt.description,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.magenta,
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _replaceMeal(meal, alt);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showTips() {
    final tip = _day.tip ??
        'Include protein, iron and calcium to support recovery and energy.';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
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
                  Icon(Icons.lightbulb_rounded, color: Color(0xFFE8913A)),
                  SizedBox(width: 8),
                  Text(
                    'Nutrition Tips',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                tip,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'This plan provides general nutrition ideas and is not a substitute for personalized medical or dietary advice.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DietPreferencesScreen(),
                    ),
                  );
                },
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
        );
      },
    );
  }

  Widget _heroBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE4EC),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Balanced Nutrition.\nBetter Recovery.',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: Color(0xFF5A3A6E),
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'A well-balanced diet helps you heal faster, boosts energy and supports breast milk production.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF5A4A55),
                  ),
                ),
              ],
            ),
          ),
          Image.asset(
            'assets/images/new_mother_nutrition_hero_bowl.png',
            width: 110,
            height: 110,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Image.asset(
              'assets/images/diet_illust_hero.png',
              width: 100,
              height: 100,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.restaurant_menu_rounded,
                size: 56,
                color: AppColors.magenta,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rememberCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE4F5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFFE0D4F0),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: Color(0xFF8B4F9A),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Remember',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF8B4F9A),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Stay hydrated, eat mindfully and rest whenever your baby rests.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF5A4A5A),
                  ),
                ),
              ],
            ),
          ),
          Image.asset(
            'assets/images/new_mother_nutrition_remember.png',
            width: 72,
            height: 72,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Image.asset(
              'assets/images/diet_illust_hydrate.png',
              width: 64,
              height: 64,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.water_drop_rounded,
                size: 36,
                color: Color(0xFF8B4F9A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayBody(DayPlan day) {
    final meals = _displayMeals(day);
    final isToday = day.dayIndex == _todayIndex;
    final planTitle = isToday ? "Today's Plan" : '${day.dayName}\'s Plan';

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        NutritionSummaryRow(
          calories: day.calories,
          protein: day.protein,
          carbs: day.carbs,
          waterLiters: day.waterLiters,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                planTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
            if (!isToday)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Text(
                  'View only',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            GestureDetector(
              onTap: _showTips,
              child: const Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 18,
                    color: AppColors.magenta,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Tips',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.magenta,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (meals.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Text(
              'No meals planned for this day.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          ...meals.map(
            (meal) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FullPlanMealCard(
                meal: meal,
                readOnly: !isToday,
                showReplaceButton: isToday,
                onToggleDone: () {
                  if (!isToday) return;
                  final next =
                      meal.copyWith(isCompleted: !meal.isCompleted);
                  _updateMeal(next, previous: meal);
                },
                onReplace: isToday ? () => _showReplaceSheet(meal) : null,
              ),
            ),
          ),
        const SizedBox(height: 8),
        _rememberCard(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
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
                      'View Full Plan',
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
            if (_loading)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.magenta),
                ),
              )
            else if (_error)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Couldn’t load your plan.',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _load,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Expanded(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                      child: _heroBanner(),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                      child: DaySelector(
                        days: _plan.days,
                        selectedIndex: _selectedIndex,
                        todayWeekdayIndex: _todayIndex,
                        onSelected: _selectDay,
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _plan.days.length,
                        onPageChanged: (i) {
                          setState(() => _selectedIndex = i);
                        },
                        itemBuilder: (context, i) =>
                            _dayBody(_plan.dayAt(i)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
