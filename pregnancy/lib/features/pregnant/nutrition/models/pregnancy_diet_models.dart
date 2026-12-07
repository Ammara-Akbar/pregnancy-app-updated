enum PregnancyTrimester {
  first,
  second,
  third;

  String get label => switch (this) {
        PregnancyTrimester.first => 'First Trimester',
        PregnancyTrimester.second => 'Second Trimester',
        PregnancyTrimester.third => 'Third Trimester',
      };

  String get weekRange => switch (this) {
        PregnancyTrimester.first => '1–13 Weeks',
        PregnancyTrimester.second => '14–27 Weeks',
        PregnancyTrimester.third => '28–40+ Weeks',
      };

  String get focusTitle => switch (this) {
        PregnancyTrimester.first =>
          'Balanced meals, folate & gentle hydration',
        PregnancyTrimester.second =>
          'Protein, iron, calcium & steady energy',
        PregnancyTrimester.third =>
          'Nutrient-dense meals, fiber & comfort',
      };

  String get focusBody => switch (this) {
        PregnancyTrimester.first =>
          'Small frequent meals and folate-rich foods can help when nausea shows up. Sip fluids regularly.',
        PregnancyTrimester.second =>
          'Appetite often returns — focus on iron-rich meals, calcium, fruits, vegetables and whole grains.',
        PregnancyTrimester.third =>
          'Choose nutrient-dense plates and smaller meals when your stomach feels full. Keep protein, iron, calcium and fiber in mind.',
      };

  static PregnancyTrimester fromWeek(int weeks) {
    if (weeks <= 13) return PregnancyTrimester.first;
    if (weeks <= 27) return PregnancyTrimester.second;
    return PregnancyTrimester.third;
  }
}

enum PregnancyMealType {
  breakfast,
  morningSnack,
  lunch,
  eveningSnack,
  dinner,
  beforeBed,
}

extension PregnancyMealTypeX on PregnancyMealType {
  String get label => switch (this) {
        PregnancyMealType.breakfast => 'Breakfast',
        PregnancyMealType.morningSnack => 'Morning Snack',
        PregnancyMealType.lunch => 'Lunch',
        PregnancyMealType.eveningSnack => 'Evening Snack',
        PregnancyMealType.dinner => 'Dinner',
        PregnancyMealType.beforeBed => 'Before Bed',
      };
}

class PregnancyMeal {
  const PregnancyMeal({
    required this.id,
    required this.type,
    required this.name,
    required this.description,
    required this.time,
    this.calories,
    this.protein,
    this.carbs,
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
  final PregnancyMealType type;
  final String name;
  final String description;
  final String time;
  final int? calories;
  final int? protein;
  final int? carbs;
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

  PregnancyMeal copyWith({
    String? name,
    String? description,
    String? time,
    int? calories,
    int? protein,
    int? carbs,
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
    return PregnancyMeal(
      id: id,
      type: type,
      name: name ?? this.name,
      description: description ?? this.description,
      time: time ?? this.time,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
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

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'name': name,
        'description': description,
        'time': time,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'imageAsset': imageAsset,
        'isCompleted': isCompleted,
        'isFavorite': isFavorite,
      };
}

class PregnancyDayPlan {
  const PregnancyDayPlan({
    required this.dayIndex,
    required this.dayName,
    required this.dayLabel,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.waterLiters,
    required this.meals,
    this.focus,
    this.tip,
  });

  final int dayIndex;
  final String dayName;
  final String dayLabel;
  final int calories;
  final int protein;
  final int carbs;
  final double waterLiters;
  final List<PregnancyMeal> meals;
  final String? focus;
  final String? tip;

  int get completedCount => meals.where((m) => m.isCompleted).length;

  int get trackableMealCount =>
      meals.where((m) => m.type != PregnancyMealType.beforeBed).length;

  PregnancyDayPlan copyWith({List<PregnancyMeal>? meals}) {
    return PregnancyDayPlan(
      dayIndex: dayIndex,
      dayName: dayName,
      dayLabel: dayLabel,
      calories: calories,
      protein: protein,
      carbs: carbs,
      waterLiters: waterLiters,
      meals: meals ?? this.meals,
      focus: focus,
      tip: tip,
    );
  }
}

class PregnancyWeeklyDietPlan {
  const PregnancyWeeklyDietPlan({
    required this.id,
    required this.title,
    required this.trimester,
    required this.days,
  });

  final String id;
  final String title;
  final PregnancyTrimester trimester;
  final List<PregnancyDayPlan> days;

  PregnancyDayPlan dayAt(int index) {
    if (days.isEmpty) {
      return const PregnancyDayPlan(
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
    return days[index.clamp(0, days.length - 1)];
  }

  PregnancyWeeklyDietPlan copyWithDay(PregnancyDayPlan updated) {
    final next = [...days];
    final i = next.indexWhere((d) => d.dayIndex == updated.dayIndex);
    if (i >= 0) next[i] = updated;
    return PregnancyWeeklyDietPlan(
      id: id,
      title: title,
      trimester: trimester,
      days: next,
    );
  }
}

class PregnancyDietPreferences {
  const PregnancyDietPreferences({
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

  PregnancyDietPreferences copyWith({
    bool? vegetarian,
    bool? nonVegetarian,
    bool? halal,
    bool? dairyFree,
    bool? glutenFree,
    bool? nutFree,
    List<String>? allergies,
    List<String>? foodsToAvoid,
  }) {
    return PregnancyDietPreferences(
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

  factory PregnancyDietPreferences.fromMap(Map<String, dynamic> map) {
    List<String> list(dynamic v) {
      if (v is! List) return const [];
      return v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }

    return PregnancyDietPreferences(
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

  bool allows(PregnancyMeal meal) {
    if (vegetarian && (meal.containsMeat || meal.containsFish)) return false;
    if (!nonVegetarian && !vegetarian && (meal.containsMeat || meal.containsFish)) {
      return false;
    }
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
