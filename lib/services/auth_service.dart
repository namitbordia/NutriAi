import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'db_service.dart';

/// Local sign up / login. Passwords are never stored as plain text,
/// only as a SHA-256 hash. The logged-in user id is kept in SharedPreferences.
class AuthService {
  static const _sessionKey = 'logged_in_user_id';

  static String _hash(String email, String password) {
    final salted = '${email.toLowerCase()}::$password';
    return sha256.convert(utf8.encode(salted)).toString();
  }

  /// Returns an error message, or null when sign up succeeded.
  static Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final db = DbService.instance;
    if (await db.getUserByEmail(cleanEmail) != null) {
      return 'An account with this email already exists';
    }
    final id =
        await db.createUser(name.trim(), cleanEmail, _hash(cleanEmail, password));
    await _saveSession(id);
    return null;
  }

  /// Returns an error message, or null when login succeeded.
  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final user = await DbService.instance.getUserByEmail(cleanEmail);
    if (user == null) return 'No account found with this email';
    if (user['password_hash'] != _hash(cleanEmail, password)) {
      return 'Incorrect password';
    }
    await _saveSession(user['id'] as int);
    return null;
  }

  static Future<void> _saveSession(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionKey, userId);
  }

  static Future<int?> currentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_sessionKey);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
