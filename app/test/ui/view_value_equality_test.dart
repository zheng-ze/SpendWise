import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/summaries/payable_cards.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_card_statement_mapping.dart';
import 'package:spendwise/ui/overview/overview_top_categories_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/transactions/document_crop/document_crop_geometry.dart';
import 'package:spendwise/ui/transactions/search/history_search_view_state.dart';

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

TrendsMoverRow _moverRow({String amount = '9.00'}) => TrendsMoverRow(
  name: 'Food',
  direction: TrendsMoverDirection.up,
  caption: 'up',
  amount: amount,
  percent: null,
  amountKind: AmountKind.expense,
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

DocumentCorners _corners() => const DocumentCorners(
  topLeft: Offset.zero,
  topRight: Offset(10, 0),
  bottomRight: Offset(10, 10),
  bottomLeft: Offset(0, 10),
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

  test('trends tiles compare by state and content', () {
    expect(const TrendsTilePending<int>(), const TrendsTilePending<int>());
    expect(
      const TrendsTilePending<int>(),
      isNot(const TrendsTileFailed<int>()),
    );
    expect(const TrendsTileReady<int>(1), const TrendsTileReady<int>(1));
    expect(const TrendsTileReady<int>(1), isNot(const TrendsTileReady<int>(2)));
  });

  test('trends mover rows compare by every field', () {
    expect(_moverRow(), _moverRow());
    expect(_moverRow(), isNot(_moverRow(amount: '1')));
  });

  test('the trends tile bundle compares its four tiles', () {
    const bundle = TrendsTiles(
      categoryMovers: TrendsTilePending<TrendsCategoryMovers>(),
      fixedVsFlexible: TrendsTilePending<TrendsFixedVsFlexible>(),
      savingsRate: TrendsTilePending<TrendsSavingsRate>(),
      dayOfWeek: TrendsTilePending<TrendsDayOfWeek>(),
    );
    const failed = TrendsTiles(
      categoryMovers: TrendsTileFailed<TrendsCategoryMovers>(),
      fixedVsFlexible: TrendsTilePending<TrendsFixedVsFlexible>(),
      savingsRate: TrendsTilePending<TrendsSavingsRate>(),
      dayOfWeek: TrendsTilePending<TrendsDayOfWeek>(),
    );

    expect(bundle, bundle);
    expect(bundle, isNot(failed));
  });

  test('document corners list their points and copy with changes', () {
    final corners = _corners();
    final moved = corners.copyWith(topLeft: const Offset(1, 1));

    expect(corners.points, hasLength(4));
    expect(moved.topLeft, const Offset(1, 1));
    expect(moved.bottomRight, corners.bottomRight);
    expect(moved, isNot(corners));
    expect(corners.copyWith(), corners);
  });

  test('history search states compare by kind', () {
    const pending = HistorySearchPending.new;
    const failed = HistorySearchFailed.new;

    expect(pending(), pending());
    expect(failed(), failed());
    expect(pending(), isNot(failed()));
    expect(HistorySearchReady(const []), HistorySearchReady(const []));
  });
}
