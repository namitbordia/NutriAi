/// One food item. All nutrition values are for the listed serving.
class Food {
  final int? id;
  final String name;
  final String category;
  final String dietType; // vegan | veg | egg | nonveg
  final String serving;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fibre;
  final double sugar;
  final String allergens; // comma separated, e.g. "dairy,nuts"

  const Food({
    this.id,
    required this.name,
    required this.category,
    required this.dietType,
    required this.serving,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fibre,
    required this.sugar,
    required this.allergens,
  });

  factory Food.fromMap(Map<String, dynamic> m) => Food(
        id: m['id'] as int?,
        name: m['name'] as String,
        category: m['category'] as String,
        dietType: m['diet_type'] as String,
        serving: m['serving'] as String,
        calories: (m['calories'] as num).toDouble(),
        protein: (m['protein'] as num).toDouble(),
        carbs: (m['carbs'] as num).toDouble(),
        fat: (m['fat'] as num).toDouble(),
        fibre: (m['fibre'] as num).toDouble(),
        sugar: (m['sugar'] as num).toDouble(),
        allergens: (m['allergens'] as String?) ?? '',
      );

  List<String> get allergenList =>
      allergens.isEmpty ? <String>[] : allergens.split(',');
}
