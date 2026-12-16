import 'package:decimal/decimal.dart';

/// The text of [value] for diagnostics, with no rounding or grouping.
String decimalText(Decimal? value) => value.toString();
