import 'package:flutter/material.dart';

class BrideArticleSection {
  const BrideArticleSection({
    required this.heading,
    this.body,
    this.bullets = const [],
  });

  final String heading;
  final String? body;
  final List<String> bullets;
}

class BrideArticle {
  const BrideArticle({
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
  final List<BrideArticleSection> sections;
  final String? takeaway;
  final Color accent;

  /// Legacy single-string body for older call sites.
  String get body {
    final buffer = StringBuffer(intro);
    for (final section in sections) {
      buffer.writeln();
      buffer.writeln();
      buffer.writeln(section.heading);
      if (section.body != null && section.body!.isNotEmpty) {
        buffer.writeln();
        buffer.write(section.body);
      }
      for (final bullet in section.bullets) {
        buffer.writeln();
        buffer.write('• $bullet');
      }
    }
    if (takeaway != null && takeaway!.isNotEmpty) {
      buffer.writeln();
      buffer.writeln();
      buffer.write(takeaway);
    }
    return buffer.toString();
  }
}

/// Curated bridal wellness articles with dedicated illustrations.
const brideArticles = <BrideArticle>[
  BrideArticle(
    id: 'lifestyle',
    title: '10 Tips for a Healthy Pre-Marriage Lifestyle',
    subtitle: 'Simple daily habits for energy, glow, and confidence.',
    readTime: '6 min read',
    category: 'Lifestyle',
    imageAsset: 'assets/images/bride_article_lifestyle.png',
    accent: Color(0xFFC24D7F),
    intro:
        'The months before marriage are a powerful window to build habits that '
        'support your energy, skin, mood, and long-term health — without crash '
        'diets or extreme routines.',
    sections: [
      BrideArticleSection(
        heading: 'Start with the basics',
        bullets: [
          'Aim for 7–8 hours of sleep most nights — beauty sleep is real for mood and skin.',
          'Drink water through the day (about 6–8 glasses) instead of only when thirsty.',
          'Eat regular meals; skipping food often backfires as evening cravings.',
          'Move gently 4–5 days a week — walks, yoga, or a short bridal workout.',
        ],
      ),
      BrideArticleSection(
        heading: 'Protect your wedding-week energy',
        bullets: [
          'Keep one non-negotiable calm habit (tea, stretch, or a short walk).',
          'Limit late-night planning chats so sleep stays protected.',
          'Share tasks early — burnout is harder to hide under bridal makeup.',
          'Say no to last-minute “must try” products that can irritate skin.',
        ],
      ),
      BrideArticleSection(
        heading: 'Health foundations',
        body:
            'Talk to your doctor before starting supplements such as folic acid, '
            'iron, or vitamin D. Pre-marriage checkups and steady nutrition matter '
            'more than perfect aesthetics.',
      ),
    ],
    takeaway:
        'Consistency beats intensity. Small daily care now helps you feel '
        'steady, glowing, and present on your wedding day.',
  ),
  BrideArticle(
    id: 'health_tests',
    title: 'Pre-Marriage Health Tests Every Bride Should Know',
    subtitle: 'A clear checklist before you meet your doctor.',
    readTime: '7 min read',
    category: 'Health',
    imageAsset: 'assets/images/bride_article_health_tests.png',
    accent: Color(0xFF4CAF7A),
    intro:
        'Pre-marriage screenings are about clarity and peace of mind — not fear. '
        'Your clinician decides what you personally need, but knowing common '
        'tests helps you ask better questions.',
    sections: [
      BrideArticleSection(
        heading: 'Often discussed tests',
        bullets: [
          'Complete blood count / hemoglobin — checks for anemia and general blood health.',
          'Blood group and Rh typing — useful for future pregnancy planning conversations.',
          'Thalassemia / hemoglobinopathy screening — important in many regions before marriage.',
          'Blood sugar (fasting / HbA1c as advised) — screens metabolic health.',
          'Thyroid (TSH) — can affect energy, cycles, and mood.',
          'Vitamin D and iron studies — common deficiencies that drain bridal energy.',
          'Rubella immunity — relevant when thinking ahead to pregnancy.',
          'Infectious disease panel as recommended by your doctor (e.g. hepatitis, HIV).',
        ],
      ),
      BrideArticleSection(
        heading: 'How to prepare',
        bullets: [
          'Book tests early so there’s time for repeats or treatment if needed.',
          'Keep digital copies of every report in one folder.',
          'Write questions before your consult — don’t rely on memory in the moment.',
          'Discuss results together with your partner calmly, without blame.',
        ],
      ),
      BrideArticleSection(
        heading: 'Important reminder',
        body:
            'This article is educational. It is not a prescription. Only your '
            'doctor can decide the right panel for your history, region, and risks.',
      ),
    ],
    takeaway:
        'Early checkups reduce wedding-week stress and help you start married '
        'life with clearer health information.',
  ),
  BrideArticle(
    id: 'nutrition',
    title: 'Foods That Help You Glow Before Your Wedding',
    subtitle: 'Nourish your skin from the inside out.',
    readTime: '5 min read',
    category: 'Nutrition',
    imageAsset: 'assets/images/bride_article_nutrition.png',
    accent: Color(0xFFE07A4A),
    intro:
        'Bridal glow is less about expensive facials and more about steady '
        'meals, hydration, and sleep. Food won’t replace skincare — but it '
        'supports clearer, calmer skin.',
    sections: [
      BrideArticleSection(
        heading: 'Glow-friendly plate ideas',
        bullets: [
          'Colorful fruits and vegetables (berries, citrus, carrots, leafy greens).',
          'Protein at most meals — eggs, daal, yogurt, paneer, fish, beans, nuts.',
          'Healthy fats from walnuts, seeds, olive oil, or avocado (as available).',
          'Fermented or probiotic foods like yogurt if they suit your digestion.',
        ],
      ),
      BrideArticleSection(
        heading: 'What to ease up on',
        bullets: [
          'Very sugary drinks and desserts every day — they can worsen breakouts for some.',
          'Heavy fried snacks close to wedding week if they leave you bloated.',
          'Skipping water when caffeine and travel increase.',
        ],
      ),
      BrideArticleSection(
        heading: 'A simple day template',
        body:
            'Breakfast with protein + fruit, lunch with greens and grains, a '
            'planned snack, and a balanced dinner. Consistency for 3–4 weeks '
            'usually shows more than a 3-day “detox.”',
      ),
    ],
    takeaway:
        'Feed your skin like you’d care for a guest of honor — regularly, '
        'gently, and without extremes.',
  ),
  BrideArticle(
    id: 'yoga',
    title: 'Gentle Yoga Moves for Busy Brides',
    subtitle: 'Stay flexible and calm with a 15-minute routine.',
    readTime: '5 min read',
    category: 'Fitness',
    imageAsset: 'assets/images/bride_article_yoga.png',
    accent: Color(0xFF66BB6A),
    intro:
        'Wedding planning tightens shoulders, jaws, and sleep. A short yoga '
        'practice can loosen posture for photos and quiet racing thoughts — '
        'no fancy studio required.',
    sections: [
      BrideArticleSection(
        heading: '15-minute bridal reset',
        bullets: [
          'Cat–cow (1–2 minutes) — wakes the spine after desk or phone time.',
          'Side stretches (each side) — opens the ribs for easier breathing in heavy outfits.',
          'Gentle forward fold — release the back of the legs and calm the mind.',
          'Seated twist (soft) — never force; stop at a comfortable stretch.',
          'Box breathing or slow exhales (2 minutes) — finish before sleep or a big call.',
        ],
      ),
      BrideArticleSection(
        heading: 'Safety first',
        body:
            'Move slowly. Skip anything painful. If you have an injury, '
            'dizziness, or a medical condition, ask your clinician before '
            'starting a new routine.',
      ),
      BrideArticleSection(
        heading: 'When to practice',
        bullets: [
          'Morning: 5 minutes of breath + stretch before messages.',
          'Evening: soft floor work to unwind from vendor calls.',
          'Combine with the Bridal Workout sessions for stamina on longer weeks.',
        ],
      ),
    ],
    takeaway:
        'Fifteen gentle minutes most days beat one intense session you dread.',
  ),
  BrideArticle(
    id: 'stress',
    title: 'Managing Stress During Wedding Prep',
    subtitle: 'Protect your mental wellbeing while planning.',
    readTime: '5 min read',
    category: 'Wellness',
    imageAsset: 'assets/images/bride_article_stress.png',
    accent: Color(0xFF9B7BB8),
    intro:
        'Some stress is normal when so many decisions pile up. What matters is '
        'catching overwhelm early — before it steals sleep, appetite, and joy.',
    sections: [
      BrideArticleSection(
        heading: 'Practical calm tools',
        bullets: [
          'Break big tasks into a daily top 3 — not an endless list.',
          'Protect one phone-free pocket each evening.',
          'Delegate one task this week (invites, vendor reply, shopping run).',
          'Use a 4-in / 6-out breath before difficult conversations.',
        ],
      ),
      BrideArticleSection(
        heading: 'Talk it out',
        body:
            'Tell a trusted person when anxiety rises. If worry feels constant, '
            'panic attacks appear, or sleep collapses for weeks, reach out to a '
            'mental health professional — support is strength, not weakness.',
      ),
      BrideArticleSection(
        heading: 'Boundaries that help',
        bullets: [
          'Agree with family on decision deadlines.',
          'Limit comparison scrolling of other weddings.',
          'Keep one weekly plan that is only for rest or fun.',
        ],
      ),
    ],
    takeaway:
        'A calmer bride isn’t a less caring bride — she’s protecting the '
        'energy she’ll need on the day.',
  ),
  BrideArticle(
    id: 'sleep',
    title: 'Why Sleep Is Your Best Pre-Wedding Beauty Tool',
    subtitle: 'Rest that supports skin, mood, and patience.',
    readTime: '4 min read',
    category: 'Wellness',
    imageAsset: 'assets/images/bride_article_sleep.png',
    accent: Color(0xFF8B6BA8),
    intro:
        'Late-night planning can feel productive, but poor sleep shows up as '
        'irritability, dull skin, cravings, and lower immunity — exactly when '
        'you need resilience.',
    sections: [
      BrideArticleSection(
        heading: 'Build a wind-down hour',
        bullets: [
          'Dim lights and reduce bright screens 30–45 minutes before bed.',
          'Keep wedding talks off the pillow — write leftover tasks for tomorrow.',
          'Try a warm shower, light stretch, or caffeine cutoff after mid-afternoon.',
          'Aim for a consistent bedtime even if wake times vary.',
        ],
      ),
      BrideArticleSection(
        heading: 'If your mind won’t quiet',
        body:
            'Do a 3-line brain dump: one worry, one next step, one thing you’re '
            'grateful for. Then close the notebook. Tracking sleep for a week '
            'can also reveal patterns you can gently fix.',
      ),
    ],
    takeaway:
        'Sleep is not optional self-care — it’s part of bridal preparation.',
  ),
  BrideArticle(
    id: 'skincare',
    title: 'A Simple Skincare Timeline Before Your Wedding',
    subtitle: 'When to start, what to skip, how to stay calm.',
    readTime: '6 min read',
    category: 'Beauty',
    imageAsset: 'assets/images/bride_article_skincare.png',
    accent: Color(0xFFE8A84A),
    intro:
        'The best bridal skincare plan is boring on purpose: cleanse, moisturize, '
        'SPF, and sleep. Fancy treatments work better with time — not panic in '
        'the final week.',
    sections: [
      BrideArticleSection(
        heading: '8–12 weeks before',
        bullets: [
          'Lock a gentle routine you can stick to twice daily.',
          'Start (or restart) daily SPF — even for indoor events near windows.',
          'Book a dermatologist visit for persistent acne or pigmentation.',
          'Patch-test any new product on the jawline for a few days.',
        ],
      ),
      BrideArticleSection(
        heading: '4 weeks before',
        bullets: [
          'Avoid aggressive peels or untested actives.',
          'Keep hydration and moisturizer consistent.',
          'Plan bridal trial makeup with products your skin already knows.',
        ],
      ),
      BrideArticleSection(
        heading: 'Final 7 days',
        bullets: [
          'No experiments. Stick to your proven routine.',
          'Prioritize sleep and water over last-minute “glow hacks.”',
          'Pack gentle cleanser and moisturizer for pre-wedding travel.',
        ],
      ),
    ],
    takeaway:
        'Healthy skin loves patience. Your wedding week is for polish — not experiments.',
  ),
  BrideArticle(
    id: 'iron',
    title: 'Iron, Energy & Feeling Less Drained',
    subtitle: 'Why fatigue is common — and when to get checked.',
    readTime: '5 min read',
    category: 'Health',
    imageAsset: 'assets/images/bride_article_iron.png',
    accent: Color(0xFF5BA88A),
    intro:
        'Many brides feel tired from planning alone — but low iron is also common, '
        'especially with heavy periods or low dietary intake. Energy dips deserve '
        'curiosity, not guilt.',
    sections: [
      BrideArticleSection(
        heading: 'Foods that support iron',
        bullets: [
          'Lentils, beans, spinach, jaggery (in moderation), dates, eggs, lean meats.',
          'Pair plant iron with vitamin C (lemon, amla, citrus, tomatoes).',
          'Tea/coffee with meals can reduce iron absorption — shift them between meals if advised.',
        ],
      ),
      BrideArticleSection(
        heading: 'See a doctor if you notice',
        bullets: [
          'Persistent fatigue, dizziness, pale nails/lips, or shortness of breath.',
          'Very heavy periods that soak through protection quickly.',
          'Don’t self-start high-dose iron without guidance — excess can be harmful.',
        ],
      ),
      BrideArticleSection(
        heading: 'Wedding-season tip',
        body:
            'If bloodwork shows deficiency, treat early. Waiting until mehndi week '
            'leaves little room to feel better.',
      ),
    ],
    takeaway:
        'Energy is a health signal. Ask for hemoglobin/iron studies when fatigue doesn’t improve with rest.',
  ),
  BrideArticle(
    id: 'hydration',
    title: 'Hydration Habits That Keep Bridal Energy Steady',
    subtitle: 'Small sips that support skin, focus, and stamina.',
    readTime: '4 min read',
    category: 'Lifestyle',
    imageAsset: 'assets/images/bride_article_hydration.png',
    accent: Color(0xFF5BA8D9),
    intro:
        'Dehydration sneaks in during busy fittings, travel, and salty catering '
        'tastes. Drinking enough water supports clearer thinking, fewer headaches, '
        'and softer-looking skin.',
    sections: [
      BrideArticleSection(
        heading: 'Easy ways to drink more',
        bullets: [
          'Start the morning with a full glass before coffee or chai.',
          'Keep a bottle visible in your bag during shopping and rehearsals.',
          'Flavor water with lemon, mint, or cucumber if plain water feels boring.',
          'Match each caffeine drink with a glass of water.',
        ],
      ),
      BrideArticleSection(
        heading: 'Watch the extras',
        body:
            'Sugary sodas and very salty snacks can leave you thirsty and bloated. '
            'On long outdoor functions, sip regularly even if you don’t feel thirsty.',
      ),
    ],
    takeaway:
        'Hydration is one of the simplest bridal upgrades — free, quiet, and effective.',
  ),
  BrideArticle(
    id: 'partner',
    title: 'Talking Health With Your Partner Before Marriage',
    subtitle: 'Kind conversations that build trust and teamwork.',
    readTime: '5 min read',
    category: 'Relationships',
    imageAsset: 'assets/images/bride_article_partner.png',
    accent: Color(0xFFC24D7F),
    intro:
        'Health talks before marriage aren’t about suspicion — they’re about '
        'starting a life together with honesty, support, and shared responsibility.',
    sections: [
      BrideArticleSection(
        heading: 'Helpful topics to cover',
        bullets: [
          'Family health history that might matter later (gently, without blame).',
          'Which checkups each of you has completed or plans to book.',
          'How you’ll support sleep, food, and stress during wedding season.',
          'Boundaries around sharing medical details with extended family.',
        ],
      ),
      BrideArticleSection(
        heading: 'How to keep it kind',
        bullets: [
          'Choose a calm time — not during an argument about venues.',
          'Use “we” language: “How can we take care of this together?”',
          'Listen fully before problem-solving.',
          'Respect privacy; consent matters for sharing reports.',
        ],
      ),
      BrideArticleSection(
        heading: 'If conversations feel hard',
        body:
            'A premarital counselor or trusted clinician can help guide sensitive '
            'topics. You don’t have to figure every sentence alone.',
      ),
    ],
    takeaway:
        'Couples who practice care in conversation practice care in marriage.',
  ),
];
