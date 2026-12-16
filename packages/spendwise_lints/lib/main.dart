import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/rules/banned_date_arithmetic.dart';
import 'src/rules/banned_decimal_text.dart';
import 'src/rules/banned_decimal_to_double.dart';
import 'src/rules/banned_money_operators.dart';
import 'src/rules/banned_unscaled_decimal_division.dart';
import 'src/rules/banned_unscaled_decimal_rounding.dart';

final plugin = SpendwiseLintsPlugin();

class SpendwiseLintsPlugin extends Plugin {
  @override
  String get name => 'spendwise_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(BannedDateArithmetic());
    registry.registerWarningRule(BannedDecimalText());
    registry.registerWarningRule(BannedDecimalToDouble());
    registry.registerWarningRule(BannedMoneyOperators());
    registry.registerWarningRule(BannedUnscaledDecimalDivision());
    registry.registerWarningRule(BannedUnscaledDecimalRounding());
  }
}
