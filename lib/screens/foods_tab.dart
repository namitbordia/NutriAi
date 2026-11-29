import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/food.dart';
import '../models/user_profile.dart';
import '../services/db_service.dart';
import '../services/health_score.dart';
import '../widgets/diet_dot.dart';
import '../widgets/food_picker.dart';
import '../widgets/grade_chip.dart';

/// "Compare" tab with two sections: Compare two foods / Better options.
class FoodsTab extends StatelessWidget {
  final UserProfile profile;
  const FoodsTab({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(tabs: [
            Tab(text: 'Compare 2 foods'),
            Tab(text: 'Better options'),
          ]),
          Expanded(
            child: TabBarView(
              children: [
                CompareView(profile: profile),
                BetterOptionsView(profile: profile),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================ COMPARE VIEW

class CompareView extends StatefulWidget {
  final UserProfile profile;
  const CompareView({super.key, required this.profile});

  @override
  State<CompareView> createState() => _CompareViewState();
}

class _CompareViewState extends State<CompareView> {
  Food? _a;
  Food? _b;

  Future<void> _choose(bool first) async {
    final f = await pickFood(context, widget.profile);
    if (f == null) return;
    setState(() {
      if (first) {
        _a = f;
      } else {
        _b = f;
      }
    });
  }

  Widget _selector(String label, Food? food, bool first) {
    return Expanded(
      child: InkWell(
        onTap: () => _choose(first),
        child: Container(
          height: 90,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.green),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: food == null
                ? Text('Choose $label',
                    style: const TextStyle(color: AppColors.green))
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      DietDot(food.dietType),
                      const SizedBox(height: 4),
                      Text(food.name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(food.serving,
                          style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  /// One table row. [higherIsBetter] null means "no better side" (e.g. carbs).
  Widget _row(String label, double a, double b, {bool? higherIsBetter, int digits = 0}) {
    bool aBetter = false, bBetter = false;
    if (higherIsBetter != null && (a - b).abs() > 0.001) {
      aBetter = higherIsBetter ? a > b : a < b;
      bBetter = !aBetter;
    }
    Widget cell(double v, bool better) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: better ? AppColors.lightGreen : null,
            child: Center(
              child: Text(
                v.toStringAsFixed(digits),
                style: TextStyle(
                  fontWeight: better ? FontWeight.bold : FontWeight.normal,
                  color: better ? AppColors.green : null,
                ),
              ),
            ),
          ),
        );
    return Row(
      children: [
        cell(a, aBetter),
        SizedBox(
          width: 90,
          child: Center(
              child: Text(label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey))),
        ),
        cell(b, bBetter),
      ],
    );
  }

  String _goalHint(String goal) {
    switch (goal) {
      case 'lose':
        return 'For weight loss, fewer calories and a higher health score matter most.';
      case 'gain':
        return 'For weight gain, more protein and a higher health score matter most.';
      default:
        return 'To maintain weight, the overall health score matters most.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = _a, b = _b;
    final goal = widget.profile.goal;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _selector('food A', a, true),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text('VS', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            _selector('food B', b, false),
          ],
        ),
        const SizedBox(height: 16),
        if (a == null || b == null)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Pick two foods to see which one is better for your goal.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          )
        else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  _row('Calories', a.calories, b.calories, higherIsBetter: false),
                  _row('Protein (g)', a.protein, b.protein, higherIsBetter: true, digits: 1),
                  _row('Carbs (g)', a.carbs, b.carbs, digits: 1),
                  _row('Fat (g)', a.fat, b.fat, higherIsBetter: false, digits: 1),
                  _row('Fibre (g)', a.fibre, b.fibre, higherIsBetter: true, digits: 1),
                  _row('Sugar (g)', a.sugar, b.sugar, higherIsBetter: false, digits: 1),
                  _row('Health score', HealthScore.score(a), HealthScore.score(b),
                      higherIsBetter: true, digits: 1),
                ],
              ),
            ),
          ),
          _verdict(a, b, goal),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Values are per the serving size shown for each food. '
              'Green marks the better value in each row.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ],
    );
  }

  Widget _verdict(Food a, Food b, String goal) {
    final sa = HealthScore.goalScore(a, goal);
    final sb = HealthScore.goalScore(b, goal);
    if ((sa - sb).abs() < 0.3) {
      return Card(
        color: AppColors.lightGreen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
              'These are about equal for your goal (${Options.goals[goal]}). ${_goalHint(goal)}'),
        ),
      );
    }
    final winner = sa > sb ? a : b;
    return Card(
      color: AppColors.lightGreen,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.emoji_events, color: AppColors.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Better for you: ${winner.name}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(_goalHint(goal)),
          ],
        ),
      ),
    );
  }
}

// ====================================================== BETTER OPTIONS VIEW

class BetterOptionsView extends StatefulWidget {
  final UserProfile profile;
  const BetterOptionsView({super.key, required this.profile});

  @override
  State<BetterOptionsView> createState() => _BetterOptionsViewState();
}

class _BetterOptionsViewState extends State<BetterOptionsView> {
  Food? _selected;
  List<Food> _swaps = [];
  List<Food> _topFoods = [];

  @override
  void initState() {
    super.initState();
    _loadTop();
  }

  /// Top 10 foods for the user's goal (diet + allergy filtered).
  Future<void> _loadTop() async {
    final foods = await DbService.instance.foodsForProfile(widget.profile);
    final goal = widget.profile.goal;
    foods.sort((a, b) =>
        HealthScore.goalScore(b, goal).compareTo(HealthScore.goalScore(a, goal)));
    if (mounted) setState(() => _topFoods = foods.take(10).toList());
  }

  Future<void> _choose() async {
    final f = await pickFood(context, widget.profile);
    if (f == null) return;
    final pool = await DbService.instance
        .foodsForProfile(widget.profile, category: f.category);
    final swaps = HealthScore.betterOptions(f, pool, widget.profile.goal);
    if (mounted) {
      setState(() {
        _selected = f;
        _swaps = swaps;
      });
    }
  }

  String _diff(double delta, String unit) {
    final sign = delta > 0 ? '+' : '';
    return '$sign${delta.round()} $unit';
  }

  @override
  Widget build(BuildContext context) {
    final sel = _selected;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton.icon(
          onPressed: _choose,
          icon: const Icon(Icons.search),
          label: Text(sel == null
              ? 'Choose a food to find better options'
              : 'Change food (now: ${sel.name})'),
        ),
        const SizedBox(height: 12),
        if (sel != null) ...[
          Text('Better than ${sel.name} (${sel.calories.round()} kcal, '
              '${sel.protein.toStringAsFixed(0)} g protein)',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text('Same category (${sel.category}), matching your diet and goal',
              style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 8),
          if (_swaps.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Great choice! This is already one of the best '
                    'options in its category for your goal.'),
              ),
            )
          else
            for (final s in _swaps)
              Card(
                child: ListTile(
                  leading: DietDot(s.dietType),
                  title: Text(s.name),
                  subtitle: Text(
                      '${s.serving}\n'
                      '${_diff(s.calories - sel.calories, 'kcal')}   '
                      '${_diff(s.protein - sel.protein, 'g protein')}   '
                      '${_diff(s.fibre - sel.fibre, 'g fibre')}'),
                  isThreeLine: true,
                  trailing: GradeChip(s),
                ),
              ),
          const SizedBox(height: 16),
        ],
        Text('Top foods for your goal (${Options.goals[widget.profile.goal]})',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        for (var i = 0; i < _topFoods.length; i++)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.lightGreen,
                child: Text('${i + 1}',
                    style: const TextStyle(fontSize: 12, color: AppColors.green)),
              ),
              title: Text(_topFoods[i].name),
              subtitle: Text(
                  '${_topFoods[i].calories.round()} kcal - ${_topFoods[i].protein.toStringAsFixed(0)} g protein - ${_topFoods[i].serving}'),
              trailing: GradeChip(_topFoods[i]),
            ),
          ),
      ],
    );
  }
}
