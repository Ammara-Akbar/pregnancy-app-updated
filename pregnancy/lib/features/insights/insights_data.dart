import 'package:flutter/material.dart';

/// Flo-style Insights destination for a content card.
enum InsightsRoute {
  article,
  brideNutrition,
  brideSkincare,
  brideWorkout,
  brideSleep,
  brideArticles,
  pregnantSymptoms,
  pregnantSleep,
  pregnantDiet,
  pregnantVitamins,
  pregnantKicks,
  pregnantBreathing,
  pregnantPain,
  pregnantEnergy,
  pregnantBabyGrowth,
  newMotherFeeding,
  newMotherRecovery,
  newMotherSleep,
  newMotherExercises,
  newMotherTips,
  miscarriageEmotional,
  miscarriageRecovery,
  miscarriageNutrition,
  miscarriageMedical,
  miscarriagePrevention,
}

class InsightsArticleSection {
  const InsightsArticleSection({
    required this.heading,
    this.body,
    this.bullets = const [],
    this.imageAsset,
    this.imageCaption,
    this.tone = InsightsSectionTone.normal,
  });

  final String heading;
  final String? body;
  final List<String> bullets;
  final String? imageAsset;
  final String? imageCaption;
  final InsightsSectionTone tone;
}

enum InsightsSectionTone {
  normal,
  tip,
  caution,
  urgent,
}

class InsightsArticle {
  const InsightsArticle({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.readTime,
    required this.category,
    required this.imageAsset,
    required this.intro,
    required this.sections,
    this.takeaway,
    this.accent = const Color(0xFFC24D7F),
  });

  final String id;
  final String title;
  final String subtitle;
  final String readTime;
  final String category;
  final String imageAsset;
  final String intro;
  final List<InsightsArticleSection> sections;
  final String? takeaway;
  final Color accent;
}

class InsightsCard {
  const InsightsCard({
    required this.id,
    required this.title,
    required this.imageAsset,
    required this.bgColor,
    required this.route,
    this.badge,
    this.articleId,
  });

  final String id;
  final String title;
  final String imageAsset;
  final Color bgColor;
  final InsightsRoute route;
  final String? badge;
  final String? articleId;
}

class InsightsQuickChip {
  const InsightsQuickChip({
    required this.label,
    required this.bgColor,
    required this.route,
    this.articleId,
    this.journeys = const <String>{},
  });

  final String label;
  final Color bgColor;
  final InsightsRoute route;
  final String? articleId;

  /// Empty = shown on every journey. Otherwise only those journey ids.
  final Set<String> journeys;
}

class InsightsSection {
  const InsightsSection({
    required this.id,
    required this.title,
    required this.cards,
  });

  final String id;
  final String title;
  final List<InsightsCard> cards;
}

abstract final class InsightsCatalog {
  static const peach = Color(0xFFFFE8DC);
  static const blush = Color(0xFFFCE4EC);
  static const lavender = Color(0xFFEDE7F6);
  static const mint = Color(0xFFE0F2F1);
  static const sky = Color(0xFFE3F2FD);
  static const cream = Color(0xFFFFF3E0);
  static const lilac = Color(0xFFF3E5F5);
  static const softBlue = Color(0xFFE8EEF8);

  static const quickChips = <InsightsQuickChip>[
    InsightsQuickChip(
      label: 'Orgasms & pleasure',
      bgColor: Color(0xFFFFE0B2),
      route: InsightsRoute.article,
      articleId: 'flo_orgasm',
    ),
    InsightsQuickChip(
      label: 'Vaginal discharge',
      bgColor: Color(0xFFFFE4D6),
      route: InsightsRoute.article,
      articleId: 'flo_discharge',
    ),
    InsightsQuickChip(
      label: 'How to get pregnant',
      bgColor: Color(0xFFE8F4FF),
      route: InsightsRoute.article,
      articleId: 'flo_get_pregnant',
    ),
    InsightsQuickChip(
      label: 'Birth control',
      bgColor: Color(0xFFE8F5E9),
      route: InsightsRoute.article,
      articleId: 'flo_pills',
    ),
    InsightsQuickChip(
      label: 'Morning sickness',
      bgColor: mint,
      route: InsightsRoute.article,
      articleId: 'preg_nausea',
      journeys: {'pregnant'},
    ),
    InsightsQuickChip(
      label: 'Bridal glow',
      bgColor: blush,
      route: InsightsRoute.brideSkincare,
      journeys: {'bride'},
    ),
    InsightsQuickChip(
      label: 'Feeding help',
      bgColor: peach,
      route: InsightsRoute.newMotherFeeding,
      journeys: {'new_mother'},
    ),
    InsightsQuickChip(
      label: 'Gentle healing',
      bgColor: softBlue,
      route: InsightsRoute.miscarriageEmotional,
      journeys: {'miscarriage_support'},
    ),
  ];

  static const sections = <InsightsSection>[
    InsightsSection(
      id: 'bride',
      title: 'Bride to be',
      cards: [
        InsightsCard(
          id: 'bride_stress',
          title: 'Wedding stress\noverload?',
          imageAsset: 'assets/images/insights_bride_stress.png',
          bgColor: peach,
          route: InsightsRoute.article,
          articleId: 'bride_stress',
          badge: 'Top FAQs',
        ),
        InsightsCard(
          id: 'bride_anxiety',
          title: 'Pre-wedding\nanxiety',
          imageAsset: 'assets/images/insights_bride_anxiety.png',
          bgColor: blush,
          route: InsightsRoute.article,
          articleId: 'bride_anxiety',
        ),
        InsightsCard(
          id: 'bride_skincare',
          title: 'Breakouts\nbefore the big day',
          imageAsset: 'assets/images/insights_bride_skincare.png',
          bgColor: lilac,
          route: InsightsRoute.brideSkincare,
        ),
        InsightsCard(
          id: 'bride_cycle',
          title: 'Irregular\nperiods?',
          imageAsset: 'assets/images/insights_bride_cycle.png',
          bgColor: lavender,
          route: InsightsRoute.article,
          articleId: 'bride_cycle',
          badge: 'Top FAQs',
        ),
        InsightsCard(
          id: 'bride_nutrition',
          title: 'Low energy &\nnutrition gaps',
          imageAsset: 'assets/images/insights_bride_nutrition.png',
          bgColor: mint,
          route: InsightsRoute.brideNutrition,
        ),
        InsightsCard(
          id: 'bride_sleep',
          title: 'Can’t sleep\nbefore the wedding?',
          imageAsset: 'assets/images/bride_article_sleep.png',
          bgColor: softBlue,
          route: InsightsRoute.brideSleep,
        ),
      ],
    ),
    InsightsSection(
      id: 'pregnant',
      title: 'Pregnancy',
      cards: [
        InsightsCard(
          id: 'preg_early',
          title: 'Early signs\nof pregnancy',
          imageAsset: 'assets/images/insights_preg_early.png',
          bgColor: peach,
          route: InsightsRoute.article,
          articleId: 'preg_early',
          badge: 'Guides',
        ),
        InsightsCard(
          id: 'preg_nausea',
          title: 'Morning\nsickness relief',
          imageAsset: 'assets/images/insights_preg_nausea.png',
          bgColor: mint,
          route: InsightsRoute.article,
          articleId: 'preg_nausea',
          badge: 'Top FAQs',
        ),
        InsightsCard(
          id: 'preg_backpain',
          title: 'Back pain &\nachiness',
          imageAsset: 'assets/images/insights_preg_backpain.png',
          bgColor: lavender,
          route: InsightsRoute.pregnantPain,
        ),
        InsightsCard(
          id: 'preg_swelling',
          title: 'Swollen feet\n& ankles',
          imageAsset: 'assets/images/insights_preg_swelling.png',
          bgColor: sky,
          route: InsightsRoute.article,
          articleId: 'preg_swelling',
        ),
        InsightsCard(
          id: 'preg_sleep',
          title: 'Why can’t I\nsleep well?',
          imageAsset: 'assets/images/insights_preg_sleep.png',
          bgColor: softBlue,
          route: InsightsRoute.pregnantSleep,
        ),
        InsightsCard(
          id: 'preg_kicks',
          title: 'Fewer baby\nkicks today?',
          imageAsset: 'assets/images/insights_preg_kicks.png',
          bgColor: blush,
          route: InsightsRoute.pregnantKicks,
          badge: 'Important',
        ),
        InsightsCard(
          id: 'preg_vitamins',
          title: 'Vitamins &\nfatigue',
          imageAsset: 'assets/images/insights_preg_vitamins.png',
          bgColor: cream,
          route: InsightsRoute.pregnantVitamins,
        ),
        InsightsCard(
          id: 'preg_cravings',
          title: 'Cravings &\nsafe eating',
          imageAsset: 'assets/images/insights_preg_cravings.png',
          bgColor: peach,
          route: InsightsRoute.pregnantDiet,
        ),
      ],
    ),
    InsightsSection(
      id: 'new_mother',
      title: 'New mother',
      cards: [
        InsightsCard(
          id: 'mom_feeding',
          title: 'Breastfeeding\npain & latch',
          imageAsset: 'assets/images/insights_mom_feeding.png',
          bgColor: peach,
          route: InsightsRoute.newMotherFeeding,
          badge: 'Top FAQs',
        ),
        InsightsCard(
          id: 'mom_blues',
          title: 'Baby blues\nor something more?',
          imageAsset: 'assets/images/insights_mom_blues.png',
          bgColor: lavender,
          route: InsightsRoute.article,
          articleId: 'mom_blues',
        ),
        InsightsCard(
          id: 'mom_sleep',
          title: 'Surviving\nsleep deprivation',
          imageAsset: 'assets/images/insights_mom_sleep.png',
          bgColor: softBlue,
          route: InsightsRoute.newMotherSleep,
        ),
        InsightsCard(
          id: 'mom_recovery',
          title: 'Body recovery\nafter birth',
          imageAsset: 'assets/images/insights_mom_recovery.png',
          bgColor: mint,
          route: InsightsRoute.newMotherRecovery,
        ),
        InsightsCard(
          id: 'mom_newborn',
          title: 'Newborn care\nbasics',
          imageAsset: 'assets/images/insights_mom_newborn.png',
          bgColor: blush,
          route: InsightsRoute.newMotherTips,
        ),
        InsightsCard(
          id: 'mom_exercises',
          title: 'Gentle postpartum\nmovement',
          imageAsset: 'assets/images/insights_mom_exercises.png',
          bgColor: lilac,
          route: InsightsRoute.newMotherExercises,
        ),
      ],
    ),
    InsightsSection(
      id: 'miscarriage',
      title: 'Miscarriage support',
      cards: [
        InsightsCard(
          id: 'misc_grief',
          title: 'Grieving in\nyour own way',
          imageAsset: 'assets/images/insights_misc_grief.png',
          bgColor: softBlue,
          route: InsightsRoute.miscarriageEmotional,
          badge: 'Support',
        ),
        InsightsCard(
          id: 'misc_recovery',
          title: 'Physical\nrecovery care',
          imageAsset: 'assets/images/insights_misc_recovery.png',
          bgColor: lavender,
          route: InsightsRoute.miscarriageRecovery,
        ),
        InsightsCard(
          id: 'misc_partner',
          title: 'Talking with\nyour partner',
          imageAsset: 'assets/images/insights_misc_partner.png',
          bgColor: blush,
          route: InsightsRoute.article,
          articleId: 'misc_partner',
        ),
        InsightsCard(
          id: 'misc_hope',
          title: 'Healing &\nlooking ahead',
          imageAsset: 'assets/images/insights_misc_hope.png',
          bgColor: peach,
          route: InsightsRoute.article,
          articleId: 'misc_hope',
        ),
        InsightsCard(
          id: 'misc_nutrition',
          title: 'Nourishing\nyour body',
          imageAsset: 'assets/images/insights_misc_nutrition.png',
          bgColor: mint,
          route: InsightsRoute.miscarriageNutrition,
        ),
        InsightsCard(
          id: 'misc_medical',
          title: 'What to ask\nyour doctor',
          imageAsset: 'assets/images/insights_shared_doctor.png',
          bgColor: sky,
          route: InsightsRoute.miscarriageMedical,
          badge: 'Guides',
        ),
      ],
    ),
    InsightsSection(
      id: 'repro_health',
      title: 'Reproductive health 101',
      cards: [
        InsightsCard(
          id: 'flo_discharge',
          title: 'What vaginal\ndischarge means',
          imageAsset: 'assets/images/flo_discharge_cycle.png',
          bgColor: Color(0xFFFFE4D6),
          route: InsightsRoute.article,
          articleId: 'flo_discharge',
        ),
        InsightsCard(
          id: 'flo_preg_test',
          title: 'How to read a\npregnancy test',
          imageAsset: 'assets/images/flo_preg_test.png',
          bgColor: Color(0xFFFFE8EE),
          route: InsightsRoute.article,
          articleId: 'flo_preg_test',
        ),
        InsightsCard(
          id: 'flo_get_pregnant',
          title: 'How pregnancy\nstarts',
          imageAsset: 'assets/images/flo_get_pregnant.png',
          bgColor: Color(0xFFE8F4FF),
          route: InsightsRoute.article,
          articleId: 'flo_get_pregnant',
        ),
        InsightsCard(
          id: 'shared_doctor',
          title: 'When to see\na doctor',
          imageAsset: 'assets/images/insights_shared_doctor.png',
          bgColor: Color(0xFFE8EEF8),
          route: InsightsRoute.article,
          articleId: 'shared_doctor',
          badge: 'Important',
        ),
      ],
    ),
    InsightsSection(
      id: 'sex',
      title: 'Sex',
      cards: [
        InsightsCard(
          id: 'flo_pullout',
          title: 'Does the pull-out\nmethod work?',
          imageAsset: 'assets/images/flo_sex_pullout.png',
          bgColor: Color(0xFFF3EDE4),
          route: InsightsRoute.article,
          articleId: 'flo_pullout',
        ),
        InsightsCard(
          id: 'flo_hotlife',
          title: 'Secrets to a long,\nhot sex life',
          imageAsset: 'assets/images/flo_sex_hotlife.png',
          bgColor: Color(0xFFFFE4EC),
          route: InsightsRoute.article,
          articleId: 'flo_hotlife',
        ),
        InsightsCard(
          id: 'shared_sex',
          title: 'Sex &\nintimacy basics',
          imageAsset: 'assets/images/insights_shared_sex.png',
          bgColor: Color(0xFFFCE4EC),
          route: InsightsRoute.article,
          articleId: 'shared_sex',
        ),
      ],
    ),
    InsightsSection(
      id: 'intimacy',
      title: 'Boost intimacy',
      cards: [
        InsightsCard(
          id: 'flo_bath',
          title: 'Reconnect after\nstress or trauma',
          imageAsset: 'assets/images/flo_intimacy_bath.png',
          bgColor: Color(0xFFEDE7F6),
          route: InsightsRoute.article,
          articleId: 'flo_bath',
        ),
        InsightsCard(
          id: 'flo_orgasm',
          title: 'Understanding\norgasms & pleasure',
          imageAsset: 'assets/images/flo_intimacy_orgasm.png',
          bgColor: Color(0xFFFFE0B2),
          route: InsightsRoute.article,
          articleId: 'flo_orgasm',
          badge: 'Video Course',
        ),
        InsightsCard(
          id: 'shared_relationship',
          title: 'Partner &\nrelationship care',
          imageAsset: 'assets/images/insights_shared_relationship.png',
          bgColor: Color(0xFFEDE7F6),
          route: InsightsRoute.article,
          articleId: 'shared_relationship',
        ),
      ],
    ),
    InsightsSection(
      id: 'masturbation',
      title: "Let's talk about masturbation",
      cards: [
        InsightsCard(
          id: 'flo_myths',
          title: 'Common myths,\ncleared up',
          imageAsset: 'assets/images/flo_masturbation_myths.png',
          bgColor: Color(0xFFFFF3E0),
          route: InsightsRoute.article,
          articleId: 'flo_myths',
        ),
        InsightsCard(
          id: 'flo_selfcare',
          title: 'Self-pleasure as\nself-care',
          imageAsset: 'assets/images/flo_intimacy_orgasm.png',
          bgColor: Color(0xFFE0F2F1),
          route: InsightsRoute.article,
          articleId: 'flo_selfcare',
        ),
      ],
    ),
    InsightsSection(
      id: 'cycle',
      title: 'Live in sync with your cycle',
      cards: [
        InsightsCard(
          id: 'flo_workout',
          title: 'Workouts that\nmatch your cycle',
          imageAsset: 'assets/images/flo_cycle_workout.png',
          bgColor: Color(0xFFE8F5E9),
          route: InsightsRoute.article,
          articleId: 'flo_workout',
        ),
        InsightsCard(
          id: 'flo_cycle_health',
          title: 'Vaccines, illness\n& your cycle',
          imageAsset: 'assets/images/flo_cycle_health.png',
          bgColor: Color(0xFFE0F7FA),
          route: InsightsRoute.article,
          articleId: 'flo_cycle_health',
        ),
        InsightsCard(
          id: 'bride_cycle',
          title: 'Irregular\nperiods?',
          imageAsset: 'assets/images/insights_bride_cycle.png',
          bgColor: lavender,
          route: InsightsRoute.article,
          articleId: 'bride_cycle',
        ),
      ],
    ),
    InsightsSection(
      id: 'pregnancy_explained',
      title: 'Pregnancy explained',
      cards: [
        InsightsCard(
          id: 'shared_pregnancy',
          title: 'Understanding\npregnancy',
          imageAsset: 'assets/images/flo_preg_test.png',
          bgColor: Color(0xFFFFE8DC),
          route: InsightsRoute.article,
          articleId: 'shared_pregnancy',
        ),
        InsightsCard(
          id: 'preg_early',
          title: 'Early signs\nof pregnancy',
          imageAsset: 'assets/images/insights_preg_early.png',
          bgColor: peach,
          route: InsightsRoute.article,
          articleId: 'preg_early',
        ),
        InsightsCard(
          id: 'flo_fertility_myths',
          title: 'Fertility myths\nto ignore',
          imageAsset: 'assets/images/flo_get_pregnant.png',
          bgColor: Color(0xFFE3F2FD),
          route: InsightsRoute.article,
          articleId: 'flo_fertility_myths',
        ),
      ],
    ),
    InsightsSection(
      id: 'period_guide',
      title: 'Flow guide',
      cards: [
        InsightsCard(
          id: 'flo_flow',
          title: 'How heavy is\nyour flow?',
          imageAsset: 'assets/images/flo_period_flow.png',
          bgColor: Color(0xFFFFEBEE),
          route: InsightsRoute.article,
          articleId: 'flo_flow',
        ),
        InsightsCard(
          id: 'flo_cups',
          title: 'Pads, cups &\nflow levels',
          imageAsset: 'assets/images/flo_period_cups.png',
          bgColor: Color(0xFFF3E5F5),
          route: InsightsRoute.article,
          articleId: 'flo_cups',
        ),
      ],
    ),
    InsightsSection(
      id: 'birth_control',
      title: 'Birth control',
      cards: [
        InsightsCard(
          id: 'flo_pills',
          title: 'How to take\nthe pill',
          imageAsset: 'assets/images/flo_birth_control.png',
          bgColor: Color(0xFFE8F5E9),
          route: InsightsRoute.article,
          articleId: 'flo_pills',
        ),
        InsightsCard(
          id: 'flo_pullout_bc',
          title: 'Pull-out vs\nother methods',
          imageAsset: 'assets/images/flo_sex_pullout.png',
          bgColor: Color(0xFFF5F0E8),
          route: InsightsRoute.article,
          articleId: 'flo_pullout',
        ),
      ],
    ),
    InsightsSection(
      id: 'wellness',
      title: 'Everyday wellness',
      cards: [
        InsightsCard(
          id: 'shared_mental',
          title: 'Stress &\nmental wellness',
          imageAsset: 'assets/images/insights_shared_mental.png',
          bgColor: softBlue,
          route: InsightsRoute.article,
          articleId: 'shared_mental',
        ),
        InsightsCard(
          id: 'shared_sleep',
          title: 'Better\nsleep habits',
          imageAsset: 'assets/images/insights_shared_sleep.png',
          bgColor: lilac,
          route: InsightsRoute.article,
          articleId: 'shared_sleep',
        ),
        InsightsCard(
          id: 'shared_nutrition',
          title: 'Everyday\nnutrition',
          imageAsset: 'assets/images/insights_shared_nutrition.png',
          bgColor: mint,
          route: InsightsRoute.article,
          articleId: 'shared_nutrition',
        ),
      ],
    ),
  ];

  static const articles = <InsightsArticle>[
    InsightsArticle(
      id: 'bride_stress',
      title: 'Wedding stress overload?',
      subtitle: 'Calm your nervous system without putting life on hold.',
      readTime: '5 min read',
      category: 'Bride to be',
      imageAsset: 'assets/images/insights_bride_stress.png',
      accent: Color(0xFFE06A45),
      intro:
          'Wedding planning can pile pressure onto sleep, appetite, and mood. '
          'A few steady habits usually help more than trying to “push through.”',
      sections: [
        InsightsArticleSection(
          heading: 'What helps most',
          bullets: [
            'Protect one short quiet block daily — even 10 minutes.',
            'Keep caffeine earlier in the day if sleep is fragile.',
            'Write a “today only” list so the whole wedding isn’t in your head.',
            'Ask one person to own one planning task this week.',
          ],
        ),
        InsightsArticleSection(
          heading: 'When to check in with a clinician',
          body:
              'If worry stays high for weeks, sleep collapses, or you feel '
              'unable to function, talk with a doctor or counselor. Stress is '
              'common — suffering alone does not have to be.',
        ),
      ],
      takeaway:
          'Small daily resets beat last-minute panic. Your health matters as much as the event.',
    ),
    InsightsArticle(
      id: 'bride_anxiety',
      title: 'Pre-wedding anxiety',
      subtitle: 'Normal nerves vs. anxiety that needs extra support.',
      readTime: '4 min read',
      category: 'Bride to be',
      imageAsset: 'assets/images/insights_bride_anxiety.png',
      intro:
          'Excitement and fear often show up together before marriage. Naming '
          'what you can control — and what you can’t — lowers the spiral.',
      sections: [
        InsightsArticleSection(
          heading: 'Grounding tools',
          bullets: [
            'Box breathing: inhale 4, hold 4, exhale 4, hold 4.',
            'Move your body gently for 15 minutes.',
            'Share one honest worry with a trusted person.',
            'Limit late-night social scrolling before bed.',
          ],
        ),
      ],
      takeaway:
          'Nerves mean you care. Persistent panic deserves professional support.',
    ),
    InsightsArticle(
      id: 'bride_cycle',
      title: 'Irregular periods before the wedding?',
      subtitle: 'Stress, travel, and weight changes can shift your cycle.',
      readTime: '5 min read',
      category: 'Bride to be',
      imageAsset: 'assets/images/insights_bride_cycle.png',
      accent: Color(0xFF9B7BB8),
      intro:
          'Cycles can change with stress, sleep loss, travel, illness, or '
          'hormonal contraception. Track patterns so you have clear notes for a visit.',
      sections: [
        InsightsArticleSection(
          heading: 'Track these',
          bullets: [
            'Bleed start date and length',
            'Pain level and clotting notes',
            'Mood, sleep, and travel weeks',
            'Any new supplements or meds',
          ],
        ),
        InsightsArticleSection(
          heading: 'See a clinician if',
          bullets: [
            'Bleeding is suddenly very heavy',
            'Cycles stop for 3+ months without explanation',
            'Pain is severe or you have unusual discharge with fever',
          ],
        ),
      ],
      takeaway:
          'Irregular cycles are information — not something to ignore or shame.',
    ),
    InsightsArticle(
      id: 'preg_early',
      title: 'Early signs of pregnancy',
      subtitle: 'What many people notice in the first weeks.',
      readTime: '5 min read',
      category: 'Pregnancy',
      imageAsset: 'assets/images/insights_preg_early.png',
      intro:
          'Missed period, breast tenderness, fatigue, and mild nausea are '
          'common early signs — but every body is different. A test and '
          'clinical confirmation matter more than symptom checklists.',
      sections: [
        InsightsArticleSection(
          heading: 'Common early clues',
          bullets: [
            'Missed or lighter period',
            'Sore or fuller breasts',
            'Tiredness and smell sensitivity',
            'Mild cramping or spotting (implantation can happen; heavy bleeding needs care)',
          ],
        ),
        InsightsArticleSection(
          heading: 'Next steps',
          body:
              'Take a pregnancy test after a missed period, then book prenatal '
              'care. Start prenatal vitamins with folic acid if your clinician agrees.',
        ),
      ],
      takeaway:
          'Symptoms hint; testing and care confirm. Reach out early if bleeding or pain is strong.',
    ),
    InsightsArticle(
      id: 'preg_nausea',
      title: 'Morning sickness relief',
      subtitle: 'Practical ways to ease queasiness day by day.',
      readTime: '6 min read',
      category: 'Pregnancy',
      imageAsset: 'assets/images/insights_preg_nausea.png',
      accent: Color(0xFF5BA88A),
      intro:
          'Nausea can hit any time of day. Small frequent snacks, hydration, '
          'and rest often help. Severe vomiting needs medical attention.',
      sections: [
        InsightsArticleSection(
          heading: 'Try first',
          bullets: [
            'Eat a few dry crackers before getting fully upright',
            'Sip fluids often instead of large gulps',
            'Choose bland, cool foods when smells trigger you',
            'Rest when waves hit — push less on hard days',
          ],
        ),
        InsightsArticleSection(
          heading: 'Call your clinician if',
          bullets: [
            'You can’t keep fluids down',
            'You lose weight quickly',
            'You feel faint, dizzy, or very dehydrated',
          ],
        ),
      ],
      takeaway:
          'Gentle routines help many people. Persistent vomiting is a medical issue, not a “tough it out” moment.',
    ),
    InsightsArticle(
      id: 'preg_swelling',
      title: 'Swollen feet & ankles',
      subtitle: 'What’s common — and what needs a same-day check.',
      readTime: '4 min read',
      category: 'Pregnancy',
      imageAsset: 'assets/images/insights_preg_swelling.png',
      accent: Color(0xFF5B8FB8),
      intro:
          'Mild end-of-day swelling is common as blood volume rises. Sudden '
          'swelling, especially with headache or vision changes, needs urgent care.',
      sections: [
        InsightsArticleSection(
          heading: 'Ease mild swelling',
          bullets: [
            'Elevate feet when you can',
            'Stay hydrated and move gently each hour',
            'Avoid standing still for long stretches',
            'Wear comfortable supportive shoes',
          ],
        ),
        InsightsArticleSection(
          heading: 'Urgent red flags',
          body:
              'Sudden face/hand swelling, severe headache, vision changes, or '
              'upper belly pain — contact your maternity team promptly.',
        ),
      ],
      takeaway:
          'Mild evening puffiness is common. Sudden or severe swelling is not “just pregnancy.”',
    ),
    InsightsArticle(
      id: 'preg_sleep',
      title: 'Why can’t I sleep well?',
      subtitle: 'Side sleeping, bathroom trips, and racing thoughts.',
      readTime: '5 min read',
      category: 'Pregnancy',
      imageAsset: 'assets/images/insights_preg_sleep.png',
      accent: Color(0xFF9B7BB8),
      intro:
          'Pregnancy sleep often fragments. Comfortable side resting, a '
          'consistent wind-down, and daytime light can improve nights.',
      sections: [
        InsightsArticleSection(
          heading: 'Night toolkit',
          imageAsset: 'assets/images/guide_preg_sleep_pillow.png',
          imageCaption:
              'Side-lying with support under the belly and between the knees often eases pressure.',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Pillow between knees and under belly for side rest',
            'Dim screens 45 minutes before bed',
            'Limit large late meals if reflux wakes you',
            'Short daytime rests beat all-nighter catch-up when possible',
          ],
        ),
      ],
      takeaway:
          'Broken sleep is common — still worth supporting with comfort and routine.',
    ),
    InsightsArticle(
      id: 'mom_blues',
      title: 'Baby blues or something more?',
      subtitle: 'Mood shifts after birth — and when to get help.',
      readTime: '6 min read',
      category: 'New mother',
      imageAsset: 'assets/images/insights_mom_blues.png',
      accent: Color(0xFF9B7BB8),
      intro:
          'Many new parents feel tearful or overwhelmed in the first two weeks. '
          'If low mood, anxiety, or numbness lasts longer or feels intense, '
          'reach out — support works.',
      sections: [
        InsightsArticleSection(
          heading: 'Baby blues often include',
          bullets: [
            'Tearfulness and irritability',
            'Feeling overwhelmed',
            'Sleep disruption beyond newborn nights',
          ],
        ),
        InsightsArticleSection(
          heading: 'Seek help sooner if',
          bullets: [
            'You feel hopeless or detached from baby',
            'Panic or scary thoughts won’t settle',
            'You can’t sleep even when baby sleeps',
            'You have thoughts of harm — get emergency help now',
          ],
        ),
      ],
      takeaway:
          'Asking for help is strength. Postpartum mood changes are medical, not personal failure.',
    ),
    InsightsArticle(
      id: 'misc_partner',
      title: 'Talking with your partner after loss',
      subtitle: 'Two people can grieve differently and still stay close.',
      readTime: '5 min read',
      category: 'Miscarriage support',
      imageAsset: 'assets/images/insights_misc_partner.png',
      accent: Color(0xFF5B8FB8),
      intro:
          'Partners often process loss on different timelines. Clear, gentle '
          'check-ins reduce isolation for both of you.',
      sections: [
        InsightsArticleSection(
          heading: 'Conversation starters',
          bullets: [
            '“I don’t need fixing — can you sit with me?”',
            '“What has been hardest for you this week?”',
            '“Can we decide one thing together today?”',
          ],
        ),
        InsightsArticleSection(
          heading: 'If words feel stuck',
          body:
              'Shared quiet, a short walk, or writing notes can help. Couples '
              'counseling or a support group is a healthy option, not a last resort.',
        ),
      ],
      takeaway:
          'Different grief styles are normal. Connection matters more than matching emotions.',
    ),
    InsightsArticle(
      id: 'misc_hope',
      title: 'Healing & looking ahead',
      subtitle: 'Recovery is not a race — hope can grow beside grief.',
      readTime: '5 min read',
      category: 'Miscarriage support',
      imageAsset: 'assets/images/insights_misc_hope.png',
      accent: Color(0xFFC24D7F),
      intro:
          'Healing includes body rest, emotional care, and medical follow-up. '
          'Questions about trying again belong with your clinician and your own timing.',
      sections: [
        InsightsArticleSection(
          heading: 'Gentle next steps',
          bullets: [
            'Follow your clinician’s recovery guidance',
            'Protect sleep and nourishing meals',
            'Allow grief without a deadline',
            'Ask clear questions at follow-up visits',
          ],
        ),
      ],
      takeaway:
          'There is no single “right” timeline. Care for today; plan the future when you are ready.',
    ),
    InsightsArticle(
      id: 'shared_sex',
      title: 'Sex & intimacy',
      subtitle: 'Comfort, consent, and what often changes across life stages.',
      readTime: '6 min read',
      category: 'For every journey',
      imageAsset: 'assets/images/insights_shared_sex.png',
      accent: Color(0xFFC24D7F),
      intro:
          'Desire, comfort, and closeness can shift with stress, hormones, '
          'pregnancy, recovery, or grief. Honest check-ins matter more than a “normal” script.',
      sections: [
        InsightsArticleSection(
          heading: 'Helpful basics',
          bullets: [
            'Consent and comfort come first — every time',
            'Lubrication, slower pacing, and positions can ease discomfort',
            'Emotional intimacy (talks, touch, shared quiet) counts too',
            'Pain, bleeding, or sudden changes deserve a clinical check',
          ],
        ),
        InsightsArticleSection(
          heading: 'Ask your clinician if',
          body:
              'Sex is painful, you notice unusual discharge or bleeding, or you '
              'have been told to pause intimacy after a procedure, birth, or loss.',
        ),
      ],
      takeaway:
          'Intimacy is personal. Kind communication and medical guidance beat pressure or shame.',
    ),
    InsightsArticle(
      id: 'shared_pregnancy',
      title: 'Understanding pregnancy',
      subtitle: 'A clear, calm overview of what pregnancy involves.',
      readTime: '5 min read',
      category: 'For every journey',
      imageAsset: 'assets/images/insights_shared_pregnancy.png',
      accent: Color(0xFFE06A45),
      intro:
          'Pregnancy usually lasts about 40 weeks from the last period. Early '
          'care, vitamins, and symptom tracking help you feel steadier — even '
          'if you are still planning or supporting someone else.',
      sections: [
        InsightsArticleSection(
          heading: 'Core pillars',
          bullets: [
            'Confirm with a test and book prenatal care',
            'Prenatal vitamins with folic acid (if your clinician agrees)',
            'Rest, hydration, and nutritious meals as best you can',
            'Know urgent signs: heavy bleeding, severe pain, fainting',
          ],
        ),
      ],
      takeaway:
          'Pregnancy is a medical journey and an emotional one. Early support helps both.',
    ),
    InsightsArticle(
      id: 'shared_relationship',
      title: 'Partner & relationship care',
      subtitle: 'Stay connected when life feels loud or tender.',
      readTime: '5 min read',
      category: 'For every journey',
      imageAsset: 'assets/images/insights_shared_relationship.png',
      accent: Color(0xFF9B7BB8),
      intro:
          'Weddings, pregnancy, newborn nights, and grief can stretch any couple. '
          'Small, regular check-ins protect closeness better than waiting for a perfect talk.',
      sections: [
        InsightsArticleSection(
          heading: 'Try this week',
          bullets: [
            'Share one need and one appreciation daily',
            'Divide one practical task clearly',
            'Protect 10 quiet minutes together without phones',
            'Ask “Do you want advice or just listening?”',
          ],
        ),
      ],
      takeaway:
          'Support looks different for each person. Clarity and kindness keep the bond strong.',
    ),
    InsightsArticle(
      id: 'shared_mental',
      title: 'Stress & mental wellness',
      subtitle: 'Steady habits for racing thoughts and heavy days.',
      readTime: '5 min read',
      category: 'For every journey',
      imageAsset: 'assets/images/insights_shared_mental.png',
      accent: Color(0xFF5B8FB8),
      intro:
          'Stress shows up in sleep, appetite, mood, and relationships. You do '
          'not have to wait until you “fall apart” to care for your mind.',
      sections: [
        InsightsArticleSection(
          heading: 'Daily resets',
          bullets: [
            'Box breathing for 2 minutes',
            'A short walk or stretch',
            'Name one worry and one next step',
            'Limit late-night scrolling when you can',
          ],
        ),
        InsightsArticleSection(
          heading: 'Get extra support if',
          body:
              'Low mood, panic, or numbness lasts most days, or you have thoughts '
              'of harm — reach clinical or emergency help right away.',
        ),
      ],
      takeaway:
          'Mental health is health. Small daily care plus professional help when needed is wise, not weak.',
    ),
    InsightsArticle(
      id: 'shared_sleep',
      title: 'Better sleep habits',
      subtitle: 'Practical wind-downs when nights feel broken.',
      readTime: '4 min read',
      category: 'For every journey',
      imageAsset: 'assets/images/insights_shared_sleep.png',
      accent: Color(0xFF9B7BB8),
      intro:
          'Sleep quality shifts with stress, hormones, pregnancy, and caregiving. '
          'A gentle routine still helps even when nights are imperfect.',
      sections: [
        InsightsArticleSection(
          heading: 'Night toolkit',
          bullets: [
            'Dim screens 30–45 minutes before bed',
            'Keep the room cool and dark when possible',
            'Skip large late caffeine and heavy meals',
            'Use short daytime rests instead of all-or-nothing catch-up',
          ],
        ),
      ],
      takeaway:
          'Perfect sleep is rare in busy seasons. Consistent wind-downs still protect your recovery.',
    ),
    InsightsArticle(
      id: 'shared_nutrition',
      title: 'Everyday nutrition',
      subtitle: 'Simple plates that support energy and recovery.',
      readTime: '5 min read',
      category: 'For every journey',
      imageAsset: 'assets/images/insights_shared_nutrition.png',
      accent: Color(0xFF5BA88A),
      intro:
          'You do not need a perfect diet. Regular meals with protein, fiber, '
          'iron-rich foods, and fluids usually help mood and stamina.',
      sections: [
        InsightsArticleSection(
          heading: 'Build most plates with',
          imageAsset: 'assets/images/guide_nutrition_plate.png',
          imageCaption:
              'A simple plate: protein + colorful produce + a grain you tolerate + fluids.',
          tone: InsightsSectionTone.tip,
          bullets: [
            'A protein (dal, eggs, yogurt, beans, fish, paneer)',
            'Colorful vegetables or fruit',
            'Whole grains or roti/rice you tolerate well',
            'Water or milk across the day',
          ],
        ),
      ],
      takeaway:
          'Steady nourishment beats extreme rules. Ask your clinician before big supplement changes.',
    ),
    InsightsArticle(
      id: 'shared_doctor',
      title: 'When to see a doctor',
      subtitle: 'Clear signals that deserve clinical attention.',
      readTime: '4 min read',
      category: 'For every journey',
      imageAsset: 'assets/images/insights_shared_doctor.png',
      accent: Color(0xFFE06A45),
      intro:
          'App tips support everyday care — they never replace your clinician. '
          'Use this checklist when something feels off.',
      sections: [
        InsightsArticleSection(
          heading: 'Seek care promptly for',
          bullets: [
            'Heavy bleeding, severe pain, or fainting',
            'Fever with unusual discharge or wound changes',
            'Sudden swelling with headache or vision changes in pregnancy',
            'Thoughts of harming yourself or your baby',
            'Symptoms that keep worsening despite rest',
          ],
        ),
      ],
      takeaway:
          'If you are unsure, call. Early questions are safer than waiting in fear.',
    ),
    InsightsArticle(
      id: 'flo_discharge',
      title: 'What vaginal discharge means',
      subtitle: 'Color, texture, and when changes need a check.',
      readTime: '5 min read',
      category: 'Reproductive health',
      imageAsset: 'assets/images/flo_discharge_cycle.png',
      intro:
          'Discharge often changes across your cycle. Clear or creamy can be '
          'normal. Sudden odor, itching, green/yellow color, or pain deserves care.',
      sections: [
        InsightsArticleSection(
          heading: 'Common patterns',
          bullets: [
            'Clear/stretchy near ovulation',
            'Creamier before your period',
            'Less noticeable right after bleeding ends',
          ],
        ),
        InsightsArticleSection(
          heading: 'See a clinician if',
          bullets: [
            'Itching, burning, or strong odor',
            'Green, gray, or frothy discharge',
            'Pain with sex or peeing',
            'Bleeding between periods that is new for you',
          ],
        ),
      ],
      takeaway:
          'Discharge is information. Track changes and ask early if something feels off.',
    ),
    InsightsArticle(
      id: 'flo_preg_test',
      title: 'How to read a pregnancy test',
      subtitle: 'Timing and lines matter more than guessing.',
      readTime: '4 min read',
      category: 'Reproductive health',
      imageAsset: 'assets/images/flo_preg_test.png',
      intro:
          'Most home tests work best from the first day of a missed period. '
          'Follow the timer on the package — reading too early or too late can confuse results.',
      sections: [
        InsightsArticleSection(
          heading: 'Do this',
          bullets: [
            'Check the expiry date',
            'Use first-morning urine when possible',
            'Wait the exact time listed',
            'Confirm with a clinician if unsure',
          ],
        ),
      ],
      takeaway:
          'One clear test plus clinical follow-up beats repeating tests in panic.',
    ),
    InsightsArticle(
      id: 'flo_get_pregnant',
      title: 'How pregnancy starts',
      subtitle: 'A simple look at ovulation, sperm, and timing.',
      readTime: '5 min read',
      category: 'Reproductive health',
      imageAsset: 'assets/images/flo_get_pregnant.png',
      intro:
          'Pregnancy usually begins when sperm meets an egg around ovulation, '
          'then the fertilized egg implants in the uterus. Timing sex in your '
          'fertile window raises chances — it is not a guarantee.',
      sections: [
        InsightsArticleSection(
          heading: 'Helpful basics',
          imageAsset: 'assets/images/guide_fertile_window.png',
          imageCaption:
              'Fertile days usually cluster around ovulation — timing varies by cycle length.',
          bullets: [
            'Ovulation often happens mid-cycle',
            'Sperm can live several days',
            'Tracking cycles helps estimate the window',
            'Health, age, and medical factors also matter',
          ],
        ),
      ],
      takeaway:
          'Understanding the basics lowers stress. A clinician can guide if you are trying for months without success.',
    ),
    InsightsArticle(
      id: 'flo_pullout',
      title: 'Does the pull-out method work?',
      subtitle: 'Effectiveness, risks, and better backups.',
      readTime: '4 min read',
      category: 'Sex',
      imageAsset: 'assets/images/flo_sex_pullout.png',
      intro:
          'Withdrawal can lower pregnancy risk if done perfectly every time — '
          'but it is less reliable than condoms, pills, IUDs, and other methods. '
          'Pre-ejaculate can still contain sperm.',
      sections: [
        InsightsArticleSection(
          heading: 'Know this',
          bullets: [
            'Typical-use failure rates are higher than many people expect',
            'It does not protect against STIs',
            'Emergency contraception is an option after a slip',
            'Combine methods if pregnancy prevention matters a lot',
          ],
        ),
      ],
      takeaway:
          'Pull-out is better than nothing, weaker than most planned contraception. Choose what matches your goals.',
    ),
    InsightsArticle(
      id: 'flo_hotlife',
      title: 'Secrets to a long, hot sex life',
      subtitle: 'Connection and curiosity beat pressure.',
      readTime: '5 min read',
      category: 'Sex',
      imageAsset: 'assets/images/flo_sex_hotlife.png',
      intro:
          'Desire changes with stress, kids, hormones, and routines. Couples who '
          'talk kindly about needs and keep some playfulness usually stay closer.',
      sections: [
        InsightsArticleSection(
          heading: 'Try',
          bullets: [
            'Schedule intimacy without making it a chore',
            'Ask what feels good now — not last year',
            'Protect sleep and reduce phone-in-bed time',
            'Treat dryness or pain as medical, not personal failure',
          ],
        ),
      ],
      takeaway:
          'A hot sex life is built on safety, consent, and ongoing curiosity.',
    ),
    InsightsArticle(
      id: 'flo_bath',
      title: 'Reconnect after stress or trauma',
      subtitle: 'Go slowly — comfort first, intensity later.',
      readTime: '5 min read',
      category: 'Intimacy',
      imageAsset: 'assets/images/flo_intimacy_bath.png',
      intro:
          'After hard seasons, bodies and minds need gentleness. Soft touch, '
          'shared baths, and clear stop words rebuild trust.',
      sections: [
        InsightsArticleSection(
          heading: 'Gentle steps',
          bullets: [
            'Start with non-sexual closeness',
            'Agree on a pause word',
            'Keep lights, pace, and positions comfortable',
            'Seek trauma-informed counseling if flashbacks appear',
          ],
        ),
      ],
      takeaway:
          'Healing intimacy is not a race. Safety is the foundation of desire.',
    ),
    InsightsArticle(
      id: 'flo_orgasm',
      title: 'Understanding orgasms & pleasure',
      subtitle: 'Bodies respond differently — and that is normal.',
      readTime: '5 min read',
      category: 'Intimacy',
      imageAsset: 'assets/images/flo_intimacy_orgasm.png',
      intro:
          'Pleasure is learned and unique. Clitoral stimulation matters for many '
          'people. Pressure to “finish” often gets in the way.',
      sections: [
        InsightsArticleSection(
          heading: 'Helpful truths',
          bullets: [
            'Not everyone orgasms from penetration alone',
            'Stress and pain lower arousal',
            'Lube and longer warm-up help',
            'Solo exploration can teach preferences',
          ],
        ),
      ],
      takeaway:
          'Pleasure is information about your body, not a performance score.',
    ),
    InsightsArticle(
      id: 'flo_myths',
      title: 'Common myths, cleared up',
      subtitle: 'Facts beat shame around self-pleasure.',
      readTime: '4 min read',
      category: 'Masturbation',
      imageAsset: 'assets/images/flo_masturbation_myths.png',
      intro:
          'Self-pleasure does not “ruin” sex, fertility, or purity. For many, '
          'it reduces stress and improves body awareness.',
      sections: [
        InsightsArticleSection(
          heading: 'Myths to drop',
          bullets: [
            'It is only for people without partners — false',
            'It always means low desire for a partner — false',
            'It is medically dangerous — false for healthy adults',
          ],
        ),
      ],
      takeaway:
          'Your private habits are yours. Stop if anything hurts, and ask a clinician with questions.',
    ),
    InsightsArticle(
      id: 'flo_selfcare',
      title: 'Self-pleasure as self-care',
      subtitle: 'A calm way to learn your body without pressure.',
      readTime: '4 min read',
      category: 'Masturbation',
      imageAsset: 'assets/images/flo_intimacy_orgasm.png',
      intro:
          'Think of it as body literacy: noticing what feels good, what does not, '
          'and how stress changes sensation.',
      sections: [
        InsightsArticleSection(
          heading: 'Keep it kind',
          bullets: [
            'Private, unrushed time',
            'Clean hands or toys',
            'Stop with pain',
            'No goal other than curiosity',
          ],
        ),
      ],
      takeaway:
          'Self-knowledge supports better consent and communication with partners.',
    ),
    InsightsArticle(
      id: 'flo_workout',
      title: 'Workouts that match your cycle',
      subtitle: 'Energy shifts — training can flex with them.',
      readTime: '4 min read',
      category: 'Cycle',
      imageAsset: 'assets/images/flo_cycle_workout.png',
      intro:
          'Some people feel stronger mid-cycle and softer on period days. Listen '
          'to your body more than a rigid plan.',
      sections: [
        InsightsArticleSection(
          heading: 'Simple map',
          bullets: [
            'Period: gentle walks, stretch, rest as needed',
            'Follicular/ovulation: often better for harder sessions',
            'Luteal: moderate effort, more recovery',
          ],
        ),
      ],
      takeaway: 'Consistency beats intensity. Adjust, don’t quit.',
    ),
    InsightsArticle(
      id: 'flo_cycle_health',
      title: 'Vaccines, illness & your cycle',
      subtitle: 'Short cycle shifts after illness can happen.',
      readTime: '4 min read',
      category: 'Cycle',
      imageAsset: 'assets/images/flo_cycle_health.png',
      intro:
          'Fever, stress, travel, and sometimes vaccines can nudge period timing '
          'for a cycle or two. Track and tell your clinician if changes persist.',
      sections: [
        InsightsArticleSection(
          heading: 'What to watch',
          bullets: [
            'One late or early period after being sick',
            'Heavier or lighter flow briefly',
            'Ongoing irregularity over 3+ cycles — get checked',
          ],
        ),
      ],
      takeaway:
          'Temporary shifts are common. Lasting change deserves medical advice.',
    ),
    InsightsArticle(
      id: 'flo_fertility_myths',
      title: 'Fertility myths to ignore',
      subtitle: 'Clear facts reduce panic and pressure.',
      readTime: '4 min read',
      category: 'Pregnancy',
      imageAsset: 'assets/images/flo_get_pregnant.png',
      intro:
          'You cannot “tell” fertility from one symptom alone. Position myths, '
          'strict diets, and internet cures often waste energy.',
      sections: [
        InsightsArticleSection(
          heading: 'Skip these myths',
          bullets: [
            'You must finish to get pregnant — not required',
            'One late period always means infertility — no',
            'Only young people conceive — age matters, but not alone',
          ],
        ),
      ],
      takeaway:
          'Evidence-based care beats viral tips. Ask a clinician for a personal plan.',
    ),
    InsightsArticle(
      id: 'flo_flow',
      title: 'How heavy is your flow?',
      subtitle: 'A practical way to describe bleeding.',
      readTime: '4 min read',
      category: 'Period guide',
      imageAsset: 'assets/images/flo_period_flow.png',
      intro:
          'Soaking a pad/tampon every 1–2 hours, large clots, or bleeding longer '
          'than 7 days can mean heavy flow — worth a clinical chat.',
      sections: [
        InsightsArticleSection(
          heading: 'Track',
          bullets: [
            'How often you change products',
            'Clot size',
            'Days of bleeding',
            'Dizziness or extreme fatigue',
          ],
        ),
      ],
      takeaway:
          '“Normal” varies — sudden change or heavy soaking needs attention.',
    ),
    InsightsArticle(
      id: 'flo_cups',
      title: 'Pads, cups & flow levels',
      subtitle: 'Pick products that match your day.',
      readTime: '4 min read',
      category: 'Period guide',
      imageAsset: 'assets/images/flo_period_cups.png',
      intro:
          'Light, medium, and heavy days may need different absorbencies. Cups '
          'and discs work well for many people when cleaned and emptied on schedule.',
      sections: [
        InsightsArticleSection(
          heading: 'Tips',
          bullets: [
            'Start with the absorbency you truly need',
            'Empty cups as directed',
            'Wash hands before inserting or removing',
            'Stop using anything that causes pain or odor issues',
          ],
        ),
      ],
      takeaway:
          'The best product is the one that keeps you comfortable and safe.',
    ),
    InsightsArticle(
      id: 'flo_pills',
      title: 'How to take the pill',
      subtitle: 'Same time, fewer missed doses, clearer backup plans.',
      readTime: '5 min read',
      category: 'Birth control',
      imageAsset: 'assets/images/flo_birth_control.png',
      intro:
          'Combined and progestin-only pills have different timing rules. Read '
          'your pack insert and ask your clinician what to do after a missed pill.',
      sections: [
        InsightsArticleSection(
          heading: 'Basics',
          bullets: [
            'Take at the same time daily',
            'Set a phone reminder',
            'Know your backup method if you miss doses',
            'Antibiotics and vomiting can matter — ask a pharmacist',
          ],
        ),
      ],
      takeaway:
          'Perfect use is hard. A reminder system and a clear missed-pill plan help a lot.',
    ),
    InsightsArticle(
      id: 'bride_skincare',
      title: 'Breakouts before the big day',
      subtitle: 'Calm skin routines that protect your barrier.',
      readTime: '6 min read',
      category: 'Bride to be',
      imageAsset: 'assets/images/insights_bride_skincare.png',
      accent: Color(0xFFC24D7F),
      intro:
          'Stress, travel, new makeup trials, and cycle shifts can trigger breakouts. '
          'A short, consistent routine usually beats last-minute product stacking.',
      sections: [
        InsightsArticleSection(
          heading: 'Gentle daily plan',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Cleanse once or twice with a mild cleanser',
            'Moisturize even if skin feels oily',
            'Use SPF in the daytime',
            'Patch-test new products at least 1–2 weeks before events',
          ],
        ),
        InsightsArticleSection(
          heading: 'See a dermatologist if',
          tone: InsightsSectionTone.caution,
          bullets: [
            'Cysts are painful or scarring',
            'Rashes spread quickly after a new product',
            'Over-the-counter care is not helping after several weeks',
          ],
        ),
      ],
      takeaway:
          'Protect the skin barrier first. Dramatic peels right before the wedding often backfire.',
    ),
    InsightsArticle(
      id: 'bride_nutrition',
      title: 'Low energy & nutrition gaps',
      subtitle: 'Fuel planning without extreme diets.',
      readTime: '6 min read',
      category: 'Bride to be',
      imageAsset: 'assets/images/insights_bride_nutrition.png',
      accent: Color(0xFF5BA88A),
      intro:
          'Wedding prep can shrink meals into coffee and snacks. Steady protein, iron-rich '
          'foods, and hydration support energy, mood, and skin better than crash diets.',
      sections: [
        InsightsArticleSection(
          heading: 'Build better days',
          imageAsset: 'assets/images/guide_nutrition_plate.png',
          imageCaption: 'Aim for protein + produce + carbs you digest well at most meals.',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Eat within 1–2 hours of waking',
            'Pair caffeine with food',
            'Include iron sources if periods are heavy',
            'Keep a backup snack in your bag',
          ],
        ),
        InsightsArticleSection(
          heading: 'Ask a clinician before',
          tone: InsightsSectionTone.caution,
          body:
              'High-dose supplements, very low-calorie plans, or cutting entire food groups '
              'for quick weight loss — especially close to the wedding.',
        ),
      ],
      takeaway:
          'Energy comes from consistency. Extreme restriction often increases fatigue and breakouts.',
    ),
    InsightsArticle(
      id: 'bride_sleep',
      title: 'Can’t sleep before the wedding?',
      subtitle: 'Wind-down tools when your mind will not quiet.',
      readTime: '5 min read',
      category: 'Bride to be',
      imageAsset: 'assets/images/bride_article_sleep.png',
      accent: Color(0xFF9B7BB8),
      intro:
          'Pre-wedding nights are noisy with to-do lists. Protecting a short wind-down '
          'routine matters more than chasing perfect sleep.',
      sections: [
        InsightsArticleSection(
          heading: 'Tonight’s reset',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Write a “tomorrow only” list, then close the notebook',
            'Dim screens 30–45 minutes before bed',
            'Try box breathing for 2 minutes',
            'Keep the room cool and dark',
          ],
        ),
        InsightsArticleSection(
          heading: 'Get help if',
          tone: InsightsSectionTone.urgent,
          body:
              'Insomnia lasts for weeks, panic spikes at night, or exhaustion makes daily '
              'functioning unsafe — talk with a clinician or counselor.',
        ),
      ],
      takeaway:
          'Rest is part of wedding prep. You do not have to earn sleep.',
    ),
    InsightsArticle(
      id: 'preg_backpain',
      title: 'Back pain & achiness in pregnancy',
      subtitle: 'Comfort strategies and red flags to know.',
      readTime: '6 min read',
      category: 'Pregnancy',
      imageAsset: 'assets/images/insights_preg_backpain.png',
      accent: Color(0xFF9B7BB8),
      intro:
          'Growing belly, posture changes, and loose ligaments commonly cause back ache. '
          'Gentle movement and support often help — sudden severe pain needs a clinical check.',
      sections: [
        InsightsArticleSection(
          heading: 'What often helps',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Supportive shoes and short walking breaks',
            'Side-lying with pillows',
            'Warm (not hot) compresses if your clinician agrees',
            'Prenatal-safe stretching or physiotherapy',
          ],
        ),
        InsightsArticleSection(
          heading: 'Call promptly for',
          tone: InsightsSectionTone.urgent,
          bullets: [
            'Pain with fever, bleeding, or fluid leak',
            'One-sided leg weakness or numbness in the saddle area',
            'Contractions with back pain before term',
          ],
        ),
      ],
      takeaway:
          'Most pregnancy back pain is manageable. Neurologic or obstetric warning signs are not “just pregnancy.”',
    ),
    InsightsArticle(
      id: 'preg_kicks',
      title: 'Fewer baby kicks today?',
      subtitle: 'How to notice patterns — and when to act.',
      readTime: '5 min read',
      category: 'Pregnancy',
      imageAsset: 'assets/images/insights_preg_kicks.png',
      accent: Color(0xFFC24D7F),
      intro:
          'Many people feel movement regularly in the second half of pregnancy. A clear '
          'drop from your baby’s usual pattern deserves same-day advice — do not wait overnight if you are worried.',
      sections: [
        InsightsArticleSection(
          heading: 'Practical check',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Lie on your side in a quiet place',
            'Note movements over the time your clinician recommends',
            'Have a snack or cold drink if advised',
            'Learn your baby’s usual active times',
          ],
        ),
        InsightsArticleSection(
          heading: 'Seek care now if',
          tone: InsightsSectionTone.urgent,
          body:
              'Movements feel much weaker or stop, or you cannot get reassurance after a '
              'kick count. Trust your instincts and contact maternity triage.',
        ),
      ],
      takeaway:
          'You know your baby’s pattern best. Reduced movement is a reason to call, not to Google.',
    ),
    InsightsArticle(
      id: 'preg_vitamins',
      title: 'Vitamins & fatigue',
      subtitle: 'What prenatal support usually includes.',
      readTime: '5 min read',
      category: 'Pregnancy',
      imageAsset: 'assets/images/insights_preg_vitamins.png',
      accent: Color(0xFF5BA88A),
      intro:
          'Prenatal vitamins with folic acid support neural tube development. Fatigue is '
          'common — but severe tiredness can also signal anemia or thyroid issues worth checking.',
      sections: [
        InsightsArticleSection(
          heading: 'Daily habits',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Take prenatals at a time you remember',
            'Pair iron with vitamin C foods if advised',
            'Ask before adding extra high-dose supplements',
            'Track energy alongside sleep and meals',
          ],
        ),
        InsightsArticleSection(
          heading: 'Ask about labs if',
          tone: InsightsSectionTone.caution,
          bullets: [
            'Fatigue is extreme or worsening',
            'You have heavy bleeding history',
            'Vegetarian/vegan eating needs tailored advice',
          ],
        ),
      ],
      takeaway:
          'Supplements help — they do not replace meals, rest, or clinical follow-up.',
    ),
    InsightsArticle(
      id: 'preg_cravings',
      title: 'Cravings & safe eating',
      subtitle: 'Satisfy urges while keeping high-risk foods off the plate.',
      readTime: '5 min read',
      category: 'Pregnancy',
      imageAsset: 'assets/images/insights_preg_cravings.png',
      accent: Color(0xFFE06A45),
      intro:
          'Cravings are common. Focus on food safety: thoroughly cooked meats, pasteurized '
          'dairy, washed produce, and clinician guidance on fish/caffeine limits.',
      sections: [
        InsightsArticleSection(
          heading: 'Usually safer swaps',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Pasteurized cheese instead of unpasteurized soft cheeses',
            'Well-cooked eggs and meats',
            'Washed fruits and salads prepared cleanly',
            'Balanced snacks with protein to steady energy',
          ],
        ),
        InsightsArticleSection(
          heading: 'Skip or ask first',
          tone: InsightsSectionTone.caution,
          body:
              'Raw seafood, undercooked meat/eggs, unpasteurized products, and high-mercury '
              'fish. If you crave non-food items (ice, clay, starch), tell your clinician.',
        ),
      ],
      takeaway:
          'You can enjoy food in pregnancy — safety rules protect you and baby.',
    ),
    InsightsArticle(
      id: 'mom_feeding',
      title: 'Breastfeeding pain & latch',
      subtitle: 'Comfort tips and when pain means get help.',
      readTime: '6 min read',
      category: 'New mother',
      imageAsset: 'assets/images/insights_mom_feeding.png',
      accent: Color(0xFFC24D7F),
      intro:
          'Early feeding can be tender, but sharp ongoing pain, cracked nipples, or poor '
          'weight gain need skilled support. Lactation help is medical care, not a luxury.',
      sections: [
        InsightsArticleSection(
          heading: 'Try with support',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Bring baby tummy-to-tummy with a wide latch',
            'Break suction gently with a clean finger',
            'Feed on demand and watch swallows',
            'Ask for a latch check early if it hurts',
          ],
        ),
        InsightsArticleSection(
          heading: 'Call for help if',
          tone: InsightsSectionTone.urgent,
          bullets: [
            'Pain continues past the first minutes of feeds',
            'Breasts are red, hot, or you have fever (possible mastitis)',
            'Baby is not having enough wet/dirty diapers',
          ],
        ),
      ],
      takeaway:
          'Pain is a signal to adjust technique or get clinical support — not to “tough it out.”',
    ),
    InsightsArticle(
      id: 'mom_sleep',
      title: 'Surviving sleep deprivation',
      subtitle: 'Safe rest strategies with a newborn.',
      readTime: '5 min read',
      category: 'New mother',
      imageAsset: 'assets/images/insights_mom_sleep.png',
      accent: Color(0xFF9B7BB8),
      intro:
          'Newborn nights fragment sleep. Short protected naps, shared night shifts, and '
          'lowering non-essential tasks help more than forcing a perfect schedule.',
      sections: [
        InsightsArticleSection(
          heading: 'Practical resets',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Sleep when baby sleeps for at least one stretch',
            'Trade night duties with a partner or helper',
            'Keep lights low for night feeds',
            'Accept “good enough” housework for now',
          ],
        ),
        InsightsArticleSection(
          heading: 'Safety first',
          tone: InsightsSectionTone.urgent,
          body:
              'Avoid driving when dangerously exhausted. Follow safe sleep guidance for baby '
              '(alone, on back, clear crib). If mood crashes with sleeplessness, seek help.',
        ),
      ],
      takeaway:
          'Sleep debt is real. Support and safety matter more than a spotless house.',
    ),
    InsightsArticle(
      id: 'mom_recovery',
      title: 'Body recovery after birth',
      subtitle: 'Healing timelines and warning signs.',
      readTime: '6 min read',
      category: 'New mother',
      imageAsset: 'assets/images/insights_mom_recovery.png',
      accent: Color(0xFF5BA88A),
      intro:
          'Bleeding, swelling, and fatigue are common early on. Recovery speed varies after '
          'vaginal birth or cesarean — follow your discharge instructions closely.',
      sections: [
        InsightsArticleSection(
          heading: 'Support healing',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Rest and gradual walking as cleared',
            'Pelvic floor awareness when ready',
            'Nutrition and fluids for tissue repair',
            'Keep postpartum check appointments',
          ],
        ),
        InsightsArticleSection(
          heading: 'Urgent warning signs',
          tone: InsightsSectionTone.urgent,
          bullets: [
            'Soaking a pad an hour for 2+ hours',
            'Fever, foul discharge, or wound opening',
            'Chest pain, trouble breathing, or calf swelling',
            'Thoughts of harming yourself or baby',
          ],
        ),
      ],
      takeaway:
          'Postpartum is a medical recovery period. Early questions prevent emergencies.',
    ),
    InsightsArticle(
      id: 'mom_newborn',
      title: 'Newborn care basics',
      subtitle: 'Feeding, diapers, soothing, and when to call.',
      readTime: '6 min read',
      category: 'New mother',
      imageAsset: 'assets/images/insights_mom_newborn.png',
      accent: Color(0xFFE06A45),
      intro:
          'Newborns need frequent feeds, safe sleep, and calm handling. Tracking wet diapers '
          'and alertness helps you spot concerns early.',
      sections: [
        InsightsArticleSection(
          heading: 'Daily basics',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Feed on cue; learn rooting and hand-to-mouth signs',
            'Expect many wet/dirty diapers once milk is in',
            'Skin-to-skin when you can',
            'Keep visitors limited if you need rest',
          ],
        ),
        InsightsArticleSection(
          heading: 'Call the clinician for',
          tone: InsightsSectionTone.urgent,
          bullets: [
            'Fever in a baby under 3 months',
            'Poor feeding or fewer wet diapers',
            'Unusual limpness, blue color, or hard breathing',
          ],
        ),
      ],
      takeaway:
          'You do not need to know everything on day one. Reliable care contacts matter.',
    ),
    InsightsArticle(
      id: 'mom_exercises',
      title: 'Gentle postpartum movement',
      subtitle: 'Start slow — rebuild strength safely.',
      readTime: '5 min read',
      category: 'New mother',
      imageAsset: 'assets/images/insights_mom_exercises.png',
      accent: Color(0xFF5B8FB8),
      intro:
          'After clearance from your clinician, gentle walking and pelvic floor awareness '
          'usually come before intense core work. Pain, bulging, or leaking means pause.',
      sections: [
        InsightsArticleSection(
          heading: 'Early options',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Short walks with good posture',
            'Breathing and gentle pelvic floor cues',
            'Avoid heavy lifting until cleared',
            'Progress only if symptoms stay calm',
          ],
        ),
        InsightsArticleSection(
          heading: 'Stop and ask if',
          tone: InsightsSectionTone.caution,
          body:
              'You feel pelvic pressure/heaviness, wound pain, dizziness, or increased bleeding '
              'with activity.',
        ),
      ],
      takeaway:
          'Postpartum fitness is rehabilitation first, aesthetics later.',
    ),
    InsightsArticle(
      id: 'misc_grief',
      title: 'Grieving in your own way',
      subtitle: 'Emotional care after pregnancy loss.',
      readTime: '6 min read',
      category: 'Miscarriage support',
      imageAsset: 'assets/images/insights_misc_grief.png',
      accent: Color(0xFF5B8FB8),
      intro:
          'Grief after miscarriage can be quiet, angry, numb, or wave-like. There is no '
          'correct timeline. Support, rest, and medical follow-up can sit beside sorrow.',
      sections: [
        InsightsArticleSection(
          heading: 'Gentle supports',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Name one person who can listen without fixing',
            'Protect sleep and simple meals',
            'Allow rituals that feel meaningful to you',
            'Consider counseling or a loss support group',
          ],
        ),
        InsightsArticleSection(
          heading: 'Reach for extra help if',
          tone: InsightsSectionTone.urgent,
          body:
              'Hopelessness, panic, or thoughts of self-harm continue. Emergency and mental '
              'health services are appropriate — grief can coexist with clinical depression.',
        ),
      ],
      takeaway:
          'Your loss is real. Compassion — including professional care — is strength.',
    ),
    InsightsArticle(
      id: 'misc_recovery',
      title: 'Physical recovery after loss',
      subtitle: 'Bleeding, rest, and follow-up care.',
      readTime: '5 min read',
      category: 'Miscarriage support',
      imageAsset: 'assets/images/insights_misc_recovery.png',
      accent: Color(0xFF9B7BB8),
      intro:
          'Physical recovery varies by how the miscarriage was managed. Follow your clinician’s '
          'guidance on bleeding, pain relief, sex, and when to seek urgent care.',
      sections: [
        InsightsArticleSection(
          heading: 'Common care points',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Rest and gradual return to activity',
            'Track bleeding and pain levels',
            'Take prescribed medications as directed',
            'Attend follow-up to confirm recovery',
          ],
        ),
        InsightsArticleSection(
          heading: 'Urgent signs',
          tone: InsightsSectionTone.urgent,
          bullets: [
            'Soaking pads rapidly or large clots with dizziness',
            'Fever or foul-smelling discharge',
            'Severe pain not eased by advised medication',
          ],
        ),
      ],
      takeaway:
          'Body healing and heart healing can move at different speeds — both deserve care.',
    ),
    InsightsArticle(
      id: 'misc_nutrition',
      title: 'Nourishing your body after loss',
      subtitle: 'Simple fuel while you recover.',
      readTime: '5 min read',
      category: 'Miscarriage support',
      imageAsset: 'assets/images/insights_misc_nutrition.png',
      accent: Color(0xFF5BA88A),
      intro:
          'Appetite can disappear in grief. Small, regular meals with protein, iron-rich foods, '
          'and fluids support physical recovery without pressure to “eat perfectly.”',
      sections: [
        InsightsArticleSection(
          heading: 'Easy nourishment',
          imageAsset: 'assets/images/guide_nutrition_plate.png',
          imageCaption: 'Soft, familiar foods count — yogurt, soups, eggs, fruit, toast.',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Keep snacks visible and easy',
            'Sip water or oral rehydration if bleeding was heavy',
            'Ask about iron if fatigue is strong',
            'Avoid alcohol until your clinician clears you',
          ],
        ),
      ],
      takeaway:
          'Feeding yourself is part of healing, not a performance.',
    ),
    InsightsArticle(
      id: 'misc_medical',
      title: 'What to ask your doctor',
      subtitle: 'Clear questions for follow-up visits.',
      readTime: '5 min read',
      category: 'Miscarriage support',
      imageAsset: 'assets/images/insights_shared_doctor.png',
      accent: Color(0xFFE06A45),
      intro:
          'Follow-up visits are for your body and your questions. Writing them down helps when '
          'emotions make it hard to remember.',
      sections: [
        InsightsArticleSection(
          heading: 'Helpful questions',
          tone: InsightsSectionTone.tip,
          bullets: [
            'Was follow-up imaging or labs needed?',
            'When is sex and tampons okay again?',
            'What bleeding pattern should I expect?',
            'When can we discuss trying again if we want to?',
            'Do I need referral for recurrent loss or counseling?',
          ],
        ),
        InsightsArticleSection(
          heading: 'Bring this',
          tone: InsightsSectionTone.caution,
          body:
              'Dates of bleeding/pain, medications taken, and any fever. Advocacy is allowed — '
              'ask until answers are clear.',
        ),
      ],
      takeaway:
          'You deserve thorough explanations. No question about your health is “too small.”',
    ),
  ];

  static const _journeySectionIds = {
    'bride',
    'pregnant',
    'new_mother',
    'miscarriage',
  };

  static String? sectionIdForJourney(String? journeyId) {
    switch (journeyId) {
      case 'bride':
        return 'bride';
      case 'pregnant':
        return 'pregnant';
      case 'new_mother':
        return 'new_mother';
      case 'miscarriage_support':
        return 'miscarriage';
      default:
        return null;
    }
  }

  static List<InsightsSection> sectionsForJourney(String? journeyId) {
    final sid = sectionIdForJourney(journeyId);
    final journeySections = sid == null
        ? const <InsightsSection>[]
        : sections.where((s) => s.id == sid).toList(growable: false);
    final shared = sections
        .where((s) => !_journeySectionIds.contains(s.id))
        .toList(growable: false);
    return [...journeySections, ...shared];
  }

  static List<InsightsQuickChip> quickChipsForJourney(String? journeyId) {
    final id = journeyId ?? '';
    return quickChips
        .where((c) => c.journeys.isEmpty || c.journeys.contains(id))
        .toList(growable: false);
  }

  static InsightsArticle? articleById(String id) {
    for (final a in articles) {
      if (a.id == id) return a;
    }
    return null;
  }

  static InsightsArticle? articleForCard(InsightsCard card) {
    final direct = articleById(card.articleId ?? card.id);
    if (direct != null) return direct;
    return articleById(card.id);
  }

  static InsightsCard? cardById(String id) {
    for (final section in sections) {
      for (final card in section.cards) {
        if (card.id == id) return card;
      }
    }
    return null;
  }
}
