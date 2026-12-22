import 'package:analysis/read_models/plans_cash_flow.dart';
import 'package:analysis/read_models/plans_cash_flow_computation.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_mapping.dart';

final _today = DateTime.utc(2026, 10, 3);
const _checkingID = '00000000-0000-4000-8000-000000000001';
const _savingsID = '00000000-0000-4000-8000-000000000002';
const _cardID = '00000000-0000-4000-8000-000000000003';
const _investmentID = '00000000-0000-4000-8000-000000000004';
const _checkingName = 'Everyday';
const _cardName = 'Visa';
const _windowDays = 31;

Decimal _d(String value) => Decimal.parse(value);

Account _account(String id, String name, AccountType type) =>
    Account(id: id, name: name, type: type);

LedgerView _ledger({
  List<RecurringPlan> plans = const [],
  List<AccountType> types = const [
    AccountType.checking,
    AccountType.savings,
    AccountType.card,
    AccountType.investment,
  ],
}) {
  final ledger = LedgerState();
  final ids = [_checkingID, _savingsID, _cardID, _investmentID];
  final names = [_checkingName, 'Rainy', _cardName, 'Broker'];
  for (var index = 0; index < types.length; index++) {
    ledger.addAccount(_account(ids[index], names[index], types[index]));
  }
  plans.forEach(ledger.addPlan);
  return ledger;
}

RecurringPlan _plan(
  String name,
  String amount,
  DateTime anchor, {
  String source = _checkingID,
  String? destination,
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
}) {
  return RecurringPlan(
    template: EntryTemplate(
      amount: _d(amount),
      name: name,
      sourceID: source,
      destinationID: destination,
    ),
    frequency: frequency,
    anchor: anchor,
    lastResolvedDate: subtractDays(anchor, 1),
  );
}

PlansCashFlow _flow(LedgerView ledger) =>
    plansCashFlow(ledger: ledger, today: _today);

PlansCashFlowTileView _tile(List<RecurringPlan> plans) {
  final ledger = _ledger(plans: plans);
  final tile = plansCashFlowTile(ledger: ledger, flow: _flow(ledger));
  expect(tile, isNotNull);
  return tile!;
}

PlansCashFlowRow _row(PlansCashFlowTileView tile, String name) =>
    tile.rows.singleWhere((row) => row.name == name);

void main() {
  group('null cases', () {
    test('returns null with no plans', () {
      final ledger = _ledger();

      expect(plansCashFlowTile(ledger: ledger, flow: _flow(ledger)), isNull);
    });

    test('returns null when no account is spendable', () {
      final ledger = _ledger(
        plans: [_plan('Gym', '-10', DateTime.utc(2026, 10, 10))],
        types: const [
          AccountType.card,
          AccountType.investment,
          AccountType.card,
          AccountType.investment,
        ],
      );

      expect(plansCashFlowTile(ledger: ledger, flow: _flow(ledger)), isNull);
    });

    test('returns null for a null flow', () {
      final ledger = _ledger(
        plans: [_plan('Rent', '-50', DateTime.utc(2026, 10, 10))],
      );

      expect(plansCashFlowTile(ledger: ledger, flow: null), isNull);
    });
  });

  group('headline and labels', () {
    test('headline and sub-line come from the end and first days', () {
      final ledger = _ledger(
        plans: [_plan('Rent', '-50', DateTime.utc(2026, 10, 10))],
      );
      final flow = _flow(ledger);
      final tile = plansCashFlowTile(ledger: ledger, flow: flow)!;

      expect(tile.endBalance, formatMoney(flow.end.balance));
      expect(tile.endBalance, formatMoney(_d('-50')));
      expect(
        tile.subLine,
        'On 2 Nov, from ${formatMoney(flow.days.first.balance)} today',
      );
    });

    test('lowest label ends with today when the low is the first day', () {
      final tile = _tile([_plan('Salary', '200', DateTime.utc(2026, 10, 10))]);

      expect(tile.lowestLabel, r'Lowest balance: S$0.00 on 3 Oct (today)');
    });

    test('lowest label names the day without today when later', () {
      final tile = _tile([_plan('Rent', '-50', DateTime.utc(2026, 10, 10))]);

      expect(tile.lowestLabel, r'Lowest balance: -S$50.00 on 10 Oct');
    });
  });

  group('rows', () {
    test('an expense row is signed negative with the checking effect', () {
      final tile = _tile([_plan('Rent', '-50', DateTime.utc(2026, 10, 10))]);
      final row = _row(tile, 'Rent');

      expect(row.day, '10');
      expect(row.month, 'Oct');
      expect(row.amount, '-50.00');
      expect(row.kind, AmountKind.expense);
      expect(row.effect, 'Moves $_checkingName');
    });

    test('an income row is signed positive', () {
      final tile = _tile([_plan('Salary', '200', DateTime.utc(2026, 10, 12))]);
      final row = _row(tile, 'Salary');

      expect(row.amount, '+200.00');
      expect(row.kind, AmountKind.income);
    });

    test('a transfer row is unsigned with the transfer kind', () {
      final tile = _tile([
        _plan(
          'Top up',
          '30',
          DateTime.utc(2026, 10, 14),
          destination: _savingsID,
        ),
      ]);
      final row = _row(tile, 'Top up');

      expect(row.amount, '30.00');
      expect(row.kind, AmountKind.transfer);
    });

    test('rows keep the occurrence order and have distinct keys', () {
      final ledger = _ledger(
        plans: [
          _plan('Later', '-1', DateTime.utc(2026, 10, 20)),
          _plan('Sooner', '-1', DateTime.utc(2026, 10, 5)),
        ],
      );
      final flow = _flow(ledger);
      final tile = plansCashFlowTile(ledger: ledger, flow: flow)!;

      expect(tile.rows.map((row) => row.name), [
        for (final occurrence in flow.occurrences) occurrence.entry.name,
      ]);
      expect(tile.rows.map((row) => row.key).toSet(), hasLength(2));
    });
  });

  group('effect', () {
    test('a card plan is charged to the card', () {
      final tile = _tile([
        _plan('Netflix', '-20', DateTime.utc(2026, 10, 5), source: _cardID),
      ]);

      expect(_row(tile, 'Netflix').effect, 'Charged to $_cardName');
    });

    test('an income into a card is credited to the card', () {
      final tile = _tile([
        _plan('Refund', '15', DateTime.utc(2026, 10, 6), source: _cardID),
      ]);

      expect(_row(tile, 'Refund').effect, 'Credited to $_cardName');
    });

    test('a checking to card repayment moves the checking account', () {
      final tile = _tile([
        _plan('Repay', '100', DateTime.utc(2026, 10, 20), destination: _cardID),
      ]);

      expect(_row(tile, 'Repay').effect, 'Moves $_checkingName');
    });

    test('an incoming transfer names the spendable destination', () {
      final tile = _tile([
        _plan(
          'Payout',
          '40',
          DateTime.utc(2026, 10, 22),
          source: _investmentID,
          destination: _checkingID,
        ),
      ]);

      expect(_row(tile, 'Payout').effect, 'Moves $_checkingName');
    });
  });

  group('window without occurrences', () {
    test('gives empty rows and a flat chart', () {
      final tile = _tile([_plan('Far', '-50', DateTime.utc(2027, 3))]);

      expect(tile.rows, isEmpty);
      expect(tile.chart.balances, everyElement(tile.chart.todayBalance));
      expect(tile.chart.lowestIndex, 0);
    });
  });

  group('chart', () {
    test('carries the balances as doubles with today and lowest index', () {
      final ledger = _ledger(
        plans: [_plan('Rent', '-50', DateTime.utc(2026, 10, 10))],
      );
      final flow = _flow(ledger);
      final chart = plansCashFlowTile(ledger: ledger, flow: flow)!.chart;

      expect(chart.balances, hasLength(_windowDays));
      expect(chart.balances, [
        for (final day in flow.days) chartValue(day.balance),
      ]);
      expect(chart.todayBalance, chartValue(flow.days.first.balance));
      expect(chart.lowestIndex, 7);
      expect(chart.minY, lessThanOrEqualTo(-50));
      expect(chart.maxY, greaterThanOrEqualTo(0));
      expect(chart.minLabel, formatWholeAmount(Decimal.parse('${chart.minY}')));
      expect(chart.maxLabel, formatWholeAmount(Decimal.parse('${chart.maxY}')));
    });

    test('date labels are today, the middle day and the last day', () {
      final ledger = _ledger(
        plans: [_plan('Rent', '-50', DateTime.utc(2026, 10, 10))],
      );
      final flow = _flow(ledger);
      final chart = plansCashFlowTile(ledger: ledger, flow: flow)!.chart;

      expect(chart.dateLabels, [
        formatDayMonthShort(_today),
        formatDayMonthShort(addDays(_today, 15)),
        formatDayMonthShort(addDays(_today, 30)),
      ]);
      expect(chart.dateLabels.first, formatDayMonthShort(flow.days.first.date));
    });
  });

  test('equal inputs give equal views', () {
    final plans = [_plan('Rent', '-50', DateTime.utc(2026, 10, 10))];
    final first = _tile(plans);
    final second = _tile(plans);

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(() => first.rows.add(first.rows.first), throwsUnsupportedError);
  });
}
