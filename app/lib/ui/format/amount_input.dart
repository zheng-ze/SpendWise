import 'package:flutter/services.dart';

// MARK: - Constants
const int _maxFractionDigits = 2;
const int _zero = 0x30;
const int _nine = 0x39;

// A single comma with at most two digits after it is a decimal comma
// (`12,50`, `12,50 kr`); any other comma is a thousands separator (`1,234`).
final _decimalCommaPattern = RegExp('^[^.,]*,\\d{0,$_maxFractionDigits}\\D*\$');

// MARK: - Helpers
String sanitizeAmount(String text, {required bool allowsNegative}) {
  final commaIsDecimal = _decimalCommaPattern.hasMatch(text);
  return _sanitize(text, allowsNegative, commaIsDecimal);
}

String _sanitize(String text, bool allowsNegative, bool commaIsDecimal) {
  final buffer = StringBuffer();
  var seenPoint = false;
  var fractionDigits = 0;

  for (var i = 0; i < text.length; i++) {
    final char = text[i];

    if (char == '-') {
      if (allowsNegative && buffer.isEmpty) buffer.write(char);
      continue;
    }

    if (char == '.' || (char == ',' && commaIsDecimal)) {
      if (seenPoint) continue;
      seenPoint = true;
      buffer.write('.');
      continue;
    }

    if (char.codeUnitAt(0) < _zero || char.codeUnitAt(0) > _nine) continue;

    if (seenPoint) {
      if (fractionDigits == _maxFractionDigits) continue;
      fractionDigits++;
    }
    buffer.write(char);
  }

  return buffer.toString();
}

// MARK: - AmountEdit
class AmountEdit {
  const AmountEdit.insert(String this.text);

  const AmountEdit.delete() : text = null;

  final String? text;
}

bool _dropsExistingText(String candidate, String inserted) {
  final keptCandidate = sanitizeAmount(candidate, allowsNegative: false);
  final keptInserted = sanitizeAmount(inserted, allowsNegative: false);
  final expected = candidate.length - inserted.length + keptInserted.length;
  return keptCandidate.length != expected;
}

TextEditingValue applyAmountEdit(TextEditingValue current, AmountEdit edit) {
  final length = current.text.length;
  final selection = current.selection.isValid
      ? current.selection
      : TextSelection.collapsed(offset: length);
  final inserted = edit.text;
  var start = selection.start.clamp(0, length);
  final end = selection.end.clamp(start, length);
  if (inserted == null && selection.isCollapsed) {
    if (start == 0) return current;
    start -= 1;
  }
  final replaced = current.text.replaceRange(start, end, inserted ?? '');
  final candidate = TextEditingValue(
    text: replaced,
    selection: TextSelection.collapsed(offset: start + (inserted?.length ?? 0)),
  );
  if (inserted != null && _dropsExistingText(replaced, inserted)) {
    return current;
  }
  return const AmountInputFormatter(allowsNegative: false)
      .formatEditUpdate(current, candidate);
}

// MARK: - AmountInputFormatter
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter({required this.allowsNegative});

  final bool allowsNegative;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = sanitizeAmount(newValue.text, allowsNegative: allowsNegative);
    if (text == newValue.text) return newValue;

    final commaIsDecimal = _decimalCommaPattern.hasMatch(newValue.text);
    final keptBeforeCaret = _sanitize(
      newValue.text.substring(0, newValue.selection.baseOffset),
      allowsNegative,
      commaIsDecimal,
    );
    final removedBeforeCaret =
        newValue.selection.baseOffset - keptBeforeCaret.length;

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: (newValue.selection.baseOffset - removedBeforeCaret).clamp(
          0,
          text.length,
        ),
      ),
    );
  }
}
