/// All form validation rules live here so every screen reuses them.
/// A validator returns an error message, or null when the input is valid.
class Validators {
  static String? name(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Please enter your name';
    if (value.length < 2) return 'Name must be at least 2 characters';
    if (!RegExp(r"^[a-zA-Z .'-]+$").hasMatch(value)) {
      return 'Name can only contain letters';
    }
    return null;
  }

  static String? email(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Please enter your email';
    if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(value)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? password(String? v) {
    final value = v ?? '';
    if (value.isEmpty) return 'Please enter a password';
    if (value.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(value)) {
      return 'Password must contain a letter';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password must contain a number';
    }
    return null;
  }

  static String? confirmPassword(String? v, String original) {
    if ((v ?? '').isEmpty) return 'Please confirm your password';
    if (v != original) return 'Passwords do not match';
    return null;
  }

  /// Checks that the text is a number between [min] and [max].
  static String? number(String? v,
      {required String label, required double min, required double max}) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Enter $label';
    final n = double.tryParse(value);
    if (n == null) return 'Enter a valid number';
    if (n < min || n > max) {
      return '$label must be between ${min.toInt()} and ${max.toInt()}';
    }
    return null;
  }
}
