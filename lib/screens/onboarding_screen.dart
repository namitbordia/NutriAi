import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/user_profile.dart';
import '../services/db_service.dart';
import '../services/nutrition_calculator.dart';
import '../utils/helpers.dart';
import '../utils/validators.dart';
import 'home_screen.dart';

/// 4-step personal details form.
/// Used for first-time setup, and also for "Edit profile" when [existing] is given.
class OnboardingScreen extends StatefulWidget {
  final int userId;
  final UserProfile? existing;
  const OnboardingScreen({super.key, required this.userId, this.existing});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _lastPage = 3;

  final _pageController = PageController();
  final _formKeys = List.generate(4, (_) => GlobalKey<FormState>());
  int _page = 0;
  bool _saving = false;

  final _name = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _target = TextEditingController();

  String _gender = 'Male';
  String _goal = 'lose';
  String _activity = 'light';
  String _diet = 'veg';
  final Set<String> _allergies = {};

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    if (p != null) {
      // Edit mode: fill the form with the saved details
      _name.text = p.name;
      _age.text = p.age.toString();
      _height.text = prettyNumber(p.heightCm);
      _weight.text = prettyNumber(p.weightKg);
      _target.text = prettyNumber(p.targetWeightKg);
      _gender = p.gender;
      _goal = p.goal;
      _activity = p.activity;
      _diet = p.diet;
      _allergies.addAll(p.allergyList);
    } else {
      _prefillName();
    }
  }

  /// First-time setup: pre-fill the name entered at sign up.
  Future<void> _prefillName() async {
    final user = await DbService.instance.getUserById(widget.userId);
    if (user != null && mounted) {
      setState(() => _name.text = user['name'] as String);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _name.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _target.dispose();
    super.dispose();
  }

  void _next() {
    // Validate only the fields on the current page
    if (!_formKeys[_page].currentState!.validate()) return;
    if (_page == _lastPage) {
      _finish();
    } else {
      _goTo(_page + 1);
    }
  }

  void _goTo(int page) {
    setState(() => _page = page);
    _pageController.animateToPage(page,
        duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  Future<void> _finish() async {
    setState(() => _saving = true);

    final age = int.parse(_age.text.trim());
    final height = double.parse(_height.text.trim());
    final weight = double.parse(_weight.text.trim());
    final target =
        _goal == 'maintain' ? weight : double.parse(_target.text.trim());

    // The calculation engine: personal details -> daily targets
    final t = NutritionCalculator.calculate(
      gender: _gender,
      age: age,
      heightCm: height,
      weightKg: weight,
      activity: _activity,
      goal: _goal,
    );

    final profile = UserProfile(
      userId: widget.userId,
      name: _name.text.trim(),
      age: age,
      gender: _gender,
      heightCm: height,
      weightKg: weight,
      targetWeightKg: target,
      goal: _goal,
      activity: _activity,
      diet: _diet,
      allergies: _allergies.join(','),
      calorieTarget: t.calories,
      proteinTarget: t.protein,
      carbTarget: t.carbs,
      fatTarget: t.fat,
      waterTarget: t.water,
    );

    final db = DbService.instance;
    await db.saveProfile(profile);
    if (widget.existing == null || widget.existing!.weightKg != weight) {
      await db.addWeight(widget.userId, weight, dateKey(DateTime.now()));
    }

    if (!mounted) return;
    if (widget.existing != null) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => HomeScreen(userId: widget.userId)),
        (route) => false,
      );
    }
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit profile' : 'Tell us about you'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(value: (_page + 1) / 4, minHeight: 5),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _stepAbout(),
                  _stepBody(),
                  _stepGoal(),
                  _stepFood(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (_page > 0)
                    OutlinedButton(
                      onPressed: () => _goTo(_page - 1),
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _saving ? null : _next,
                    child: Text(_page == _lastPage
                        ? (editing ? 'Save' : 'Finish')
                        : 'Next'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String title, String subtitle) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      );

  /// Step 1: name, age, gender
  Widget _stepAbout() {
    return Form(
      key: _formKeys[0],
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _heading('About you', 'Step 1 of 4'),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: Validators.name,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _age,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Age (years)'),
            validator: (v) =>
                Validators.number(v, label: 'Age', min: 10, max: 100),
          ),
          const SizedBox(height: 20),
          const Text('Gender', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final g in Options.genders)
                ChoiceChip(
                  label: Text(g),
                  selected: _gender == g,
                  onSelected: (_) => setState(() => _gender = g),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Step 2: height and weight
  Widget _stepBody() {
    return Form(
      key: _formKeys[1],
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _heading('Your body', 'Step 2 of 4'),
          TextFormField(
            controller: _height,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Height (cm)'),
            validator: (v) =>
                Validators.number(v, label: 'Height', min: 100, max: 250),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _weight,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Current weight (kg)'),
            validator: (v) =>
                Validators.number(v, label: 'Weight', min: 25, max: 300),
          ),
        ],
      ),
    );
  }

  /// Step 3: goal, target weight and activity level
  Widget _stepGoal() {
    return Form(
      key: _formKeys[2],
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _heading('Your goal', 'Step 3 of 4'),
          const Text('What do you want to do?',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final e in Options.goals.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _goal == e.key,
                  onSelected: (_) => setState(() => _goal = e.key),
                ),
            ],
          ),
          if (_goal != 'maintain') ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: _target,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Target weight (kg)'),
              validator: (v) {
                final base =
                    Validators.number(v, label: 'Target weight', min: 25, max: 300);
                if (base != null) return base;
                final t = double.parse(v!.trim());
                final w = double.tryParse(_weight.text.trim()) ?? 0;
                if (_goal == 'lose' && t >= w) {
                  return 'Target must be below your current weight';
                }
                if (_goal == 'gain' && t <= w) {
                  return 'Target must be above your current weight';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 20),
          const Text('How active are you?',
              style: TextStyle(fontWeight: FontWeight.w600)),
          for (final e in Options.activities.entries)
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              title: Text(e.value),
              value: e.key,
              groupValue: _activity,
              onChanged: (v) => setState(() => _activity = v ?? _activity),
            ),
        ],
      ),
    );
  }

  /// Step 4: diet type and allergies
  Widget _stepFood() {
    return Form(
      key: _formKeys[3],
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _heading('Food preferences', 'Step 4 of 4'),
          const Text('Diet type',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final e in Options.diets.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _diet == e.key,
                  onSelected: (_) => setState(() => _diet = e.key),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const Text('Allergies (foods with these will be hidden)',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final a in Options.allergies)
                FilterChip(
                  label: Text(a[0].toUpperCase() + a.substring(1)),
                  selected: _allergies.contains(a),
                  onSelected: (sel) => setState(() {
                    if (sel) {
                      _allergies.add(a);
                    } else {
                      _allergies.remove(a);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'NutriAI uses these details to estimate your daily calorie and '
            'nutrient targets. These are estimates, not medical advice.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
