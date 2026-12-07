import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Content for a Bride Wellness Hub explore guide.
class BrideWellnessGuideContent {
  const BrideWellnessGuideContent({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.heroTitle,
    required this.heroSubtitle,
    required this.icon,
    required this.accent,
    required this.goalsLabel,
    required this.goalsHint,
    required this.goals,
    required this.plansLabel,
    required this.plansHint,
    required this.plans,
    required this.tipTitle,
    required this.tipBody,
    this.actionLabel,
    this.actionId,
  });

  final String id;
  final String title;
  final String subtitle;
  final String heroTitle;
  final String heroSubtitle;
  final IconData icon;
  final Color accent;
  final String goalsLabel;
  final String goalsHint;
  final List<BrideWellnessGoal> goals;
  final String plansLabel;
  final String plansHint;
  final List<BrideWellnessPlan> plans;
  final String tipTitle;
  final String tipBody;

  /// Optional deep-link: `workout`, `cycle`, `sleep`, `skincare`, `checkups`.
  final String? actionLabel;
  final String? actionId;
}

class BrideWellnessGoal {
  const BrideWellnessGoal({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.why,
    required this.tips,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String why;
  final List<String> tips;
}

class BrideWellnessPlan {
  const BrideWellnessPlan({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.detail,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String detail;
}

abstract final class BrideWellnessGuideData {
  static const exercise = BrideWellnessGuideContent(
    id: 'exercise',
    title: 'Exercise & Yoga',
    subtitle: 'Easy 15–20 min routines for energy and posture.',
    heroTitle: 'Move gently,\nfeel bridal-ready',
    heroSubtitle: 'Short sessions for stamina & posture',
    icon: Icons.self_improvement_rounded,
    accent: Color(0xFF66BB6A),
    goalsLabel: 'Movement Goals',
    goalsHint: 'Tap a goal for simple tips',
    goals: [
      BrideWellnessGoal(
        icon: Icons.favorite_outline,
        iconColor: AppColors.magenta,
        label: 'Energy',
        why:
            'Light movement lifts mood and helps you feel less drained during fittings and functions.',
        tips: [
          'Start with 10–15 minutes — consistency beats intensity.',
          'Walk after meals when you can.',
          'Stop if you feel dizzy or unwell.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.accessibility_new_rounded,
        iconColor: Color(0xFF5BA8D9),
        label: 'Posture',
        why:
            'Better posture shows in bridal photos and feels easier under heavy outfits.',
        tips: [
          'Do a 1-minute shoulder roll break every few hours.',
          'Keep screens at eye level when possible.',
          'Try a gentle plank or wall stand for core support.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.spa_outlined,
        iconColor: Color(0xFF6BC4A0),
        label: 'Ease',
        why:
            'Soft yoga and stretches release tension from planning stress and long days.',
        tips: [
          'Cat–cow and side stretches are great evening resets.',
          'Breathe slowly through each move.',
          'Use a wall or chair for balance anytime.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.timer_outlined,
        iconColor: Color(0xFFE8A84A),
        label: 'Stamina',
        why:
            'Wedding days are long — building gentle stamina now helps you enjoy them.',
        tips: [
          'Add 2–3 short sessions a week.',
          'Include light lower-body moves like squats or lunges.',
          'Hydrate before and after you move.',
        ],
      ),
    ],
    plansLabel: 'Weekly Prep Plan',
    plansHint: 'Tap any step for a how-to',
    plans: [
      BrideWellnessPlan(
        icon: Icons.wb_sunny_outlined,
        iconColor: Color(0xFFE8A84A),
        title: 'Morning stretch',
        subtitle: '5 minutes to wake the body',
        detail:
            'Side stretches, neck rolls, and a few deep breaths. Keep it soft — this is a warm-up, not a workout.',
      ),
      BrideWellnessPlan(
        icon: Icons.self_improvement_rounded,
        iconColor: Color(0xFF66BB6A),
        title: 'Core bridal session',
        subtitle: '15–20 min For You / Gentle / Tone',
        detail:
            'Open Bridal Workout and complete today’s moves at your pace. Mark each exercise done as you go.',
      ),
      BrideWellnessPlan(
        icon: Icons.directions_walk_rounded,
        iconColor: Color(0xFF5BA8D9),
        title: 'Glow walk',
        subtitle: '10–15 min easy walk',
        detail:
            'Walk outdoors or indoors. Keep shoulders relaxed and chin soft. Perfect after meals or between errands.',
      ),
      BrideWellnessPlan(
        icon: Icons.nightlight_round,
        iconColor: AppColors.iconFamily,
        title: 'Evening unwind',
        subtitle: 'Cat–cow + breathing',
        detail:
            'On all fours or seated, move slowly with the breath. Finish with 1 minute of quiet breathing before bed.',
      ),
    ],
    tipTitle: 'Pace tip',
    tipBody:
        'Rest anytime. Bridal prep is about feeling strong and calm — not pushing through pain.',
    actionLabel: 'Open workout plan',
    actionId: 'workout',
  );

  static const skin = BrideWellnessGuideContent(
    id: 'skin',
    title: 'Skin & Glow Care',
    subtitle: 'Simple routines and habits for bridal radiance.',
    heroTitle: 'Healthy skin,\nhappy you',
    heroSubtitle: 'Gentle care for bridal glow',
    icon: Icons.spa_outlined,
    accent: Color(0xFFE07A4A),
    goalsLabel: 'Glow Goals',
    goalsHint: 'Open the full skincare guide for routines',
    goals: [
      BrideWellnessGoal(
        icon: Icons.water_drop_rounded,
        iconColor: Color(0xFF5BA8D8),
        label: 'Hydrated',
        why: 'Hydrated skin looks plump and soft in photos.',
        tips: [
          'Drink water through the day.',
          'Moisturize morning and night.',
          'Avoid very hot showers.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.wb_sunny_rounded,
        iconColor: Color(0xFFE8A84A),
        label: 'Glowing',
        why: 'Glow comes from sleep, SPF, and gentle habits.',
        tips: [
          'Wear SPF daily.',
          'Eat colorful meals.',
          'Sleep 7–8 hours when you can.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.spa_rounded,
        iconColor: Color(0xFF6BC4A0),
        label: 'Smooth',
        why: 'Smooth skin feels comfortable under bridal makeup.',
        tips: [
          'Exfoliate gently 1–2× a week.',
          'Moisturize on damp skin.',
          'Patch-test new products.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.favorite_rounded,
        iconColor: AppColors.magenta,
        label: 'Healthy',
        why: 'A simple routine supports confidence for the big day.',
        tips: [
          'Cleanse twice daily.',
          'Don’t pick at spots.',
          'Keep stress soft with short walks.',
        ],
      ),
    ],
    plansLabel: 'Daily Glow Basics',
    plansHint: 'Tap for a quick reminder',
    plans: [
      BrideWellnessPlan(
        icon: Icons.water_drop_outlined,
        iconColor: Color(0xFF5BA8D8),
        title: 'Cleanse gently',
        subtitle: 'Morning & night',
        detail:
            'Use lukewarm water and a mild cleanser. Pat dry — don’t rub hard.',
      ),
      BrideWellnessPlan(
        icon: Icons.opacity_rounded,
        iconColor: Color(0xFF6BC4A0),
        title: 'Moisturize',
        subtitle: 'Lock in softness',
        detail:
            'Apply moisturizer after cleansing. Lighter by day, a little richer at night if dry.',
      ),
      BrideWellnessPlan(
        icon: Icons.wb_sunny_outlined,
        iconColor: Color(0xFFE8A84A),
        title: 'Sunscreen',
        subtitle: 'SPF every morning',
        detail:
            'SPF 30+ as your last morning step. Reapply outdoors for events and fittings.',
      ),
      BrideWellnessPlan(
        icon: Icons.bedtime_outlined,
        iconColor: AppColors.iconFamily,
        title: 'Night repair',
        subtitle: 'Remove makeup fully',
        detail:
            'Cleanse well, then a simple night cream. Skin repairs best while you sleep.',
      ),
    ],
    tipTitle: 'Glow tip',
    tipBody: 'Drink water regularly and keep your routine simple before wedding week.',
    actionLabel: 'Open skincare guide',
    actionId: 'skincare',
  );

  static const period = BrideWellnessGuideContent(
    id: 'period',
    title: 'Period & Hormonal Health',
    subtitle: 'Track your cycle and support hormonal balance.',
    heroTitle: 'Know your\ncycle rhythm',
    heroSubtitle: 'Gentle awareness before marriage',
    icon: Icons.water_drop_outlined,
    accent: Color(0xFF5BA8D9),
    goalsLabel: 'Balance Goals',
    goalsHint: 'Tap a goal for supportive tips',
    goals: [
      BrideWellnessGoal(
        icon: Icons.calendar_month_rounded,
        iconColor: AppColors.iconCalendar,
        label: 'Track',
        why:
            'Knowing your cycle helps you plan travel, fittings, and rest around your body’s rhythm.',
        tips: [
          'Log period start dates when they begin.',
          'Note heavy days, cramps, or mood shifts.',
          'Open the cycle tracker to see fertile and ovulation windows.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.restaurant_rounded,
        iconColor: Color(0xFFE07A4A),
        label: 'Nourish',
        why:
            'Iron-rich meals and steady snacks support energy through hormonal shifts.',
        tips: [
          'Include leafy greens, lentils, eggs, or fortified foods.',
          'Stay hydrated — especially on heavier days.',
          'Don’t skip meals when your schedule gets busy.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.favorite_outline,
        iconColor: AppColors.magenta,
        label: 'Comfort',
        why:
            'Warmth, rest, and light movement can ease common period discomfort.',
        tips: [
          'Use a warm compress for cramps if it helps you.',
          'Gentle walks or stretches may feel better than intense workouts.',
          'Talk to a doctor if pain is severe or sudden.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.health_and_safety_outlined,
        iconColor: AppColors.iconHealth,
        label: 'Check-in',
        why:
            'Pre-marriage health checkups can catch issues early and bring peace of mind.',
        tips: [
          'Share cycle concerns with your clinician.',
          'Ask about iron, thyroid, or PCOS if relevant for you.',
          'Keep copies of reports in the app when you can.',
        ],
      ),
    ],
    plansLabel: 'Cycle Care Plan',
    plansHint: 'Tap any step for details',
    plans: [
      BrideWellnessPlan(
        icon: Icons.edit_calendar_outlined,
        iconColor: Color(0xFF5BA8D9),
        title: 'Mark your period',
        subtitle: 'Update the cycle tracker',
        detail:
            'Open Cycle & Ovulation and keep your last period date current so predictions stay useful.',
      ),
      BrideWellnessPlan(
        icon: Icons.spa_outlined,
        iconColor: Color(0xFF6BC4A0),
        title: 'Ease tense days',
        subtitle: 'Rest + gentle movement',
        detail:
            'On crampy days, prioritize sleep, warmth, and soft stretches. Skip hard workouts if your body asks for rest.',
      ),
      BrideWellnessPlan(
        icon: Icons.local_dining_outlined,
        iconColor: Color(0xFFE07A4A),
        title: 'Support with food',
        subtitle: 'Steady energy, less crashes',
        detail:
            'Pair carbs with protein (fruit + yogurt, toast + eggs). Limit excess caffeine if it worsens anxiety or sleep.',
      ),
      BrideWellnessPlan(
        icon: Icons.medical_services_outlined,
        iconColor: AppColors.iconHealth,
        title: 'Ask when unsure',
        subtitle: 'Professional guidance matters',
        detail:
            'Irregular cycles, very heavy bleeding, or severe pain deserve a medical check — especially before marriage.',
      ),
    ],
    tipTitle: 'Reminder',
    tipBody:
        'This guide is supportive education — not a diagnosis. Your clinician knows your history best.',
    actionLabel: 'Open cycle tracker',
    actionId: 'cycle',
  );

  static const stress = BrideWellnessGuideContent(
    id: 'stress',
    title: 'Stress & Sleep',
    subtitle: 'Calm your mind during wedding preparations.',
    heroTitle: 'Calm mind,\nrested nights',
    heroSubtitle: 'Small resets for a busy bridal season',
    icon: Icons.psychology_alt_outlined,
    accent: Color(0xFF9B7BB8),
    goalsLabel: 'Calm Goals',
    goalsHint: 'Tap a goal for gentle practices',
    goals: [
      BrideWellnessGoal(
        icon: Icons.air_rounded,
        iconColor: Color(0xFF5BA8D9),
        label: 'Breathe',
        why:
            'A short breathing pause can lower wedding-week overwhelm in under two minutes.',
        tips: [
          'Inhale for 4, hold 2, exhale for 6 — repeat 5 times.',
          'Do this before calls with vendors or family.',
          'Keep shoulders soft as you breathe.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.bedtime_outlined,
        iconColor: AppColors.iconFamily,
        label: 'Sleep',
        why:
            'Sleep supports skin, mood, and patience — all precious during wedding prep.',
        tips: [
          'Aim for a consistent bedtime when possible.',
          'Dim screens 30–45 minutes before sleep.',
          'Use the sleep tracker to notice patterns.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.forum_outlined,
        iconColor: AppColors.magenta,
        label: 'Share',
        why:
            'Saying “I need help” early protects your energy better than carrying everything alone.',
        tips: [
          'Delegate one wedding task this week.',
          'Tell your partner one stressor and one need.',
          'Protect one no-planning evening.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.self_improvement_rounded,
        iconColor: Color(0xFF66BB6A),
        label: 'Unwind',
        why:
            'Tiny rituals signal safety to your nervous system after long decision days.',
        tips: [
          'Tea, stretch, or a short walk after dinner.',
          'Write a 3-line brain dump before bed.',
          'Celebrate small wins — not only big milestones.',
        ],
      ),
    ],
    plansLabel: 'Daily Calm Plan',
    plansHint: 'Tap any step for a how-to',
    plans: [
      BrideWellnessPlan(
        icon: Icons.wb_twilight_outlined,
        iconColor: Color(0xFFE8A84A),
        title: 'Morning reset',
        subtitle: '2 minutes before the rush',
        detail:
            'Sit up, stretch arms overhead, take five slow breaths, then check your top 3 priorities — not your whole wedding list.',
      ),
      BrideWellnessPlan(
        icon: Icons.phone_iphone_outlined,
        iconColor: Color(0xFF9B7BB8),
        title: 'Boundary break',
        subtitle: 'Protect focus blocks',
        detail:
            'Mute non-urgent wedding chats for 60–90 minutes while you eat, rest, or finish one real-life task.',
      ),
      BrideWellnessPlan(
        icon: Icons.nightlight_round,
        iconColor: AppColors.iconFamily,
        title: 'Wind-down hour',
        subtitle: 'Prepare for deeper sleep',
        detail:
            'Lower lights, skip heavy planning talk, and do a gentle stretch. Log sleep when you wake to build awareness.',
      ),
      BrideWellnessPlan(
        icon: Icons.favorite_outline,
        iconColor: AppColors.magenta,
        title: 'Partner check-in',
        subtitle: '5 minutes of connection',
        detail:
            'Share one highlight and one hard moment from the day. Listen without fixing everything immediately.',
      ),
    ],
    tipTitle: 'Sleep tip',
    tipBody:
        'If racing thoughts hit at night, write them down and promise tomorrow-you 10 minutes to revisit — then rest.',
    actionLabel: 'Open sleep tracker',
    actionId: 'sleep',
  );

  static const checkups = BrideWellnessGuideContent(
    id: 'checkups',
    title: 'Health Checkups',
    subtitle: 'Know which pre-marriage tests matter most.',
    heroTitle: 'Check in,\nfeel ready',
    heroSubtitle: 'Pre-marriage health with clarity',
    icon: Icons.science_outlined,
    accent: Color(0xFF4CAF7A),
    goalsLabel: 'Readiness Goals',
    goalsHint: 'Tap a goal, then open the full reports guide',
    goals: [
      BrideWellnessGoal(
        icon: Icons.checklist_rounded,
        iconColor: AppColors.iconHealth,
        label: 'Plan',
        why:
            'A clear test list reduces last-minute stress and helps conversations with doctors.',
        tips: [
          'Start with recommended bridal health categories.',
          'Note which tests you’ve already done.',
          'Ask your clinician what’s essential for you.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.folder_shared_outlined,
        iconColor: Color(0xFF5BA8D9),
        label: 'Organize',
        why:
            'Keeping reports together makes follow-ups and partner discussions easier.',
        tips: [
          'Save digital copies when you receive them.',
          'Note dates and lab names.',
          'Flag anything your doctor wants to recheck.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.record_voice_over_outlined,
        iconColor: AppColors.magenta,
        label: 'Talk',
        why:
            'Open health conversations build trust before marriage.',
        tips: [
          'Share what you’ve completed and what’s pending.',
          'Discuss family health history calmly.',
          'Decide together on next appointments.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.verified_outlined,
        iconColor: Color(0xFFE8A84A),
        label: 'Follow up',
        why:
            'Results only help when you understand next steps.',
        tips: [
          'Ask for plain-language explanations.',
          'Book follow-ups before wedding season peaks.',
          'Don’t ignore abnormal results hoping they’ll pass.',
        ],
      ),
    ],
    plansLabel: 'Checkup Roadmap',
    plansHint: 'Tap any step for guidance',
    plans: [
      BrideWellnessPlan(
        icon: Icons.list_alt_rounded,
        iconColor: Color(0xFF4CAF7A),
        title: 'Review recommended tests',
        subtitle: 'Use the Health Reports Guide',
        detail:
            'Open the guide and select tests that apply to you. Your home readiness % updates from those selections.',
      ),
      BrideWellnessPlan(
        icon: Icons.event_available_outlined,
        iconColor: Color(0xFF5BA8D9),
        title: 'Book appointments',
        subtitle: 'Space them before peak wedding week',
        detail:
            'Prioritize bloodwork and consults early. Leave buffer time for repeats if needed.',
      ),
      BrideWellnessPlan(
        icon: Icons.description_outlined,
        iconColor: AppColors.iconMedicine,
        title: 'Store results',
        subtitle: 'Keep reports easy to find',
        detail:
            'Save PDFs or photos of reports and note key values your doctor mentions.',
      ),
      BrideWellnessPlan(
        icon: Icons.favorite_outline,
        iconColor: AppColors.magenta,
        title: 'Partner sync',
        subtitle: 'Decide next steps together',
        detail:
            'Share what you’ve learned and schedule any couple-related consults without pressure.',
      ),
    ],
    tipTitle: 'Important',
    tipBody:
        'App guides support planning — your doctor decides which tests you personally need.',
    actionLabel: 'Open health reports guide',
    actionId: 'checkups',
  );

  static const partner = BrideWellnessGuideContent(
    id: 'partner',
    title: 'Partner Wellness Tips',
    subtitle: 'Build healthy habits together before marriage.',
    heroTitle: 'Grow well\ntogether',
    heroSubtitle: 'Shared habits for a calmer start',
    icon: Icons.favorite_outline,
    accent: Color(0xFFC24D7F),
    goalsLabel: 'Together Goals',
    goalsHint: 'Tap a goal for couple-friendly ideas',
    goals: [
      BrideWellnessGoal(
        icon: Icons.restaurant_rounded,
        iconColor: Color(0xFFE07A4A),
        label: 'Meals',
        why:
            'Cooking or planning one nourishing meal together builds connection and energy.',
        tips: [
          'Share a simple home meal twice a week.',
          'Keep a shared grocery list for basics.',
          'Avoid turning food into criticism.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.directions_walk_rounded,
        iconColor: Color(0xFF66BB6A),
        label: 'Move',
        why:
            'A short walk together is low-pressure wellness time away from wedding chats.',
        tips: [
          'Try a 15-minute evening walk.',
          'Stretch together after long planning calls.',
          'Cheer effort, not perfection.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.chat_bubble_outline_rounded,
        iconColor: Color(0xFF5BA8D9),
        label: 'Talk',
        why:
            'Regular check-ins prevent small stresses from becoming big wedding-week storms.',
        tips: [
          'Ask: “What felt heavy this week?”',
          'Share one appreciation daily.',
          'Agree on no-phone pockets during talks.',
        ],
      ),
      BrideWellnessGoal(
        icon: Icons.health_and_safety_outlined,
        iconColor: AppColors.iconHealth,
        label: 'Health',
        why:
            'Supporting each other’s checkups and rest shows care beyond the wedding day.',
        tips: [
          'Go together to a consult if both want that.',
          'Remind each other kindly about meds or rest.',
          'Respect privacy around medical details.',
        ],
      ),
    ],
    plansLabel: 'Couple Wellness Plan',
    plansHint: 'Tap any step for ideas',
    plans: [
      BrideWellnessPlan(
        icon: Icons.calendar_today_outlined,
        iconColor: AppColors.magenta,
        title: 'Weekly wellness date',
        subtitle: '30–45 minutes, phones down',
        detail:
            'Walk, cook, or stretch — then share one wedding stress and one non-wedding joy.',
      ),
      BrideWellnessPlan(
        icon: Icons.nightlight_round,
        iconColor: AppColors.iconFamily,
        title: 'Protect sleep together',
        subtitle: 'Agree on wind-down cues',
        detail:
            'Pick a soft cutoff for wedding planning chats at night so both of you can rest.',
      ),
      BrideWellnessPlan(
        icon: Icons.checklist_rtl_rounded,
        iconColor: Color(0xFF5BA8D9),
        title: 'Share the load',
        subtitle: 'Divide tasks fairly',
        detail:
            'List open wedding tasks and assign owners. Rebalance if one person is carrying too much.',
      ),
      BrideWellnessPlan(
        icon: Icons.spa_outlined,
        iconColor: Color(0xFF6BC4A0),
        title: 'Celebrate small care',
        subtitle: 'Notice healthy moments',
        detail:
            'Thank each other for water, rest, walks, or showing up to appointments — not only for big purchases.',
      ),
    ],
    tipTitle: 'Together tip',
    tipBody:
        'Wellness as a couple is about kindness and consistency — not matching routines perfectly.',
  );

  static const all = <BrideWellnessGuideContent>[
    exercise,
    skin,
    period,
    stress,
    checkups,
    partner,
  ];

  static BrideWellnessGuideContent byId(String id) {
    return all.firstWhere((g) => g.id == id, orElse: () => exercise);
  }
}
