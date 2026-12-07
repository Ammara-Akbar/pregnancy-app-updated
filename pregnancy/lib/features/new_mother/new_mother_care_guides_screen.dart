import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class NewMotherCareGuidesScreen extends StatefulWidget {
  const NewMotherCareGuidesScreen({
    super.key,
    this.babyName = 'Baby',
  });

  final String babyName;

  @override
  State<NewMotherCareGuidesScreen> createState() =>
      _NewMotherCareGuidesScreenState();
}

class _NewMotherCareGuidesScreenState extends State<NewMotherCareGuidesScreen> {
  static const _categories = [
    'All',
    'Feeding',
    'Hygiene',
    'Health',
    'Sleep',
    'Growth',
    'Safety',
  ];

  final _searchCtrl = TextEditingController();
  String _category = 'All';
  String _query = '';

  late final List<_CareGuide> _guides = [
    _CareGuide(
      title: 'How to Burp Your Baby',
      subtitle: 'Step-by-step with tips',
      category: 'Feeding',
      image: 'assets/images/care_guide_burp.png',
      fallbackIcon: Icons.child_care_rounded,
      steps: [
        'Hold ${widget.babyName} upright against your chest with their chin on your shoulder.',
        'Support the head and neck, then gently pat or rub the back in upward strokes.',
        'Try sitting ${widget.babyName} on your lap, leaning slightly forward, while supporting the chest and chin.',
        'If no burp comes after a few minutes, continue the feed and try again later.',
      ],
    ),
    _CareGuide(
      title: 'Umbilical Cord Care',
      subtitle: 'Keep it clean and safe',
      category: 'Hygiene',
      image: 'assets/images/care_guide_cord.png',
      fallbackIcon: Icons.healing_outlined,
      steps: [
        'Keep the stump clean and dry — fold the diaper below it.',
        'Avoid alcohol unless your clinician specifically recommends it.',
        'Give sponge baths until the stump falls off on its own.',
        'Call your clinic if you notice foul smell, pus, redness spreading on the skin, or fever.',
      ],
    ),
    _CareGuide(
      title: 'Soothing a Crying Baby',
      subtitle: 'Common reasons and what to try',
      category: 'Health',
      image: 'assets/images/care_guide_soothe.png',
      fallbackIcon: Icons.favorite_outline_rounded,
      steps: [
        'Check basics first: hunger, dirty diaper, temperature, and overtiredness.',
        'Try skin-to-skin, gentle rocking, white noise, or a calm walk.',
        'Swaddle securely (for newborns) and offer a pacifier if recommended.',
        'If crying feels extreme or ${widget.babyName} seems unwell, contact your doctor.',
      ],
    ),
    _CareGuide(
      title: 'Baby Sleep Guide',
      subtitle: 'Build a healthy sleep routine',
      category: 'Sleep',
      image: 'assets/images/care_guide_sleep.png',
      fallbackIcon: Icons.nightlight_round,
      steps: [
        'Place ${widget.babyName} on their back on a firm, flat sleep surface.',
        'Keep the crib clear — no pillows, loose blankets, or soft toys.',
        'Use a simple wind-down: dim lights, quiet voice, same short routine nightly.',
        'Daytime feeds and outdoor light help set a healthier night rhythm.',
      ],
    ),
    _CareGuide(
      title: 'Feeding Cues',
      subtitle: 'Spot hunger before big cries',
      category: 'Feeding',
      image: 'assets/images/new_mother_tool_feeding.png',
      fallbackIcon: Icons.local_drink_outlined,
      steps: [
        'Early cues: rooting, lip smacking, hand-to-mouth movements.',
        'Mid cues: fussiness and restlessness.',
        'Late cue: strong crying — calm first, then offer a feed.',
        'Watch wet diapers and weight checks with your clinician for intake reassurance.',
      ],
    ),
    _CareGuide(
      title: 'Gentle Bath Basics',
      subtitle: 'Short, warm, and safe',
      category: 'Hygiene',
      image: 'assets/images/new_mother_bath_hero.jpg',
      fallbackIcon: Icons.bathtub_outlined,
      steps: [
        'Gather everything before you start so you never leave ${widget.babyName} alone.',
        'Use lukewarm water and keep baths to about 5–10 minutes.',
        'Support the head and neck the whole time.',
        'Pat dry, especially in folds, then dress promptly.',
      ],
    ),
    _CareGuide(
      title: 'Fever Watch',
      subtitle: 'When temperature needs attention',
      category: 'Health',
      image: 'assets/images/new_mother_tool_temp.png',
      fallbackIcon: Icons.thermostat_rounded,
      steps: [
        'Use a reliable thermometer and note the reading and time.',
        'For babies under 3 months, contact a clinician promptly for fever.',
        'Offer feeds and keep ${widget.babyName} comfortably dressed — not overbundled.',
        'Seek urgent care for lethargy, difficulty breathing, or poor feeding.',
      ],
    ),
    _CareGuide(
      title: 'Tummy Time',
      subtitle: 'Build strength safely',
      category: 'Growth',
      image: 'assets/images/new_mother_tummy_baby.png',
      fallbackIcon: Icons.accessibility_new_rounded,
      steps: [
        'Start with short supervised sessions while ${widget.babyName} is awake and alert.',
        'Use a firm flat surface and stay within arm’s reach.',
        'Get down to eye level — talk, smile, and use a soft toy for motivation.',
        'Stop if ${widget.babyName} becomes very upset; try again later for a shorter stretch.',
      ],
    ),
    _CareGuide(
      title: 'Growth Check Tips',
      subtitle: 'Weight, length, and head checks',
      category: 'Growth',
      image: 'assets/images/new_mother_tool_growth.png',
      fallbackIcon: Icons.show_chart_rounded,
      steps: [
        'Track measurements from clinic visits rather than day-to-day home scales alone.',
        'Look at trend over time with your clinician — one number rarely tells the story.',
        'Note feeding changes, illness, or sleep shifts around measurement days.',
        'Ask about percentiles and next milestones at well-baby visits.',
      ],
    ),
    _CareGuide(
      title: 'Safe Sleep Space',
      subtitle: 'Reduce sleep environment risks',
      category: 'Safety',
      image: 'assets/images/new_mother_baby_sleep.png',
      fallbackIcon: Icons.shield_outlined,
      steps: [
        'Room-share without bed-sharing when possible for early months.',
        'Keep the sleep space smoke-free and at a comfortable room temperature.',
        'Use a fitted sheet only on a firm mattress that fits the crib snugly.',
        'Replace broken or recalled sleep products immediately.',
      ],
    ),
    _CareGuide(
      title: 'Car Seat Safety',
      subtitle: 'Everyday travel checklist',
      category: 'Safety',
      image: 'assets/images/new_mother_health_baby.png',
      fallbackIcon: Icons.directions_car_filled_outlined,
      steps: [
        'Use a rear-facing seat for as long as the seat and ${widget.babyName}’s limits allow.',
        'Harness straps should be snug at or below the shoulders (rear-facing).',
        'Avoid bulky coats under the harness — add a blanket over straps after buckling.',
        'Have installation checked at a local fitting station when you can.',
      ],
    ),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_CareGuide> get _filtered {
    final q = _query.trim().toLowerCase();
    return _guides.where((g) {
      final catOk = _category == 'All' || g.category == _category;
      if (!catOk) return false;
      if (q.isEmpty) return true;
      return g.title.toLowerCase().contains(q) ||
          g.subtitle.toLowerCase().contains(q) ||
          g.category.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openGuide(_CareGuide guide) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _CareGuideDetailScreen(
          guide: guide,
          babyName: widget.babyName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Care Guides',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.ringPink, width: 1.2),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          color: AppColors.textMuted,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _query = v),
                            textInputAction: TextInputAction.search,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'Search care guides (e.g., burping)',
                              hintStyle: TextStyle(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        if (_query.isNotEmpty)
                          IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in _categories)
                        _CategoryChip(
                          label: c,
                          selected: _category == c,
                          onTap: () => setState(() => _category = c),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (items.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      child: const Text(
                        'No guides match your search.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  else
                    for (final g in items) ...[
                      _GuideTile(
                        guide: g,
                        onTap: () => _openGuide(g),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.magenta : AppColors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.ringPink,
              width: 1.2,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideTile extends StatelessWidget {
  const _GuideTile({
    required this.guide,
    required this.onTap,
  });

  final _CareGuide guide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.ringPink, width: 1.1),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Image.asset(
                    guide.image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.blush,
                      alignment: Alignment.center,
                      child: Icon(
                        guide.fallbackIcon,
                        color: AppColors.magenta,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guide.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      guide.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CareGuideDetailScreen extends StatelessWidget {
  const _CareGuideDetailScreen({
    required this.guide,
    required this.babyName,
  });

  final _CareGuide guide;
  final String babyName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 48),
                      child: Text(
                        guide.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: Image.asset(
                        guide.image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.blush,
                          alignment: Alignment.center,
                          child: Icon(
                            guide.fallbackIcon,
                            size: 48,
                            color: AppColors.magenta,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    guide.subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gentle tips for $babyName',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < guide.steps.length; i++) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.blush,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              guide.steps[i],
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CareGuide {
  const _CareGuide({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.image,
    required this.fallbackIcon,
    required this.steps,
  });

  final String title;
  final String subtitle;
  final String category;
  final String image;
  final IconData fallbackIcon;
  final List<String> steps;
}
