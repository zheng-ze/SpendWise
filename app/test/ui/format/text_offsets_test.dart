import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/text_offsets.dart';

const _emoji = '\u{1F600}';
const _emojiUtf16Units = 2;

void main() {
  group('utf16Length', () {
    test('counts UTF-16 units, the unit of TextSelection offsets', () {
      expect(utf16Length('ab$_emoji'), 2 + _emojiUtf16Units);
    });

    test('is zero for empty text', () {
      expect(utf16Length(''), 0);
    });
  });

  group('utf16Prefix', () {
    test('keeps the text before a UTF-16 offset', () {
      expect(utf16Prefix('a${_emoji}b', 1 + _emojiUtf16Units), 'a$_emoji');
    });

    test('keeps nothing at offset zero', () {
      expect(utf16Prefix('abc', 0), '');
    });
  });
}
