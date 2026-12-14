import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/queries/biggest_entries_query.dart';
import 'package:spendwise/ledger/analysis/queries/by_account_query.dart';
import 'package:spendwise/ledger/analysis/queries/period_query.dart';
import 'package:spendwise/ledger/analysis/summaries/biggest_entries.dart';
import 'package:spendwise/ledger/analysis/summaries/by_account.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _firstEntryID = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const _secondEntryID = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';

final _today = DateTime.utc(2027, 4, 7);
final _april = DateRange(DateTime.utc(2027, 4, 1), DateTime.utc(2027, 5, 1));

Entry _expense(String id, String amount, DateTime date) => Entry(
  id: id,
  amount: Decimal.parse(amount),
  name: 'lunch',
  sourceID: _checkingID,
  categoryID: _foodID,
  date: date,
);

({Ledger ledger, AnalysisQueries queries}) _setup() {
  final ledger = Ledger();
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  ledger.commands.addCategory(
    TransactionCategory(
      id: _foodID,
      name: 'Food',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
  ledger.commands.addEntry(
    _expense(_firstEntryID, '-13.50', DateTime.utc(2027, 4, 3)),
  );
  final cache = AnalysisCache(
    runner: (_) => Completer<List<AnalysisItem>>().future,
  );
  final queries = AnalysisQueries(ledger: ledger, cache: cache, today: _today);
  addTearDown(() async {
    queries.dispose();
    cache.dispose();
  });
  return (ledger: ledger, queries: queries);
}

void main() {
  test('readBiggestEntriesIsReadyWhileMixedReadsArePending', () {
    final setup = _setup();

    final mixed = setup.queries.read(PeriodQuery(window: _april));
    final result = setup.queries.read(BiggestEntriesQuery(window: _april));

    expect(mixed.state, AnalysisQueryState.loading);
    expect(result.state, AnalysisQueryState.ready);
    expect(result.sourceRevision, setup.ledger.revision);
    expect(
      result.value,
      biggestEntries(ledger: setup.ledger.state, window: _april),
    );
    expect(result.value, isNotEmpty);
  });

  test('equivalentWindowsReuseMemoAndLedgerChangeRecomputes', () {
    final setup = _setup();
    final offsetWindow = DateRange(
      DateTime.utc(2027, 4, 1, 9, 30),
      DateTime.utc(2027, 5, 1, 17),
    );

    final first = setup.queries.read(BiggestEntriesQuery(window: _april));
    final equivalent = setup.queries.read(
      BiggestEntriesQuery(window: offsetWindow),
    );
    expect(identical(equivalent, first), isTrue);

    setup.ledger.commands.addEntry(
      _expense(_secondEntryID, '-99.00', DateTime.utc(2027, 4, 5)),
    );
    final after = setup.queries.read(BiggestEntriesQuery(window: _april));

    expect(identical(after, first), isFalse);
    expect(after.sourceRevision, setup.ledger.revision);
    expect(after.value?.first.amount, Decimal.parse('99.00'));
  });

  test('readByAccountIsReadyWhileMixedReadsArePending', () {
    final setup = _setup();

    final mixed = setup.queries.read(PeriodQuery(window: _april));
    final result = setup.queries.read(ByAccountQuery(window: _april));

    expect(mixed.state, AnalysisQueryState.loading);
    expect(result.state, AnalysisQueryState.ready);
    expect(result.sourceRevision, setup.ledger.revision);
    expect(result.value, byAccount(ledger: setup.ledger.state, window: _april));
    expect(result.value?.totalSpent, Decimal.parse('13.50'));
  });

  test('byAccountEquivalentWindowsReuseMemoAndLedgerChangeRecomputes', () {
    final setup = _setup();
    final offsetWindow = DateRange(
      DateTime.utc(2027, 4, 1, 9, 30),
      DateTime.utc(2027, 5, 1, 17),
    );

    final first = setup.queries.read(ByAccountQuery(window: _april));
    final equivalent = setup.queries.read(ByAccountQuery(window: offsetWindow));
    expect(identical(equivalent, first), isTrue);

    setup.ledger.commands.addEntry(
      _expense(_secondEntryID, '-99.00', DateTime.utc(2027, 4, 5)),
    );
    final after = setup.queries.read(ByAccountQuery(window: _april));

    expect(identical(after, first), isFalse);
    expect(after.sourceRevision, setup.ledger.revision);
    expect(after.value?.totalSpent, Decimal.parse('112.50'));
  });

  test('byAccountReversedWindowFailsOnlyItsOwnIdentityAndStaysFailed', () {
    final setup = _setup();
    final reversed = DateRange(
      DateTime.utc(2027, 5, 1),
      DateTime.utc(2027, 4, 1),
    );

    final failed = setup.queries.read(ByAccountQuery(window: reversed));
    expect(failed.state, AnalysisQueryState.failed);
    expect(failed.value, isNull);
    expect(
      setup.queries.read(ByAccountQuery(window: _april)).state,
      AnalysisQueryState.ready,
    );
    expect(
      setup.queries.read(BiggestEntriesQuery(window: _april)).state,
      AnalysisQueryState.ready,
    );

    unawaited(setup.queries.retry());

    expect(
      setup.queries.read(ByAccountQuery(window: reversed)).state,
      AnalysisQueryState.failed,
    );
  });
}
