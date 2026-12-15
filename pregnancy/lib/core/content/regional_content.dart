class RegionalMeal {
  const RegionalMeal(this.name, this.detail);

  final String name;
  final String detail;
}

abstract final class RegionalContent {
  static String dietSectionBlurb() =>
      'Balanced meals to build energy, glowing skin, and a healthy body before your big day.';

  static String dietPlanOverviewLine() =>
      'General diet plans to build a healthy body';

  static List<(String, String)> brideHomeMeals() => const [
        ('Breakfast', 'Greek yogurt with berries & granola'),
        ('Lunch', 'Grilled chicken salad with quinoa'),
        ('Evening Snack', 'Apple with peanut butter'),
        ('Dinner', 'Baked salmon with roasted vegetables'),
      ];

  static List<
      ({
        String day,
        String focus,
        List<(String, String)> meals,
      })> brideMealPlans() {
    return const [
      (
        day: 'Today',
        focus: 'Iron & energy',
        meals: [
          ('Breakfast', 'Overnight oats with berries & almonds'),
          ('Lunch', 'Turkey wrap with leafy greens'),
          ('Evening Snack', 'Trail mix or fruit cup'),
          ('Dinner', 'Grilled chicken with sweet potato'),
        ],
      ),
      (
        day: 'Tomorrow',
        focus: 'Glow & hydration',
        meals: [
          ('Breakfast', 'Avocado toast with boiled eggs'),
          ('Lunch', 'Quinoa bowl with roasted veggies'),
          ('Evening Snack', 'Greek yogurt with honey'),
          ('Dinner', 'Baked fish with steamed broccoli'),
        ],
      ),
      (
        day: 'Day 3',
        focus: 'Folic acid rich',
        meals: [
          ('Breakfast', 'Spinach smoothie with banana'),
          ('Lunch', 'Lentil soup with whole-grain bread'),
          ('Evening Snack', 'Carrot sticks with hummus'),
          ('Dinner', 'Chickpea salad with citrus dressing'),
        ],
      ),
    ];
  }

  static List<(String, String, String)> brideNutritionTips() => const [
        (
          'Stay hydrated',
          'Aim for 8–10 glasses of water daily for glowing skin.',
          'water',
        ),
        (
          'Folic acid foods',
          'Include leafy greens, beans, citrus and fortified cereals.',
          'eco',
        ),
        (
          'Iron boosters',
          'Pair lean meats, lentils and spinach with vitamin C foods.',
          'heart',
        ),
        (
          'Limit junk',
          'Reduce fried food and sugary drinks before your wedding.',
          'nofood',
        ),
      ];
}
