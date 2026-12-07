import 'package:flutter/services.dart';

/// Formats a non-negative integer using Indonesian dot thousands separators
/// (e.g. `25000` -> `'25.000'`, `1500000` -> `'1.500.000'`).
String formatThousands(int amount) {
  final str = amount.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final revIdx = str.length - i;
    buf.write(str[i]);
    if (revIdx > 1 && revIdx % 3 == 1) buf.write('.');
  }
  return '${amount < 0 ? '-' : ''}${buf.toString()}';
}

/// Automatically inserts `.` thousands separators while typing numeric amounts
/// (e.g. `1000` -> `1.000`, `25000` -> `25.000`) and preserves cursor position.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter({this.maxDigits = 12});

  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rawSelectionEnd = newValue.selection.end.clamp(
      0,
      newValue.text.length,
    );

    // Count how many digit characters precede the cursor in the edited text.
    var digitsBeforeCursor = 0;
    for (var i = 0; i < rawSelectionEnd; i++) {
      final code = newValue.text.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        digitsBeforeCursor++;
      }
    }

    var digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Strip leading zeros while keeping cursor count aligned.
    var strippedLeading = 0;
    while (digitsOnly.length > 1 && digitsOnly.startsWith('0')) {
      digitsOnly = digitsOnly.substring(1);
      strippedLeading++;
    }
    if (digitsOnly == '0') {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    if (digitsOnly.length > maxDigits) {
      digitsOnly = digitsOnly.substring(0, maxDigits);
    }

    final formatted = _groupDigits(digitsOnly);
    final targetDigits = (digitsBeforeCursor - strippedLeading).clamp(
      0,
      digitsOnly.length,
    );

    // Map targetDigits back to character index in formatted string.
    var cursorOffset = 0;
    var seenDigits = 0;
    while (cursorOffset < formatted.length && seenDigits < targetDigits) {
      final code = formatted.codeUnitAt(cursorOffset);
      if (code >= 48 && code <= 57) {
        seenDigits++;
      }
      cursorOffset++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }

  static String _groupDigits(String digits) {
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final revIdx = digits.length - i;
      buf.write(digits[i]);
      if (revIdx > 1 && revIdx % 3 == 1) buf.write('.');
    }
    return buf.toString();
  }
}
