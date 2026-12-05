import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis/summaries/savings_rate.dart';
import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_savings_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

final DateTime _today = DateTime.utc(2026, 12, 5);
const int _year = 2026;
const int _monthCount = 12;
const int _lastIndex = 11;
final Decimal _baseRate = Decimal.fromInt(10);

DateTime _monthStart(int index) => DateTime.utc(_year, index + 1);

SavingsRateMonth _month(
  int index, {
  DateTime? start,
  PeriodCompleteness completeness = PeriodCompleteness.complete,
  Decimal? rate,
  bool withRate = true,
  int income = 100,
  int spending = 50,
}) {
  final monthStart = start ?? _monthStart(index);
  final nextStart = DateTime.utc(monthStart.year, monthStart.month + 1);
  return SavingsRateMonth(
    month: monthStart,
    window: DateRange(monthStart, nextStart),
    income: Decimal.fromInt(income),
    spending: Decimal.fromInt(spending),
    completeness: completeness,
    ratePercent: withRate ? (rate ?? _baseRate) : null,
  );
}

List<SavingsRateMonth> _months([
  Map<int, SavingsRateMonth> overrides = const {},
]) {
  return [for (var i = 0; i < _monthCount; i++) overrides[i] ?? _month(i)];
}

SavingsRate _read(
  List<SavingsRateMonth> months, {
  Decimal? average,
  int count = 1,
}) {
  return SavingsRate(
    endMonth: months.last.month,
    months: months,
    averageRatePercent: average,
    averagedMonthCount: count,
  );
}

List<TrendsSavingsBar> _bars(List<SavingsRateMonth> months) {
  return mapSavingsRate(_read(months), today: _today).bars;
}

String _qualifier(Map<int, SavingsRateMonth> overrides) {
  return mapSavingsRate(_read(_months(overrides)), today: _today).qualifier;
}

SavingsRateMonth _incomplete(int index, String rate) {
  return _month(
    index,
    completeness: PeriodCompleteness.incomplete,
    rate: Decimal.parse(rate),
  );
}

SavingsRateMonth _gap(int index, {int income = 0, int spending = 0}) {
  return _month(index, withRate: false, income: income, spending: spending);
}

String _name(int index) => formatMonthName(_monthStart(index));

void main() {
  group('bar status', () {
    MonthBarStatus lastStatus(SavingsRateMonth subject) {
      return _bars(_months({_lastIndex: subject})).last.status;
    }

    test('preRecord month is blank', () {
      final subject = _month(
        _lastIndex,
        completeness: PeriodCompleteness.preRecord,
      );
      expect(lastStatus(subject), MonthBarStatus.blank);
    });

    test('month starting after today is blank', () {
      final subject = _month(_lastIndex, start: DateTime.utc(_year + 1, 1));
      expect(lastStatus(subject), MonthBarStatus.blank);
    });

    test('incomplete month without a rate is blank', () {
      final subject = _month(
        _lastIndex,
        completeness: PeriodCompleteness.incomplete,
        withRate: false,
      );
      expect(lastStatus(subject), MonthBarStatus.blank);
    });

    test('complete month without a rate is a gap', () {
      expect(lastStatus(_gap(_lastIndex)), MonthBarStatus.gap);
    });

    test('incomplete month with a rate is incomplete', () {
      expect(
        lastStatus(_incomplete(_lastIndex, '5')),
        MonthBarStatus.incomplete,
      );
    });

    test('complete month with a rate is a value', () {
      expect(lastStatus(_month(_lastIndex)), MonthBarStatus.value);
    });
  });

  test('selected index is the last month', () {
    final mapped = mapSavingsRate(_read(_months()), today: _today);
    expect(mapped.selectedIndex, 11);
  });

  group('bar value and label', () {
    TrendsSavingsBar lastBar(SavingsRateMonth subject) {
      return _bars(_months({_lastIndex: subject})).last;
    }

    test('negative rate clamps to zero and labels the signed rate', () {
      final bar = lastBar(_month(_lastIndex, rate: Decimal.parse('-12.34')));
      expect(bar.value, 0);
      expect(
        bar.semanticLabel,
        '${formatMonthNameYear(_monthStart(_lastIndex))} -12.3%',
      );
    });

    test('rate above 100 clamps to 100', () {
      final bar = lastBar(_month(_lastIndex, rate: Decimal.parse('140')));
      expect(bar.value, 100);
    });

    test('rate inside the range is kept', () {
      final bar = lastBar(_month(_lastIndex, rate: Decimal.parse('42.5')));
      expect(bar.value, 42.5);
    });

    test('missing rate has value zero and a No rate label', () {
      final bar = lastBar(_gap(_lastIndex));
      expect(bar.value, 0);
      expect(
        bar.semanticLabel,
        '${formatMonthNameYear(_monthStart(_lastIndex))} No rate',
      );
    });

    test('label is the month initial', () {
      expect(_bars(_months()).first.label, formatMonthInitial(_monthStart(0)));
    });
  });

  group('average headline', () {
    TrendsSavingsRate headline({Decimal? average, int count = 3}) {
      final read = _read(_months(), average: average, count: count);
      return mapSavingsRate(read, today: _today);
    }

    test('value is Unavailable without an average', () {
      expect(headline().averageValue, 'Unavailable');
    });

    test('value is the one-decimal percent', () {
      final mapped = headline(average: Decimal.parse('12.34'));
      expect(mapped.averageValue, '12.3%');
    });

    test('sublabel is singular for one month', () {
      expect(headline(count: 1).averageSublabel, '1 complete month');
    });

    test('sublabel is plural for several months', () {
      expect(headline(count: 4).averageSublabel, '4 complete months');
    });

    test('kind is expense for a negative average', () {
      final mapped = headline(average: Decimal.parse('-1'));
      expect(mapped.averageKind, AmountKind.expense);
    });

    test('kind is income for a positive average', () {
      final mapped = headline(average: Decimal.parse('1'));
      expect(mapped.averageKind, AmountKind.income);
    });

    test('kind is income without an average', () {
      expect(headline().averageKind, AmountKind.income);
    });
  });

  group('qualifier', () {
    test('one incomplete month names its rate', () {
      final text = _qualifier({10: _incomplete(10, '5')});
      expect(
        text,
        '${_name(10)} 5.0% is incomplete and stays out of the average.',
      );
    });

    test('two incomplete months are joined with and', () {
      final text = _qualifier({
        9: _incomplete(9, '5'),
        10: _incomplete(10, '-2'),
      });
      expect(
        text,
        '${_name(9)} 5.0% and ${_name(10)} -2.0% are incomplete and stay out '
        'of the average.',
      );
    });

    test('one gap month with no income and no spending has no records', () {
      final text = _qualifier({4: _gap(4)});
      expect(text, '${_name(4)} has no records.');
    });

    test('several gap months with no records share one sentence', () {
      final text = _qualifier({3: _gap(3), 4: _gap(4)});
      expect(text, '${_name(3)} and ${_name(4)} have no records.');
    });

    test('one gap month with spending has no income', () {
      final text = _qualifier({4: _gap(4, spending: 20)});
      expect(text, '${_name(4)} has no income.');
    });

    test('several gap months with spending have no income', () {
      final text = _qualifier({
        3: _gap(3, spending: 20),
        4: _gap(4, spending: 30),
      });
      expect(text, '${_name(3)} and ${_name(4)} have no income.');
    });

    test('three listed months use commas and a final and', () {
      final text = _qualifier({2: _gap(2), 3: _gap(3), 4: _gap(4)});
      expect(text, '${_name(2)}, ${_name(3)} and ${_name(4)} have no records.');
    });

    test('default sentence applies when nothing is excluded', () {
      expect(
        _qualifier({}),
        'Complete months with income make up the average.',
      );
    });

    test('sentences are joined by a space', () {
      final text = _qualifier({
        9: _incomplete(9, '5'),
        3: _gap(3),
        4: _gap(4, spending: 20),
      });
      expect(
        text,
        '${_name(9)} 5.0% is incomplete and stays out of the average. '
        '${_name(3)} has no records. ${_name(4)} has no income.',
      );
    });
  });

  group('no month has a rate', () {
    final unrated = [for (var i = 0; i < _monthCount; i++) _gap(i)];

    test('empty message is set', () {
      final mapped = mapSavingsRate(_read(unrated), today: _today);
      expect(mapped.emptyMessage, isNotNull);
    });

    test('empty message is absent when a month has a rate', () {
      final mapped = mapSavingsRate(_read(_months()), today: _today);
      expect(mapped.emptyMessage, isNull);
    });
  });
}
