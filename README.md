# NutriAI - Diet-aware Calorie & Nutrition Tracker (Flutter / Dart)

## How to run in Android Studio
1. Extract the ZIP and open the `NutriAI` folder in Android Studio (**File > Open**).
2. This ZIP contains only the source (`lib/`, `assets/`, `pubspec.yaml`). Open the **Terminal** tab and run once:
   ```
   flutter create --platforms=android .
   flutter pub get
   ```
   If it creates `test/widget_test.dart` and shows an error there, just delete that file.
3. Start an emulator (Device Manager) or connect a phone, then press **Run**.

## App flow
Splash -> Login / Sign up (validated) -> Onboarding (4 steps) -> Home (Today, Compare, Progress, Profile)

## Features
- Login and sign up with validation (email format, password strength, confirm password); passwords stored as SHA-256 hashes
- 4-step onboarding: name/age/gender, height/weight, goal + activity, diet type + allergies
- Calculation engine: BMI, BMR (Mifflin-St Jeor), daily calories, protein/carb/fat targets, water goal, weeks to goal
- Food database of 119 foods (veg, vegan, eggetarian, non-veg), filtered by diet and allergies
- Meal logging by meal type with servings; calories, protein, carbs, fat tracked against targets
- Compare two foods side by side, with the better one for your goal highlighted
- Better-option swaps (same category, same diet) and a "Top foods for your goal" ranking
- Health score (A-E) for every food
- Weekly calorie chart, protein average, logging streak and badges, weight log with goal progress
- Edit profile (targets are recalculated)

## Project structure
```
lib/
  main.dart                  app entry
  constants.dart             colours, goal/diet/activity lists, diet filter rules
  models/                    Food, UserProfile, MealEntry
  services/
    db_service.dart          SQLite database (all tables and queries)
    auth_service.dart        sign up / login / session
    nutrition_calculator.dart BMI, BMR, targets
    health_score.dart        health score + better-option logic
  screens/                   splash, login, signup, onboarding, home + 4 tabs, add food
  widgets/                   reusable UI pieces
  utils/                     validators and helpers
assets/foods.json            food database (loaded into SQLite on first launch)
```

## Database (SQLite via sqflite) - file `nutriai.db`, stored on the device
| Table | Purpose |
|---|---|
| users | name, email, password hash |
| profiles | personal details + calculated targets |
| foods | nutrition values per serving (seeded from assets/foods.json) |
| meal_logs | which food, how many servings, which meal, which date |
| weight_logs | weight history |
| water_logs | glasses of water per day |

## Notes
- All data is stored locally and works offline; it is not synced between devices.
- Food values are approximate (typical serving sizes) and targets are estimates - not medical advice.
- If you change `assets/foods.json` after installing, uninstall the app (or clear its data) so the database is re-created.

## Future scope
Barcode scanner, photo-to-calories, AI chatbot coach (Gemini API), cloud sync with Firebase, step counter, reminders, recipes, dark mode, multi-language support.
