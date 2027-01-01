import 'package:analysis/analysis_failure.dart';
import 'package:analysis/percent_shares.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'generated/share_cases.g.dart';

const _wholeTenths = 1000;
const _tenthsScale = -1;

typedef _Allocation = List<Decimal> Function(ShareCase shareCase);

List<Decimal> _amounts(ShareCase shareCase) => [
  for (final text in shareCase.amounts) Decimal.parse(text),
];

Decimal _total(List<Decimal> amounts) =>
    amounts.fold(Decimal.zero, (sum, amount) => sum + amount);

List<Decimal> _percents(List<int> tenths) => [
  for (final value in tenths) Decimal.fromInt(value).shift(_tenthsScale),
];

List<Decimal> _shares(ShareCase shareCase) => largestRemainderSharePercents(
  amounts: _amounts(shareCase),
  tieOrder: (a, b) => shareCase.tieRanks[a].compareTo(shareCase.tieRanks[b]),
);

List<Decimal> _ignoringTieOrder(ShareCase shareCase) =>
    largestRemainderSharePercents(
      amounts: _amounts(shareCase),
      tieOrder: (a, b) => a.compareTo(b),
    );

List<Decimal> _leftoverToFirstRows(ShareCase shareCase) {
  final amounts = _amounts(shareCase);
  final total = _total(amounts);
  final whole = Decimal.fromInt(_wholeTenths);
  final bases = [
    for (final amount in amounts) floorQuotient(amount * whole, total).toInt(),
  ];
  final leftover = _wholeTenths - bases.fold(0, (sum, base) => sum + base);
  return _percents([
    for (var i = 0; i < bases.length; i++) bases[i] + (i < leftover ? 1 : 0),
  ]);
}

List<Decimal> _roundingEachRow(ShareCase shareCase) {
  final amounts = _amounts(shareCase);
  final total = _total(amounts);
  final twiceWhole = Decimal.fromInt(_wholeTenths * 2);
  final twiceTotal = total * Decimal.fromInt(2);
  return _percents([
    for (final amount in amounts)
      floorQuotient(amount * twiceWhole + total, twiceTotal).toInt(),
  ]);
}

bool _disagrees(ShareCase shareCase, _Allocation allocate) {
  final expected = shareCase.shareTenths;
  if (expected == null) return false;
  return !equals(_percents(expected)).matches(allocate(shareCase), {});
}

void _expectCase(ShareCase shareCase) {
  final expected = shareCase.shareTenths;
  if (expected == null) {
    expect(() => _shares(shareCase), throwsA(isA<InvalidAnalysisInput>()));
    return;
  }
  expect(_shares(shareCase), _percents(expected));
}

void main() {
  group('proof cases', () {
    for (final shareCase in shareCases) {
      test(shareCase.name, () => _expectCase(shareCase));
    }
  });

  group('the proof cases catch', () {
    for (final (name, allocate) in <(String, _Allocation)>[
      ('leftover given to the first rows', _leftoverToFirstRows),
      ('an ignored tie order', _ignoringTieOrder),
      ('each row rounded on its own', _roundingEachRow),
    ]) {
      test(name, () {
        final caught = shareCases.where(
          (shareCase) => _disagrees(shareCase, allocate),
        );

        expect(caught, isNotEmpty);
      });
    }
  });
}
