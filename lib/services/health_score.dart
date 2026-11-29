import 'dart:math';
import '../models/food.dart';

/// A simple 0-10 health score and the "better option" logic.
class HealthScore {
  /// Score is based on nutrients per 100 kcal, so small and large
  /// servings are compared fairly.
  ///   + protein and fibre add points
  ///   - sugar and too much fat remove points
  static double score(Food f) {
    final c = f.calories < 1 ? 1.0 : f.calories;
    final protein = f.protein / c * 100;
    final fibre = f.fibre / c * 100;
    final sugar = f.sugar / c * 100;
    final fat = f.fat / c * 100;

    double s = 5;
    s += min(protein, 15.0) * 0.25;
    s += min(fibre, 6.0) * 0.4;
    s -= min(sugar, 15.0) * 0.2;
    s -= max(fat - 5, 0.0) * 0.15;
    if (f.calories > 400) s -= 1; // very heavy servings lose a point
    return s.clamp(0.0, 10.0).toDouble();
  }

  static String grade(double s) {
    if (s >= 8) return 'A';
    if (s >= 6.5) return 'B';
    if (s >= 5) return 'C';
    if (s >= 3.5) return 'D';
    return 'E';
  }

  /// Health score adjusted for the user's goal.
  static double goalScore(Food f, String goal) {
    final s = score(f);
    if (goal == 'lose') return s - f.calories / 200; // fewer calories is better
    if (goal == 'gain') return s + f.protein / 8; // more protein is better
    return s;
  }

  /// Foods in the same category that are better for the user's goal.
  /// [pool] must already be filtered for the user's diet and allergies.
  static List<Food> betterOptions(Food f, List<Food> pool, String goal,
      {int limit = 5}) {
    final base = goalScore(f, goal);
    final better = pool
        .where((o) =>
            o.id != f.id &&
            o.category == f.category &&
            goalScore(o, goal) > base + 0.5)
        .toList();
    better.sort((a, b) => goalScore(b, goal).compareTo(goalScore(a, goal)));
    return better.take(limit).toList();
  }
}
