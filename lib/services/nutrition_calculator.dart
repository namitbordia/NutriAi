import 'dart:math';

/// Daily targets worked out from the user's details.
class Targets {
  final int calories;
  final int protein; // grams
  final int carbs; // grams
  final int fat; // grams
  final int water; // glasses (250 ml each)

  const Targets({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.water,
  });
}

/// All the formulas in one place.
class NutritionCalculator {
  /// Body Mass Index = weight (kg) / height (m)^2
  static double bmi(double weightKg, double heightCm) {
    final m = heightCm / 100;
    return weightKg / (m * m);
  }

  static String bmiCategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  /// Basal Metabolic Rate using the Mifflin-St Jeor equation:
  /// calories the body burns at complete rest.
  static double bmr({
    required String gender,
    required double weightKg,
    required double heightCm,
    required int age,
  }) {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    if (gender == 'Male') return base + 5;
    if (gender == 'Female') return base - 161;
    return base - 78; // average of the two for "Other"
  }

  static double activityFactor(String activity) {
    switch (activity) {
      case 'sedentary':
        return 1.2;
      case 'light':
        return 1.375;
      case 'moderate':
        return 1.55;
      default:
        return 1.725;
    }
  }

  /// Works out calories, macros and water for the user.
  static Targets calculate({
    required String gender,
    required int age,
    required double heightCm,
    required double weightKg,
    required String activity,
    required String goal,
  }) {
    // TDEE = calories burned per day including activity
    final tdee = bmr(
            gender: gender, weightKg: weightKg, heightCm: heightCm, age: age) *
        activityFactor(activity);

    // Adjust for the goal (about 0.5 kg/week loss or 0.25-0.4 kg/week gain)
    double calories = tdee;
    double proteinPerKg = 1.2;
    if (goal == 'lose') {
      calories = tdee - 500;
      proteinPerKg = 1.6;
    } else if (goal == 'gain') {
      calories = tdee + 400;
      proteinPerKg = 1.8;
    }
    calories = max(calories, 1200.0); // never go below a safe minimum

    final protein = (weightKg * proteinPerKg).round();
    final fat = (calories * 0.25 / 9).round(); // 25% of calories from fat
    final carbCalories = calories - protein * 4 - fat * 9;
    final carbs = max((carbCalories / 4).round(), 50);

    // ~33 ml of water per kg body weight, in 250 ml glasses
    final int glasses = (weightKg * 0.033 * 4).ceil().clamp(6, 16).toInt();

    return Targets(
      calories: calories.round(),
      protein: protein,
      carbs: carbs,
      fat: fat,
      water: glasses,
    );
  }

  /// Rough number of weeks to reach the target weight at a safe pace.
  static int? weeksToGoal(String goal, double current, double target) {
    if (goal == 'maintain') return null;
    final diff = (current - target).abs();
    final perWeek = goal == 'lose' ? 0.5 : 0.25;
    return (diff / perWeek).ceil();
  }
}
