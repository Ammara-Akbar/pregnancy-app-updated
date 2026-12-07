import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Feeding Guide — educational articles for baby feeding.
class NewMotherFeedingGuideScreen extends StatelessWidget {
  const NewMotherFeedingGuideScreen({
    super.key,
    this.babyName = 'Baby',
  });

  final String babyName;

  @override
  Widget build(BuildContext context) {
    final guides = [
      _Guide(
        title: 'Breastfeeding Guide',
        subtitle: 'Positions, latch and common tips',
        icon: Icons.volunteer_activism_outlined,
        iconColor: const Color(0xFFE8A03D),
        tint: const Color(0xFFFFF4E5),
        steps: [
          'Get comfortable first — use pillows to support your arms and ${babyName}.',
          'Bring baby to breast (not breast to baby) and aim for a deep latch.',
          'Listen for swallows and watch jaw movement; switch sides as needed.',
          'If latch hurts beyond the first few seconds, break suction gently and try again.',
        ],
      ),
      _Guide(
        title: 'Formula Feeding',
        subtitle: 'How to prepare and feed safely',
        icon: Icons.local_drink_outlined,
        iconColor: AppColors.iconBlue,
        tint: const Color(0xFFE3F4FB),
        steps: [
          'Wash hands and clean bottles/nipples thoroughly before each feed.',
          'Follow the formula label exactly — don’t dilute or concentrate scoops.',
          'Test milk temperature on your wrist; it should feel lukewarm.',
          'Hold ${babyName} semi-upright and burp during and after the bottle.',
        ],
      ),
      _Guide(
        title: 'Introducing Solids',
        subtitle: 'When and how to start (> 6 months)',
        icon: Icons.restaurant_rounded,
        iconColor: AppColors.magenta,
        tint: AppColors.blush,
        steps: [
          'Most babies start solids around 6 months when they sit with support and show interest.',
          'Begin with single-ingredient iron-rich foods, one new food at a time.',
          'Keep breastmilk or formula as the main nutrition source through the first year.',
          'Watch for allergy signs and ask your clinician about high-risk foods.',
        ],
      ),
      _Guide(
        title: 'Feeding Problems',
        subtitle: 'Spit-ups, refusal, gas and more',
        icon: Icons.health_and_safety_outlined,
        iconColor: const Color(0xFFE06A7A),
        tint: const Color(0xFFFFE8EE),
        steps: [
          'Spit-up is common; forceful green/bloody vomit needs clinical advice.',
          'For gas, try burping, bicycle legs, and paced bottle feeding.',
          'Refusal can mean fatigue, stuffy nose, or a growth/teething phase.',
          'Contact your doctor for poor weight gain, dehydration signs, or breathing trouble.',
        ],
      ),
      _Guide(
        title: 'Feeding Schedule',
        subtitle: 'Sample routines by age',
        icon: Icons.schedule_rounded,
        iconColor: const Color(0xFF8B6BC4),
        tint: const Color(0xFFEDE7F8),
        steps: [
          'Newborns often feed 8–12 times in 24 hours — follow cues more than the clock.',
          'By 1–3 months, gaps may stretch toward 2–4 hours between feeds.',
          'Night feeds usually reduce gradually as daytime intake grows.',
          'Use ${babyName}’s wet diapers, contentment, and growth visits as your best guide.',
        ],
      ),
    ];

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
                      'Feeding Guide',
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
                  for (final g in guides) ...[
                    _GuideCard(
                      guide: g,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _GuideDetailScreen(
                              guide: g,
                              babyName: babyName,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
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

class _Guide {
  const _Guide({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.tint,
    required this.steps,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color tint;
  final List<String> steps;
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.guide,
    required this.onTap,
  });

  final _Guide guide;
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
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.ringPink, width: 1.1),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: guide.tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(guide.icon, color: guide.iconColor, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guide.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      guide.subtitle,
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
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideDetailScreen extends StatelessWidget {
  const _GuideDetailScreen({
    required this.guide,
    required this.babyName,
  });

  final _Guide guide;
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
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: guide.tint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(guide.icon, color: guide.iconColor),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            guide.subtitle,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Tips for $babyName',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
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
