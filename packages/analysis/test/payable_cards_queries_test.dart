import 'package:analysis/queries/card_statement_query.dart';
import 'package:analysis/queries/payable_cards_query.dart';
import 'package:analysis/summaries/payable_cards.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

const _categoryID = '00000000-0000-4000-8000-0000000000c1';
const _incomeCategoryID = '00000000-0000-4000-8000-0000000000c2';
const _defaultStatementDay = 10;
final _may15 = DateTime.utc(2027, 5, 15);
final _owedDate = DateTime.utc(2027, 1, 1);

void _addCategories(LedgerState state) {
  state.addCategory(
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
  state.addCategory(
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

void _charge(LedgerState state, int accountN, String amount, DateTime date) {
  _entryCounter++;
  state.addEntry(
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
  LedgerState state,
  int n, {
  String? name,
  int statementDay = _defaultStatementDay,
  String owed = '-50.00',
}) {
  state.addAccount(_account(n, name: name, statementDay: statementDay));
  _charge(state, n, owed, _owedDate);
}

LedgerState _setup() {
  final state = LedgerState();
  _addCategories(state);
  return state;
}

List<PayableCard> _cards(LedgerState state, {DateTime? today}) {
  return evaluate(const PayableCardsQuery(), state, today: today ?? _may15);
}

List<int> _idNumbers(List<PayableCard> cards) => [
  for (final card in cards) int.parse(card.statement.accountID.split('-').last),
];

void main() {
  setUp(() => _entryCounter = 0);

  test('listsOwingCardsByNearestCutAndMatchesCardStatement', () {
    final state = _setup();
    _addOwingCard(state, 1, statementDay: 20);
    _addOwingCard(state, 2, statementDay: 17);
    _addOwingCard(state, 3, statementDay: 10);

    final cards = _cards(state);

    expect(_idNumbers(cards), [2, 1, 3]);
    for (final card in cards) {
      final statement = evaluate(
        CardStatementQuery(accountID: card.statement.accountID),
        state,
        today: _may15,
      );
      expect(card.statement, statement);
    }
  });

  test('equalCutsOrderByNameThenID', () {
    final state = _setup();
    _addOwingCard(state, 3, name: 'Alpha');
    _addOwingCard(state, 2, name: 'Alpha');
    _addOwingCard(state, 1, name: 'Zeta');

    final cards = _cards(state);

    expect(_idNumbers(cards), [2, 3, 1]);
    expect(cards.map((card) => card.accountName), ['Alpha', 'Alpha', 'Zeta']);
  });

  test('binnedCardAndCardWithoutStatementDayAreExcluded', () {
    final state = _setup();
    _addOwingCard(state, 1);
    _addOwingCard(state, 2);
    state.deleteAccount(testId(2));
    state.addAccount(_account(3, statementDay: null));
    _charge(state, 3, '-50.00', _owedDate);

    expect(_idNumbers(_cards(state)), [1]);
  });

  test('pocketIsNotListedAsACard', () {
    final state = _setup();
    _addOwingCard(state, 1);
    state.addAccount(_account(2, type: AccountType.savings));
    state.addPocket(SubPocket(id: testId(3), name: 'Goal'), testId(2));

    expect(_idNumbers(_cards(state)), [1]);
  });

  test('zeroPayableCardIsExcluded', () {
    final state = _setup();
    _addOwingCard(state, 1);
    _addOwingCard(state, 2, owed: '25.00');
    state.addAccount(_account(3));

    expect(_idNumbers(_cards(state)), [1]);
  });

  test('noEligibleCardGivesEmptyList', () {
    final state = _setup();
    state.addAccount(_account(1, type: AccountType.checking));

    expect(_cards(state), isEmpty);
  });

  test('onlyZeroPayableCardsGiveEmptyList', () {
    final state = _setup();
    state.addAccount(_account(1));
    _addOwingCard(state, 2, owed: '10.00');

    expect(_cards(state), isEmpty);
  });

  test('sixCardsAreAllReturnedWithNoCap', () {
    final state = _setup();
    for (var n = 1; n <= 6; n++) {
      _addOwingCard(state, n, statementDay: 16 + n);
    }

    expect(_idNumbers(_cards(state)), [1, 2, 3, 4, 5, 6]);
  });

  test('statementDayReportsNextMonthCutAndNeverZeroDays', () {
    final state = _setup();
    _addOwingCard(state, 1, statementDay: 15);

    final card = _cards(state).single;

    expect(card.statement.nextCut, DateTime.utc(2027, 6, 15));
    expect(card.daysToCut, 31);
  });

  test('dayBeforeTheCutGivesOneDay', () {
    final state = _setup();
    _addOwingCard(state, 1, statementDay: 15);

    final card = _cards(state, today: DateTime.utc(2027, 5, 14)).single;

    expect(card.statement.nextCut, DateTime.utc(2027, 5, 15));
    expect(card.daysToCut, 1);
  });

  test('decemberRollsTheCutIntoJanuary', () {
    final state = _setup();
    _addOwingCard(state, 1, statementDay: 10);

    final card = _cards(state, today: DateTime.utc(2027, 12, 20)).single;

    expect(card.statement.nextCut, DateTime.utc(2028, 1, 10));
    expect(card.daysToCut, 21);
  });

  test('statementDay28InFebruaryCutsOnTheTwentyEighth', () {
    final state = _setup();
    _addOwingCard(state, 1, statementDay: 28);

    final card = _cards(state, today: DateTime.utc(2027, 2, 10)).single;

    expect(card.statement.nextCut, DateTime.utc(2027, 2, 28));
    expect(card.daysToCut, 18);
  });

  test('checkingAndSavingsAccountsAreNeverListed', () {
    final state = _setup();
    state.addAccount(_account(1, type: AccountType.checking));
    state.addAccount(_account(2, type: AccountType.savings));
    _charge(state, 1, '-50.00', _owedDate);
    _charge(state, 2, '-50.00', _owedDate);

    expect(_cards(state), isEmpty);
  });

  test('chargeOnTheCutDateIsNotPayableAndDoesNotListTheCard', () {
    final state = _setup();
    final cutDate = DateTime.utc(2027, 5, 20);
    state.addAccount(_account(1, statementDay: 20));
    _charge(state, 1, '-100.00', cutDate);
    _addOwingCard(state, 2, statementDay: 20, owed: '-30.00');
    _charge(state, 2, '-100.00', cutDate);
    _charge(state, 2, '-100.00', cutDate.add(const Duration(days: 5)));

    final cards = _cards(state);

    expect(_idNumbers(cards), [2]);
    expect(cards.single.statement.payable, Decimal.parse('30.00'));
  });

  test('renamingTheCardRecomputesAccountName', () {
    final state = _setup();
    _addOwingCard(state, 1, name: 'Old');
    final before = _cards(state);

    state.updateAccount(_account(1, name: 'New'));
    final after = _cards(state);

    expect(before.single.accountName, 'Old');
    expect(after.single.accountName, 'New');
  });

  test('theDayDrivesDaysToCut', () {
    final state = _setup();
    _addOwingCard(state, 1, statementDay: 20);

    final before = _cards(state);
    final after = _cards(state, today: DateTime.utc(2027, 5, 16));

    expect(before.single.daysToCut, 5);
    expect(after.single.daysToCut, 4);
  });

  test('payableCardsCompareByValueAndDescribeThemselves', () {
    final state = _setup();
    _addOwingCard(state, 1, name: 'Old');
    final first = _cards(state).single;
    final second = _cards(state).single;
    state.updateAccount(_account(1, name: 'New'));
    final renamed = _cards(state).single;

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(renamed));
    expect(first.toString(), startsWith('PayableCard(accountName: Old, '));
    expect(first.toString(), endsWith('daysToCut: ${first.daysToCut})'));
  });
}
