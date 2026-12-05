import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

const _categoryID = '00000000-0000-4000-8000-0000000000c1';
final _may15 = DateTime.utc(2027, 5, 15);
final _may16 = DateTime.utc(2027, 5, 16);

({AnalysisQueries queries, Ledger ledger}) _setup() {
  final setup = setupAnalysis(today: _may15);
  setup.ledger.addCategory(
    TransactionCategory(
      id: _categoryID,
      name: 'Salary',
      kind: CategoryKind.income,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
  setup.ledger.addAccount(
    Account(id: testId(1), name: 'Cash', type: AccountType.cash),
  );
  setup.ledger.addAccount(
    Account(id: testId(2), name: 'Bank', type: AccountType.cash),
  );
  _deposit(setup.ledger, 1, testId(1), '100.00');
  return (queries: setup.queries, ledger: setup.ledger);
}

void _deposit(Ledger ledger, int n, String sourceID, String amount) {
  ledger.addEntry(
    Entry(
      id: testId(900 + n),
      amount: Decimal.parse(amount),
      name: 'deposit',
      sourceID: sourceID,
      categoryID: _categoryID,
      date: DateTime.utc(2027, 1, 1),
    ),
  );
}

void main() {
  final ids = {testId(1), testId(2)};

  test('valueEqualsDomainSafeToSpendForTheSameLedger', () {
    final setup = _setup();

    final result = setup.queries.readSafeToSpend(spendableAccountIDs: ids);

    final expected = safeToSpend(
      ledger: setup.ledger.state,
      spendableAccountIDs: ids,
      today: _may15,
    );
    expect(result.value, expected);
  });

  test('sameIdsAndRevisionReturnTheMemoizedValue', () {
    final setup = _setup();
    final first = setup.queries.readSafeToSpend(spendableAccountIDs: ids);

    final second = setup.queries.readSafeToSpend(spendableAccountIDs: ids);

    expect(identical(second, first), isTrue);
  });

  test('identityIgnoresIdOrder', () {
    final setup = _setup();
    final first = setup.queries.readSafeToSpend(
      spendableAccountIDs: {testId(1), testId(2)},
    );

    final second = setup.queries.readSafeToSpend(
      spendableAccountIDs: {testId(2), testId(1)},
    );

    expect(identical(second, first), isTrue);
  });

  test('newLedgerRevisionRecomputes', () {
    final setup = _setup();
    final before = setup.queries.readSafeToSpend(spendableAccountIDs: ids);

    _deposit(setup.ledger, 2, testId(2), '25.00');
    final after = setup.queries.readSafeToSpend(spendableAccountIDs: ids);

    expect(identical(after, before), isFalse);
    expect(
      after.value!.spendableBalance - before.value!.spendableBalance,
      Decimal.parse('25.00'),
    );
  });

  test('newTodayRecomputes', () {
    final setup = _setup();
    final before = setup.queries.readSafeToSpend(spendableAccountIDs: ids);

    setup.queries.setToday(_may16);
    final after = setup.queries.readSafeToSpend(spendableAccountIDs: ids);

    expect(identical(after, before), isFalse);
    expect(after.value!.window.start, _may16);
  });
}
