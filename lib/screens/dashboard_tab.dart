import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/food.dart';
import '../models/meal_entry.dart';
import '../models/user_profile.dart';
import '../services/db_service.dart';
import '../services/health_score.dart';
import '../utils/helpers.dart';
import '../widgets/diet_dot.dart';
import '../widgets/log_food_dialog.dart';
import '../widgets/macro_bar.dart';
import 'add_food_screen.dart';

/// Home tab: today's calories, macros, water, meals and suggestions.
class DashboardTab extends StatefulWidget {
  final UserProfile profile;
  const DashboardTab({super.key, required this.profile});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  List<MealEntry> _entries = [];
  List<Food> _suggestions = [];
  int _water = 0;
  bool _loading = true;

  UserProfile get _p => widget.profile;
  String get _today => dateKey(DateTime.now());

  double get _eatenCal => _entries.fold(0.0, (s, e) => s + e.calories);
  double get _eatenProtein => _entries.fold(0.0, (s, e) => s + e.protein);
  double get _eatenCarbs => _entries.fold(0.0, (s, e) => s + e.carbs);
  double get _eatenFat => _entries.fold(0.0, (s, e) => s + e.fat);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = DbService.instance;
    final entries = await db.getMealEntries(_p.userId, _today);
    final water = await db.getWater(_p.userId, _today);
    final foods = await db.foodsForProfile(_p);

    final eatenCal = entries.fold(0.0, (s, e) => s + e.calories);
    final eatenProtein = entries.fold(0.0, (s, e) => s + e.protein);
    final suggestions = _pickSuggestions(
      foods,
      _p.calorieTarget - eatenCal,
      _p.proteinTarget - eatenProtein,
    );

    if (!mounted) return;
    setState(() {
      _entries = entries;
      _water = water;
      _suggestions = suggestions;
      _loading = false;
    });
  }

  /// "Suggested today": if protein is still low, suggest protein-dense foods
  /// that fit in the remaining calories; otherwise suggest the healthiest foods.
  List<Food> _pickSuggestions(List<Food> foods, double remCal, double remProtein) {
    final limit = remCal < 150 ? 150.0 : remCal;
    var pool = foods.where((f) => f.calories <= limit).toList();
    if (remProtein > 10) {
      pool = pool.where((f) => f.protein >= 5).toList();
      pool.sort((a, b) => (b.protein / (b.calories + 1))
          .compareTo(a.protein / (a.calories + 1)));
    } else {
      pool.sort((a, b) => HealthScore.goalScore(b, _p.goal)
          .compareTo(HealthScore.goalScore(a, _p.goal)));
    }
    return pool.take(4).toList();
  }

  Future<void> _addFood(String meal) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddFoodScreen(profile: _p, meal: meal)),
    );
    _load();
  }

  Future<void> _changeWater(int delta) async {
    final int value = (_water + delta).clamp(0, 30).toInt();
    await DbService.instance.setWater(_p.userId, _today, value);
    setState(() => _water = value);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final remaining = _p.calorieTarget - _eatenCal;
    final double progress = (_eatenCal / _p.calorieTarget).clamp(0.0, 1.0).toDouble();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Hi, ${_p.name.split(' ').first}!',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text(
              '${Options.diets[_p.diet]}  |  Goal: ${Options.goals[_p.goal]}',
              style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),

          // ---- Calories card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  SizedBox(
                    width: 110,
                    height: 110,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 110,
                          height: 110,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 10,
                            color: remaining < 0 ? Colors.orange : AppColors.green,
                            backgroundColor: AppColors.lightGreen,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${_eatenCal.round()}',
                                style: const TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.bold)),
                            const Text('kcal eaten',
                                style: TextStyle(fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Goal: ${_p.calorieTarget} kcal',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(
                          remaining >= 0
                              ? '${remaining.round()} kcal left'
                              : '${(-remaining).round()} kcal over',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: remaining >= 0 ? AppColors.green : Colors.orange,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${(_p.proteinTarget - _eatenProtein).clamp(0, 999).round()} g protein still needed',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ---- Macros
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  MacroBar(label: 'Protein', value: _eatenProtein, target: _p.proteinTarget.toDouble(), color: AppColors.protein),
                  MacroBar(label: 'Carbs', value: _eatenCarbs, target: _p.carbTarget.toDouble(), color: AppColors.carbs),
                  MacroBar(label: 'Fat', value: _eatenFat, target: _p.fatTarget.toDouble(), color: AppColors.fat),
                ],
              ),
            ),
          ),

          // ---- Water
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.water_drop, color: Colors.blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Water: $_water / ${_p.waterTarget} glasses',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  IconButton(
                      onPressed: _water > 0 ? () => _changeWater(-1) : null,
                      icon: const Icon(Icons.remove_circle_outline)),
                  IconButton(
                      onPressed: () => _changeWater(1),
                      icon: const Icon(Icons.add_circle, color: Colors.blue)),
                ],
              ),
            ),
          ),

          // ---- Suggestions
          if (_suggestions.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Suggested for you today',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    const Text('Based on your diet and what is left in your day',
                        style: TextStyle(color: Colors.grey, fontSize: 12)),
                    for (final f in _suggestions)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: DietDot(f.dietType),
                        title: Text(f.name),
                        subtitle: Text(
                            '${f.serving} - ${f.calories.round()} kcal - ${f.protein.toStringAsFixed(0)} g protein'),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () async {
                          final added = await showLogFoodDialog(context, _p, f);
                          if (added) _load();
                        },
                      ),
                  ],
                ),
              ),
            ),

          // ---- Meals diary
          const SizedBox(height: 8),
          for (final meal in Options.meals) _mealSection(meal),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _mealSection(String meal) {
    final items = _entries.where((e) => e.mealType == meal).toList();
    final kcal = items.fold(0.0, (s, e) => s + e.calories);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(meal,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                Text('${kcal.round()} kcal',
                    style: const TextStyle(color: Colors.grey)),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: AppColors.green),
                  onPressed: () => _addFood(meal),
                ),
              ],
            ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Nothing logged yet',
                    style: TextStyle(color: Colors.grey)),
              ),
            for (final e in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: DietDot(e.food.dietType),
                title: Text(e.food.name),
                subtitle: Text(
                    '${prettyNumber(e.quantity)} x ${e.food.serving} - ${e.calories.round()} kcal'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await DbService.instance.deleteMealLog(e.logId);
                    _load();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
