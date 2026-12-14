import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/queries/payable_cards_query.dart';
import 'package:analysis/summaries/payable_cards.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:test_support/test_support.dart';

import 'analysis_test_support.dart';

const _categoryID = '00000000-0000-4000-8000-0000000000c1';
const _incomeCategoryID = '00000000-0000-4000-8000-0000000000c2';
const _defaultStatementDay = 10;
final _may15 = DateTime.utc(2027, 5, 15);
final _owedDate = DateTime.utc(2027, 1, 1);

void _addCategory(Ledger ledger) {
  ledger.commands.addCategory(
    TransactionCategory(
      id: _incomeCategoryID,
      name: 'Refund',
      kind: CategoryKind.income,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
  ledger.commands.addCategory(
    TransactionCategory(
      id: _categoryID,
      name: 'Food',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
}

Account _account(
  int n, {
  String? name,
  AccountType type = AccountType.card,
  int? statementDay = _defaultStatementDay,
}) => Account(
  id: testId(n),
  name: name ?? 'Account $n',
  type: type,
  statementDay: statementDay,
);

int _entryCounter = 0;

void _charge(Ledger ledger, int accountN, String amount, DateTime date) {
  _entryCounter++;
  ledger.commands.addEntry(
    Entry(
      id: testId(900 + _entryCounter),
      amount: Decimal.parse(amount),
      name: 'charge',
      sourceID: testId(accountN),
      categoryID: amount.startsWith('-') ? _categoryID : _incomeCategoryID,
      date: date,
    ),
  );
}

void _addOwingCard(
  Ledger ledger,
  int n, {
  String? name,
  int statementDay = _defaultStatementDay,
  String owed = '-50.00',
}) {
  ledger.commands.addAccount(
    _account(n, name: name, statementDay: statementDay),
  );
  _charge(ledger, n, owed, _owedDate);
}

({Ledger ledger, AnalysisQueries queries}) _setup({DateTime? today}) {
  final setup = setupAnalysis(today: today ?? _may15);
  _addCategory(setup.ledger);
  return (ledger: setup.ledger, queries: setup.queries);
}

List<PayableCard> _cards(AnalysisQueries queries) =>
    queries.read(const PayableCardsQuery()).value!;

void main() {
  setUp(() => _entryCounter = 0);

  test('isReadyWhileAnalysisPendingAndCarriesLedgerRevision', () {
    final setup = setupAnalysis(today: _may15);
    _addCategory(setup.ledger);
    _addOwingCard(setup.ledger, 1);

    final result = setup.queries.read(const PayableCardsQuery());

    expect(setup.runner.pending, isNotEmpty);
    expect(result.state, AnalysisQueryState.ready);
    expect(result.sourceRevision, setup.ledger.revision);
    expect(result.value, hasLength(1));
  });

  test('identicalSecondReadReusesTheMemo', () {
    final setup = _setup();
    _addOwingCard(setup.ledger, 1);

    final first = setup.queries.read(const PayableCardsQuery());

    expect(
      identical(setup.queries.read(const PayableCardsQuery()), first),
      isTrue,
    );
  });

  test('setTodayRecomputesDaysToCut', () {
    final setup = _setup();
    _addOwingCard(setup.ledger, 1, statementDay: 20);
    final before = _cards(setup.queries);

    setup.queries.setToday(DateTime.utc(2027, 5, 16));
    final after = _cards(setup.queries);

    expect(before.single.daysToCut, 5);
    expect(after.single.daysToCut, 4);
  });
}
