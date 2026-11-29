import 'package:flutter/material.dart';

/// Small veg / non-veg / vegan / egg marker (like the symbols on Indian food packs).
class DietDot extends StatelessWidget {
  final String dietType;
  const DietDot(this.dietType, {super.key});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (dietType) {
      case 'nonveg':
        color = Colors.red.shade700;
        break;
      case 'egg':
        color = Colors.amber.shade700;
        break;
      default:
        color = Colors.green.shade700; // veg and vegan
    }
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.6),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Center(
        child: dietType == 'vegan'
            ? Icon(Icons.eco, size: 11, color: color)
            : Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
      ),
    );
  }
}

/// Text label for a diet type.
String dietLabel(String dietType) {
  switch (dietType) {
    case 'vegan':
      return 'Vegan';
    case 'veg':
      return 'Veg';
    case 'egg':
      return 'Egg';
    default:
      return 'Non-veg';
  }
}
