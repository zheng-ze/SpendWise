import 'package:analysis/read_models/card_statement.dart';
import 'package:analysis/summaries/payable_cards.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/overview/overview_card_statement_mapping.dart';
import 'package:spendwise/ui/overview/overview_top_categories_mapping.dart';

OverviewCardStatementRow _statementRow({String payable = '10.00'}) =>
    OverviewCardStatementRow(
      cardName: 'Visa',
      payable: payable,
      daysToCut: '3 days',
      cutDate: '15 Oct',
      cycleAmount: '5.00',
    );

OverviewTopCategoryRow _topRow({String amount = '9.00'}) =>
    OverviewTopCategoryRow(
      name: 'Food',
      symbolName: 'fork',
      savedHex: null,
      amount: amount,
      barRatio: 0.5,
    );

PayableCard _card({int daysToCut = 3}) => PayableCard(
  accountName: 'Visa',
  daysToCut: daysToCut,
  statement: CardStatement(
    accountID: '11111111-1111-4111-8111-111111111111',
    currentCycle: DateRange(
      DateTime.utc(2026, 9, 16),
      DateTime.utc(2026, 10, 15),
    ),
    nextCut: DateTime.utc(2026, 10, 15),
    cycleAmount: Decimal.fromInt(5),
    payable: Decimal.fromInt(10),
  ),
);

void main() {
  test('a payable card equals one with the same fields', () {
    expect(_card(), _card());
    expect(_card(), isNot(_card(daysToCut: 4)));
  });

  test('card statement rows compare by every field', () {
    expect(_statementRow(), _statementRow());
    expect(_statementRow(), isNot(_statementRow(payable: '11.00')));
  });

  test('top category tiles compare their rows', () {
    final tile = OverviewTopCategories(caption: 'c', rows: [_topRow()]);
    final same = OverviewTopCategories(caption: 'c', rows: [_topRow()]);
    final other = OverviewTopCategories(
      caption: 'c',
      rows: [_topRow(amount: '1')],
    );

    expect(tile, same);
    expect(tile, isNot(other));
  });
}
