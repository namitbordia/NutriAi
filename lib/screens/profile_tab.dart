import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/nutrition_calculator.dart';
import '../utils/helpers.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

/// Profile, BMI, daily targets, edit and logout.
class ProfileTab extends StatelessWidget {
  final UserProfile profile;
  final Future<void> Function() onProfileChanged;
  const ProfileTab(
      {super.key, required this.profile, required this.onProfileChanged});

  Future<void> _edit(BuildContext context) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            OnboardingScreen(userId: profile.userId, existing: profile),
      ),
    );
    if (changed == true) await onProfileChanged();
  }

  Future<void> _logout(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Log out')),
        ],
      ),
    );
    if (sure != true) return;
    await AuthService.logout();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final bmi = NutritionCalculator.bmi(p.weightKg, p.heightCm);
    final weeks = NutritionCalculator.weeksToGoal(p.goal, p.weightKg, p.targetWeightKg);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.lightGreen,
            child: Text(p.name.isEmpty ? '?' : p.name[0].toUpperCase(),
                style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppColors.green)),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(p.name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        Center(
          child: Text('${p.age} yrs  |  ${p.gender}  |  ${prettyNumber(p.heightCm)} cm',
              style: const TextStyle(color: Colors.grey)),
        ),
        const SizedBox(height: 16),

        // ---- BMI
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('BMI', style: TextStyle(color: Colors.grey)),
                    Text(bmi.toStringAsFixed(1),
                        style: const TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Spacer(),
                Chip(label: Text(NutritionCalculator.bmiCategory(bmi))),
              ],
            ),
          ),
        ),

        // ---- Goal
        Card(
          child: ListTile(
            leading: const Icon(Icons.flag, color: AppColors.green),
            title: Text(Options.goals[p.goal] ?? ''),
            subtitle: Text(weeks == null
                ? 'Keeping your weight at about ${prettyNumber(p.weightKg)} kg'
                : '${prettyNumber(p.weightKg)} kg -> ${prettyNumber(p.targetWeightKg)} kg\n'
                    'About $weeks weeks at a safe pace'),
            isThreeLine: weeks != null,
          ),
        ),

        // ---- Targets
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your daily targets',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                _line('Calories', '${p.calorieTarget} kcal'),
                _line('Protein', '${p.proteinTarget} g'),
                _line('Carbs', '${p.carbTarget} g'),
                _line('Fat', '${p.fatTarget} g'),
                _line('Water', '${p.waterTarget} glasses'),
              ],
            ),
          ),
        ),

        // ---- Food preferences
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Food preferences',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                _line('Diet', Options.diets[p.diet] ?? ''),
                _line('Activity', Options.activities[p.activity]?.split(' (').first ?? ''),
                _line('Allergies', p.allergyList.isEmpty ? 'None' : p.allergyList.join(', ')),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: () => _edit(context),
          icon: const Icon(Icons.edit),
          label: const Text('Edit profile'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _logout(context),
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
        ),
        const SizedBox(height: 16),
        const Text(
          'Disclaimer: targets are estimates calculated from the details you '
          'entered and food values are approximate. NutriAI is not a substitute '
          'for advice from a doctor or dietitian.',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ],
    );
  }

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.grey)),
            Flexible(
              child: Text(value,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
