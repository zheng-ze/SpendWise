import 'dart:async';

import 'package:analysis/queries/card_statement_query.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

import '../../support/ledger_overrides.dart';
import 'overview_fixture.dart';

Future<OverviewSnapshot> _settled(Ledger ledger) async {
  final container = overviewContainer(ledger)
    ..listen(overviewViewModelProvider, (_, _) {});
  await settleAnalysis(container, ledger);
  return OverviewSnapshot(container);
}

const _unscopedLimit = '1200';
const _budgetWatchRowCount = 3;
final _seedLimits = {'Dining': '350', 'Groceries': '450', 'Transport': '120'};

String _categoryID(LedgerState state, String name) =>
    state.categories.values.where((c) => c.name == name).first.id;

LedgerState _seedWithBudgets(Map<String, String> limits) {
  final state = LedgerState();
  buildSeed(state, today: fixtureToday);
  for (final MapEntry(:key, :value) in limits.entries) {
    state.addBudget(_categoryID(state, key), Decimal.parse(value));
  }
  return state;
}

Future<List<String>> _watchNames(LedgerState state) async {
  final watch = (await _settled(Ledger(state: state)))
      .budgetWatch
      .valueOrNull!
      .cards;
  return [for (final card in watch) card.name];
}

final _cutDateFormat = DateFormat('d MMMM');
const _cutDatePrefix = 'Closes ';
const _owingCardName = 'Amex Card';
const _octoberCaption = 'October so far';
const _octoberRange = 'Nov 2025 - Oct 2026';
const _spendingMonthCount = 12;
const _septemberSlot = 10;
const int _lastSpendingSlot = _spendingMonthCount - 1;

String _daysLabel(int days) => days == 1 ? '1 day' : '$days days';

OverviewSnapshot _viewState(ProviderContainer container) =>
    OverviewSnapshot(container);

void main() {
  group('Today', () {
    test('maps spent and the daily guide from the unscoped budget', () async {
      final viewState = await _settled(Ledger(state: defaultState()));

      final today = viewState.today.valueOrNull!;
      expect(today.spent, Decimal.parse('45.70'));
      expect(today.monthlyCap, Decimal.parse('1200'));
      expect(today.dailyGuide, Decimal.parse('39'));
      expect(viewState.recordedToday, isTrue);
    });

    test('has no cap or guide without an unscoped budget', () async {
      final state = emptyState()
        ..addEntry(entry(1, '-5.00', fixtureToday, categoryID: groceriesID));

      final today = (await _settled(Ledger(state: state))).today.valueOrNull!;

      expect(today.monthlyCap, isNull);
      expect(today.dailyGuide, isNull);
    });

    test('stays pending while analysis computes and rows still show', () async {
      final ledger = Ledger(state: defaultState());
      final pending = Completer<List<AnalysisItem>>();
      final container = overviewContainer(ledger, runner: (_) => pending.future)
        ..listen(overviewViewModelProvider, (_, _) {});
      await pumpEventQueue();

      final viewState = OverviewSnapshot(container);

      expect(viewState.today, isSectionLoading);
      expect(viewState.thisMonth, isSectionLoading);
      expect(viewState.budgetWatch, isSectionLoading);
      expect(viewState.insights, isSectionLoading);
      expect(viewState.weekSoFar, isSectionLoading);
      expect(viewState.recent.valueOrNull, isNotEmpty);
      expect(viewState.upcoming.valueOrNull, isNotEmpty);
    });
  });

  group('Budget watch', () {
    test('lists category budgets with the Budgets list strings', () async {
      final state = _seedWithBudgets(_seedLimits)
        ..addBudget(null, Decimal.parse(_unscopedLimit));

      final watch = (await _settled(Ledger(state: state)))
          .budgetWatch
          .valueOrNull!
          .cards;

      expect(
        [for (final card in watch) card.name],
        ['Dining', 'Groceries', 'Transport'],
      );
      expect(watch[0].amounts, r'S$83.90 of S$350.00');
      expect(watch[0].status, r'S$266.10 left / 24.0% used');
      expect(watch[1].status, endsWith('16.3% used'));
      expect(watch[2].status, endsWith('8.3% used'));
    });

    test('keeps only the top three category budgets', () async {
      final state = _seedWithBudgets({..._seedLimits, 'Salary': '5000'});

      final names = await _watchNames(state);

      expect(names, hasLength(_budgetWatchRowCount));
      expect(names, isNot(contains('Salary')));
    });

    test('reads today month even when the Budgets month is changed', () async {
      final ledger = Ledger(state: _seedWithBudgets(_seedLimits));
      final container = overviewContainer(ledger)
        ..listen(overviewViewModelProvider, (_, _) {})
        ..listen(budgetsMonthChoiceProvider, (_, _) {})
        ..read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(
          2026,
          3,
        );
      await settleAnalysis(container, ledger);

      final watch = OverviewSnapshot(container).budgetWatch.valueOrNull!.cards;

      expect(watch.first.amounts, r'S$83.90 of S$350.00');
    });

    test('an unscoped budget alone yields an empty list', () async {
      final state = _seedWithBudgets({})
        ..addBudget(null, Decimal.parse(_unscopedLimit));

      expect(await _watchNames(state), isEmpty);
    });

    test('no budgets yields an empty list', () async {
      expect(await _watchNames(_seedWithBudgets({})), isEmpty);
    });
  });

  group('Card statement', () {
    test('holds one row for the owing card matching its statement', () async {
      final ledger = Ledger(state: defaultState());
      final container = overviewContainer(ledger)
        ..listen(overviewViewModelProvider, (_, _) {});
      await settleAnalysis(container, ledger);
      final statement = container
          .read(analysisQueriesProvider)!
          .read(CardStatementQuery(accountID: cardID))
          .value!;

      final rows = _viewState(container).cardStatements.valueOrNull!;

      expect(rows, hasLength(1));
      expect(rows.single.cardName, _owingCardName);
      expect(rows.single.payable, formatMoney(statement.payable));
      expect(rows.single.cycleAmount, formatMoney(statement.cycleAmount));
      expect(
        rows.single.daysToCut,
        _daysLabel(daysBetween(fixtureToday, statement.nextCut)),
      );
      expect(
        rows.single.cutDate,
        '$_cutDatePrefix${_cutDateFormat.format(statement.nextCut)}',
      );
    });

    test('is present while the analysis cache is pending', () async {
      final pending = Completer<List<AnalysisItem>>();
      final container = overviewContainer(
        Ledger(state: defaultState()),
        runner: (_) => pending.future,
      )..listen(overviewViewModelProvider, (_, _) {});
      await pumpEventQueue();

      final viewState = _viewState(container);

      expect(viewState.today, isSectionLoading);
      expect(
        viewState.cardStatements.valueOrNull!.single.cardName,
        _owingCardName,
      );
    });

    test('is an empty list when no card owes anything', () async {
      final viewState = await _settled(Ledger(state: emptyState()));

      expect(viewState.cardStatements.valueOrNull, isEmpty);
    });
  });

  group('Top categories', () {
    test('ranks the seed expense categories with bar ratios', () async {
      final state = LedgerState();
      buildSeed(state, today: fixtureToday);

      final top = (await _settled(Ledger(state: state)))
          .topCategories
          .valueOrNull!;

      expect(top.caption, _octoberCaption);
      expect(
        [for (final row in top.rows) row.name],
        ['Dining', 'Groceries', 'Transport'],
      );
      expect(
        [for (final row in top.rows) row.amount],
        ['-83.90', '-73.50', '-10.00'],
      );
      expect(top.rows[0].barRatio, 1.0);
      expect(top.rows[1].barRatio, closeTo(0.876, 0.001));
      expect(top.rows[2].barRatio, closeTo(0.119, 0.001));
    });

    test(
      'a month with only income has no rows but keeps the caption',
      () async {
        final state = emptyState()
          ..addEntry(entry(1, '100.00', fixtureToday, categoryID: salaryID));

        final top = (await _settled(Ledger(state: state)))
            .topCategories
            .valueOrNull!;

        expect(top.rows, isEmpty);
        expect(top.caption, _octoberCaption);
      },
    );

    test('a month with no entries has no rows but keeps the caption', () async {
      final top = (await _settled(Ledger(state: emptyState())))
          .topCategories
          .valueOrNull!;

      expect(top.rows, isEmpty);
      expect(top.caption, _octoberCaption);
    });

    test('stays null while the analysis computes', () async {
      final pending = Completer<List<AnalysisItem>>();
      final container = overviewContainer(
        Ledger(state: defaultState()),
        runner: (_) => pending.future,
      )..listen(overviewViewModelProvider, (_, _) {});
      await pumpEventQueue();

      expect(_viewState(container).topCategories, isSectionLoading);
    });

    test(
      'reads the month of today even when the Budgets month changes',
      () async {
        final ledger = Ledger(state: defaultState());
        final container = overviewContainer(ledger)
          ..listen(overviewViewModelProvider, (_, _) {})
          ..listen(budgetsMonthChoiceProvider, (_, _) {})
          ..read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(
            2026,
            3,
          );
        await settleAnalysis(container, ledger);

        final top = _viewState(container).topCategories.valueOrNull!;

        expect(top.caption, _octoberCaption);
        expect(top.rows, isNotEmpty);
      },
    );
  });

  group('Spending over time', () {
    test('the seed ledger fills twelve months ending in October', () async {
      final state = LedgerState();
      buildSeed(state, today: fixtureToday);

      final spending = (await _settled(Ledger(state: state)))
          .spendingOverTime
          .valueOrNull!;

      expect(spending.rangeTitle, _octoberRange);
      expect(spending.months, hasLength(_spendingMonthCount));
      expect(spending.months.last.semanticLabel, 'October 2026');
      expect(spending.months.last.value, 167.40);
      expect(spending.isEmpty, isFalse);
    });

    test('an expense on 30 September lands in the September slot', () async {
      final state = emptyState()
        ..addEntry(
          entry(
            1,
            '-25.00',
            DateTime.utc(2026, 9, 30),
            categoryID: groceriesID,
          ),
        );

      final spending = (await _settled(Ledger(state: state)))
          .spendingOverTime
          .valueOrNull!;

      expect(spending.months[_septemberSlot].semanticLabel, 'September 2026');
      expect(spending.months[_septemberSlot].value, 25.0);
      expect(spending.months[_lastSpendingSlot].value, 0.0);
    });

    test('a ledger with no entries is empty but keeps the range', () async {
      final spending = (await _settled(Ledger(state: emptyState())))
          .spendingOverTime
          .valueOrNull!;

      expect(spending.isEmpty, isTrue);
      expect(spending.rangeTitle, _octoberRange);
    });

    test('a month with only income is empty but keeps the range', () async {
      final state = emptyState()
        ..addEntry(entry(1, '100.00', fixtureToday, categoryID: salaryID));

      final spending = (await _settled(Ledger(state: state)))
          .spendingOverTime
          .valueOrNull!;

      expect(spending.isEmpty, isTrue);
      expect(spending.rangeTitle, _octoberRange);
    });

    test('stays null while the analysis computes', () async {
      final pending = Completer<List<AnalysisItem>>();
      final container = overviewContainer(
        Ledger(state: defaultState()),
        runner: (_) => pending.future,
      )..listen(overviewViewModelProvider, (_, _) {});
      await pumpEventQueue();

      expect(_viewState(container).spendingOverTime, isSectionLoading);
    });

    test(
      'reads the month of today even when the Budgets month changes',
      () async {
        final ledger = Ledger(state: defaultState());
        final container = overviewContainer(ledger)
          ..listen(overviewViewModelProvider, (_, _) {})
          ..listen(budgetsMonthChoiceProvider, (_, _) {})
          ..read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(
            2026,
            3,
          );
        await settleAnalysis(container, ledger);

        final spending = _viewState(container).spendingOverTime.valueOrNull!;

        expect(spending.rangeTitle, _octoberRange);
      },
    );
  });

  group('Today freshness', () {
    test(
      'shows Today as loading until it catches up with the ledger',
      () async {
        final ledger = Ledger(state: emptyState());
        final pending = Completer<List<AnalysisItem>>();
        var calls = 0;
        final container = overviewContainer(
          ledger,
          runner: (state) =>
              ++calls == 1 ? syncComputeRunner(state) : pending.future,
        )..listen(overviewViewModelProvider, (_, _) {});
        await settleAnalysis(container, ledger);

        ledger.commands.addEntry(
          entry(1, '-5.00', fixtureToday, categoryID: groceriesID),
        );
        await pumpEventQueue();

        final viewState = OverviewSnapshot(container);
        expect(viewState.recent.valueOrNull, hasLength(1));
        expect(viewState.today, isSectionLoading);
        expect(viewState.thisMonth, isSectionLoading);
      },
    );
  });

  group('This month', () {
    test('sums the seed month into caption and signed figures', () async {
      final state = LedgerState();
      buildSeed(state, today: fixtureToday);

      final month = (await _settled(Ledger(state: state)))
          .thisMonth
          .valueOrNull!;

      expect(month.caption, 'October');
      expect(month.figures!.spent, '-167.40');
      expect(month.figures!.income, '+3,200.00');
      expect(month.figures!.net, '+3,032.60');
      expect(month.figures!.netKind, AmountKind.income);
    });

    test('counts only the current month, dated ahead included', () async {
      final state = emptyState()
        ..addEntry(entry(1, '-10.00', DateTime.utc(2026, 9, 30)))
        ..addEntry(entry(2, '-25.00', DateTime.utc(2026, 10, 20)))
        ..addEntry(entry(3, '-7.00', DateTime.utc(2026, 11)))
        ..addEntry(
          entry(
            4,
            '500.00',
            DateTime.utc(2026, 10, 12),
            destinationID: savingsID,
          ),
        )
        ..addEntry(
          entry(5, '-1200.00', DateTime.utc(2026, 11, 3), name: 'Rent'),
        );

      final figures = (await _settled(Ledger(state: state)))
          .thisMonth
          .valueOrNull!
          .figures!;

      expect(figures.spent, '-25.00');
      expect(figures.income, '0.00');
      expect(figures.net, '-25.00');
    });

    test('an empty month has a caption and no figures', () async {
      final month = (await _settled(Ledger(state: emptyState())))
          .thisMonth
          .valueOrNull!;

      expect(month.caption, 'October');
      expect(month.figures, isNull);
    });

    test('a transfer-only month still shows zero figures', () async {
      final state = emptyState()
        ..addEntry(
          entry(
            1,
            '500.00',
            DateTime.utc(2026, 10, 12),
            destinationID: savingsID,
          ),
        );

      final figures = (await _settled(Ledger(state: state)))
          .thisMonth
          .valueOrNull!
          .figures!;

      expect(figures.spent, '0.00');
      expect(figures.income, '0.00');
      expect(figures.net, '0.00');
      expect(figures.netKind, AmountKind.transfer);
    });
  });

  group('Recent entries', () {
    test('lists at most four, newest first', () async {
      final viewState = await _settled(Ledger(state: defaultState()));

      expect(viewState.recent.valueOrNull!.map((row) => row.title), [
        'Snack',
        'Shop run',
        'To savings',
        'Monthly pay',
      ]);
    });

    test('excludes entries dated after today and keeps older ones', () async {
      final state = emptyState()
        ..addEntry(entry(1, '-8.00', DateTime.utc(2026, 10, 2), name: 'Older'))
        ..addEntry(entry(2, '-9.00', DateTime.utc(2026, 10, 4), name: 'Ahead'));

      final viewState = await _settled(Ledger(state: state));

      expect(viewState.recent.valueOrNull!.map((row) => row.title), ['Older']);
      expect(
        viewState.recent.valueOrNull!.single.caption,
        startsWith('2 Oct / '),
      );
      expect(viewState.recordedToday, isFalse);
    });

    test('maps caption, signed amount and kind for each entry shape', () async {
      final viewState = await _settled(Ledger(state: defaultState()));
      final byTitle = {
        for (final row in viewState.recent.valueOrNull!) row.title: row,
      };

      final pay = byTitle['Monthly pay']!;
      expect(pay.caption, 'Today / Salary / Checking');
      expect(pay.amountKind, AmountKind.income);
      expect(pay.amount, Decimal.parse('3200.00'));
      final transfer = byTitle['To savings']!;
      expect(transfer.caption, 'Today / Transfer / Checking > Savings');
      expect(transfer.amountKind, AmountKind.transfer);
      final spend = byTitle['Shop run']!;
      expect(spend.caption, 'Today / Groceries / Amex Card');
      expect(spend.amountKind, AmountKind.expense);
      expect(spend.amount, Decimal.parse('-42.50'));
    });

    test('follows ledger changes', () async {
      final ledger = Ledger(state: defaultState());
      final container = overviewContainer(ledger)
        ..listen(overviewViewModelProvider, (_, _) {});
      await settleAnalysis(container, ledger);

      ledger.commands.addEntry(entry(9, '-1.00', fixtureToday, name: 'Newest'));
      await settleAnalysis(container, ledger);

      final viewState = OverviewSnapshot(container);
      expect(viewState.recent.valueOrNull!.first.title, 'Newest');
      expect(viewState.today.valueOrNull!.spent, Decimal.parse('46.70'));
    });
  });

  group('Coming up', () {
    test('merges statement, plans and dated-ahead entries by date', () async {
      final viewState = await _settled(Ledger(state: defaultState()));

      expect(
        viewState.upcoming.valueOrNull!.map(
          (row) => (row.day, row.month, row.title, row.caption),
        ),
        [
          (
            '15',
            'Oct',
            'Amex Card statement closes',
            r'This cycle so far: S$45.70',
          ),
          ('20', 'Oct', 'Streaming', 'Plan / Amex Card'),
          ('25', 'Oct', 'Wages', 'Plan / Checking'),
          ('3', 'Nov', 'Rent', 'Dated ahead / Checking'),
        ],
      );
    });

    test(
      'statement rows carry no amount and plans carry a signed one',
      () async {
        final rows = (await _settled(Ledger(state: defaultState())))
            .upcoming
            .valueOrNull!;

        expect(rows.first.amount, isNull);
        expect(rows[1].amount, Decimal.parse('-19.98'));
        expect(rows[1].amountKind, AmountKind.expense);
        expect(rows[2].amountKind, AmountKind.income);
      },
    );

    test('omits items at or beyond forty-two days', () async {
      final state = LedgerState()
        ..addAccount(
          Account(id: checkingID, name: 'Checking', type: AccountType.checking),
        )
        ..addEntry(
          entry(1, '-5.00', DateTime.utc(2026, 11, 13), name: 'Inside'),
        )
        ..addEntry(
          entry(2, '-6.00', DateTime.utc(2026, 11, 14), name: 'Outside'),
        );

      final rows = (await _settled(Ledger(state: state))).upcoming.valueOrNull!;

      expect(rows.map((row) => row.title), ['Inside']);
    });
  });

  group('Never empty', () {
    test('a fresh ledger still reads empty sections, not null ones', () async {
      final viewState = await _settled(Ledger(state: LedgerState()));

      expect(viewState.recent.valueOrNull, isEmpty);
      expect(viewState.upcoming.valueOrNull, isEmpty);
      expect(viewState.today, isSectionReady);
      expect(viewState.today.valueOrNull!.spent, Decimal.zero);
      expect(viewState.recordedToday, isFalse);
    });
  });

  group('Day', () {
    test('advancing today refreshes the projected day', () {
      var now = fixtureToday;
      final ledger = Ledger(state: defaultState());
      final container = ProviderContainer(
        overrides: [
          ...ledgerOverrides(ledger),
          ...analysisOverrides(),
          analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(container.dispose);
      container.listen(overviewViewModelProvider, (_, _) {});

      now = DateTime.utc(2026, 10, 4);
      container.invalidate(todayProvider);

      final viewState = OverviewSnapshot(container);
      expect(viewState.day, DateTime.utc(2026, 10, 4));
    });
  });
}
