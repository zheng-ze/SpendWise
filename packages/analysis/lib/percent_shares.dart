import 'package:analysis/analysis_failure.dart';
import 'package:domain/domain.dart';

const _shareTenths = 1000;
const _tenthsScale = -1;
const _amountsName = 'amounts';

List<Decimal> largestRemainderSharePercents({
  required List<Decimal> amounts,
  required int Function(int a, int b) tieOrder,
}) {
  if (amounts.isEmpty) return [];
  final total = _shareableTotal(amounts);
  final scaledAmounts = [
    for (final amount in amounts) amount * Decimal.fromInt(_shareTenths),
  ];
  final bases = [
    for (final scaled in scaledAmounts) floorQuotient(scaled, total),
  ];
  final remainders = [
    for (var i = 0; i < scaledAmounts.length; i++)
      scaledAmounts[i] - total * Decimal.fromBigInt(bases[i]),
  ];
  final assigned = bases.fold(BigInt.zero, (sum, base) => sum + base).toInt();
  final order = List<int>.generate(amounts.length, (index) => index)
    ..sort((a, b) {
      final byRemainder = remainders[b].compareTo(remainders[a]);
      if (byRemainder != 0) return byRemainder;
      return tieOrder(a, b);
    });
  for (var rank = 0; rank < _shareTenths - assigned; rank++) {
    bases[order[rank]] += BigInt.one;
  }
  return [
    for (final base in bases) Decimal.fromBigInt(base).shift(_tenthsScale),
  ];
}

Decimal _shareableTotal(List<Decimal> amounts) {
  var total = Decimal.zero;
  for (final amount in amounts) {
    if (amount < Decimal.zero) {
      throw InvalidAnalysisInput(amount, _amountsName, 'Must not be negative.');
    }
    total += amount;
  }
  if (total > Decimal.zero) return total;
  throw InvalidAnalysisInput(total, _amountsName, 'Must not sum to zero.');
}
