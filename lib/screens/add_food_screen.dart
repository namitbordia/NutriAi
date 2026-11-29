import 'package:flutter/material.dart';

import '../models/food.dart';
import '../models/user_profile.dart';
import '../services/db_service.dart';
import '../widgets/diet_dot.dart';
import '../widgets/grade_chip.dart';
import '../widgets/log_food_dialog.dart';

/// Search the food database (already filtered by diet + allergies) and log a food.
class AddFoodScreen extends StatefulWidget {
  final UserProfile profile;
  final String meal;
  const AddFoodScreen({super.key, required this.profile, required this.meal});

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  List<Food> _foods = [];
  List<String> _categories = [];
  String _query = '';
  String? _category; // null = All

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _load();
  }

  Future<void> _loadCategories() async {
    final all = await DbService.instance.foodsForProfile(widget.profile);
    final cats = all.map((f) => f.category).toSet().toList()..sort();
    if (mounted) setState(() => _categories = cats);
  }

  Future<void> _load() async {
    final foods = await DbService.instance
        .foodsForProfile(widget.profile, query: _query, category: _category);
    if (mounted) setState(() => _foods = foods);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Add to ${widget.meal}')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search food (e.g. paneer, dal, egg)',
              ),
              onChanged: (v) {
                _query = v;
                _load();
              },
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _category == null,
                    onSelected: (_) {
                      setState(() => _category = null);
                      _load();
                    },
                  ),
                ),
                for (final c in _categories)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: _category == c,
                      onSelected: (_) {
                        setState(() => _category = c);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _foods.isEmpty
                ? const Center(child: Text('No foods found'))
                : ListView.separated(
                    itemCount: _foods.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final f = _foods[i];
                      return ListTile(
                        leading: DietDot(f.dietType),
                        title: Text(f.name),
                        subtitle: Text(
                          '${f.serving}\n'
                          'P ${f.protein.toStringAsFixed(1)} g  C ${f.carbs.toStringAsFixed(1)} g  F ${f.fat.toStringAsFixed(1)} g',
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${f.calories.round()} kcal',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            GradeChip(f),
                          ],
                        ),
                        onTap: () async {
                          final added = await showLogFoodDialog(
                              context, widget.profile, f,
                              meal: widget.meal);
                          if (added && mounted) Navigator.pop(context);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
