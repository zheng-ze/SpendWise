import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';
import 'package:spendwise/ledger/analysis/summaries/month_spread.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _vaultID = '22222222-2222-2222-2222-222222222222';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _payID = '44444444-4444-4444-4444-444444444444';
const _hiddenID = '66666666-6666-6666-6666-666666666666';
const _planID = '77777777-7777-4777-8777-777777777777';
const _entryIDPrefix = 'e0000000-0000-0000-0000-';
const _entryIDDigits = 12;
const _planAmount = '-20';
const _monthsInSpread = 12;

final _today = DateTime.utc(2027, 5, 15);
final _endMonth = DateTime.utc(2027, 5, 1);
final _planAnchor = DateTime.utc(2027, 1, 10);
final _wholeWindow = DateRange(DateTime.utc(2026, 6, 1), DateTime.utc(2027, 6));

class _Book {
  _Book() {
    state.addAccount(
      Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
    );
    state.addAccount(
      Account(
        id: _vaultID,
        name: 'Vault',
        type: AccountType.savings,
        incomingTransfersAsExpenses: true,
      ),
    );
    state.addCategory(_category(_foodID, 'Food', CategoryKind.expense, true));
    state.addCategory(_category(_payID, 'Pay', CategoryKind.income, true));
    state.addCategory(
      _category(_hiddenID, 'Hidden', CategoryKind.expense, false),
    );
  }

  final LedgerState state = LedgerState();

  int _count = 0;

  Entry manual(String amount, DateTime date, {String? categoryID}) {
    _count++;
    final id =
        '$_entryIDPrefix${_count.toString().padLeft(_entryIDDigits, '0')}';
    final entry = Entry(
      id: id,
      amount: Decimal.parse(amount),
      name: 'manual',
      sourceID: _checkingID,
      categoryID: categoryID,
      date: date,
      includeInAnalysis: true,
    );
    state.addEntry(entry);
    return entry;
  }

  RecurringPlan plan({
    String? id,
    String amount = _planAmount,
    String? categoryID,
    String? destinationID,
    bool includeInAnalysis = true,
    DateTime? anchor,
  }) {
    final start = anchor ?? _planAnchor;
    final made = RecurringPlan(
      id: id ?? _planID,
      template: EntryTemplate(
        amount: Decimal.parse(amount),
        name: 'plan',
        categoryID: categoryID,
        sourceID: _checkingID,
        destinationID: destinationID,
        includeInAnalysis: includeInAnalysis,
      ),
      frequency: RecurrenceFrequency.monthly,
      anchor: start,
      lastResolvedDate: start.subtract(const Duration(days: 1)),
    );
    state.addPlan(made);
    state.resolvePlans(_today);
    return made;
  }

  Entry planEntry(DateTime date, {String planID = _planID}) {
    final id = OccurrenceID.make(planID, date);
    return state.entries.values.singleWhere((entry) => entry.id == id);
  }

  FixedVsFlexible read({DateTime? today, DateTime? endMonth}) {
    return fixedVsFlexible(
      items: Accounting.analysisItems(state),
      state: state,
      endMonth: endMonth ?? _endMonth,
      today: today ?? _today,
    );
  }
}

TransactionCategory _category(
  String id,
  String name,
  CategoryKind kind,
  bool includeInAnalysis,
) {
  return TransactionCategory(
    id: id,
    name: name,
    kind: kind,
    colorHex: '#000000',
    includeInAnalysis: includeInAnalysis,
    parentID: null,
    symbol: 'tag',
  );
}

Decimal _d(String value) => Decimal.parse(value);

void main() {
  test('planned sums plan expense entries up to and including today', () {
    final book = _Book()..plan();

    final result = book.read();

    expect(result.plannedRecurring, _d('100'));
    expect(result.window, _wholeWindow);
  });

  test('everyday plus planned equals total', () {
    final book = _Book()..plan();
    book.manual('-35.5', DateTime.utc(2027, 3, 3));

    final result = book.read();

    expect(result.total, _d('135.5'));
    expect(result.everyday, _d('35.5'));
    expect(result.everyday + result.plannedRecurring, result.total);
  });

  test('total equals the expense month spread slots', () {
    final book = _Book()..plan();
    book.manual('-12.25', DateTime.utc(2026, 7, 9));
    book.manual('-8', DateTime.utc(2027, 5, 2));
    final items = Accounting.analysisItems(book.state);

    final spread = monthSpread(
      items: items,
      endMonth: _endMonth,
      kind: CategoryKind.expense,
      firstRecordMonth: firstRecordMonth(book.state),
      today: _today,
    );
    final slotSum = spread.slots.fold(
      Decimal.zero,
      (sum, slot) => sum + slot.total,
    );

    expect(spread.slots, hasLength(_monthsInSpread));
    expect(book.read().total, slotSum);
  });

  test('manual entries are never planned', () {
    final book = _Book();
    book.manual(_planAmount, DateTime.utc(2027, 2, 10));

    final result = book.read();

    expect(result.total, _d('20'));
    expect(result.plannedRecurring, Decimal.zero);
    expect(result.everyday, _d('20'));
  });

  test('an edited plan entry counts at its edited amount', () {
    final book = _Book()..plan();
    final posted = book.planEntry(DateTime.utc(2027, 2, 10));
    book.state.updateEntry(
      Entry(
        id: posted.id,
        date: posted.date,
        amount: _d('-45'),
        name: posted.name,
        sourceID: _checkingID,
      ),
    );

    final result = book.read();

    expect(result.plannedRecurring, _d('125'));
    expect(result.total, _d('125'));
  });

  test('an entry of a plan whose first date was edited stays planned', () {
    final book = _Book()..plan(anchor: _today);
    final stored = book.state.plans.values.single;
    book.state.updatePlan(
      RecurringPlan(
        id: stored.id,
        template: stored.template,
        frequency: stored.frequency,
        anchor: DateTime.utc(2027, 5, 22),
        lastResolvedDate: stored.lastResolvedDate,
      ),
    );

    final result = book.read();

    expect(result.plannedRecurring, _d('20'));
    expect(result.everyday, Decimal.zero);
  });

  test('plan entries of an excluded category are in neither figure', () {
    final book = _Book()..plan(categoryID: _hiddenID);

    final result = book.read();

    expect(result.total, Decimal.zero);
    expect(result.plannedRecurring, Decimal.zero);
  });

  test('plan entries not included in analysis are in neither figure', () {
    final book = _Book()..plan(includeInAnalysis: false);

    final result = book.read();

    expect(result.total, Decimal.zero);
    expect(result.plannedRecurring, Decimal.zero);
  });

  test('income plan entries are never planned', () {
    final book = _Book()..plan(amount: '30', categoryID: _payID);

    final result = book.read();

    expect(result.total, Decimal.zero);
    expect(result.plannedRecurring, Decimal.zero);
  });

  test('a transfer plan into an expense holder counts as everyday', () {
    final book = _Book()..plan(amount: '50', destinationID: _vaultID);

    final result = book.read();

    expect(result.total, _d('250'));
    expect(result.plannedRecurring, Decimal.zero);
    expect(result.everyday, _d('250'));
  });

  test('months outside the window are left out', () {
    final book = _Book()..plan();
    book.manual('-9', DateTime.utc(2026, 5, 31));
    book.manual('-7', DateTime.utc(2026, 6, 1));
    book.manual('-3', DateTime.utc(2027, 6, 1));

    final result = book.read();

    expect(result.total, _d('107'));
    expect(result.plannedRecurring, _d('100'));
  });

  test('plan entries before the window are not planned', () {
    final book = _Book()..plan(anchor: DateTime.utc(2026, 1, 10));

    final result = book.read();

    expect(result.plannedRecurring, _d('240'));
    expect(result.total, _d('240'));
  });

  test('shares add to 100.0 and round half away from zero to a tenth', () {
    final book = _Book()..plan(amount: '-1');
    book.manual('-3.5', DateTime.utc(2027, 3, 3));

    final result = book.read();

    expect(result.plannedSharePercent, _d('58.8'));
    expect(result.everydaySharePercent, _d('41.2'));
    final sum =
        (result.plannedSharePercent ?? Decimal.zero) +
        (result.everydaySharePercent ?? Decimal.zero);
    expect(sum, _d('100'));
  });

  test('a share exactly halfway between tenths rounds away from zero', () {
    final book = _Book()..plan(amount: '-1');
    book.manual('-75', DateTime.utc(2027, 3, 3));

    final result = book.read();

    expect(result.plannedRecurring, _d('5'));
    expect(result.total, _d('80'));
    expect(result.plannedSharePercent, _d('6.3'));
    expect(result.everydaySharePercent, _d('93.7'));
  });

  test('shares are null when the total is zero', () {
    final result = _Book().read();

    expect(result.total, Decimal.zero);
    expect(result.plannedSharePercent, isNull);
    expect(result.everydaySharePercent, isNull);
  });

  test('a non-first-of-month end month is normalised to its month', () {
    final book = _Book()..plan();

    final result = book.read(endMonth: DateTime.utc(2027, 5, 20));

    expect(result.endMonth, _endMonth);
    expect(result.window, _wholeWindow);
  });

  test('results with equal fields are equal', () {
    final book = _Book()..plan();

    expect(book.read(), book.read());
    expect(book.read().hashCode, book.read().hashCode);
  });
}
