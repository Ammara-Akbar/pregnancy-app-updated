import 'bride_articles_data.dart';

class BrideDailyTip {
  const BrideDailyTip({
    required this.text,
    required this.articleId,
  });

  final String text;
  final String articleId;

  String forRegion({required bool isDesi}) => text;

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
      articleId: 'hydration',
    ),
    BrideDailyTip(
      text:
          'Take 10 quiet minutes today. Slow breathing lowers wedding-week stress.',
      articleId: 'stress',
    ),
    BrideDailyTip(
      text:
          'Prioritize sleep tonight. Rest is your strongest pre-wedding beauty tool.',
      articleId: 'sleep',
    ),
    BrideDailyTip(
      text:
          'Add one iron-rich food today — leafy greens, lentils, or lean protein.',
      articleId: 'iron',
    ),
    BrideDailyTip(
      text:
          'Keep skincare gentle: cleanse, moisturize, and sunscreen — skip new actives.',
      articleId: 'skincare',
    ),
    BrideDailyTip(
      text:
          'Move for 20 minutes — a walk or light stretch supports posture and stamina.',
      articleId: 'yoga',
    ),
    BrideDailyTip(
      text:
          'Build your plate with color: veggies, protein, and a slow carb for lasting energy.',
      articleId: 'nutrition',
    ),
    BrideDailyTip(
      text:
          'Share one planning task with your partner today — teamwork lowers overwhelm.',
      articleId: 'partner',
    ),
    BrideDailyTip(
      text:
          'Protect your energy: say no to one non-essential request this week.',
      articleId: 'lifestyle',
    ),
    BrideDailyTip(
      text:
          'If labs are due, book them early so results don’t rush your wedding week.',
      articleId: 'health_tests',
    ),
  ];

  static BrideDailyTip tipForDate(DateTime date) {
    final index = date.difference(DateTime(date.year)).inDays % tips.length;
    return tips[index];
  }
}
