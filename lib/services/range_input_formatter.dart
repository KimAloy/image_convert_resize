import 'package:flutter/services.dart';

class RangeInputFormatter extends TextInputFormatter {
  final int min;
  final int max;

  RangeInputFormatter({required this.min, required this.max});

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    // Allows empty string, which is necessary for the user to delete input
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final int? value = int.tryParse(newValue.text);

    if (value != null) {
      if (value >= min && value <= max) {
        // If valid, accept the new value
        return newValue;
      } else {
        // If invalid (e.g., > 100), revert to the old value
        return oldValue;
      }
    }

    // If parsing fails (shouldn't happen with digitsOnly formatter), reject change
    return oldValue;
  }
}
