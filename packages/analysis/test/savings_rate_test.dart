import 'package:analysis/insights/completeness.dart';
import 'package:analysis/summaries/month_spread.dart';
import 'package:analysis/summaries/savings_rate.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

const _entryIDPrefix = 'e0000000-0000-0000-0000-';
const _entryIDDigits = 12;
const _monthsInSpread = 12;

final _today = DateTime.utc(2027, 5, 15);
final _endMonth = DateTime.utc(2027, 5, 1);

class _Book {
  _Book() {
    state.addAccount(
      Account(id: checkingID, name: 'Checking', type: AccountType.checking),
    );
    state.addAccount(
      Account(id: savingsID, name: 'Savings', type: AccountType.savings),
    );
    state.addCategory(
      testCategory(
        id: foodID,
        name: 'Food',
        kind: CategoryKind.expense,
        includeInAnalysis: true,
      ),
    );
    state.addCategory(
      testCategory(
        id: payID,
        name: 'Pay',
        kind: CategoryKind.income,
        includeInAnalysis: true,
      ),
    );
    state.addCategory(
      testCategory(
        id: hiddenID,
        name: 'Hidden',
        kind: CategoryKind.expense,
        includeInAnalysis: false,
      ),
    );
  }

  final LedgerState state = LedgerState();

  int _count = 0;

  void income(String amount, DateTime date) {
    _add(amount, date, categoryID: payID);
  }

  void spend(String amount, DateTime date, {String categoryID = foodID}) {
    _add('-$amount', date, categoryID: categoryID);
  }

  void transfer(String amount, DateTime date) {
    _add(amount, date, destinationID: savingsID);
  }

  void _add(
    String amount,
    DateTime date, {
    String? categoryID,
    String? destinationID,
  }) {
    _count++;
    final id =
        '$_entryIDPrefix${_count.toString().padLeft(_entryIDDigits, '0')}';
    state.addEntry(
      Entry(
        id: id,
        amount: Decimal.parse(amount),
        name: 'entry',
        sourceID: checkingID,
        destinationID: destinationID,
        categoryID: categoryID,
        date: date,
        includeInAnalysis: true,
      ),
    );
  }

  List<AnalysisItem> get items => Accounting.analysisItems(state);

  SavingsRate read({DateTime? today, DateTime? endMonth}) {
    return savingsRate(
      items: items,
      endMonth: endMonth ?? _endMonth,
      firstRecordMonth: firstRecordMonth(state),
      today: today ?? _today,
    );
  }

  MonthSpread spread(CategoryKind kind) {
    return monthSpread(
      items: items,
      endMonth: _endMonth,
      kind: kind,
      firstRecordMonth: firstRecordMonth(state),
      today: _today,
    );
  }
}

SavingsRateMonth _month(SavingsRate result, int year, int month) {
  return result.months.singleWhere(
    (entry) => entry.month == DateTime.utc(year, month, 1),
  );
}

void main() {
  test('rateIsIncomeMinusSpendingOverIncomeAsPercent', () {
    final book = _Book();
    book.income('200', DateTime.utc(2027, 3, 2));
    book.spend('50', DateTime.utc(2027, 3, 9));

    final march = _month(book.read(), 2027, 3);

    expect(march.income, dec('200'));
    expect(march.spending, dec('50'));
    expect(march.ratePercent, dec('75'));
  });

  test('rateIsOneHundredWhenThereIsNoSpending', () {
    final book = _Book();
    book.income('200', DateTime.utc(2027, 3, 2));

    expect(_month(book.read(), 2027, 3).ratePercent, dec('100'));
  });

  test('rateIsNegativeWhenSpendingExceedsIncome', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 3, 2));
    book.spend('150', DateTime.utc(2027, 3, 9));

    final march = _month(book.read(), 2027, 3);

    expect(march.ratePercent, dec('-50'));
    expect(march.completeness, PeriodCompleteness.complete);
  });

  test('spendingWithZeroIncomeIsAGapOutsideTheAverage', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 2, 2));
    book.spend('30', DateTime.utc(2027, 3, 9));

    final result = book.read();

    expect(_month(result, 2027, 3).ratePercent, isNull);
    expect(result.averagedMonthCount, 1);
    expect(result.averageRatePercent, dec('100'));
  });

  test('monthWithNoRecordsIsAGap', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 1, 2));
    book.income('100', DateTime.utc(2027, 3, 2));

    final february = _month(book.read(), 2027, 2);

    expect(february.ratePercent, isNull);
    expect(february.income, Decimal.zero);
    expect(february.spending, Decimal.zero);
  });

  test('monthBeforeTheFirstRecordIsAGapOutsideTheAverage', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 3, 2));

    final result = book.read();
    final december = _month(result, 2026, 12);

    expect(december.completeness, PeriodCompleteness.preRecord);
    expect(december.ratePercent, isNull);
    expect(result.averagedMonthCount, 1);
  });

  test('incompleteCurrentMonthHasARateButStaysOutOfTheAverage', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 4, 2));
    book.spend('40', DateTime.utc(2027, 4, 9));
    book.income('100', DateTime.utc(2027, 5, 2));
    book.spend('10', DateTime.utc(2027, 5, 9));

    final result = book.read();
    final may = _month(result, 2027, 5);

    expect(may.completeness, PeriodCompleteness.incomplete);
    expect(may.ratePercent, dec('90'));
    expect(result.averagedMonthCount, 1);
    expect(result.averageRatePercent, dec('60'));
  });

  test('futureMonthWithCommittedIncomeIsIncompleteAndStaysOut', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 4, 2));
    book.income('100', DateTime.utc(2027, 7, 2));

    final result = book.read(endMonth: DateTime.utc(2027, 7, 1));
    final july = _month(result, 2027, 7);

    expect(july.completeness, PeriodCompleteness.incomplete);
    expect(july.ratePercent, dec('100'));
    expect(result.averagedMonthCount, 1);
  });

  test('averageIsTheMeanOfMonthlyRatesOverCompleteNonGapMonths', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 2, 2));
    book.spend('40', DateTime.utc(2027, 2, 9));
    book.income('1000', DateTime.utc(2027, 3, 2));
    book.spend('1000', DateTime.utc(2027, 3, 9));

    final result = book.read();

    expect(result.averagedMonthCount, 2);
    expect(result.averageRatePercent, dec('30'));
  });

  test('averageIsNullWhenNoMonthQualifies', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 5, 2));

    final result = book.read();

    expect(result.averageRatePercent, isNull);
    expect(result.averagedMonthCount, 0);
  });

  test('repeatingMeanDoesNotThrow', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 2, 2));
    book.income('100', DateTime.utc(2027, 3, 2));
    book.spend('50', DateTime.utc(2027, 3, 9));
    book.income('100', DateTime.utc(2027, 4, 2));
    book.spend('50', DateTime.utc(2027, 4, 9));

    final result = book.read();
    final average = result.averageRatePercent;

    expect(result.averagedMonthCount, 3);
    expect(average, isNotNull);
    expect(average, greaterThan(dec('66.66')));
    expect(average, lessThan(dec('66.67')));
  });

  test('monthsCoverTwelveMonthsAndAreUnmodifiable', () {
    final result = _Book().read();

    expect(result.months, hasLength(_monthsInSpread));
    expect(result.endMonth, _endMonth);
    expect(result.months.last.month, _endMonth);
    expect(result.months.removeLast, throwsUnsupportedError);
  });

  test('incomeAndSpendingEqualTheMonthSpreadSlots', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 3, 2));
    book.income('25', DateTime.utc(2027, 4, 2));
    book.spend('40', DateTime.utc(2027, 3, 9));
    book.spend('15', DateTime.utc(2027, 5, 9));

    final result = book.read();
    final incomeSlots = book.spread(CategoryKind.income).slots;
    final expenseSlots = book.spread(CategoryKind.expense).slots;

    for (var index = 0; index < _monthsInSpread; index++) {
      expect(result.months[index].month, incomeSlots[index].month);
      expect(result.months[index].income, incomeSlots[index].total);
      expect(result.months[index].spending, expenseSlots[index].total);
    }
  });

  test('plainTransferBetweenAccountsDoesNotChangeTheRate', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 3, 2));
    book.spend('40', DateTime.utc(2027, 3, 9));
    final before = book.read();

    book.transfer('500', DateTime.utc(2027, 3, 12));

    expect(book.read(), before);
  });

  test('excludedCategoryIsLeftOut', () {
    final book = _Book();
    book.income('100', DateTime.utc(2027, 3, 2));
    book.spend('40', DateTime.utc(2027, 3, 9));
    final before = book.read();

    book.spend('900', DateTime.utc(2027, 3, 10), categoryID: hiddenID);

    expect(book.read(), before);
  });
}
