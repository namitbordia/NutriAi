import 'food.dart';

/// A food that the user logged for a meal (food + how many servings).
class MealEntry {
  final int logId;
  final double quantity;
  final String mealType;
  final Food food;

  const MealEntry({
    required this.logId,
    required this.quantity,
    required this.mealType,
    required this.food,
  });

  double get calories => food.calories * quantity;
  double get protein => food.protein * quantity;
  double get carbs => food.carbs * quantity;
  double get fat => food.fat * quantity;
}
