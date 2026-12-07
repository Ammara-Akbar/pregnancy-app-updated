enum BrideMealType {
  breakfast,
  midMorningSnack,
  lunch,
  eveningSnack,
  dinner,
  beforeBed,
}

extension BrideMealTypeX on BrideMealType {
  String get label => switch (this) {
        BrideMealType.breakfast => 'Breakfast',
        BrideMealType.midMorningSnack => 'Mid-Morning Snack',
        BrideMealType.lunch => 'Lunch',
        BrideMealType.eveningSnack => 'Evening Snack',
        BrideMealType.dinner => 'Dinner',
        BrideMealType.beforeBed => 'Before Bed',
      };
}

class BrideMeal {
  const BrideMeal({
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
  });

  final String id;
  final BrideMealType type;
  final String name;
  final String description;
  final String time;
  final int? calories;
  final int? protein;
  final String? imageAsset;
  final bool isCompleted;
  final bool isFavorite;

  BrideMeal copyWith({
    String? name,
    String? description,
    String? time,
    int? calories,
    int? protein,
    String? imageAsset,
    bool? isCompleted,
    bool? isFavorite,
  }) {
    return BrideMeal(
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
    );
  }
}

class BrideDayPlan {
  const BrideDayPlan({
    required this.dayIndex,
    required this.dayName,
    required this.dayLabel,
    required this.calories,
    required this.protein,
    required this.waterLiters,
    required this.fruitVegServings,
    required this.meals,
    this.tip,
  });

  final int dayIndex;
  final String dayName;
  final String dayLabel;
  final int calories;
  final int protein;
  final double waterLiters;
  final int fruitVegServings;
  final List<BrideMeal> meals;
  final String? tip;

  int get completedCount => meals.where((m) => m.isCompleted).length;

  BrideDayPlan copyWith({List<BrideMeal>? meals}) {
    return BrideDayPlan(
      dayIndex: dayIndex,
      dayName: dayName,
      dayLabel: dayLabel,
      calories: calories,
      protein: protein,
      waterLiters: waterLiters,
      fruitVegServings: fruitVegServings,
      meals: meals ?? this.meals,
      tip: tip,
    );
  }
}

class BrideWeeklyDietPlan {
  const BrideWeeklyDietPlan({
    required this.id,
    required this.title,
    required this.days,
  });

  final String id;
  final String title;
  final List<BrideDayPlan> days;

  BrideDayPlan dayAt(int index) {
    if (days.isEmpty) {
      return const BrideDayPlan(
        dayIndex: 0,
        dayName: 'Monday',
        dayLabel: 'Day 1',
        calories: 0,
        protein: 0,
        waterLiters: 0,
        fruitVegServings: 0,
        meals: [],
      );
    }
    return days[index.clamp(0, days.length - 1)];
  }

  BrideWeeklyDietPlan copyWithDay(BrideDayPlan updated) {
    final next = [...days];
    final i = next.indexWhere((d) => d.dayIndex == updated.dayIndex);
    if (i >= 0) next[i] = updated;
    return BrideWeeklyDietPlan(id: id, title: title, days: next);
  }
}

class BrideDietPreferences {
  const BrideDietPreferences({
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

  BrideDietPreferences copyWith({
    bool? vegetarian,
    bool? nonVegetarian,
    bool? halal,
    bool? dairyFree,
    bool? glutenFree,
    bool? nutFree,
    List<String>? allergies,
    List<String>? foodsToAvoid,
  }) {
    return BrideDietPreferences(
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

  factory BrideDietPreferences.fromMap(Map<String, dynamic> map) {
    List<String> list(dynamic v) {
      if (v is! List) return const [];
      return v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }

    return BrideDietPreferences(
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
}
