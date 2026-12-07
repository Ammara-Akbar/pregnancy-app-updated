import 'bride_articles_data.dart';

class BrideDailyTip {
  const BrideDailyTip({
    required this.text,
    required this.desiText,
    required this.articleId,
  });

  final String text;
  final String desiText;
  final String articleId;

  String forRegion({required bool isDesi}) => isDesi ? desiText : text;

  BrideArticle? get article {
    for (final a in brideArticles) {
      if (a.id == articleId) return a;
    }
    return brideArticles.isEmpty ? null : brideArticles.first;
  }
}

/// Rotating bridal tips shown on the home Daily Tip card.
abstract final class BrideDailyTipsData {
  static const tips = <BrideDailyTip>[
    BrideDailyTip(
      text:
          'Drink a full glass of water before breakfast — hydration shows first on your skin.',
      desiText:
          'Start with warm water and a few soaked almonds — simple hydration for bridal glow.',
      articleId: 'hydration',
    ),
    BrideDailyTip(
      text:
          'Take 10 quiet minutes today. Slow breathing lowers wedding-week stress.',
      desiText:
          'Take 10 quiet minutes after Maghrib — slow breathing calms wedding-week stress.',
      articleId: 'stress',
    ),
    BrideDailyTip(
      text:
          'Prioritize sleep tonight. Rest is your strongest pre-wedding beauty tool.',
      desiText:
          'Aim for an earlier bedtime tonight — rest is your best pre-wedding beauty tool.',
      articleId: 'sleep',
    ),
    BrideDailyTip(
      text:
          'Add one iron-rich food today — leafy greens, lentils, or lean protein.',
      desiText:
          'Add one iron-rich food today — spinach, daal, or dates for steady energy.',
      articleId: 'iron',
    ),
    BrideDailyTip(
      text:
          'Keep skincare gentle: cleanse, moisturize, and sunscreen — skip new actives.',
      desiText:
          'Keep skincare gentle: cleanse, moisturize, and sunscreen — avoid new harsh products.',
      articleId: 'skincare',
    ),
    BrideDailyTip(
      text:
          'Move for 20 minutes — a walk or light stretch supports posture and stamina.',
      desiText:
          'Take a 20-minute evening walk — gentle movement supports posture and stamina.',
      articleId: 'yoga',
    ),
    BrideDailyTip(
      text:
          'Build your plate with color: veggies, protein, and a slow carb for lasting energy.',
      desiText:
          'Build your thali with color: sabzi, daal/protein, and roti or rice for lasting energy.',
      articleId: 'nutrition',
    ),
    BrideDailyTip(
      text:
          'Share one planning task with your partner today — teamwork lowers overwhelm.',
      desiText:
          'Share one planning task with family or your partner today — teamwork lowers overwhelm.',
      articleId: 'partner',
    ),
    BrideDailyTip(
      text:
          'Protect your energy: say no to one non-essential request this week.',
      desiText:
          'Protect your energy: politely decline one non-essential request this week.',
      articleId: 'lifestyle',
    ),
    BrideDailyTip(
      text:
          'If labs are due, book them early so results don’t rush your wedding week.',
      desiText:
          'If health tests are pending, book them early — don’t squeeze them into wedding week.',
      articleId: 'health_tests',
    ),
  ];

  static BrideDailyTip tipForDate(DateTime date) {
    final index = date.difference(DateTime(date.year)).inDays % tips.length;
    return tips[index];
  }
}
