import 'package:flutter/services.dart';

/// Form validators. Each returns an error message, or null when the value is OK.
class Validators {
  Validators._();

  /// Stops letters/symbols from being typed into a mobile-number field.
  static final List<TextInputFormatter> phoneFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9 +\-()]')),
    LengthLimitingTextInputFormatter(20),
  ];

  static String? name(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Name is required';
    if (v.length < 2) return 'Name is too short';
    if (!RegExp(r"^[A-Za-zÀ-ÿ .'\-]+$").hasMatch(v)) {
      return 'Name can only contain letters';
    }
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Email is required';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)) {
      return 'Enter a valid email like name@example.com';
    }
    return null;
  }

  /// Philippine-style numbers: 09123456789 or +639123456789
  /// (spaces, dashes and brackets are allowed while typing).
  static String? mobile(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Mobile number is required';
    if (!RegExp(r'^[0-9 +\-()]+$').hasMatch(v)) {
      return 'Mobile number can only contain numbers';
    }
    final digits = v.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10 || digits.length > 13) {
      return 'Enter a valid mobile number (e.g. 0912 345 6789)';
    }
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Use at least 6 characters';
    return null;
  }

  static String? confirmPassword(String? password, String? confirm) {
    if ((confirm ?? '').isEmpty) return 'Type your new password again';
    if (password != confirm) return 'The passwords don\'t match';
    return null;
  }

  /// For the Edit Profile dialogs: blank fields keep their old value, so only
  /// check what was actually typed.
  static String? profileProblem({required String email, required String mobile}) {
    final e = email.trim();
    final m = mobile.trim();
    if (e.isNotEmpty) {
      final problem = Validators.email(e);
      if (problem != null) return problem;
    }
    if (m.isNotEmpty) {
      final problem = Validators.mobile(m);
      if (problem != null) return problem;
    }
    return null;
  }
}
