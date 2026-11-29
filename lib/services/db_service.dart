import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../constants.dart';
import '../models/food.dart';
import '../models/meal_entry.dart';
import '../models/user_profile.dart';

/// Everything that talks to the SQLite database lives in this class.
class DbService {
  DbService._();
  static final DbService instance = DbService._();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'nutriai.db');
    return openDatabase(path, version: 1, onCreate: _onCreate);
  }

  /// Runs only the first time the app is installed: creates tables
  /// and fills the foods table from assets/foods.json.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL
      )''');

    await db.execute('''
      CREATE TABLE profiles (
        user_id INTEGER PRIMARY KEY,
        name TEXT, age INTEGER, gender TEXT,
        height_cm REAL, weight_kg REAL, target_weight_kg REAL,
        goal TEXT, activity TEXT, diet TEXT, allergies TEXT,
        calorie_target INTEGER, protein_target INTEGER,
        carb_target INTEGER, fat_target INTEGER, water_target INTEGER,
        FOREIGN KEY (user_id) REFERENCES users (id)
      )''');

    await db.execute('''
      CREATE TABLE foods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        diet_type TEXT NOT NULL,
        serving TEXT NOT NULL,
        calories REAL, protein REAL, carbs REAL, fat REAL,
        fibre REAL, sugar REAL,
        allergens TEXT
      )''');

    await db.execute('''
      CREATE TABLE meal_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        food_id INTEGER NOT NULL,
        quantity REAL NOT NULL,
        meal_type TEXT NOT NULL,
        date TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id),
        FOREIGN KEY (food_id) REFERENCES foods (id)
      )''');

    await db.execute('''
      CREATE TABLE weight_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        weight REAL NOT NULL,
        date TEXT NOT NULL
      )''');

    await db.execute('''
      CREATE TABLE water_logs (
        user_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        glasses INTEGER NOT NULL,
        PRIMARY KEY (user_id, date)
      )''');

    // Load the food database from the JSON asset
    final raw = await rootBundle.loadString('assets/foods.json');
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    final batch = db.batch();
    for (final item in list) {
      batch.insert('foods', Map<String, dynamic>.from(item as Map));
    }
    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------- users

  Future<int> createUser(String name, String email, String passwordHash) async {
    final d = await db;
    return d.insert('users', {
      'name': name,
      'email': email,
      'password_hash': passwordHash,
    });
  }

  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final d = await db;
    final rows = await d.query('users', where: 'email = ?', whereArgs: [email]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, dynamic>?> getUserById(int id) async {
    final d = await db;
    final rows = await d.query('users', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : rows.first;
  }

  // -------------------------------------------------------------- profile

  Future<void> saveProfile(UserProfile p) async {
    final d = await db;
    await d.insert('profiles', p.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<UserProfile?> getProfile(int userId) async {
    final d = await db;
    final rows =
        await d.query('profiles', where: 'user_id = ?', whereArgs: [userId]);
    return rows.isEmpty ? null : UserProfile.fromMap(rows.first);
  }

  // ---------------------------------------------------------------- foods

  /// Foods matching the user's diet (SQL), then without their allergens (Dart).
  Future<List<Food>> foodsForProfile(UserProfile p,
      {String? query, String? category}) async {
    final d = await db;
    final diets = Options.allowedFoodTypes(p.diet);
    final where = StringBuffer(
        'diet_type IN (${List.filled(diets.length, '?').join(',')})');
    final args = <Object?>[...diets];

    if (query != null && query.trim().isNotEmpty) {
      where.write(' AND name LIKE ?');
      args.add('%${query.trim()}%');
    }
    if (category != null) {
      where.write(' AND category = ?');
      args.add(category);
    }

    final rows = await d.query('foods',
        where: where.toString(), whereArgs: args, orderBy: 'name ASC');
    final allergies = p.allergyList;
    return rows
        .map(Food.fromMap)
        .where((f) => !f.allergenList.any((a) => allergies.contains(a)))
        .toList();
  }

  // ------------------------------------------------------------ meal logs

  Future<void> addMealLog(int userId, int foodId, double quantity,
      String mealType, String date) async {
    final d = await db;
    await d.insert('meal_logs', {
      'user_id': userId,
      'food_id': foodId,
      'quantity': quantity,
      'meal_type': mealType,
      'date': date,
    });
  }

  Future<void> deleteMealLog(int logId) async {
    final d = await db;
    await d.delete('meal_logs', where: 'id = ?', whereArgs: [logId]);
  }

  /// All foods the user logged on [date] (joins meal_logs with foods).
  Future<List<MealEntry>> getMealEntries(int userId, String date) async {
    final d = await db;
    final rows = await d.rawQuery('''
      SELECT m.id AS log_id, m.quantity AS quantity, m.meal_type AS meal_type, f.*
      FROM meal_logs m
      JOIN foods f ON f.id = m.food_id
      WHERE m.user_id = ? AND m.date = ?
      ORDER BY m.id ASC''', [userId, date]);
    return rows
        .map((r) => MealEntry(
              logId: r['log_id'] as int,
              quantity: (r['quantity'] as num).toDouble(),
              mealType: r['meal_type'] as String,
              food: Food.fromMap(r),
            ))
        .toList();
  }

  /// Total calories and protein per day since [fromDate].
  /// Returns { "2026-11-27": [calories, protein] }.
  Future<Map<String, List<double>>> getDailyTotals(
      int userId, String fromDate) async {
    final d = await db;
    final rows = await d.rawQuery('''
      SELECT m.date AS date,
             SUM(f.calories * m.quantity) AS cal,
             SUM(f.protein * m.quantity) AS prot
      FROM meal_logs m
      JOIN foods f ON f.id = m.food_id
      WHERE m.user_id = ? AND m.date >= ?
      GROUP BY m.date''', [userId, fromDate]);
    return {
      for (final r in rows)
        r['date'] as String: [
          (r['cal'] as num).toDouble(),
          (r['prot'] as num).toDouble(),
        ],
    };
  }

  Future<Set<String>> getLoggedDates(int userId) async {
    final d = await db;
    final rows = await d.rawQuery(
        'SELECT DISTINCT date FROM meal_logs WHERE user_id = ?', [userId]);
    return rows.map((r) => r['date'] as String).toSet();
  }

  // ---------------------------------------------------------------- water

  Future<int> getWater(int userId, String date) async {
    final d = await db;
    final rows = await d.query('water_logs',
        where: 'user_id = ? AND date = ?', whereArgs: [userId, date]);
    return rows.isEmpty ? 0 : (rows.first['glasses'] as num).toInt();
  }

  Future<void> setWater(int userId, String date, int glasses) async {
    final d = await db;
    await d.insert(
      'water_logs',
      {'user_id': userId, 'date': date, 'glasses': glasses},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --------------------------------------------------------------- weight

  /// Saves one weight per day (replaces today's entry if it exists).
  Future<void> addWeight(int userId, double weight, String date) async {
    final d = await db;
    await d.delete('weight_logs',
        where: 'user_id = ? AND date = ?', whereArgs: [userId, date]);
    await d.insert(
        'weight_logs', {'user_id': userId, 'weight': weight, 'date': date});
  }

  /// Oldest first.
  Future<List<Map<String, dynamic>>> getWeights(int userId) async {
    final d = await db;
    return d.query('weight_logs',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'date ASC');
  }
}
