import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/summaries/day_of_week_pattern.dart';

import '../support/entry_ids.dart';
import '../support/ledger_fixtures.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _savingsID = '22222222-2222-2222-2222-222222222222';
const _flaggedID = '77777777-7777-7777-7777-777777777777';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _payID = '44444444-4444-4444-4444-444444444444';
const _hiddenID = '66666666-6666-6666-6666-666666666666';
const _saturdayAmount = '171.60';
const _fridayAmount = '100.00';
const _daysInWeek = 7;

const _acMonths = [
  (2025, 11),
  (2025, 12),
  (2026, 1),
  (2026, 2),
  (2026, 3),
  (2026, 4),
  (2026, 5),
  (2026, 6),
  (2026, 7),
  (2026, 9),
  (2026, 10),
];

final _acWindow = DateRange(
  DateTime.utc(2025, 11, 1),
  DateTime.utc(2026, 11, 1),
);
final _acToday = DateTime.utc(2026, 10, 3);
final _augustDate = DateTime.utc(2026, 8, 12);
final _januaryWindow = DateRange(
  DateTime.utc(2027, 1, 1),
  DateTime.utc(2027, 2, 1),
);
final _januaryEnd = DateTime.utc(2027, 1, 31);
final _twoWeekWindow = DateRange(
  DateTime.utc(2027, 1, 1),
  DateTime.utc(2027, 1, 15),
);
final _threeWeekWindow = DateRange(
  DateTime.utc(2027, 1, 1),
  DateTime.utc(2027, 1, 22),
);
final _firstFriday = DateTime.utc(2027, 1, 1);
final _firstMonday = DateTime.utc(2027, 1, 4);
final _firstWednesday = DateTime.utc(2027, 1, 6);

class _Book {
  _Book() {
    state.addAccount(
      Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
    );
    state.addAccount(
      Account(id: _savingsID, name: 'Savings', type: AccountType.savings),
    );
    state.addAccount(
      Account(
        id: _flaggedID,
        name: 'Flagged',
        type: AccountType.savings,
        incomingTransfersAsExpenses: true,
      ),
    );
    state.addCategory(testCategory(id: _foodID, name: 'Food'));
    state.addCategory(
      testCategory(id: _payID, name: 'Pay', kind: CategoryKind.income),
    );
    state.addCategory(
      testCategory(id: _hiddenID, name: 'Hidden', includeInAnalysis: false),
    );
  }

  final LedgerState state = LedgerState();

  int _count = 0;

  String spend(String amount, DateTime date, {String categoryID = _foodID}) {
    return _add('-$amount', date, categoryID: categoryID);
  }

  String income(String amount, DateTime date) {
    return _add(amount, date, categoryID: _payID);
  }

  String transfer(
    String amount,
    DateTime date, {
    String destinationID = _savingsID,
  }) {
    return _add(amount, date, destinationID: destinationID);
  }

  String _add(
    String amount,
    DateTime date, {
    String? categoryID,
    String? destinationID,
  }) {
    _count++;
    final id = entryIDFor(_count);
    state.addEntry(
      Entry(
        id: id,
        amount: Decimal.parse(amount),
        name: 'entry',
        sourceID: _checkingID,
        destinationID: destinationID,
        categoryID: categoryID,
        date: date,
        includeInAnalysis: true,
      ),
    );
    return id;
  }

  DayOfWeekPattern read({
    required DateRange window,
    required DateTime today,
    LedgerState? ledger,
  }) {
    return dayOfWeekPattern(
      items: Accounting.analysisItems(state),
      ledger: ledger ?? state,
      window: window,
      today: today,
    );
  }
}

DateTime _firstWeekday(int year, int month, int weekday) {
  var day = DateTime.utc(year, month, 1);
  while (day.weekday != weekday) {
    day = day.add(const Duration(days: 1));
  }
  return day;
}

_Book _acBook() {
  final book = _Book();
  for (final (year, month) in _acMonths) {
    book.spend(_saturdayAmount, _firstWeekday(year, month, DateTime.saturday));
    book.spend(_fridayAmount, _firstWeekday(year, month, DateTime.friday));
  }
  book.spend(_saturdayAmount, DateTime.utc(2026, 10, 10));
  return book;
}

DayOfWeekPattern _readAc(_Book book) {
  return book.read(window: _acWindow, today: _acToday);
}

WeekdayAverage _on(DayOfWeekPattern result, int weekday) {
  return result.weekdays.singleWhere((entry) => entry.weekday == weekday);
}

Decimal _dec(String value) => Decimal.parse(value);

void main() {
  test('saturdayIsHighestOverTheRecordedDaysOfTheAcWindow', () {
    final result = _readAc(_acBook());

    final saturday = _on(result, DateTime.saturday);
    expect(saturday.dayCount, 44);
    expect(saturday.total, _dec('1887.60'));
    expect(saturday.average, _dec('42.90'));
    expect(result.highestWeekday, DateTime.saturday);
  });

  test('otherWeekdaysAverageOverTheirOwnRecordedDays', () {
    final result = _readAc(_acBook());

    final friday = _on(result, DateTime.friday);
    expect(friday.dayCount, 44);
    expect(friday.average, _dec('25.00'));
    for (final weekday in [DateTime.monday, DateTime.sunday]) {
      expect(_on(result, weekday).dayCount, 43);
      expect(_on(result, weekday).average, _dec('0.00'));
    }
  });

  test('resultListsSevenWeekdaysMondayFirstAndNormalizesWindow', () {
    final result = dayOfWeekPattern(
      items: const [],
      ledger: _acBook().state,
      window: DateRange(
        DateTime.utc(2025, 11, 1, 9),
        DateTime.utc(2026, 11, 1, 9),
      ),
      today: DateTime.utc(2026, 10, 3, 15, 30),
    );

    expect(result.weekdays.map((entry) => entry.weekday), [
      for (var index = 0; index < _daysInWeek; index++) DateTime.monday + index,
    ]);
    expect(result.window, _acWindow);
    expect(_on(result, DateTime.saturday).dayCount, 44);
  });

  test('transferOnlyAugustContributesItsDays', () {
    final book = _acBook()..transfer('5.00', _augustDate);

    final saturday = _on(_readAc(book), DateTime.saturday);

    expect(saturday.dayCount, 49);
    expect(saturday.average, _dec('38.52'));
  });

  test('excludedCategoryEntryMakesItsMonthContribute', () {
    final book = _acBook()..spend('5.00', _augustDate, categoryID: _hiddenID);

    final result = _readAc(book);

    expect(_on(result, DateTime.saturday).dayCount, 49);
    expect(_on(result, DateTime.saturday).total, _dec('1887.60'));
  });

  test('openingBalanceSystemEntryMakesItsMonthContribute', () {
    final book = _acBook();
    book.state.setOpeningBalance(_dec('50'), _checkingID, date: _augustDate);

    expect(_on(_readAc(book), DateTime.saturday).dayCount, 49);
  });

  test('binnedEntryDoesNotMakeItsMonthContribute', () {
    final book = _acBook();
    final id = book.spend('5.00', _augustDate);
    book.state.archiveEntry(id);

    expect(_on(_readAc(book), DateTime.saturday).dayCount, 44);
  });

  test('futureDatedEntryInTheCurrentMonthCountsDaysThroughToday', () {
    final book = _Book()..spend('9.00', DateTime.utc(2027, 1, 25));

    final result = book.read(
      window: _januaryWindow,
      today: DateTime.utc(2027, 1, 10, 15, 30),
    );

    expect(_on(result, DateTime.friday).dayCount, 2);
    expect(_on(result, DateTime.sunday).dayCount, 2);
    expect(_on(result, DateTime.monday).dayCount, 1);
    expect(_on(result, DateTime.monday).total, Decimal.zero);
  });

  test('windowEndingBeforeTodayCountsWholeMonths', () {
    final book = _Book()..spend('9.00', _firstFriday);

    final result = book.read(
      window: _twoWeekWindow,
      today: DateTime.utc(2027, 6, 1),
    );

    expect(result.weekdays.map((entry) => entry.dayCount), everyElement(2));
  });

  test('todayBeforeWindowStartGivesNoAverageAndNoHighestWeekday', () {
    final book = _Book()..spend('9.00', _firstFriday);

    final result = book.read(
      window: _januaryWindow,
      today: DateTime.utc(2026, 12, 31),
    );

    expect(result.weekdays.map((entry) => entry.average), everyElement(isNull));
    expect(result.weekdays.map((entry) => entry.dayCount), everyElement(0));
    expect(result.highestWeekday, isNull);
  });

  test('spendingInAMonthWithoutEntriesInTheLedgerIsExcluded', () {
    final spendingBook = _Book()..spend('9.00', _firstFriday);
    final ledgerBook = _Book()..spend('9.00', DateTime.utc(2027, 2, 5));

    final result = dayOfWeekPattern(
      items: Accounting.analysisItems(spendingBook.state),
      ledger: ledgerBook.state,
      window: DateRange(DateTime.utc(2027, 1, 1), DateTime.utc(2027, 3, 1)),
      today: _januaryEnd.add(const Duration(days: 60)),
    );

    expect(_on(result, DateTime.friday).total, Decimal.zero);
    expect(_on(result, DateTime.friday).dayCount, 4);
  });

  test('onlyExpensesAndTreatAsExpenseTransfersCountAsSpending', () {
    final book = _Book()
      ..spend('10.00', _firstFriday)
      ..transfer('40.00', _firstFriday, destinationID: _flaggedID)
      ..transfer('22.00', _firstFriday)
      ..income('300.00', _firstFriday)
      ..spend('7.00', _firstFriday, categoryID: _hiddenID);

    final friday = _on(
      book.read(window: _twoWeekWindow, today: _januaryEnd),
      DateTime.friday,
    );

    expect(friday.total, _dec('50.00'));
    expect(friday.average, _dec('25.00'));
  });

  test('averageRoundsToWholeCents', () {
    final thirds = _Book()..spend('10.00', _firstFriday);
    final halves = _Book()..spend('0.05', _firstFriday);

    final third = thirds.read(window: _threeWeekWindow, today: _januaryEnd);
    final half = halves.read(window: _twoWeekWindow, today: _januaryEnd);

    expect(_on(third, DateTime.friday).average, _dec('3.33'));
    expect(_on(half, DateTime.friday).average, _dec('0.03'));
  });

  test('tiedHighestAverageGoesToTheEarliestWeekday', () {
    final book = _Book()
      ..spend('5.00', _firstWednesday)
      ..spend('5.00', _firstMonday);

    final result = book.read(window: _twoWeekWindow, today: _januaryEnd);

    expect(result.highestWeekday, DateTime.monday);
  });

  test('noPositiveAverageGivesNoHighestWeekday', () {
    final book = _Book()..income('300.00', _firstFriday);

    final result = book.read(window: _twoWeekWindow, today: _januaryEnd);

    expect(_on(result, DateTime.friday).average, _dec('0.00'));
    expect(result.highestWeekday, isNull);
  });

  test('windowEndingBeforeItsStartThrows', () {
    final book = _Book();

    expect(
      () => book.read(
        window: DateRange(DateTime.utc(2027, 2, 1), DateTime.utc(2027, 1, 1)),
        today: _januaryEnd,
      ),
      throwsArgumentError,
    );
  });

  test('equalInputsGiveEqualImmutableResults', () {
    final first = _readAc(_acBook());
    final second = _readAc(_acBook());

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first.weekdays.first, second.weekdays.first);
    expect(first.weekdays.first.hashCode, second.weekdays.first.hashCode);
    expect(first.weekdays.first, isNot(first.weekdays.last));
    expect(first, isNot(_readAc(_Book())));
    expect(() => first.weekdays.clear(), throwsUnsupportedError);
  });
}
