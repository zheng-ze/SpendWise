import 'package:analysis/queries/biggest_entries_query.dart';
import 'package:analysis/queries/by_account_query.dart';
import 'package:analysis/summaries/biggest_entries.dart';
import 'package:analysis/summaries/by_account.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'support/evaluate.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _firstEntryID = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const _secondEntryID = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';

final _today = DateTime.utc(2027, 4, 7);
final _april = DateRange(DateTime.utc(2027, 4, 1), DateTime.utc(2027, 5, 1));
final _offsetApril = DateRange(
  DateTime.utc(2027, 4, 1, 9, 30),
  DateTime.utc(2027, 5, 1, 17),
);

Entry _expense(String id, String amount, DateTime date) => Entry(
  id: id,
  amount: Decimal.parse(amount),
  name: 'lunch',
  sourceID: _checkingID,
  categoryID: _foodID,
  date: date,
);

LedgerState _setup() {
  final state = LedgerState();
  state.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  state.addCategory(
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
  state.addEntry(_expense(_firstEntryID, '-13.50', DateTime.utc(2027, 4, 3)));
  return state;
}

void main() {
  test('biggest entries query equals the summary over the same window', () {
    final state = _setup();

    final result = evaluate(
      BiggestEntriesQuery(window: _april),
      state,
      today: _today,
    );

    expect(result, biggestEntries(ledger: state, window: _april));
    expect(result, isNotEmpty);
  });

  test('biggest entries equivalent windows are equal queries', () {
    expect(
      BiggestEntriesQuery(window: _offsetApril),
      BiggestEntriesQuery(window: _april),
    );
  });

  test('biggest entries recompute after a ledger change', () {
    final state = _setup();
    final query = BiggestEntriesQuery(window: _april);
    final first = evaluate(query, state, today: _today);

    state.addEntry(
      _expense(_secondEntryID, '-99.00', DateTime.utc(2027, 4, 5)),
    );
    final after = evaluate(query, state, today: _today);

    expect(after, isNot(first));
    expect(after.first.amount, Decimal.parse('99.00'));
  });

  test('by account query equals the summary over the same window', () {
    final state = _setup();

    final result = evaluate(
      ByAccountQuery(window: _april),
      state,
      today: _today,
    );

    expect(result, byAccount(ledger: state, window: _april));
    expect(result.totalSpent, Decimal.parse('13.50'));
  });

  test('by account equivalent windows are equal queries', () {
    expect(
      ByAccountQuery(window: _offsetApril),
      ByAccountQuery(window: _april),
    );
  });

  test('by account recomputes after a ledger change', () {
    final state = _setup();
    final query = ByAccountQuery(window: _april);

    state.addEntry(
      _expense(_secondEntryID, '-99.00', DateTime.utc(2027, 4, 5)),
    );

    expect(
      evaluate(query, state, today: _today).totalSpent,
      Decimal.parse('112.50'),
    );
  });

  test('by account reversed window throws', () {
    final reversed = DateRange(
      DateTime.utc(2027, 5, 1),
      DateTime.utc(2027, 4, 1),
    );

    expect(
      () => evaluate(ByAccountQuery(window: reversed), _setup(), today: _today),
      throwsArgumentError,
    );
  });
}
