import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/user_profile.dart';
import '../services/db_service.dart';
import '../services/nutrition_calculator.dart';
import '../utils/helpers.dart';
import '../utils/validators.dart';
import '../widgets/weekly_bars.dart';

/// Weekly charts, streak badges and weight tracking.
class ProgressTab extends StatefulWidget {
  final UserProfile profile;
  final Future<void> Function() onProfileChanged;
  const ProgressTab(
      {super.key, required this.profile, required this.onProfileChanged});

  @override
  State<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<ProgressTab> {
  bool _loading = true;
  List<double> _calories = [];
  List<String> _labels = [];
  double _avgProtein = 0;
  int _streak = 0;
  List<Map<String, dynamic>> _weights = [];

  UserProfile get _p => widget.profile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = DbService.instance;
    final now = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];

    final totals = await db.getDailyTotals(_p.userId, dateKey(days.first));
    final dates = await db.getLoggedDates(_p.userId);
    final weights = await db.getWeights(_p.userId);

    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final calories = <double>[];
    final labels = <String>[];
    double proteinSum = 0;
    int loggedDays = 0;
    for (final d in days) {
      final t = totals[dateKey(d)];
      calories.add(t == null ? 0 : t[0]);
      labels.add(letters[d.weekday - 1]);
      if (t != null) {
        proteinSum += t[1];
        loggedDays++;
      }
    }

    if (!mounted) return;
    setState(() {
      _calories = calories;
      _labels = labels;
      _avgProtein = loggedDays == 0 ? 0 : proteinSum / loggedDays;
      _streak = currentStreak(dates);
      _weights = weights;
      _loading = false;
    });
  }

  Future<void> _logWeight() async {
    final controller = TextEditingController(text: prettyNumber(_p.weightKg));
    final formKey = GlobalKey<FormState>();

    final value = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log today\'s weight'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Weight (kg)'),
            validator: (v) =>
                Validators.number(v, label: 'Weight', min: 25, max: 300),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, double.parse(controller.text.trim()));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value == null) return;

    // Save the weight, then recalculate targets for the new weight
    final t = NutritionCalculator.calculate(
      gender: _p.gender,
      age: _p.age,
      heightCm: _p.heightCm,
      weightKg: value,
      activity: _p.activity,
      goal: _p.goal,
    );
    final db = DbService.instance;
    await db.addWeight(_p.userId, value, dateKey(DateTime.now()));
    await db.saveProfile(_p.withWeightAndTargets(
        value, t.calories, t.protein, t.carbs, t.fat, t.water));
    await widget.onProfileChanged();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final avgCalories =
        _calories.where((c) => c > 0).fold(0.0, (s, c) => s + c) /
            (_calories.where((c) => c > 0).length.clamp(1, 7));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ---- Streak and badges
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.local_fire_department,
                        color: Colors.deepOrange, size: 32),
                    const SizedBox(width: 8),
                    Text('$_streak day streak',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('Log at least one meal every day to keep it going',
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    _badge('3 days', 3),
                    _badge('7 days', 7),
                    _badge('30 days', 30),
                  ],
                ),
              ],
            ),
          ),
        ),

        // ---- Weekly calories
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Calories - last 7 days',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text('Grey line = your goal (${_p.calorieTarget} kcal). '
                    'Orange bars went over it.',
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 16),
                WeeklyBars(
                  values: _calories,
                  labels: _labels,
                  target: _p.calorieTarget.toDouble(),
                ),
                const SizedBox(height: 12),
                Text('Average: ${avgCalories.round()} kcal/day (days logged)'),
                Text(
                    'Average protein: ${_avgProtein.round()} g/day (goal ${_p.proteinTarget} g)'),
              ],
            ),
          ),
        ),

        // ---- Weight
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Weight',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    FilledButton.tonal(
                        onPressed: _logWeight, child: const Text('Log weight')),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Now ${prettyNumber(_p.weightKg)} kg'
                    '${_p.goal == 'maintain' ? '' : '  ->  Target ${prettyNumber(_p.targetWeightKg)} kg'}'),
                if (_p.goal != 'maintain' && _weights.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _goalProgress(),
                ],
                const SizedBox(height: 12),
                for (final w in _weights.reversed.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(w['date'] as String,
                            style: const TextStyle(color: Colors.grey)),
                        Text('${prettyNumber((w['weight'] as num).toDouble())} kg'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _goalProgress() {
    final start = (_weights.first['weight'] as num).toDouble();
    final span = (start - _p.targetWeightKg).abs();
    final done = (start - _p.weightKg).abs();
    final moving = _p.goal == 'lose' ? _p.weightKg <= start : _p.weightKg >= start;
    final double progress = span == 0 ? 1.0 : (moving ? done / span : 0.0).clamp(0.0, 1.0).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
              value: progress, minHeight: 10, color: AppColors.green),
        ),
        const SizedBox(height: 4),
        Text('${(progress * 100).round()}% of the way to your goal',
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _badge(String label, int days) {
    final earned = _streak >= days;
    return Chip(
      avatar: Icon(Icons.military_tech,
          color: earned ? Colors.amber.shade800 : Colors.grey),
      label: Text(label),
      backgroundColor: earned ? Colors.amber.shade100 : Colors.grey.shade200,
    );
  }
}
