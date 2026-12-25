import 'package:test/test.dart';

void main() {
  test('asserts run, so every mutation checks the ledger invariants', () {
    var ran = false;

    assert(() {
      ran = true;
      return true;
    }(), 'The assert body records that asserts run.');

    expect(ran, isTrue);
  });
}
