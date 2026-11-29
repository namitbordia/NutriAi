import 'package:flutter/material.dart';

import '../models/food.dart';
import '../models/user_profile.dart';
import '../services/db_service.dart';
import 'diet_dot.dart';

/// Bottom sheet that lets the user search and choose one food.
/// Only foods matching the user's diet and allergies are shown.
Future<Food?> pickFood(BuildContext context, UserProfile profile) {
  return showModalBottomSheet<Food>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _FoodPickerSheet(profile: profile),
  );
}

class _FoodPickerSheet extends StatefulWidget {
  final UserProfile profile;
  const _FoodPickerSheet({required this.profile});

  @override
  State<_FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends State<_FoodPickerSheet> {
  List<Food> _foods = [];

  @override
  void initState() {
    super.initState();
    _load('');
  }

  Future<void> _load(String query) async {
    final foods =
        await DbService.instance.foodsForProfile(widget.profile, query: query);
    if (mounted) setState(() => _foods = foods);
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.8;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                autofocus: false,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search food...',
                  border: OutlineInputBorder(),
                ),
                onChanged: _load,
              ),
            ),
            Expanded(
              child: _foods.isEmpty
                  ? const Center(child: Text('No foods found'))
                  : ListView.builder(
                      itemCount: _foods.length,
                      itemBuilder: (_, i) {
                        final f = _foods[i];
                        return ListTile(
                          leading: DietDot(f.dietType),
                          title: Text(f.name),
                          subtitle: Text('${f.serving} - ${f.calories.round()} kcal'),
                          onTap: () => Navigator.pop(context, f),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
