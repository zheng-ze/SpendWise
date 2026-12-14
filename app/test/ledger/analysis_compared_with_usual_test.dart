import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/breakdowns/compared_with_usual.dart';
import 'package:analysis/insights/completeness.dart';
import 'package:analysis/queries/compared_with_usual_query.dart';
import 'package:analysis/queries/month_completeness_query.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _payID = '44444444-4444-4444-4444-444444444444';

final _may = DateTime.utc(2027, 5, 1);

void _accounts(Ledger ledger) {
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  for (final category in [
    TransactionCategory(
      id: _foodID,
      name: 'Food',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
    TransactionCategory(
      id: _payID,
      name: 'Pay',
      kind: CategoryKind.income,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  ]) {
    ledger.commands.addCategory(category);
  }
}

int _entryCounter = 0;

void _entry(Ledger ledger, String amount, DateTime date, String categoryID) {
  _entryCounter++;
  final suffix = _entryCounter.toString().padLeft(12, '0');
  ledger.commands.addEntry(
    Entry(
      id: 'e0000000-0000-0000-0000-$suffix',
      amount: Decimal.parse(amount),
      name: 'entry',
      sourceID: _checkingID,
      categoryID: categoryID,
      date: date,
    ),
  );
}

void _populateStandard(Ledger ledger) {
  _accounts(ledger);
  _entry(ledger, '-1.00', DateTime.utc(2027, 1, 5), _foodID);
  _entry(ledger, '-1000.00', DateTime.utc(2027, 1, 31), _foodID);
  _entry(ledger, '-10.00', DateTime.utc(2027, 2, 5), _foodID);
  _entry(ledger, '-100.00', DateTime.utc(2027, 2, 20), _foodID);
  _entry(ledger, '-20.00', DateTime.utc(2027, 3, 5), _foodID);
  _entry(ledger, '-200.00', DateTime.utc(2027, 3, 20), _foodID);
  _entry(ledger, '-30.00', DateTime.utc(2027, 4, 5), _foodID);
  _entry(ledger, '-300.00', DateTime.utc(2027, 4, 20), _foodID);
  _entry(ledger, '-7.00', _may.add(const Duration(days: 2)), _foodID);
  _entry(ledger, '50.00', _may.add(const Duration(days: 3)), _payID);
  _entry(ledger, '-70.00', _may.add(const Duration(days: 19)), _foodID);
}

void main() {
  test('usualFollowsMixedMemoAndRevisionGate', () async {
    final setup = setupAnalysis();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;

    final loading = queries.read(
      ComparedWithUsualQuery(month: _may, kind: CategoryKind.expense),
    );
    expect(loading.state, AnalysisQueryState.loading);
    expect(loading.value, isNull);

    _populateStandard(ledger);
    await settle(runner, ledger);
    final settled = queries.read(
      ComparedWithUsualQuery(month: _may, kind: CategoryKind.expense),
    );
    expect(settled.state, AnalysisQueryState.ready);
    expect(settled.sourceRevision, ledger.revision);
    expect(
      identical(
        queries.read(
          ComparedWithUsualQuery(
            month: DateTime(2027, 5, 20, 14, 45),
            kind: CategoryKind.expense,
          ),
        ),
        settled,
      ),
      isTrue,
    );
    expect(
      identical(
        queries.read(
          ComparedWithUsualQuery(month: _may, kind: CategoryKind.income),
        ),
        settled,
      ),
      isFalse,
    );

    ledger.commands.addEntry(
      Entry(
        id: 'f0000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('-2.00'),
        name: 'entry',
        sourceID: _checkingID,
        categoryID: _foodID,
        date: DateTime.utc(2027, 5, 12),
      ),
    );
    final retained = queries.read(
      ComparedWithUsualQuery(month: _may, kind: CategoryKind.expense),
    );
    expect(retained.state, AnalysisQueryState.loading);
    expect(retained.value, settled.value);
    expect(retained.sourceRevision, settled.sourceRevision);

    await settle(runner, ledger);
    final updated = queries.read(
      ComparedWithUsualQuery(month: _may, kind: CategoryKind.expense),
    );
    expect(updated.state, AnalysisQueryState.ready);
    expect(updated.sourceRevision, ledger.revision);
    expect(updated.value?.observedTotal, Decimal.parse('9.00'));

    final calls = runner.calls;
    var notifications = 0;
    queries.addListener(() => notifications++);
    queries.setToday(DateTime.utc(2027, 5, 16));
    expect(runner.calls, calls);
    expect(notifications, 1);
    final rolled = queries.read(
      ComparedWithUsualQuery(month: _may, kind: CategoryKind.expense),
    );
    expect(rolled.state, AnalysisQueryState.ready);
    expect(rolled.value?.elapsedDayCount, 16);
    expect(
      rolled.value?.observedWindow,
      DateRange(_may, DateTime.utc(2027, 5, 17)),
    );
  });

  test('movingEarliestDuringPendingRefreshKeepsUsualCoherent', () async {
    final setup = setupAnalysis();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;
    _populateStandard(ledger);
    await settle(runner, ledger);

    final revision = ledger.revision;
    final settled = queries.read(
      ComparedWithUsualQuery(month: _may, kind: CategoryKind.expense),
    );
    expect(settled.sourceRevision, revision);
    expect(settled.value?.state, ComparedWithUsualState.available);

    for (final id in ledger.state.entries.keys.toList()) {
      final entry = ledger.state.entries[id]!;
      if (entry.date.isBefore(DateTime.utc(2027, 3, 1))) {
        ledger.commands.deleteEntry(id);
      }
    }

    final retained = queries.read(
      ComparedWithUsualQuery(month: _may, kind: CategoryKind.expense),
    );
    expect(retained.state, AnalysisQueryState.loading);
    expect(retained.value, settled.value);
    expect(retained.sourceRevision, revision);

    final freshMonth = queries.read(
      MonthCompletenessQuery(month: DateTime.utc(2027, 1, 15)),
    );
    expect(freshMonth.state, AnalysisQueryState.ready);
    expect(freshMonth.sourceRevision, ledger.revision);
    expect(freshMonth.value?.state, PeriodCompleteness.preRecord);
    expect(retained.sourceRevision, isNot(freshMonth.sourceRevision));

    await settle(runner, ledger);
    final accepted = queries.read(
      ComparedWithUsualQuery(month: _may, kind: CategoryKind.expense),
    );
    expect(accepted.sourceRevision, ledger.revision);
    expect(accepted.value?.firstRecordMonth, DateTime.utc(2027, 3, 1));
    expect(accepted.value?.state, ComparedWithUsualState.notEnoughData);
  });

  test('futureUsualIsUnavailableWithoutFailingOtherReads', () async {
    final setup = setupAnalysis();
    _populateStandard(setup.ledger);
    await settle(setup.runner, setup.ledger);
    final queries = setup.queries;

    final future = queries.read(
      ComparedWithUsualQuery(
        month: DateTime.utc(2027, 6, 1),
        kind: CategoryKind.expense,
      ),
    );
    expect(future.state, AnalysisQueryState.ready);
    expect(future.value?.state, ComparedWithUsualState.notEnoughData);

    final period = queries.read(
      PeriodQuery(window: DateRange(_may, DateTime.utc(2027, 6, 1))),
    );
    expect(period.state, AnalysisQueryState.ready);
    expect(period.value?.spent, Decimal.parse('77.00'));
  });
}
