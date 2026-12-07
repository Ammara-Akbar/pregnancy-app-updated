import 'meal_model.dart';

class DayPlan {
  const DayPlan({
    required this.dayIndex,
    required this.dayName,
    required this.dayLabel,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.waterLiters,
    required this.meals,
    this.tip,
  });

  /// 0 = Monday … 6 = Sunday
  final int dayIndex;
  final String dayName;
  final String dayLabel;
  final int calories;
  final int protein;
  final int carbs;
  final double waterLiters;
  final List<Meal> meals;
  final String? tip;

  int get completedCount => meals.where((m) => m.isCompleted).length;

  int get trackableMealCount =>
      meals.where((m) => m.type != MealType.beforeBed).length;

  DayPlan copyWith({
    List<Meal>? meals,
    int? calories,
    int? protein,
    int? carbs,
    double? waterLiters,
  }) {
    return DayPlan(
      dayIndex: dayIndex,
      dayName: dayName,
      dayLabel: dayLabel,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      waterLiters: waterLiters ?? this.waterLiters,
      meals: meals ?? this.meals,
      tip: tip,
    );
  }

  Map<String, dynamic> toMap() => {
        'dayIndex': dayIndex,
        'dayName': dayName,
        'dayLabel': dayLabel,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'waterLiters': waterLiters,
        'tip': tip,
        'meals': meals.map((m) => m.toMap()).toList(),
      };
}

class WeeklyDietPlan {
  const WeeklyDietPlan({
    required this.id,
    required this.title,
    required this.days,
  });

  final String id;
  final String title;
  final List<DayPlan> days;

  DayPlan dayAt(int index) {
    if (days.isEmpty) {
      return const DayPlan(
        dayIndex: 0,
        dayName: 'Monday',
        dayLabel: 'Day 1',
        calories: 0,
        protein: 0,
        carbs: 0,
        waterLiters: 0,
        meals: [],
      );
    }
    final i = index.clamp(0, days.length - 1);
    return days[i];
  }

  WeeklyDietPlan copyWithDay(DayPlan updated) {
    final next = [...days];
    final i = next.indexWhere((d) => d.dayIndex == updated.dayIndex);
    if (i >= 0) {
      next[i] = updated;
    }
    return WeeklyDietPlan(id: id, title: title, days: next);
  }
}

class DietPreferences {
  const DietPreferences({
    this.vegetarian = false,
    this.nonVegetarian = true,
    this.halal = false,
    this.breastfeeding = true,
    this.allergies = const [],
    this.foodsToAvoid = const [],
    this.notes = '',
  });

  final bool vegetarian;
  final bool nonVegetarian;
  final bool halal;
  final bool breastfeeding;
  final List<String> allergies;
  final List<String> foodsToAvoid;
  final String notes;

  DietPreferences copyWith({
    bool? vegetarian,
    bool? nonVegetarian,
    bool? halal,
    bool? breastfeeding,
    List<String>? allergies,
    List<String>? foodsToAvoid,
    String? notes,
  }) {
    return DietPreferences(
      vegetarian: vegetarian ?? this.vegetarian,
      nonVegetarian: nonVegetarian ?? this.nonVegetarian,
      halal: halal ?? this.halal,
      breastfeeding: breastfeeding ?? this.breastfeeding,
      allergies: allergies ?? this.allergies,
      foodsToAvoid: foodsToAvoid ?? this.foodsToAvoid,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() => {
        'vegetarian': vegetarian,
        'nonVegetarian': nonVegetarian,
        'halal': halal,
        'breastfeeding': breastfeeding,
        'allergies': allergies,
        'foodsToAvoid': foodsToAvoid,
        'notes': notes,
      };

  factory DietPreferences.fromMap(Map<String, dynamic> map) {
    List<String> list(dynamic v) {
      if (v is! List) return const [];
      return v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }

    return DietPreferences(
      vegetarian: map['vegetarian'] == true,
      nonVegetarian: map['nonVegetarian'] != false,
      halal: map['halal'] == true,
      breastfeeding: map['breastfeeding'] != false,
      allergies: list(map['allergies']),
      foodsToAvoid: list(map['foodsToAvoid']),
      notes: (map['notes'] ?? '').toString(),
    );
  }
}
