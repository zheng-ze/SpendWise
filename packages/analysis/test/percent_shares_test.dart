import 'package:analysis/analysis_failure.dart';
import 'package:analysis/percent_shares.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

int _byIndex(int a, int b) => a.compareTo(b);

int _byReverseIndex(int a, int b) => b.compareTo(a);

Decimal _sum(List<Decimal> values) =>
    values.fold(Decimal.zero, (sum, value) => sum + value);

List<Decimal> _amounts(List<String> raw) => [
  for (final text in raw) Decimal.parse(text),
];

void main() {
  test('the larger remainder beats the tie order and shares sum to 100.0', () {
    final amounts = _amounts(['1', '2']);

    final shares = largestRemainderSharePercents(
      amounts: amounts,
      tieOrder: _byIndex,
    );

    expect(shares, _amounts(['33.3', '66.7']));
    expect(_sum(shares), Decimal.parse('100.0'));
  });

  test('the leftover tenth goes to the first row in tie order', () {
    final amounts = _amounts(['1', '1', '1']);

    final ascending = largestRemainderSharePercents(
      amounts: amounts,
      tieOrder: _byIndex,
    );
    final descending = largestRemainderSharePercents(
      amounts: amounts,
      tieOrder: _byReverseIndex,
    );

    expect(ascending, _amounts(['33.4', '33.3', '33.3']));
    expect(descending, _amounts(['33.3', '33.3', '33.4']));
  });

  test('empty input gives an empty list', () {
    final shares = largestRemainderSharePercents(
      amounts: const [],
      tieOrder: _byIndex,
    );

    expect(shares, isEmpty);
  });

  test('a zero amount row gets 0.0', () {
    final amounts = _amounts(['3', '0']);

    final shares = largestRemainderSharePercents(
      amounts: amounts,
      tieOrder: _byIndex,
    );

    expect(shares, _amounts(['100.0', '0.0']));
  });

  for (final (name, raw) in [
    ('a negative amount', ['-1']),
    ('a negative amount with a positive sum', ['3', '-1']),
    ('a zero sum', ['0', '0']),
  ]) {
    test('$name throws InvalidAnalysisInput', () {
      expect(
        () => largestRemainderSharePercents(
          amounts: _amounts(raw),
          tieOrder: _byIndex,
        ),
        throwsA(isA<InvalidAnalysisInput>()),
      );
    });
  }
}
