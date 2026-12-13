import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/accounts/accounts_screen.dart';

void main() {
  test('splitsOnlyWhenTheLayoutIsWideAndTheTileShows', () {
    bool split({required bool wide, required bool tile}) =>
        accountsSplitComposition(wideComposition: wide, tileShown: tile);

    expect(split(wide: true, tile: true), isTrue);
    expect(split(wide: true, tile: false), isFalse);
    expect(split(wide: false, tile: true), isFalse);
    expect(split(wide: false, tile: false), isFalse);
  });
}
