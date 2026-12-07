import '../models/diet_plan_model.dart';
import '../models/meal_model.dart';

/// Example postpartum weekly plan values — not medical requirements.
abstract final class WeeklyDietPlanData {
  static const imgBreakfast = 'assets/images/nm_meal_breakfast.png';
  static const imgLunch = 'assets/images/nm_meal_lunch.png';
  static const imgDinner = 'assets/images/nm_meal_dinner.png';
  static const imgSnack = 'assets/images/nm_meal_snack.png';
  static const imgOats = 'assets/images/nm_meal_breakfast.png';
  static const imgSalad = 'assets/images/nm_meal_lunch.png';
  static const imgHydrate = 'assets/images/nm_meal_before_bed.png';

  static WeeklyDietPlan buildDefault() {
    return WeeklyDietPlan(
      id: 'nm_postpartum_week_v1',
      title: '7-Day Recovery Nutrition Plan',
      days: [
        _monday(),
        _tuesday(),
        _wednesday(),
        _thursday(),
        _friday(),
        _saturday(),
        _sunday(),
      ],
    );
  }

  /// Same ordered list used by Nutrition hub + View Full Plan.
  /// Breakfast → Lunch → Snack → Dinner → Before Bed.
  static List<Meal> displayMealsForDay(DayPlan day) {
    final list = <Meal>[];
    Meal? snack;
    for (final m in day.meals) {
      if (m.type == MealType.morningSnack ||
          m.type == MealType.eveningSnack) {
        snack ??= m;
        continue;
      }
      list.add(m);
    }
    final lunchIdx = list.indexWhere((m) => m.type == MealType.lunch);
    if (snack != null) {
      if (lunchIdx >= 0) {
        list.insert(lunchIdx + 1, snack);
      } else {
        list.add(snack);
      }
    }
    return list;
  }

  /// Alternate meals for "Replace Meal".
  static List<Meal> replacementsFor(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return [
          const Meal(
            id: 'alt_bf_1',
            type: MealType.breakfast,
            name: 'Egg & toast plate',
            description: '2 eggs, whole-grain toast, avocado slices',
            time: '8:00 AM',
            calories: 420,
            protein: 22,
            carbs: 32,
            imageAsset: imgBreakfast,
          ),
          const Meal(
            id: 'alt_bf_2',
            type: MealType.breakfast,
            name: 'Yogurt parfait',
            description: 'Greek yogurt, berries, honey and chia seeds',
            time: '8:00 AM',
            calories: 380,
            protein: 20,
            carbs: 40,
            imageAsset: imgOats,
          ),
        ];
      case MealType.morningSnack:
        return [
          const Meal(
            id: 'alt_ms_1',
            type: MealType.morningSnack,
            name: 'Dates & almonds',
            description: '3 dates with a small handful of almonds',
            time: '10:30 AM',
            calories: 180,
            protein: 5,
            imageAsset: imgSnack,
          ),
        ];
      case MealType.lunch:
        return [
          const Meal(
            id: 'alt_ln_1',
            type: MealType.lunch,
            name: 'Fish with rice & veggies',
            description: 'Baked fish, soft rice and steamed vegetables',
            time: '1:00 PM',
            calories: 520,
            protein: 35,
            carbs: 48,
            imageAsset: imgLunch,
          ),
          const Meal(
            id: 'alt_ln_2',
            type: MealType.lunch,
            name: 'Bean bowl',
            description: 'Chickpea salad, quinoa and cucumber',
            time: '1:00 PM',
            calories: 480,
            protein: 22,
            carbs: 55,
            imageAsset: imgSalad,
          ),
        ];
      case MealType.eveningSnack:
        return [
          const Meal(
            id: 'alt_es_1',
            type: MealType.eveningSnack,
            name: 'Banana smoothie',
            description: 'Banana, milk and a spoon of peanut butter',
            time: '4:30 PM',
            calories: 250,
            protein: 10,
            imageAsset: imgSnack,
          ),
        ];
      case MealType.dinner:
        return [
          const Meal(
            id: 'alt_dn_1',
            type: MealType.dinner,
            name: 'Vegetable khichdi',
            description: 'Soft rice-lentil khichdi with ghee and salad',
            time: '7:30 PM',
            calories: 480,
            protein: 18,
            carbs: 60,
            imageAsset: imgDinner,
          ),
        ];
      case MealType.beforeBed:
        return [
          const Meal(
            id: 'alt_bb_1',
            type: MealType.beforeBed,
            name: 'Herbal tea',
            description: 'Warm caffeine-free tea with a few nuts',
            time: '9:30 PM',
            imageAsset: imgHydrate,
          ),
        ];
    }
  }

  static DayPlan _day({
    required int index,
    required String name,
    required String label,
    required int calories,
    required int protein,
    required int carbs,
    required double water,
    required List<Meal> meals,
    String? tip,
  }) {
    return DayPlan(
      dayIndex: index,
      dayName: name,
      dayLabel: label,
      calories: calories,
      protein: protein,
      carbs: carbs,
      waterLiters: water,
      meals: meals,
      tip: tip,
    );
  }

  static DayPlan _monday() => _day(
        index: 0,
        name: 'Monday',
        label: 'Day 1',
        calories: 1800,
        protein: 80,
        carbs: 220,
        water: 2.5,
        tip:
            'Include protein, iron and calcium in your diet to heal faster and boost energy.',
        meals: const [
          Meal(
            id: 'mon_bf',
            type: MealType.breakfast,
            name: 'Oats with banana, nuts & milk',
            description: 'Oats with nuts, banana and a glass of milk',
            time: '8:00 AM',
            calories: 350,
            protein: 15,
            carbs: 45,
            imageAsset: imgOats,
          ),
          Meal(
            id: 'mon_ms',
            type: MealType.morningSnack,
            name: 'Apple with peanut butter',
            description: 'Sliced apple with a spoon of peanut butter',
            time: '10:30 AM',
            calories: 200,
            protein: 6,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'mon_ln',
            type: MealType.lunch,
            name: 'Grilled chicken bowl',
            description: 'Grilled chicken, quinoa, steamed veggies',
            time: '1:00 PM',
            calories: 550,
            protein: 35,
            carbs: 60,
            imageAsset: imgLunch,
          ),
          Meal(
            id: 'mon_es',
            type: MealType.eveningSnack,
            name: 'Greek yogurt with berries',
            description: 'Greek yogurt with berries and honey',
            time: '4:00 PM',
            calories: 200,
            protein: 10,
            carbs: 25,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'mon_dn',
            type: MealType.dinner,
            name: 'Lentil soup plate',
            description: 'Lentil soup, whole grain roti and salad',
            time: '7:30 PM',
            calories: 500,
            protein: 20,
            carbs: 70,
            imageAsset: imgDinner,
          ),
          Meal(
            id: 'mon_bb',
            type: MealType.beforeBed,
            name: 'Warm milk',
            description: 'Warm milk with turmeric',
            time: '9:30 PM',
            calories: 200,
            protein: 10,
            carbs: 20,
            imageAsset: imgHydrate,
          ),
        ],
      );

  static DayPlan _tuesday() => _day(
        index: 1,
        name: 'Tuesday',
        label: 'Day 2',
        calories: 1780,
        protein: 82,
        carbs: 210,
        water: 2.5,
        tip: 'Sip water often — keep a bottle near your feeding spot.',
        meals: const [
          Meal(
            id: 'tue_bf',
            type: MealType.breakfast,
            name: 'Eggs & avocado toast',
            description: 'Scrambled eggs, avocado on whole-grain toast',
            time: '8:00 AM',
            calories: 430,
            protein: 22,
            carbs: 30,
            imageAsset: imgBreakfast,
          ),
          Meal(
            id: 'tue_ms',
            type: MealType.morningSnack,
            name: 'Mixed nuts & dates',
            description: 'Handful of nuts with 2–3 soft dates',
            time: '10:30 AM',
            calories: 210,
            protein: 6,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'tue_ln',
            type: MealType.lunch,
            name: 'Fish & rice plate',
            description: 'Baked fish, soft rice and sautéed greens',
            time: '1:00 PM',
            calories: 540,
            protein: 36,
            carbs: 50,
            imageAsset: imgLunch,
          ),
          Meal(
            id: 'tue_es',
            type: MealType.eveningSnack,
            name: 'Banana & yogurt',
            description: 'Sliced banana with plain yogurt',
            time: '4:30 PM',
            calories: 190,
            protein: 10,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'tue_dn',
            type: MealType.dinner,
            name: 'Vegetable stew & roti',
            description: 'Mixed vegetable stew with whole-grain roti',
            time: '7:30 PM',
            calories: 460,
            protein: 16,
            carbs: 55,
            imageAsset: imgDinner,
          ),
          Meal(
            id: 'tue_bb',
            type: MealType.beforeBed,
            name: 'Warm milk',
            description: 'Warm milk with a pinch of turmeric if you like',
            time: '9:30 PM',
            calories: 120,
            protein: 8,
            imageAsset: imgHydrate,
          ),
        ],
      );

  static DayPlan _wednesday() => _day(
        index: 2,
        name: 'Wednesday',
        label: 'Day 3',
        calories: 1820,
        protein: 78,
        carbs: 230,
        water: 2.6,
        tip: 'Add a fruit or handful of seeds to snacks for steady energy.',
        meals: const [
          Meal(
            id: 'wed_bf',
            type: MealType.breakfast,
            name: 'Oat porridge bowl',
            description: 'Oats cooked in milk with seeds and honey',
            time: '8:00 AM',
            calories: 400,
            protein: 16,
            carbs: 52,
            imageAsset: imgOats,
          ),
          Meal(
            id: 'wed_ms',
            type: MealType.morningSnack,
            name: 'Fruit & cheese',
            description: 'Pear or apple with a small cheese cube',
            time: '10:30 AM',
            calories: 180,
            protein: 8,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'wed_ln',
            type: MealType.lunch,
            name: 'Chicken & bean salad',
            description: 'Grilled chicken, beans, cucumber and olive oil',
            time: '1:00 PM',
            calories: 530,
            protein: 35,
            carbs: 40,
            imageAsset: imgSalad,
          ),
          Meal(
            id: 'wed_es',
            type: MealType.eveningSnack,
            name: 'Smoothie cup',
            description: 'Milk, banana and spinach smoothie',
            time: '4:30 PM',
            calories: 220,
            protein: 12,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'wed_dn',
            type: MealType.dinner,
            name: 'Daal, rice & salad',
            description: 'Lentil daal with soft rice and fresh salad',
            time: '7:30 PM',
            calories: 500,
            protein: 20,
            carbs: 65,
            imageAsset: imgDinner,
          ),
          Meal(
            id: 'wed_bb',
            type: MealType.beforeBed,
            name: 'Warm milk',
            description: 'Light warm milk before sleep',
            time: '9:30 PM',
            calories: 120,
            protein: 8,
            imageAsset: imgHydrate,
          ),
        ],
      );

  static DayPlan _thursday() => _day(
        index: 3,
        name: 'Thursday',
        label: 'Day 4',
        calories: 1790,
        protein: 84,
        carbs: 215,
        water: 2.5,
        tip: 'Iron-rich foods pair well with vitamin C fruits.',
        meals: const [
          Meal(
            id: 'thu_bf',
            type: MealType.breakfast,
            name: 'Paneer omelette',
            description: 'Egg omelette with soft paneer and veggies',
            time: '8:00 AM',
            calories: 440,
            protein: 26,
            carbs: 18,
            imageAsset: imgBreakfast,
          ),
          Meal(
            id: 'thu_ms',
            type: MealType.morningSnack,
            name: 'Roasted chickpeas',
            description: 'Lightly salted roasted chickpeas',
            time: '10:30 AM',
            calories: 170,
            protein: 8,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'thu_ln',
            type: MealType.lunch,
            name: 'Chicken soup meal',
            description: 'Chicken soup with whole-grain toast',
            time: '1:00 PM',
            calories: 510,
            protein: 34,
            carbs: 42,
            imageAsset: imgLunch,
          ),
          Meal(
            id: 'thu_es',
            type: MealType.eveningSnack,
            name: 'Yogurt & seeds',
            description: 'Yogurt topped with pumpkin seeds',
            time: '4:30 PM',
            calories: 200,
            protein: 13,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'thu_dn',
            type: MealType.dinner,
            name: 'Veggie pasta bowl',
            description: 'Whole-grain pasta with tomato and vegetables',
            time: '7:30 PM',
            calories: 490,
            protein: 18,
            carbs: 62,
            imageAsset: imgDinner,
          ),
          Meal(
            id: 'thu_bb',
            type: MealType.beforeBed,
            name: 'Warm milk',
            description: 'Small glass of warm milk',
            time: '9:30 PM',
            calories: 120,
            protein: 8,
            imageAsset: imgHydrate,
          ),
        ],
      );

  static DayPlan _friday() => _day(
        index: 4,
        name: 'Friday',
        label: 'Day 5',
        calories: 1810,
        protein: 80,
        carbs: 225,
        water: 2.7,
        tip: 'Keep easy snacks ready for night feeds.',
        meals: const [
          Meal(
            id: 'fri_bf',
            type: MealType.breakfast,
            name: 'Paratha & yogurt',
            description: 'Soft vegetable paratha with yogurt',
            time: '8:00 AM',
            calories: 450,
            protein: 16,
            carbs: 50,
            imageAsset: imgBreakfast,
          ),
          Meal(
            id: 'fri_ms',
            type: MealType.morningSnack,
            name: 'Orange & walnuts',
            description: 'Fresh orange with a few walnuts',
            time: '10:30 AM',
            calories: 190,
            protein: 4,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'fri_ln',
            type: MealType.lunch,
            name: 'Bean & rice plate',
            description: 'Beans, brown rice and sautéed spinach',
            time: '1:00 PM',
            calories: 540,
            protein: 24,
            carbs: 68,
            imageAsset: imgLunch,
          ),
          Meal(
            id: 'fri_es',
            type: MealType.eveningSnack,
            name: 'Trail mix cup',
            description: 'Nuts, seeds and a few dried berries',
            time: '4:30 PM',
            calories: 210,
            protein: 7,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'fri_dn',
            type: MealType.dinner,
            name: 'Grilled fish plate',
            description: 'Grilled fish with veggies and soft roti',
            time: '7:30 PM',
            calories: 500,
            protein: 34,
            carbs: 40,
            imageAsset: imgDinner,
          ),
          Meal(
            id: 'fri_bb',
            type: MealType.beforeBed,
            name: 'Warm milk',
            description: 'Warm milk to wind down',
            time: '9:30 PM',
            calories: 120,
            protein: 8,
            imageAsset: imgHydrate,
          ),
        ],
      );

  static DayPlan _saturday() => _day(
        index: 5,
        name: 'Saturday',
        label: 'Day 6',
        calories: 1840,
        protein: 79,
        carbs: 235,
        water: 2.5,
        tip: 'Soups and stews are gentle when appetite is low.',
        meals: const [
          Meal(
            id: 'sat_bf',
            type: MealType.breakfast,
            name: 'Chia pudding',
            description: 'Chia seeds soaked in milk with fruit',
            time: '8:30 AM',
            calories: 390,
            protein: 14,
            carbs: 42,
            imageAsset: imgOats,
          ),
          Meal(
            id: 'sat_ms',
            type: MealType.morningSnack,
            name: 'Boiled egg & fruit',
            description: 'One boiled egg with seasonal fruit',
            time: '10:30 AM',
            calories: 200,
            protein: 12,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'sat_ln',
            type: MealType.lunch,
            name: 'Chicken biryani bowl',
            description: 'Light chicken biryani with raita and salad',
            time: '1:00 PM',
            calories: 580,
            protein: 32,
            carbs: 60,
            imageAsset: imgLunch,
          ),
          Meal(
            id: 'sat_es',
            type: MealType.eveningSnack,
            name: 'Lassi glass',
            description: 'Sweet or salted yogurt lassi',
            time: '4:30 PM',
            calories: 180,
            protein: 9,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'sat_dn',
            type: MealType.dinner,
            name: 'Vegetable soup & toast',
            description: 'Hearty vegetable soup with toast',
            time: '7:30 PM',
            calories: 420,
            protein: 14,
            carbs: 48,
            imageAsset: imgDinner,
          ),
          Meal(
            id: 'sat_bb',
            type: MealType.beforeBed,
            name: 'Warm milk',
            description: 'Warm milk before bed',
            time: '9:30 PM',
            calories: 120,
            protein: 8,
            imageAsset: imgHydrate,
          ),
        ],
      );

  static DayPlan _sunday() => _day(
        index: 6,
        name: 'Sunday',
        label: 'Day 7',
        calories: 1760,
        protein: 76,
        carbs: 210,
        water: 2.5,
        tip: 'Rest is recovery — keep meals simple on busy days.',
        meals: const [
          Meal(
            id: 'sun_bf',
            type: MealType.breakfast,
            name: 'Poha with peanuts',
            description: 'Soft poha with peanuts and lemon',
            time: '9:00 AM',
            calories: 400,
            protein: 12,
            carbs: 55,
            imageAsset: imgBreakfast,
          ),
          Meal(
            id: 'sun_ms',
            type: MealType.morningSnack,
            name: 'Peanut butter toast',
            description: 'Whole-grain toast with peanut butter',
            time: '11:00 AM',
            calories: 220,
            protein: 8,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'sun_ln',
            type: MealType.lunch,
            name: 'Lentil & veg plate',
            description: 'Mixed lentils, veggies and soft roti',
            time: '1:30 PM',
            calories: 520,
            protein: 24,
            carbs: 58,
            imageAsset: imgLunch,
          ),
          Meal(
            id: 'sun_es',
            type: MealType.eveningSnack,
            name: 'Berry yogurt cup',
            description: 'Yogurt with berries and flaxseeds',
            time: '4:30 PM',
            calories: 190,
            protein: 12,
            imageAsset: imgSnack,
          ),
          Meal(
            id: 'sun_dn',
            type: MealType.dinner,
            name: 'Egg curry & rice',
            description: 'Mild egg curry with soft rice and salad',
            time: '7:30 PM',
            calories: 500,
            protein: 24,
            carbs: 52,
            imageAsset: imgDinner,
          ),
          Meal(
            id: 'sun_bb',
            type: MealType.beforeBed,
            name: 'Warm milk',
            description: 'Warm milk to close the day',
            time: '9:30 PM',
            calories: 120,
            protein: 8,
            imageAsset: imgHydrate,
          ),
        ],
      );
}
