import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyUtil {
  static String format(dynamic amount) {
    if (amount == null) return '0';
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: '',
      decimalDigits: 0,
    );
    
    // Convert to double if it's a string or int
    double value = 0;
    if (amount is String) {
      value = double.tryParse(amount) ?? 0;
    } else if (amount is num) {
      value = amount.toDouble();
    }
    
    return formatter.format(value).trim();
  }

  static double parse(String formattedAmount) {
    if (formattedAmount.isEmpty) return 0;
    // Remove all non-digits (dots, symbols, etc.)
    final numericString = formattedAmount.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(numericString) ?? 0;
  }
}

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    // Parse the number and re-format it
    final double value = CurrencyUtil.parse(newValue.text);
    final String formatted = CurrencyUtil.format(value);

    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
