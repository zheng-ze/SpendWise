import 'package:analysis/insights/completeness.dart';
import 'package:analysis/queries/savings_rate_query.dart';
import 'package:analysis/summaries/savings_rate.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

const _monthsInSpread = 12;

final _today = DateTime.utc(2027, 5, 15);
final _endMonth = DateTime.utc(2027, 5, 1);
final _futureMonth = DateTime.utc(2027, 7, 1);
final _checkingID = testId(100);
final _payID = testId(101);
final _foodID = testId(102);

TransactionCategory _category(String id, CategoryKind kind) {
  return TransactionCategory(
    id: id,
    name: 'Category $id',
    kind: kind,
    colorHex: '#000000',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'tag',
  );
}

Entry _entry(int index, String categoryID, String amount, DateTime date) {
  return Entry(
    id: testId(1000 + index),
    amount: Decimal.parse(amount),
    name: 'entry',
    sourceID: _checkingID,
    categoryID: categoryID,
    date: date,
  );
}

LedgerState _populated() {
  final state = LedgerState();
  state.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  state.addCategory(_category(_payID, CategoryKind.income));
  state.addCategory(_category(_foodID, CategoryKind.expense));
  state.addEntry(_entry(0, _payID, '100.00', DateTime.utc(2027, 4, 2)));
  state.addEntry(_entry(1, _foodID, '-40.00', DateTime.utc(2027, 4, 9)));
  state.addEntry(_entry(2, _payID, '100.00', DateTime.utc(2027, 7, 2)));
  return state;
}

SavingsRate _expected(LedgerState state, DateTime endMonth) {
  return savingsRate(
    items: Accounting.analysisItems(state),
    endMonth: endMonth,
    firstRecordMonth: firstRecordMonth(state),
    today: _today,
  );
}

void main() {
  group('SavingsRateQuery', () {
    test('two dates in the same month are equal queries', () {
      final first = SavingsRateQuery(endMonth: _endMonth);
      final second = SavingsRateQuery(endMonth: DateTime.utc(2027, 5, 23));

      expect(second, first);
      expect(first.endMonth, _endMonth);
    });

    test('a future endpoint is accepted with incomplete committed income', () {
      final state = _populated();

      final result = evaluate(
        SavingsRateQuery(endMonth: _futureMonth),
        state,
        today: _today,
      );

      expect(result.months.length, _monthsInSpread);
      expect(result.months.last.month, _futureMonth);
      expect(result.months.last.income, Decimal.parse('100.00'));
      expect(result.months.last.completeness, PeriodCompleteness.incomplete);
      expect(result, _expected(state, _futureMonth));
    });

    test('the value equals the pure calculation on the same items', () {
      final state = _populated();

      final result = evaluate(
        SavingsRateQuery(endMonth: _endMonth),
        state,
        today: _today,
      );

      expect(result, _expected(state, _endMonth));
      expect(result.averagedMonthCount, greaterThan(0));
    });
  });
}
