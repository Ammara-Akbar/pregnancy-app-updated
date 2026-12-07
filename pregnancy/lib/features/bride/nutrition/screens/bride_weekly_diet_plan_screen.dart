import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/preferences/user_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../data/bride_weekly_diet_data.dart';
import '../models/bride_diet_models.dart';
import '../widgets/bride_day_selector.dart';
import '../widgets/bride_meal_card.dart';
import '../widgets/bride_nutrition_summary.dart';
import 'bride_diet_preferences_screen.dart';
import 'bride_shopping_list_screen.dart';

/// Weekly Diet Plan — bridal wellness meals with pink theme.
class BrideWeeklyDietPlanScreen extends StatefulWidget {
  const BrideWeeklyDietPlanScreen({
    super.key,
    this.initialDayIndex = 0,
  });

  final int initialDayIndex;

  @override
  State<BrideWeeklyDietPlanScreen> createState() =>
      _BrideWeeklyDietPlanScreenState();
}

class _BrideWeeklyDietPlanScreenState extends State<BrideWeeklyDietPlanScreen> {
  static const _prefsKey = 'bride_diet_completions_v1';
  static const _bookmarkKey = 'bride_full_plan_bookmarked';

  static const _disclaimer =
      'This weekly diet plan provides general wellness meal ideas for '
      'brides-to-be and is not medical advice. It is not a substitute for '
      'personalized guidance from a doctor or registered dietitian. Always '
      'consult a healthcare professional before making significant changes '
      'to your diet, especially if you have allergies, medical conditions, '
      'or are planning a pregnancy.';

  late final PageController _pageController;
  bool _loading = true;
  bool _error = false;
  bool _bookmarked = false;
  BrideWeeklyDietPlan _plan = BrideWeeklyDietData.buildDefault();
  int _selectedIndex = 0;

  int get _todayIndex => (DateTime.now().weekday - 1).clamp(0, 6);

  BrideDayPlan get _day => _plan.dayAt(_selectedIndex);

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
      final prefs = await SharedPreferences.getInstance();
      _bookmarked = prefs.getBool(_bookmarkKey) ?? false;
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
        _error = true;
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

  void _updateMeal(BrideMeal updated) {
    final day = _day;
    final meals =
        day.meals.map((m) => m.id == updated.id ? updated : m).toList();
    setState(() {
      _plan = _plan.copyWithDay(day.copyWith(meals: meals));
    });
    _persist();
  }

  void _replaceMeal(BrideMeal original, BrideMeal alt) {
    final day = _day;
    final replaced = original.copyWith(
      name: alt.name,
      description: alt.description,
      calories: alt.calories,
      protein: alt.protein,
      imageAsset: alt.imageAsset,
      isCompleted: false,
    );
    final meals =
        day.meals.map((m) => m.id == original.id ? replaced : m).toList();
    setState(() {
      _plan = _plan.copyWithDay(day.copyWith(meals: meals));
    });
    _persist();
  }

  void _showReplaceSheet(BrideMeal meal) {
    final alts = BrideWeeklyDietData.replacementsFor(meal.type);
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

  void _showWeeklySummary() {
    var done = 0;
    var total = 0;
    for (final day in _plan.days) {
      for (final meal in day.meals) {
        total++;
        if (meal.isCompleted) done++;
      }
    }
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
              const SizedBox(height: 10),
              Text(
                '$done / $total meals completed',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.magenta,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "You're taking care of yourself, one meal at a time.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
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
                  'Nourish your body.\nFeel your best.',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: Color(0xFF5A3A6E),
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Small healthy choices today can help you feel confident and energized for your big day.',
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
            errorBuilder: (_, __, ___) => const Icon(
              Icons.restaurant_menu_rounded,
              size: 56,
              color: AppColors.magenta,
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressCard(BrideDayPlan day) {
    final done = day.completedCount;
    final total = day.meals.length;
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
            '$done / $total meals completed',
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

  Widget _beautyBoostCard() {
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
                'Beauty Boost',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final tip in BrideWeeklyDietData.beautyTips) ...[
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
        ],
      ),
    );
  }

  Widget _weddingCountdownCard() {
    final wedding = UserPreferences.instance.weddingDate;
    String headline;
    if (wedding != null) {
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day);
      final end = DateTime(wedding.year, wedding.month, wedding.day);
      final days = end.difference(start).inDays;
      if (days < 0) {
        headline = 'Your wedding day has passed — keep glowing';
      } else if (days == 0) {
        headline = 'Your wedding is today!';
      } else if (days == 1) {
        headline = '1 Day to Go';
      } else {
        headline = '$days Days to Go';
      }
    } else {
      headline = 'Add your wedding date in profile';
    }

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
          const Text(
            'Your Big Day Countdown',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.magenta,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.magenta,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  headline,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF5A3A4A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "This Week's Focus",
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.magenta,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Stay hydrated, eat balanced meals and keep your routine consistent.',
            softWrap: true,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: Color(0xFF5A4A55),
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

  Widget _dayBody(BrideDayPlan day) {
    final isToday = day.dayIndex == _todayIndex;
    final planTitle = isToday ? "Today's Plan" : "${day.dayName}'s Plan";

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        BrideNutritionSummary(
          calories: day.calories,
          protein: day.protein,
          waterLiters: day.waterLiters,
          fruitVegServings: day.fruitVegServings,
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
              child: BrideMealCard(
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
        _beautyBoostCard(),
        const SizedBox(height: 14),
        _weddingCountdownCard(),
        const SizedBox(height: 16),
        _actionButton(
          label: 'Create Shopping List',
          icon: Icons.shopping_bag_outlined,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BrideShoppingListScreen(),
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
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BrideDietPreferencesScreen(),
              ),
            );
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
                      child: _heroBanner(),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                      child: BrideDaySelector(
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
