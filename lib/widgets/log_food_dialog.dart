import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/food.dart';
import '../models/user_profile.dart';
import '../services/db_service.dart';
import '../services/health_score.dart';
import '../utils/helpers.dart';
import 'diet_dot.dart';

String _guessMeal() {
  final h = DateTime.now().hour;
  if (h < 11) return 'Breakfast';
  if (h < 15) return 'Lunch';
  if (h < 18) return 'Snack';
  return 'Dinner';
}

/// Asks how many servings and which meal, then saves the food to the diary.
/// Afterwards it shows a "better option" tip if one exists.
/// Returns true when the food was added.
Future<bool> showLogFoodDialog(
  BuildContext context,
  UserProfile profile,
  Food food, {
  String? meal,
}) async {
  double qty = 1;
  String mealType = meal ?? _guessMeal();
  final messenger = ScaffoldMessenger.of(context);

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Row(
          children: [
            DietDot(food.dietType),
            const SizedBox(width: 8),
            Expanded(child: Text(food.name)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1 serving = ${food.serving}',
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed:
                      qty > 0.5 ? () => setState(() => qty -= 0.5) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('${prettyNumber(qty)} serving(s)',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                IconButton(
                  onPressed: qty < 10 ? () => setState(() => qty += 0.5) : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            DropdownButtonFormField<String>(
              initialValue: mealType,
              decoration: const InputDecoration(
                  labelText: 'Meal', border: OutlineInputBorder()),
              items: Options.meals
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) => setState(() => mealType = v ?? mealType),
            ),
            const SizedBox(height: 12),
            Text(
              '${(food.calories * qty).round()} kcal  |  '
              'P ${(food.protein * qty).toStringAsFixed(1)} g  |  '
              'C ${(food.carbs * qty).toStringAsFixed(1)} g  |  '
              'F ${(food.fat * qty).toStringAsFixed(1)} g',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add')),
        ],
      ),
    ),
  );

  if (ok != true) return false;

  await DbService.instance.addMealLog(
      profile.userId, food.id!, qty, mealType, dateKey(DateTime.now()));

  // Smart swap tip
  final pool = await DbService.instance
      .foodsForProfile(profile, category: food.category);
  final better = HealthScore.betterOptions(food, pool, profile.goal, limit: 1);
  messenger.showSnackBar(SnackBar(
    duration: const Duration(seconds: 4),
    content: Text(better.isEmpty
        ? 'Added ${food.name}'
        : 'Added ${food.name}. Better option: ${better.first.name}'),
  ));
  return true;
}
