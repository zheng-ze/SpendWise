import 'package:decimal/decimal.dart';
import 'package:domain/src/nullable_text.dart';

String decimalText(Decimal? value) =>
    value == null ? nullText : value.toString();
