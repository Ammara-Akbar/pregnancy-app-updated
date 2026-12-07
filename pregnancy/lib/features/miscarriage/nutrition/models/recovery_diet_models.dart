enum RecoveryMealType {
  breakfast,
  morningSnack,
  lunch,
  eveningSnack,
  dinner,
  beforeBed,
}

extension RecoveryMealTypeX on RecoveryMealType {
  String get label => switch (this) {
        RecoveryMealType.breakfast => 'Breakfast',
        RecoveryMealType.morningSnack => 'Morning Snack',
        RecoveryMealType.lunch => 'Lunch',
        RecoveryMealType.eveningSnack => 'Evening Snack',
        RecoveryMealType.dinner => 'Dinner',
        RecoveryMealType.beforeBed => 'Before Bed',
      };
}

class RecoveryMeal {
  const RecoveryMeal({
    required this.id,
    required this.type,
    required this.name,
    required this.description,
    required this.time,
    this.calories,
    this.protein,
    this.imageAsset,
    this.isCompleted = false,
    this.isFavorite = false,
    this.isVegetarian = false,
    this.containsDairy = false,
    this.containsGluten = false,
    this.containsNuts = false,
    this.containsMeat = false,
    this.containsFish = false,
    this.containsEgg = false,
    this.tags = const [],
  });

  final String id;
  final RecoveryMealType type;
  final String name;
  final String description;
  final String time;
  final int? calories;
  final int? protein;
  final String? imageAsset;
  final bool isCompleted;
  final bool isFavorite;
  final bool isVegetarian;
  final bool containsDairy;
  final bool containsGluten;
  final bool containsNuts;
  final bool containsMeat;
  final bool containsFish;
  final bool containsEgg;
  final List<String> tags;

  RecoveryMeal copyWith({
    String? name,
    String? description,
    String? time,
    int? calories,
    int? protein,
    String? imageAsset,
    bool? isCompleted,
    bool? isFavorite,
    bool? isVegetarian,
    bool? containsDairy,
    bool? containsGluten,
    bool? containsNuts,
    bool? containsMeat,
    bool? containsFish,
    bool? containsEgg,
    List<String>? tags,
  }) {
    return RecoveryMeal(
      id: id,
      type: type,
      name: name ?? this.name,
      description: description ?? this.description,
      time: time ?? this.time,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      imageAsset: imageAsset ?? this.imageAsset,
      isCompleted: isCompleted ?? this.isCompleted,
      isFavorite: isFavorite ?? this.isFavorite,
      isVegetarian: isVegetarian ?? this.isVegetarian,
      containsDairy: containsDairy ?? this.containsDairy,
      containsGluten: containsGluten ?? this.containsGluten,
      containsNuts: containsNuts ?? this.containsNuts,
      containsMeat: containsMeat ?? this.containsMeat,
      containsFish: containsFish ?? this.containsFish,
      containsEgg: containsEgg ?? this.containsEgg,
      tags: tags ?? this.tags,
    );
  }
}

class RecoveryDayPlan {
  const RecoveryDayPlan({
    required this.dayIndex,
    required this.dayName,
    required this.dayLabel,
    required this.focusTitle,
    required this.focusBody,
    required this.protein,
    required this.waterLiters,
    required this.ironServings,
    required this.fruitVegServings,
    required this.meals,
  });

  final int dayIndex;
  final String dayName;
  final String dayLabel;
  final String focusTitle;
  final String focusBody;
  final int protein;
  final double waterLiters;
  final int ironServings;
  final int fruitVegServings;
  final List<RecoveryMeal> meals;

  int get completedCount => meals.where((m) => m.isCompleted).length;

  int get trackableMealCount =>
      meals.where((m) => m.type != RecoveryMealType.beforeBed).length;

  RecoveryDayPlan copyWith({List<RecoveryMeal>? meals}) {
    return RecoveryDayPlan(
      dayIndex: dayIndex,
      dayName: dayName,
      dayLabel: dayLabel,
      focusTitle: focusTitle,
      focusBody: focusBody,
      protein: protein,
      waterLiters: waterLiters,
      ironServings: ironServings,
      fruitVegServings: fruitVegServings,
      meals: meals ?? this.meals,
    );
  }
}

class RecoveryWeeklyDietPlan {
  const RecoveryWeeklyDietPlan({
    required this.id,
    required this.title,
    required this.days,
  });

  final String id;
  final String title;
  final List<RecoveryDayPlan> days;

  RecoveryDayPlan dayAt(int index) {
    if (days.isEmpty) {
      return const RecoveryDayPlan(
        dayIndex: 0,
        dayName: 'Monday',
        dayLabel: 'Day 1',
        focusTitle: 'Hydration',
        focusBody: '',
        protein: 0,
        waterLiters: 0,
        ironServings: 0,
        fruitVegServings: 0,
        meals: [],
      );
    }
    return days[index.clamp(0, days.length - 1)];
  }

  RecoveryWeeklyDietPlan copyWithDay(RecoveryDayPlan updated) {
    final next = [...days];
    final i = next.indexWhere((d) => d.dayIndex == updated.dayIndex);
    if (i >= 0) next[i] = updated;
    return RecoveryWeeklyDietPlan(id: id, title: title, days: next);
  }
}

class RecoveryDietPreferences {
  const RecoveryDietPreferences({
    this.vegetarian = false,
    this.nonVegetarian = true,
    this.halal = false,
    this.dairyFree = false,
    this.glutenFree = false,
    this.nutFree = false,
    this.allergies = const [],
    this.foodsToAvoid = const [],
  });

  final bool vegetarian;
  final bool nonVegetarian;
  final bool halal;
  final bool dairyFree;
  final bool glutenFree;
  final bool nutFree;
  final List<String> allergies;
  final List<String> foodsToAvoid;

  RecoveryDietPreferences copyWith({
    bool? vegetarian,
    bool? nonVegetarian,
    bool? halal,
    bool? dairyFree,
    bool? glutenFree,
    bool? nutFree,
    List<String>? allergies,
    List<String>? foodsToAvoid,
  }) {
    return RecoveryDietPreferences(
      vegetarian: vegetarian ?? this.vegetarian,
      nonVegetarian: nonVegetarian ?? this.nonVegetarian,
      halal: halal ?? this.halal,
      dairyFree: dairyFree ?? this.dairyFree,
      glutenFree: glutenFree ?? this.glutenFree,
      nutFree: nutFree ?? this.nutFree,
      allergies: allergies ?? this.allergies,
      foodsToAvoid: foodsToAvoid ?? this.foodsToAvoid,
    );
  }

  Map<String, dynamic> toMap() => {
        'vegetarian': vegetarian,
        'nonVegetarian': nonVegetarian,
        'halal': halal,
        'dairyFree': dairyFree,
        'glutenFree': glutenFree,
        'nutFree': nutFree,
        'allergies': allergies,
        'foodsToAvoid': foodsToAvoid,
      };

  factory RecoveryDietPreferences.fromMap(Map<String, dynamic> map) {
    List<String> list(dynamic v) {
      if (v is! List) return const [];
      return v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }

    return RecoveryDietPreferences(
      vegetarian: map['vegetarian'] == true,
      nonVegetarian: map['nonVegetarian'] != false,
      halal: map['halal'] == true,
      dairyFree: map['dairyFree'] == true,
      glutenFree: map['glutenFree'] == true,
      nutFree: map['nutFree'] == true,
      allergies: list(map['allergies']),
      foodsToAvoid: list(map['foodsToAvoid']),
    );
  }

  bool allows(RecoveryMeal meal) {
    if (vegetarian && (meal.containsMeat || meal.containsFish)) return false;
    if (dairyFree && meal.containsDairy) return false;
    if (glutenFree && meal.containsGluten) return false;
    if (nutFree && meal.containsNuts) return false;

    final blocked = [...allergies, ...foodsToAvoid]
        .map((e) => e.toLowerCase().trim())
        .where((e) => e.isNotEmpty);
    final hay = '${meal.name} ${meal.description} ${meal.tags.join(' ')}'
        .toLowerCase();
    for (final b in blocked) {
      if (hay.contains(b)) return false;
    }
    return true;
  }
}
