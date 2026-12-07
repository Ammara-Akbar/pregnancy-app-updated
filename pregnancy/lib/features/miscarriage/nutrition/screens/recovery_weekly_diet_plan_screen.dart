import 'package:flutter/material.dart';

import '../../../../core/services/user_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../../miscarriage_emotional_support_screen.dart';
import '../data/ms_nutrition_firebase.dart';
import '../data/recovery_weekly_diet_data.dart';
import '../models/recovery_diet_models.dart';
import '../widgets/recovery_day_selector.dart';
import '../widgets/recovery_meal_card.dart';
import '../widgets/recovery_nutrition_summary.dart';
import 'recovery_diet_preferences_screen.dart';
import 'recovery_shopping_list_screen.dart';

class RecoveryWeeklyDietPlanScreen extends StatefulWidget {
  const RecoveryWeeklyDietPlanScreen({
    super.key,
    this.initialDayIndex,
  });

  final int? initialDayIndex;

  @override
  State<RecoveryWeeklyDietPlanScreen> createState() =>
      _RecoveryWeeklyDietPlanScreenState();
}

class _RecoveryWeeklyDietPlanScreenState
    extends State<RecoveryWeeklyDietPlanScreen> {
  static const _disclaimer =
      'This nutrition plan provides general food and hydration ideas and is '
      'not a substitute for medical advice. Recovery after pregnancy loss can '
      'vary from person to person. Follow your healthcare professional\'s '
      'advice and contact them if you have concerns about your recovery.';

  late final PageController _pageController;
  bool _loading = true;
  bool _error = false;
  bool _bookmarked = false;
  RecoveryWeeklyDietPlan _plan = RecoveryWeeklyDietData.buildDefault();
  RecoveryDietPreferences _dietPrefs = const RecoveryDietPreferences();
  int _selectedIndex = 0;

  int get _todayIndex => (DateTime.now().weekday - 1).clamp(0, 6);

  RecoveryDayPlan get _day => _plan.dayAt(_selectedIndex);

  @override
  void initState() {
    super.initState();
    _selectedIndex = (widget.initialDayIndex ?? _todayIndex).clamp(0, 6);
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
        MsNutritionFirebase.loadPlan(),
        MsNutritionFirebase.getBookmark(
          MsNutritionFirebase.fullPlanBookmarkKey,
        ),
        MsNutritionFirebase.loadDietPreferences(),
      ]);
      if (!mounted) return;
      setState(() {
        _plan = results[0] as RecoveryWeeklyDietPlan;
        _bookmarked = results[1] as bool;
        _dietPrefs = results[2] as RecoveryDietPreferences;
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
      await MsNutritionFirebase.setBookmark(
        MsNutritionFirebase.fullPlanBookmarkKey,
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

  Future<void> _updateMeal(RecoveryMeal updated) async {
    final day = _day;
    final previous = day.meals.firstWhere(
      (m) => m.id == updated.id,
      orElse: () => updated,
    );
    final meals =
        day.meals.map((m) => m.id == updated.id ? updated : m).toList();
    setState(() => _plan = _plan.copyWithDay(day.copyWith(meals: meals)));
    try {
      if (previous.isCompleted != updated.isCompleted) {
        await MsNutritionFirebase.setMealDone(
          plan: _plan,
          meal: updated,
          done: updated.isCompleted,
        );
      }
      if (previous.name != updated.name ||
          previous.description != updated.description ||
          previous.isFavorite != updated.isFavorite ||
          previous.calories != updated.calories ||
          previous.protein != updated.protein ||
          previous.imageAsset != updated.imageAsset) {
        await MsNutritionFirebase.persistMealMeta(updated);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _plan = _plan.copyWithDay(
          day.copyWith(
            meals: day.meals
                .map((m) => m.id == previous.id ? previous : m)
                .toList(),
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _replaceMeal(RecoveryMeal original, RecoveryMeal alt) async {
    final replaced = original.copyWith(
      name: alt.name,
      description: alt.description,
      calories: alt.calories,
      protein: alt.protein,
      imageAsset: alt.imageAsset,
      isCompleted: false,
      isVegetarian: alt.isVegetarian,
      containsDairy: alt.containsDairy,
      containsGluten: alt.containsGluten,
      containsNuts: alt.containsNuts,
      containsMeat: alt.containsMeat,
      containsFish: alt.containsFish,
      containsEgg: alt.containsEgg,
      tags: alt.tags,
    );
    final day = _day;
    final meals =
        day.meals.map((m) => m.id == original.id ? replaced : m).toList();
    setState(() => _plan = _plan.copyWithDay(day.copyWith(meals: meals)));
    try {
      await MsNutritionFirebase.persistMealMeta(replaced);
      await MsNutritionFirebase.setMealDone(
        plan: _plan,
        meal: replaced,
        done: false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _plan = _plan.copyWithDay(
          day.copyWith(
            meals: day.meals
                .map((m) => m.id == original.id ? original : m)
                .toList(),
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  void _showReplaceSheet(RecoveryMeal meal) {
    final alts = RecoveryWeeklyDietData.replacementsFor(
      meal.type,
      prefs: _dietPrefs,
    );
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
                      alt.imageAsset ?? imgFallback,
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

  static const imgFallback = 'assets/images/nm_meal_breakfast.png';

  void _showWeeklySummary() {
    var done = 0;
    var total = 0;
    final favorites = <String>[];
    var waterSum = 0.0;

    for (final day in _plan.days) {
      waterSum += day.waterLiters;
      for (final meal in day.meals) {
        if (meal.type == RecoveryMealType.beforeBed) continue;
        total++;
        if (meal.isCompleted) {
          done++;
          favorites.add(meal.name);
        }
      }
    }
    final avgWater =
        _plan.days.isEmpty ? 0.0 : waterSum / _plan.days.length;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE4EE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.magenta,
                  size: 28,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Weekly Summary',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$done / $total meals completed',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.magenta,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Average hydration · ${avgWater.toStringAsFixed(1)} L',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              if (favorites.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Meals you completed: ${favorites.take(3).join(', ')}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'You cared for yourself this week. That\'s enough. ❤️',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Continue gently',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _progressCard(RecoveryDayPlan day) {
    final trackable = day.meals
        .where((m) => m.type != RecoveryMealType.beforeBed)
        .toList();
    final done = trackable.where((m) => m.isCompleted).length;
    final total = trackable.length;
    final progress = total == 0 ? 0.0 : done / total;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$done of $total meals completed',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFFFE4EE),
              color: AppColors.magenta,
            ),
          ),
        ],
      ),
    );
  }

  Widget _focusCard(RecoveryDayPlan day) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE4EC),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Focus: ${day.focusTitle}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF5A3A4A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            day.focusBody,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: Color(0xFF5A4A55),
            ),
          ),
        ],
      ),
    );
  }

  Widget _selfCareCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Be Gentle With Yourself',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Some days may feel easier than others. There is no right timeline for healing.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MiscarriageEmotionalSupportScreen(),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.magenta,
                side: const BorderSide(color: AppColors.magenta, width: 1.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Text(
                'Explore Mental Wellbeing',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool outlined = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: outlined
          ? OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, size: 18),
              label: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.magenta,
                side: const BorderSide(color: AppColors.magenta, width: 1.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            )
          : ElevatedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, size: 18),
              label: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w800),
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
    );
  }

  Widget _dayBody(RecoveryDayPlan day) {
    final isToday = day.dayIndex == _todayIndex;
    final planTitle = isToday ? "Today's Meals" : "${day.dayName}'s Meals";

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        RecoveryNutritionSummary(
          protein: day.protein,
          waterLiters: day.waterLiters,
          ironServings: day.ironServings,
          fruitVegServings: day.fruitVegServings,
        ),
        const SizedBox(height: 12),
        _focusCard(day),
        const SizedBox(height: 12),
        _progressCard(day),
        const SizedBox(height: 18),
        Text(
          planTitle,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 12),
        ...RecoveryWeeklyDietData.displayMealsForDay(day).map(
          (meal) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: RecoveryMealCard(
              meal: meal,
              showReplaceButton: isToday,
              readOnly: !isToday,
              onToggleDone: isToday
                  ? () => _updateMeal(
                        meal.copyWith(isCompleted: !meal.isCompleted),
                      )
                  : null,
              onReplace: isToday ? () => _showReplaceSheet(meal) : null,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _selfCareCard(),
        const SizedBox(height: 16),
        _actionButton(
          label: 'Create Shopping List',
          icon: Icons.shopping_bag_outlined,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RecoveryShoppingListScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        _actionButton(
          label: 'View Weekly Summary',
          icon: Icons.insights_rounded,
          outlined: true,
          onTap: _showWeeklySummary,
        ),
        const SizedBox(height: 10),
        _actionButton(
          label: 'Customize My Plan',
          icon: Icons.tune_rounded,
          outlined: true,
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RecoveryDietPreferencesScreen(),
              ),
            );
            if (mounted) await _load();
          },
        ),
        const SizedBox(height: 18),
        const Text(
          _disclaimer,
          style: TextStyle(
            fontSize: 11.5,
            height: 1.4,
            color: AppColors.textMuted,
          ),
        ),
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
                      'Weekly Recovery Plan',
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
                  child: ElevatedButton(
                    onPressed: _load,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Retry'),
                  ),
                ),
              )
            else ...[
              Expanded(
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 6, 20, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Nourish your body. Give yourself time to heal. ❤️',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF5A3A4A),
                            height: 1.3,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                      child: RecoveryDaySelector(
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
                        onPageChanged: (i) =>
                            setState(() => _selectedIndex = i),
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
