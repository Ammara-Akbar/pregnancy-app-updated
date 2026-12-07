enum MealType {
  breakfast,
  morningSnack,
  lunch,
  eveningSnack,
  dinner,
  beforeBed,
}

extension MealTypeX on MealType {
  String get label => switch (this) {
        MealType.breakfast => 'Breakfast',
        MealType.morningSnack => 'Morning Snack',
        MealType.lunch => 'Lunch',
        MealType.eveningSnack => 'Evening Snack',
        MealType.dinner => 'Dinner',
        MealType.beforeBed => 'Before Bed',
      };

  bool get isMainMeal =>
      this == MealType.breakfast ||
      this == MealType.lunch ||
      this == MealType.dinner;
}

class Meal {
  const Meal({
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
  });

  final String id;
  final MealType type;
  final String name;
  final String description;
  final String time;
  final int? calories;
  final int? protein;
  final int? carbs;
  final String? imageAsset;
  final bool isCompleted;
  final bool isFavorite;

  Meal copyWith({
    String? name,
    String? description,
    String? time,
    int? calories,
    int? protein,
    int? carbs,
    String? imageAsset,
    bool? isCompleted,
    bool? isFavorite,
  }) {
    return Meal(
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

  factory Meal.fromMap(Map<String, dynamic> map) {
    final typeName = (map['type'] ?? 'breakfast').toString();
    final type = MealType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => MealType.breakfast,
    );
    return Meal(
      id: (map['id'] ?? '').toString(),
      type: type,
      name: (map['name'] ?? 'Meal').toString(),
      description: (map['description'] ?? '').toString(),
      time: (map['time'] ?? '').toString(),
      calories: (map['calories'] as num?)?.toInt(),
      protein: (map['protein'] as num?)?.toInt(),
      carbs: (map['carbs'] as num?)?.toInt(),
      imageAsset: map['imageAsset']?.toString(),
      isCompleted: map['isCompleted'] == true,
      isFavorite: map['isFavorite'] == true,
    );
  }
}
