import 'package:flutter/material.dart';
import '../models/food.dart';
import '../services/health_score.dart';

/// Coloured A-E badge showing the health score of a food.
class GradeChip extends StatelessWidget {
  final Food food;
  const GradeChip(this.food, {super.key});

  static Color colorFor(String grade) {
    switch (grade) {
      case 'A':
        return Colors.green.shade700;
      case 'B':
        return Colors.lightGreen.shade700;
      case 'C':
        return Colors.amber.shade800;
      case 'D':
        return Colors.orange.shade800;
      default:
        return Colors.red.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    final grade = HealthScore.grade(HealthScore.score(food));
    final color = colorFor(grade);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color),
      ),
      child: Text(grade,
          style: TextStyle(color: color, fontWeight: FontWeight.bold)),
    );
  }
}
