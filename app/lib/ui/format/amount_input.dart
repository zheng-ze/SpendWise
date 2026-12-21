import 'package:characters/characters.dart';
import 'package:flutter/services.dart';
import 'package:spendwise/ui/format/text_offsets.dart';

const int _maxFractionDigits = 2;
const _digits = '0123456789';

final _decimalCommaPattern = RegExp('^[^.,]*,\\d{0,$_maxFractionDigits}\\D*\$');

String sanitizeAmount(String text, {required bool allowsNegative}) {
  final commaIsDecimal = _decimalCommaPattern.hasMatch(text);
  return _sanitize(text, allowsNegative, commaIsDecimal);
}

String _sanitize(String text, bool allowsNegative, bool commaIsDecimal) {
  final buffer = StringBuffer();
  var seenPoint = false;
  var fractionDigits = 0;

  for (final char in text.characters) {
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

    if (!_digits.contains(char)) continue;

    if (seenPoint) {
      if (fractionDigits == _maxFractionDigits) continue;
      fractionDigits++;
    }
    buffer.write(char);
  }

  return buffer.toString();
}

class AmountEdit {
  const AmountEdit.insert(String this.text);

  const AmountEdit.delete() : text = null;

  final String? text;
}

bool _dropsExistingText(String candidate, String inserted) {
  final keptCandidate = sanitizeAmount(candidate, allowsNegative: false);
  final keptInserted = sanitizeAmount(inserted, allowsNegative: false);
  final expected =
      utf16Length(candidate) -
      utf16Length(inserted) +
      utf16Length(keptInserted);
  return utf16Length(keptCandidate) != expected;
}

TextEditingValue applyAmountEdit(TextEditingValue current, AmountEdit edit) {
  final length = utf16Length(current.text);
  final selection = current.selection.isValid
      ? current.selection
      : TextSelection.collapsed(offset: length);
  final inserted = edit.text;
  var start = selection.start.clamp(0, length);
  final end = selection.end.clamp(start, length);
  final insertedLength = inserted == null ? 0 : utf16Length(inserted);
  if (inserted == null && selection.isCollapsed) {
    if (start == 0) return current;
    start -= 1;
  }
  final replaced = current.text.replaceRange(start, end, inserted ?? '');
  final candidate = TextEditingValue(
    text: replaced,
    selection: TextSelection.collapsed(offset: start + insertedLength),
  );
  if (inserted != null && _dropsExistingText(replaced, inserted)) {
    return current;
  }
  return const AmountInputFormatter(allowsNegative: false)
      .formatEditUpdate(current, candidate);
}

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
      utf16Prefix(newValue.text, newValue.selection.baseOffset),
      allowsNegative,
      commaIsDecimal,
    );
    final removedBeforeCaret =
        newValue.selection.baseOffset - utf16Length(keptBeforeCaret);

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: (newValue.selection.baseOffset - removedBeforeCaret).clamp(
          0,
          utf16Length(text),
        ),
      ),
    );
  }
}
