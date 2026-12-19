import 'package:domain/domain.dart';

const _ratioScale = 12;

double chartValue(Decimal amount) => amount.toDouble();

double chartRatio(Decimal part, Decimal whole) {
  if (whole == Decimal.zero) return 0;
  return chartValue(scaledQuotient(part, whole, scale: _ratioScale));
}
