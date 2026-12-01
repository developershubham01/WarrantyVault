import 'package:flutter/services.dart';

/// Input formatters and validators shared by forms (docs/12: validate every form).
class Formatters {
  const Formatters._();

  /// Allows only digits, at most one decimal separator, one leading minus.
  static List<TextInputFormatter> amount({int maxIntegerDigits = 12}) => [
    FilteringTextInputFormatter.allow(
      RegExp(r'^-?\d{0,$maxIntegerDigits}(\.\d{0,2})?'),
    ),
  ];
}

class Validators {
  const Validators._();

  static final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email address';
    if (!_emailRe.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter your password';
    if (v.length < 8) return 'Use at least 8 characters';
    return null;
  }

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? requiredProduct(String? value) =>
      required(value, field: 'Product name');

  static String? positiveAmount(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional field
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed < 0) return 'Enter a valid amount';
    return null;
  }

  static String? futureDate(
    DateTime? value, {
    String message = 'Date cannot be in the future',
  }) {
    if (value == null) return null;
    final today = DateTime.now();
    final endOfToday = DateTime(today.year, today.month, today.day, 23, 59, 59);
    if (value.isAfter(endOfToday)) return message;
    return null;
  }
}
