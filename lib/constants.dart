import 'package:flutter/material.dart';

/// Colours used across the app.
class AppColors {
  static const green = Color(0xFF2E7D32);
  static const lightGreen = Color(0xFFE8F5E9);
  static const protein = Color(0xFF1E88E5);
  static const carbs = Color(0xFFFB8C00);
  static const fat = Color(0xFFE53935);
  static const fibre = Color(0xFF8E24AA);
}

/// Fixed lists of choices (goals, diets, meals ...).
class Options {
  static const goals = {
    'lose': 'Lose weight',
    'maintain': 'Maintain weight',
    'gain': 'Gain weight / muscle',
  };

  static const activities = {
    'sedentary': 'Sedentary (little or no exercise)',
    'light': 'Lightly active (1-3 days/week)',
    'moderate': 'Moderately active (3-5 days/week)',
    'active': 'Very active (6-7 days/week)',
  };

  static const diets = {
    'veg': 'Vegetarian',
    'nonveg': 'Non-vegetarian',
    'vegan': 'Vegan',
    'egg': 'Eggetarian',
  };

  static const allergies = ['dairy', 'nuts', 'gluten', 'soy', 'egg', 'seafood'];
  static const genders = ['Male', 'Female', 'Other'];
  static const meals = ['Breakfast', 'Lunch', 'Snack', 'Dinner'];

  /// Which food types a person on [diet] is allowed to see.
  /// (A vegan can only see vegan food, a non-vegetarian sees everything.)
  static List<String> allowedFoodTypes(String diet) {
    switch (diet) {
      case 'vegan':
        return ['vegan'];
      case 'veg':
        return ['vegan', 'veg'];
      case 'egg':
        return ['vegan', 'veg', 'egg'];
      default:
        return ['vegan', 'veg', 'egg', 'nonveg'];
    }
  }
}
