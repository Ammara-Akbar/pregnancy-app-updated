import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_colors.dart';
import '../data/pregnancy_weekly_diet_data.dart';
import '../models/pregnancy_diet_models.dart';
import '../widgets/pregnancy_day_selector.dart';
import '../widgets/pregnancy_meal_card.dart';
import '../widgets/pregnancy_nutrition_summary.dart';
import '../widgets/pregnancy_trimester_card.dart';
import 'pregnancy_diet_preferences_screen.dart';
import 'pregnancy_shopping_list_screen.dart';

class PregnancyWeeklyDietPlanScreen extends StatefulWidget {
  const PregnancyWeeklyDietPlanScreen({
    super.key,
    required this.weeksPregnant,
    this.initialDayIndex,
    this.trimesterOverride,
  });

  final int weeksPregnant;
  final int? initialDayIndex;
  final PregnancyTrimester? trimesterOverride;

  @override
  State<PregnancyWeeklyDietPlanScreen> createState() =>
      _PregnancyWeeklyDietPlanScreenState();
}

class _PregnancyWeeklyDietPlanScreenState
    extends State<PregnancyWeeklyDietPlanScreen> {
  static const _prefsKey = 'preg_diet_completions_v1';
  static const _prefKey = 'preg_diet_preferences_v1';
  static const _bookmarkKey = 'preg_full_plan_bookmarked';

  static const _disclaimer =
      'This plan provides general nutrition ideas and is not a substitute '
      'for personalized medical or dietary advice. Pregnancy nutrition needs '
      'can vary. Follow your healthcare professional\'s recommendations, '
      'especially if you have a medical condition, food allergy, dietary '
      'restriction, or pregnancy complication.';

  late final PageController _pageController;
  bool _loading = true;
  bool _error = false;
  bool _bookmarked = false;
  late PregnancyTrimester _trimester;
  PregnancyWeeklyDietPlan _plan =
      PregnancyWeeklyDietData.buildForTrimester(PregnancyTrimester.second);
  PregnancyDietPreferences _dietPrefs = const PregnancyDietPreferences();
  int _selectedIndex = 0;

  int get _todayIndex => (DateTime.now().weekday - 1).clamp(0, 6);

  PregnancyDayPlan get _day => _plan.dayAt(_selectedIndex);

  @override
  void initState() {
    super.initState();
    _trimester = widget.trimesterOverride ??
        PregnancyTrimester.fromWeek(widget.weeksPregnant);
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
      final prefs = await SharedPreferences.getInstance();
      _bookmarked = prefs.getBool(_bookmarkKey) ?? false;

      final prefRaw = prefs.getString(_prefKey);
      if (prefRaw != null && prefRaw.isNotEmpty) {
        _dietPrefs = PregnancyDietPreferences.fromMap(
          jsonDecode(prefRaw) as Map<String, dynamic>,
        );
      }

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
        _error = true;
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
          calories: (entry['calories'] as num?)?.toInt(),
          protein: (entry['protein'] as num?)?.toInt(),
          carbs: (entry['carbs'] as num?)?.toInt(),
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

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, dynamic>{};
    for (final day in _plan.days) {
      for (final meal in day.meals) {
        map[meal.id] = {
          'done': meal.isCompleted,
          'fav': meal.isFavorite,
          'name': meal.name,
          'description': meal.description,
          'calories': meal.calories,
          'protein': meal.protein,
          'carbs': meal.carbs,
        };
      }
    }
    await prefs.setString(_prefsKey, jsonEncode(map));
  }

  Future<void> _toggleBookmark() async {
    setState(() => _bookmarked = !_bookmarked);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_bookmarkKey, _bookmarked);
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

  void _updateMeal(PregnancyMeal updated) {
    final day = _day;
    final meals =
        day.meals.map((m) => m.id == updated.id ? updated : m).toList();
    setState(() {
      _plan = _plan.copyWithDay(day.copyWith(meals: meals));
    });
    _persist();
  }

  void _replaceMeal(PregnancyMeal original, PregnancyMeal alt) {
    final day = _day;
    final replaced = original.copyWith(
      name: alt.name,
      description: alt.description,
      calories: alt.calories,
      protein: alt.protein,
      carbs: alt.carbs,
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
    final meals =
        day.meals.map((m) => m.id == original.id ? replaced : m).toList();
    setState(() {
      _plan = _plan.copyWithDay(day.copyWith(meals: meals));
    });
    _persist();
  }

  void _showReplaceSheet(PregnancyMeal meal) {
    final alts = PregnancyWeeklyDietData.replacementsFor(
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
                (alt) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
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
                        color: AppColors.textDark,
                      ),
                    ),
                    subtitle: Text(
                      alt.description,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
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
              ),
            ],
          ),
        );
      },
    );
  }

  void _showTrimesterGuidance() {
    final tips = PregnancyWeeklyDietData.focusTipsFor(_trimester);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _trimester.label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _trimester.weekRange,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.magenta,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _trimester.focusBody,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Today's Nutrition Focus",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                for (final tip in tips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tip.$1, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tip.$2,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tip.$3,
                                style: const TextStyle(
                                  fontSize: 12.5,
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
                if (_trimester == PregnancyTrimester.first) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6E8),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Feeling Nauseous?',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final tip in PregnancyWeeklyDietData.nauseaTips)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• $tip',
                              style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.35,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        const Text(
                          'Talk to your healthcare professional if nausea or vomiting is severe or you cannot keep fluids down.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF8A5A2A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                const Text(
                  'Switch trimester plan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: PregnancyTrimester.values.map((t) {
                    final selected = t == _trimester;
                    return ChoiceChip(
                      label: Text(t.label.replaceAll(' Trimester', '')),
                      selected: selected,
                      selectedColor: AppColors.magenta,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppColors.textDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) {
                        Navigator.pop(context);
                        setState(() => _trimester = t);
                        _load();
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFoodGuidance() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              const Text(
                'Pregnancy-Friendly Foods',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Foods to Choose',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2E7D32),
                ),
              ),
              const SizedBox(height: 8),
              for (final f in PregnancyWeeklyDietData.foodsToChoose)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• $f',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              const Text(
                'Foods to Avoid or Check Carefully',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFC24D7F),
                ),
              ),
              const SizedBox(height: 8),
              for (final f in PregnancyWeeklyDietData.foodsToAvoid)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• $f',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              const Text(
                'Follow advice from your healthcare professional for your specific situation.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showWeeklySummary() {
    var done = 0;
    var total = 0;
    final favorites = <String>[];
    final skipped = <PregnancyMealType, int>{};
    var waterSum = 0.0;

    for (final day in _plan.days) {
      waterSum += day.waterLiters;
      for (final meal in day.meals) {
        if (meal.type == PregnancyMealType.beforeBed) continue;
        total++;
        if (meal.isCompleted) {
          done++;
        } else {
          skipped[meal.type] = (skipped[meal.type] ?? 0) + 1;
        }
        if (meal.isFavorite || meal.isCompleted) {
          favorites.add(meal.name);
        }
      }
    }

    String? mostSkipped;
    var maxSkip = 0;
    skipped.forEach((type, count) {
      if (count > maxSkip) {
        maxSkip = count;
        mostSkipped = type.label;
      }
    });

    final avgWater =
        _plan.days.isEmpty ? 0.0 : waterSum / _plan.days.length;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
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
                'Weekly Nutrition Summary',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _trimester.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.magenta,
                ),
              ),
              const SizedBox(height: 14),
              _SummaryRow(label: 'Meals completed', value: '$done / $total'),
              _SummaryRow(
                label: 'Average hydration',
                value: '${avgWater.toStringAsFixed(1)} L',
              ),
              if (favorites.isNotEmpty)
                _SummaryRow(
                  label: 'Favorite meals',
                  value: favorites.take(3).join(', '),
                ),
              if (mostSkipped != null)
                _SummaryRow(
                  label: 'Most skipped meal',
                  value: mostSkipped!,
                ),
              const SizedBox(height: 14),
              const Text(
                "You're doing great, Mama! ❤️",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Every balanced meal is one small way to care for yourself and your baby.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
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
                    'Keep going',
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

  Widget _progressCard(PregnancyDayPlan day) {
    final trackable =
        day.meals.where((m) => m.type != PregnancyMealType.beforeBed).toList();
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
            "Today's Progress  $done / $total meals completed",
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

  Widget _nutritionFocusCard() {
    final tips = PregnancyWeeklyDietData.focusTipsFor(_trimester);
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
          const Row(
            children: [
              Icon(Icons.spa_rounded, color: AppColors.magenta, size: 20),
              SizedBox(width: 8),
              Text(
                "Today's Nutrition Focus",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final tip in tips.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tip.$1, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tip.$2,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tip.$3,
                          style: const TextStyle(
                            fontSize: 12,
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

  Widget _dayBody(PregnancyDayPlan day) {
    final isToday = day.dayIndex == _todayIndex;
    final planTitle = isToday ? "Today's Meal Plan" : "${day.dayName}'s Plan";

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        PregnancyNutritionSummary(
          calories: day.calories,
          protein: day.protein,
          carbs: day.carbs,
          waterLiters: day.waterLiters,
        ),
        const SizedBox(height: 14),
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
        if (day.tip != null) ...[
          const SizedBox(height: 6),
          Text(
            day.tip!,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: AppColors.textMuted,
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (day.meals.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Text(
              'No meals planned for this day.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          ...day.meals.map(
            (meal) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PregnancyMealCard(
                meal: meal,
                showReplaceButton: true,
                onToggleDone: () => _updateMeal(
                  meal.copyWith(isCompleted: !meal.isCompleted),
                ),
                onReplace: () => _showReplaceSheet(meal),
              ),
            ),
          ),
        const SizedBox(height: 8),
        _nutritionFocusCard(),
        if (_trimester == PregnancyTrimester.first) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF6E8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Feeling Nauseous?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  PregnancyWeeklyDietData.nauseaTips.take(3).map((e) => '• $e').join('\n'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        _actionButton(
          label: 'Foods to Choose / Avoid',
          icon: Icons.restaurant_menu_rounded,
          outlined: true,
          onTap: _showFoodGuidance,
        ),
        const SizedBox(height: 10),
        _actionButton(
          label: 'Create Shopping List',
          icon: Icons.shopping_bag_outlined,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PregnancyShoppingListScreen(),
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
                builder: (_) => const PregnancyDietPreferencesScreen(),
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
                      'Weekly Diet Plan',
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Healthy Mom, Healthy Baby ❤️',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF5A3A4A),
                            ),
                          ),
                          const SizedBox(height: 12),
                          PregnancyTrimesterCard(
                            trimester: _trimester,
                            weeksPregnant: widget.weeksPregnant,
                            onTap: _showTrimesterGuidance,
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                      child: PregnancyDaySelector(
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              softWrap: true,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
