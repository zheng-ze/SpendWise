import 'package:domain/domain.dart';

const _shareTenths = 1000;
const _tenthsScale = -1;

List<Decimal> largestRemainderSharePercents({
  required List<Decimal> amounts,
  required Decimal total,
  required int Function(int a, int b) tieOrder,
}) {
  if (amounts.isEmpty) return [];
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
