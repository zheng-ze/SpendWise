import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

TrendsMoverRow _moverRow({String amount = '9.00'}) => TrendsMoverRow(
  name: 'Food',
  direction: TrendsMoverDirection.up,
  caption: 'up',
  amount: amount,
  percent: null,
  amountKind: AmountKind.expense,
);

void main() {
  test('trends mover rows compare by every field', () {
    expect(_moverRow(), _moverRow());
    expect(_moverRow(), isNot(_moverRow(amount: '1')));
  });

  test('the trends tile bundle compares its four tiles', () {
    const bundle = TrendsTiles(
      categoryMovers: SectionLoading<TrendsCategoryMovers>(),
      fixedVsFlexible: SectionLoading<TrendsFixedVsFlexible>(),
      savingsRate: SectionLoading<TrendsSavingsRate>(),
      dayOfWeek: SectionLoading<TrendsDayOfWeek>(),
    );
    const failed = TrendsTiles(
      categoryMovers: SectionFailed<TrendsCategoryMovers>(),
      fixedVsFlexible: SectionLoading<TrendsFixedVsFlexible>(),
      savingsRate: SectionLoading<TrendsSavingsRate>(),
      dayOfWeek: SectionLoading<TrendsDayOfWeek>(),
    );

    expect(bundle, isNot(failed));
  });
}
