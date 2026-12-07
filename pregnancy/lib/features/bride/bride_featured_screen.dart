import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'bride_nutrition_guide_screen.dart';
import 'bride_skincare_guide_screen.dart';
import 'bride_venues_screen.dart';
import 'bride_wedding_checklist_screen.dart';
import 'bride_wellness_guide_data.dart';
import 'bride_wellness_guide_screen.dart';
import 'bride_workout_plan_screen.dart';

enum BrideFeaturedDestination {
  skincare,
  stress,
  checklist,
  nutrition,
  workout,
  venues,
}

class BrideFeaturedItem {
  const BrideFeaturedItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.destination,
    required this.accent,
    required this.badge,
  });

  final String id;
  final String title;
  final String subtitle;
  final String imageAsset;
  final BrideFeaturedDestination destination;
  final Color accent;
  final String badge;
}

abstract final class BrideFeaturedData {
  static const items = <BrideFeaturedItem>[
    BrideFeaturedItem(
      id: 'skincare',
      title: 'Bridal Skincare Guide',
      subtitle: 'Get that natural glow with a simple daily routine',
      imageAsset: 'assets/images/bride_featured_skincare.png',
      destination: BrideFeaturedDestination.skincare,
      accent: Color(0xFFE07A4A),
      badge: 'Beauty',
    ),
    BrideFeaturedItem(
      id: 'stress',
      title: 'Stress Management',
      subtitle: 'Stay calm & enjoy the wedding planning journey',
      imageAsset: 'assets/images/bride_featured_stress.png',
      destination: BrideFeaturedDestination.stress,
      accent: Color(0xFF9B7BB8),
      badge: 'Wellness',
    ),
    BrideFeaturedItem(
      id: 'checklist',
      title: 'Wedding Checklist',
      subtitle: "Don't miss anything important before the big day",
      imageAsset: 'assets/images/bride_featured_checklist.png',
      destination: BrideFeaturedDestination.checklist,
      accent: Color(0xFFC24D7F),
      badge: 'Planning',
    ),
    BrideFeaturedItem(
      id: 'nutrition',
      title: 'Bridal Nutrition',
      subtitle: 'Nourish your energy and glow with balanced meals',
      imageAsset: 'assets/images/bride_explore_diet.png',
      destination: BrideFeaturedDestination.nutrition,
      accent: Color(0xFF66BB6A),
      badge: 'Nutrition',
    ),
    BrideFeaturedItem(
      id: 'workout',
      title: 'Bridal Workout Plan',
      subtitle: 'Gentle moves for posture, stamina & confidence',
      imageAsset: 'assets/images/bride_explore_workout.png',
      destination: BrideFeaturedDestination.workout,
      accent: Color(0xFF5BA88A),
      badge: 'Fitness',
    ),
    BrideFeaturedItem(
      id: 'venues',
      title: 'Wedding Venues',
      subtitle: 'Browse lawns, banquets & shortlist your favorites',
      imageAsset: 'assets/images/bride_explore_venues.png',
      destination: BrideFeaturedDestination.venues,
      accent: Color(0xFF5BA8D9),
      badge: 'Venues',
    ),
  ];

  static List<String> get badges => [
        'All',
        ...{for (final item in items) item.badge},
      ];

  static void open(BuildContext context, BrideFeaturedItem item) {
    final Widget page = switch (item.destination) {
      BrideFeaturedDestination.skincare => const BrideSkincareGuideScreen(),
      BrideFeaturedDestination.stress => BrideWellnessGuideScreen(
          content: BrideWellnessGuideData.stress,
        ),
      BrideFeaturedDestination.checklist => const BrideWeddingChecklistScreen(),
      BrideFeaturedDestination.nutrition => const BrideNutritionGuideScreen(),
      BrideFeaturedDestination.workout => const BrideWorkoutPlanScreen(),
      BrideFeaturedDestination.venues => const BrideVenuesScreen(),
    };

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
  }
}

/// Full “Featured For You” hub — all curated bridal picks.
class BrideFeaturedScreen extends StatefulWidget {
  const BrideFeaturedScreen({super.key});

  @override
  State<BrideFeaturedScreen> createState() => _BrideFeaturedScreenState();
}

class _BrideFeaturedScreenState extends State<BrideFeaturedScreen> {
  static const _bg = Color(0xFFFFF5F7);
  static const _cardPink = Color(0xFFFDE8EE);

  String _filter = 'All';

  List<BrideFeaturedItem> get _visible {
    if (_filter == 'All') return BrideFeaturedData.items;
    return [
      for (final item in BrideFeaturedData.items)
        if (item.badge == _filter) item,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    final badges = BrideFeaturedData.badges;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'Featured For You',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const Text(
            'Handpicked for your bridal journey',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Guides and tools for glow, calm, planning, and celebration prep.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: badges.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final badge = badges[index];
                final selected = _filter == badge;
                return ChoiceChip(
                  label: Text(badge),
                  selected: selected,
                  onSelected: (_) => setState(() => _filter = badge),
                  selectedColor: AppColors.magenta,
                  backgroundColor: AppColors.white,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: selected ? AppColors.white : AppColors.textMuted,
                  ),
                  side: BorderSide(
                    color: selected ? AppColors.magenta : AppColors.mistPink,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  showCheckmark: false,
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                _filter == 'All' ? 'All picks' : _filter,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              Text(
                '${items.length} featured',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.mistPink),
              ),
              child: const Text(
                'No featured picks in this category yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              _FeaturedListCard(
                item: items[i],
                cardColor: _cardPink,
                onTap: () => BrideFeaturedData.open(context, items[i]),
              ),
              if (i < items.length - 1) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _FeaturedListCard extends StatelessWidget {
  const _FeaturedListCard({
    required this.item,
    required this.cardColor,
    required this.onTap,
  });

  final BrideFeaturedItem item;
  final Color cardColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 132),
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.badge,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: item.accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          'Explore',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: item.accent,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 15,
                          color: item.accent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Image.asset(
                item.imageAsset,
                width: 100,
                height: 112,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.auto_awesome,
                  size: 40,
                  color: item.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
