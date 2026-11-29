/// Personal details collected at onboarding + the targets calculated from them.
class UserProfile {
  final int userId;
  final String name;
  final int age;
  final String gender;
  final double heightCm;
  final double weightKg;
  final double targetWeightKg;
  final String goal; // lose | maintain | gain
  final String activity; // sedentary | light | moderate | active
  final String diet; // veg | nonveg | vegan | egg
  final String allergies; // comma separated
  final int calorieTarget;
  final int proteinTarget;
  final int carbTarget;
  final int fatTarget;
  final int waterTarget; // glasses of 250 ml

  const UserProfile({
    required this.userId,
    required this.name,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.targetWeightKg,
    required this.goal,
    required this.activity,
    required this.diet,
    required this.allergies,
    required this.calorieTarget,
    required this.proteinTarget,
    required this.carbTarget,
    required this.fatTarget,
    required this.waterTarget,
  });

  List<String> get allergyList =>
      allergies.isEmpty ? <String>[] : allergies.split(',');

  /// Returns a copy with a new weight and recalculated targets.
  UserProfile withWeightAndTargets(double newWeight, int calories, int protein,
          int carbs, int fat, int water) =>
      UserProfile(
        userId: userId,
        name: name,
        age: age,
        gender: gender,
        heightCm: heightCm,
        weightKg: newWeight,
        targetWeightKg: targetWeightKg,
        goal: goal,
        activity: activity,
        diet: diet,
        allergies: allergies,
        calorieTarget: calories,
        proteinTarget: protein,
        carbTarget: carbs,
        fatTarget: fat,
        waterTarget: water,
      );

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'name': name,
        'age': age,
        'gender': gender,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'target_weight_kg': targetWeightKg,
        'goal': goal,
        'activity': activity,
        'diet': diet,
        'allergies': allergies,
        'calorie_target': calorieTarget,
        'protein_target': proteinTarget,
        'carb_target': carbTarget,
        'fat_target': fatTarget,
        'water_target': waterTarget,
      };

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
        userId: m['user_id'] as int,
        name: m['name'] as String,
        age: (m['age'] as num).toInt(),
        gender: m['gender'] as String,
        heightCm: (m['height_cm'] as num).toDouble(),
        weightKg: (m['weight_kg'] as num).toDouble(),
        targetWeightKg: (m['target_weight_kg'] as num).toDouble(),
        goal: m['goal'] as String,
        activity: m['activity'] as String,
        diet: m['diet'] as String,
        allergies: (m['allergies'] as String?) ?? '',
        calorieTarget: (m['calorie_target'] as num).toInt(),
        proteinTarget: (m['protein_target'] as num).toInt(),
        carbTarget: (m['carb_target'] as num).toInt(),
        fatTarget: (m['fat_target'] as num).toInt(),
        waterTarget: (m['water_target'] as num).toInt(),
      );
}
