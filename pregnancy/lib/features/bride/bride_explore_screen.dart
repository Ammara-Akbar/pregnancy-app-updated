import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'bride_budget_planner_screen.dart';
import 'bride_nutrition_guide_screen.dart';
import 'bride_plan_task.dart';
import 'bride_skincare_guide_screen.dart';
import 'bride_today_tasks_screen.dart';
import 'bride_venues_screen.dart';
import 'bride_workout_plan_screen.dart';

enum BrideExploreDestination {
  checklist,
  diet,
  workout,
  skincare,
  venues,
  budget,
}

class BrideExploreItem {
  const BrideExploreItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.bgColor,
    required this.destination,
  });

  final String id;
  final String title;
  final String subtitle;
  final String imageAsset;
  final Color bgColor;
  final BrideExploreDestination destination;
}

abstract final class BrideExploreData {
  static const items = <BrideExploreItem>[
    BrideExploreItem(
      id: 'checklist',
      title: 'Checklist',
      subtitle: 'Today’s bridal prep tasks',
      imageAsset: 'assets/images/bride_explore_checklist.png',
      bgColor: Color(0xFFFCE4EC),
      destination: BrideExploreDestination.checklist,
    ),
    BrideExploreItem(
      id: 'diet',
      title: 'Diet Plan',
      subtitle: 'Meals for energy & glow',
      imageAsset: 'assets/images/bride_explore_diet.png',
      bgColor: Color(0xFFE8F5E9),
      destination: BrideExploreDestination.diet,
    ),
    BrideExploreItem(
      id: 'workout',
      title: 'Workout',
      subtitle: 'Gentle bridal fitness',
      imageAsset: 'assets/images/bride_explore_workout.png',
      bgColor: Color(0xFFF3E5F5),
      destination: BrideExploreDestination.workout,
    ),
    BrideExploreItem(
      id: 'skincare',
      title: 'Skincare',
      subtitle: 'Routine for bridal radiance',
      imageAsset: 'assets/images/bride_explore_skincare.png',
      bgColor: Color(0xFFFCE4EC),
      destination: BrideExploreDestination.skincare,
    ),
    BrideExploreItem(
      id: 'venues',
      title: 'Venues',
      subtitle: 'Browse & shortlist spaces',
      imageAsset: 'assets/images/bride_explore_venues.png',
      bgColor: Color(0xFFFFF3E0),
      destination: BrideExploreDestination.venues,
    ),
    BrideExploreItem(
      id: 'budget',
      title: 'Budget Planner',
      subtitle: 'Track wedding spending',
      imageAsset: 'assets/images/bride_explore_budget.png',
      bgColor: Color(0xFFF3E5F5),
      destination: BrideExploreDestination.budget,
    ),
  ];

  static Future<void> open(
    BuildContext context,
    BrideExploreItem item, {
    List<BridePlanTask>? todayTasks,
  }) async {
    switch (item.destination) {
      case BrideExploreDestination.checklist:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BrideTodayTasksScreen(
              tasks: todayTasks ?? const [],
            ),
          ),
        );
      case BrideExploreDestination.diet:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const BrideNutritionGuideScreen(),
          ),
        );
      case BrideExploreDestination.workout:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const BrideWorkoutPlanScreen(),
          ),
        );
      case BrideExploreDestination.skincare:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const BrideSkincareGuideScreen(),
          ),
        );
      case BrideExploreDestination.venues:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const BrideVenuesScreen(),
          ),
        );
      case BrideExploreDestination.budget:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const BrideBudgetPlannerScreen(),
          ),
        );
    }
  }
}

/// Full “Explore For You” hub.
class BrideExploreScreen extends StatelessWidget {
  const BrideExploreScreen({
    super.key,
    this.todayTasks = const [],
  });

  final List<BridePlanTask> todayTasks;

  static const _bg = Color(0xFFFFF5F7);

  @override
  Widget build(BuildContext context) {
    final items = BrideExploreData.items;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'Explore For You',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const Text(
            'Everything for your bridal prep',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Diet, workout, skincare, venues, budget, and daily checklist — all in one place.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Text(
                'All tools',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              Text(
                '${items.length} options',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < items.length; i += 2) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ExploreTile(
                    item: items[i],
                    onTap: () => BrideExploreData.open(
                      context,
                      items[i],
                      todayTasks: todayTasks,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < items.length
                      ? _ExploreTile(
                          item: items[i + 1],
                          onTap: () => BrideExploreData.open(
                            context,
                            items[i + 1],
                            todayTasks: todayTasks,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
            if (i + 2 < items.length) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({
    required this.item,
    required this.onTap,
  });

  final BrideExploreItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 88,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: item.bgColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  item.imageAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(
                      Icons.apps_rounded,
                      color: AppColors.magenta,
                      size: 32,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              const Row(
                children: [
                  Text(
                    'Open',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.magenta,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: AppColors.magenta,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
