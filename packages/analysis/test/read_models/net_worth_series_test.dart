import 'package:analysis/read_models/net_worth_series.dart';
import 'package:analysis/read_models/net_worth_series_computation.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

final String _checking = uuid(1);
final String _card = uuid(2);
final String _hidden = uuid(3);
final String _pocket = uuid(4);
final _today = DateTime.utc(2026, 10, 15);

Decimal _money(String value) => Decimal.parse(value);

LedgerState _ledger() {
  final state = LedgerState()
    ..addAccount(account(_checking, type: AccountType.checking));
  return state;
}

void _deposit(LedgerState state, DateTime date, String amount) {
  state.addEntry(
    entry(date: date, amount: _money(amount), sourceID: _checking),
  );
}

LedgerState _ledgerWith(Map<DateTime, String> deposits) {
  final state = _ledger();
  deposits.forEach((date, amount) => _deposit(state, date, amount));
  return state;
}

NetWorthSeries _series(LedgerState state, [DateTime? today]) =>
    netWorthSeries(ledger: state, today: today ?? _today);

List<Decimal> _values(NetWorthSeries series) => [
  for (final point in series.points) point.value,
];

NetWorthSeries _seriesOfEnds(String first, String last) {
  final state = _ledgerWith({
    DateTime.utc(2025, 12, 5): first,
    DateTime.utc(2026, 10, 5): last,
  });
  return _series(state);
}

NetWorthSeries _pointsOf(String first, String last) => NetWorthSeries(
  points: [
    NetWorthPoint(month: DateTime.utc(2026, 9), value: _money(first)),
    NetWorthPoint(month: DateTime.utc(2026, 10), value: _money(last)),
  ],
);

void main() {
  group('month boundaries', () {
    test('an entry on the last day of a past month counts in that month', () {
      final state = _ledgerWith({DateTime.utc(2026, 8, 31): '100'});

      expect(_values(_series(state)), [
        _money('100'),
        _money('100'),
        _money('100'),
      ]);
    });

    test('an entry on the first of the next month counts only from then', () {
      final state = _ledgerWith({
        DateTime.utc(2026, 8, 20): '50',
        DateTime.utc(2026, 9): '70',
      });

      expect(_values(_series(state)), [
        _money('50'),
        _money('120'),
        _money('120'),
      ]);
    });

    test('an entry dated today counts in the current month', () {
      final state = _ledgerWith({DateTime.utc(2026, 10, 15): '40'});

      expect(_series(state).points.single.value, _money('40'));
    });

    test('an entry tomorrow in the same month is left out', () {
      final state = _ledgerWith({
        DateTime.utc(2026, 10): '10',
        DateTime.utc(2026, 10, 16): '99',
      });

      expect(_series(state).points.single.value, _money('10'));
    });

    test('an entry next month is left out of every point', () {
      final state = _ledgerWith({
        DateTime.utc(2026, 10): '10',
        DateTime.utc(2026, 11): '99',
      });

      expect(_values(_series(state)), [_money('10')]);
    });

    test('today on the first of a month counts that day only', () {
      final state = _ledgerWith({
        DateTime.utc(2026, 9, 30): '5',
        DateTime.utc(2026, 10): '7',
        DateTime.utc(2026, 10, 2): '90',
      });

      final series = _series(state, DateTime.utc(2026, 10));

      expect(_values(series), [_money('5'), _money('12')]);
    });

    test('today on the last day of a month counts the whole month', () {
      final state = _ledgerWith({
        DateTime.utc(2026, 9, 10): '5',
        DateTime.utc(2026, 10, 31): '7',
        DateTime.utc(2026, 11): '90',
      });

      final series = _series(state, DateTime.utc(2026, 10, 31));

      expect(_values(series), [_money('5'), _money('12')]);
    });

    test('a local late-in-day today equals UTC midnight of that day', () {
      final state = _ledgerWith({
        DateTime.utc(2026, 9, 10): '5',
        DateTime.utc(2026, 10, 15): '7',
        DateTime.utc(2026, 10, 16): '90',
      });

      final local = _series(state, DateTime.utc(2026, 10, 15, 23, 30));

      expect(local, _series(state, DateTime.utc(2026, 10, 15)));
    });
  });

  group('window', () {
    test('first record three months back gives four points', () {
      final state = _ledgerWith({DateTime.utc(2026, 7, 9): '10'});

      final points = _series(state).points;

      expect(points, hasLength(4));
      expect(points.first.month, DateTime.utc(2026, 7));
      expect(points.last.month, DateTime.utc(2026, 10));
    });

    test('older history gives twelve points with pre-window entries kept', () {
      final state = _ledgerWith({
        DateTime.utc(2024, 3, 9): '100',
        DateTime.utc(2025, 12): '20',
      });

      final points = _series(state).points;

      expect(points, hasLength(12));
      expect(points.first.month, DateTime.utc(2025, 11));
      expect(points.first.value, _money('100'));
      expect(points[1].value, _money('120'));
      expect(points.last.month, DateTime.utc(2026, 10));
    });

    test('a window that crosses the year boundary starts the year before', () {
      final state = _ledgerWith({DateTime.utc(2026, 2, 3): '30'});

      final points = _series(state, DateTime.utc(2027, 2, 10)).points;

      expect(points, hasLength(12));
      expect(points.first.month, DateTime.utc(2026, 3));
      expect(points.last.month, DateTime.utc(2027, 2));
      expect(points.first.value, _money('30'));
    });

    test('an empty ledger gives no points and no change', () {
      final series = _series(LedgerState());

      expect(series.points, isEmpty);
      expect(series.change, isNull);
    });

    test('a ledger with only next-month entries gives no points', () {
      final state = _ledgerWith({DateTime.utc(2026, 11, 2): '10'});

      final series = _series(state);

      expect(series.points, isEmpty);
      expect(series.change, isNull);
    });

    test('a later-this-month entry alone gives one zero point', () {
      final state = _ledgerWith({DateTime.utc(2026, 10, 20): '10'});

      final series = _series(state);

      expect(series.points.single.month, DateTime.utc(2026, 10));
      expect(series.points.single.value, Decimal.zero);
      expect(series.change, isNull);
    });
  });

  group('change', () {
    test('the amount is last minus first and the percent has one decimal', () {
      final series = _seriesOfEnds('8240.00', '12579.40');

      expect(series.points.first.value, _money('8240.00'));
      expect(series.points.last.value, _money('20819.40'));
      expect(
        series.change,
        NetWorthChange(
          amount: _money('12579.40'),
          percent: _money('152.7'),
          months: 10,
        ),
      );
    });

    test('a zero first value gives an amount and no percent', () {
      final series = _pointsOf('0', '300');

      expect(
        series.change,
        NetWorthChange(amount: _money('300'), percent: null, months: 1),
      );
    });

    test('a negative first value gives an amount and no percent', () {
      final series = _pointsOf('-200', '300');

      expect(
        series.change,
        NetWorthChange(amount: _money('500'), percent: null, months: 1),
      );
    });

    test('a loss gives a negative amount and a negative percent', () {
      final series = _pointsOf('400', '300');

      expect(
        series.change,
        NetWorthChange(
          amount: _money('-100'),
          percent: _money('-25'),
          months: 1,
        ),
      );
    });

    test('a tie rounds away from zero for a gain', () {
      final series = _pointsOf('2000', '2001');

      expect(series.change?.percent, _money('0.1'));
    });

    test('a tie rounds away from zero for a loss', () {
      final series = _pointsOf('2000', '1999');

      expect(series.change?.percent, _money('-0.1'));
    });

    test('the months count the calendar months across the window', () {
      final state = _ledgerWith({DateTime.utc(2025, 8, 5): '100'});

      expect(_series(state).change?.months, 11);
    });

    test('a series built from points alone exposes the derived change', () {
      final series = _pointsOf('100', '150');

      expect(series.change?.amount, _money('50'));
      expect(series.change?.percent, _money('50'));
    });
  });

  group('net worth rules in every month', () {
    test('an account left out of net worth is excluded', () {
      final state = _ledgerWith({DateTime.utc(2026, 9, 3): '100'})
        ..addAccount(account(_hidden, includeInNetWorth: false))
        ..addEntry(
          entry(
            date: DateTime.utc(2026, 9, 4),
            amount: _money('900'),
            sourceID: _hidden,
          ),
        );

      expect(_values(_series(state)), [_money('100'), _money('100')]);
    });

    test(
      'an earliest entry on an excluded account starts the series at zero',
      () {
        final state = _ledgerWith({DateTime.utc(2026, 9, 3): '100'})
          ..addAccount(account(_hidden, includeInNetWorth: false))
          ..addEntry(
            entry(
              date: DateTime.utc(2026, 8, 4),
              amount: _money('900'),
              sourceID: _hidden,
            ),
          );

        expect(_values(_series(state)), [
          _money('0'),
          _money('100'),
          _money('100'),
        ]);
      },
    );

    test('an archived account is excluded from past months', () {
      final state = _ledgerWith({DateTime.utc(2026, 8, 3): '100'})
        ..addAccount(account(_hidden))
        ..addEntry(
          entry(
            date: DateTime.utc(2026, 8, 4),
            amount: _money('900'),
            sourceID: _hidden,
          ),
        )
        ..deleteAccount(_hidden);

      expect(_values(_series(state)), [
        _money('100'),
        _money('100'),
        _money('100'),
      ]);
    });

    test('an active pocket rolls into its parent account', () {
      final state = _ledgerWith({DateTime.utc(2026, 8, 3): '1000'})
        ..addPocket(pocket(_pocket), _checking)
        ..addEntry(
          entry(
            date: DateTime.utc(2026, 9, 2),
            amount: _money('400'),
            sourceID: _checking,
            destinationID: _pocket,
          ),
        );

      expect(_values(_series(state)), [
        _money('1000'),
        _money('1000'),
        _money('1000'),
      ]);
    });

    test('an archived pocket leaves its parent total', () {
      final state = _ledgerWith({DateTime.utc(2026, 8, 3): '1000'})
        ..addPocket(pocket(_pocket), _checking)
        ..addEntry(
          entry(
            date: DateTime.utc(2026, 9, 2),
            amount: _money('400'),
            sourceID: _checking,
            destinationID: _pocket,
          ),
        )
        ..deletePocket(_pocket);

      expect(_values(_series(state)), [
        _money('1000'),
        _money('600'),
        _money('600'),
      ]);
    });

    test('a card balance owed lowers the value', () {
      final state = _ledgerWith({DateTime.utc(2026, 8, 3): '1000'})
        ..addAccount(account(_card, type: AccountType.card))
        ..addEntry(
          entry(
            date: DateTime.utc(2026, 9, 5),
            amount: _money('-250'),
            sourceID: _card,
          ),
        );

      expect(_values(_series(state)), [
        _money('1000'),
        _money('750'),
        _money('750'),
      ]);
    });

    test('a binned entry is ignored', () {
      final state = _ledgerWith({DateTime.utc(2026, 8, 3): '100'});
      final binned = entry(
        date: DateTime.utc(2026, 9, 5),
        amount: _money('500'),
        sourceID: _checking,
      );
      state
        ..addEntry(binned)
        ..archiveEntry(binned.id);

      expect(_values(_series(state)), [
        _money('100'),
        _money('100'),
        _money('100'),
      ]);
    });
  });

  group('dated-ahead entries', () {
    test('an entry dated after today that counts is flagged', () {
      final state = _ledgerWith({
        DateTime.utc(2026, 9, 5): '100',
        DateTime.utc(2026, 11): '50',
      });

      expect(_series(state).excludesDatedAhead, isTrue);
    });

    test('an entry dated later this month is flagged', () {
      final state = _ledgerWith({
        DateTime.utc(2026, 9, 5): '100',
        DateTime.utc(2026, 10, 16): '50',
      });

      expect(_series(state).excludesDatedAhead, isTrue);
    });

    test('an entry dated today is not flagged', () {
      final state = _ledgerWith({
        DateTime.utc(2026, 9, 5): '100',
        DateTime.utc(2026, 10, 15): '50',
      });

      expect(_series(state).excludesDatedAhead, isFalse);
    });

    test('a dated-ahead entry outside net worth is not flagged', () {
      final state = _ledgerWith({DateTime.utc(2026, 9, 5): '100'})
        ..addAccount(account(_hidden, includeInNetWorth: false))
        ..addEntry(
          entry(
            date: DateTime.utc(2026, 11),
            amount: _money('50'),
            sourceID: _hidden,
          ),
        );

      expect(_series(state).excludesDatedAhead, isFalse);
    });

    test('an empty ledger is not flagged', () {
      expect(_series(_ledger()).excludesDatedAhead, isFalse);
    });
  });

  test('the last value equals the current net worth', () {
    final state =
        _ledgerWith({
            DateTime.utc(2026, 5, 3): '500',
            DateTime.utc(2026, 10, 15): '-120',
          })
          ..addAccount(account(_card, type: AccountType.card))
          ..addEntry(
            entry(
              date: DateTime.utc(2026, 9, 5),
              amount: _money('-250'),
              sourceID: _card,
            ),
          );
    final worth = Accounting.netWorth(state);

    expect(_series(state).points.last.value, worth.asset - worth.liability);
  });

  group('value types', () {
    final month = DateTime.utc(2026, 9);

    test('a point normalises its month to the first of the month', () {
      final point = NetWorthPoint(
        month: DateTime.utc(2026, 9, 17, 8),
        value: Decimal.one,
      );

      expect(point.month, month);
    });

    test('points compare by month and value', () {
      final point = NetWorthPoint(month: month, value: Decimal.one);
      final same = NetWorthPoint(
        month: DateTime.utc(2026, 9, 9),
        value: Decimal.one,
      );
      final otherValue = NetWorthPoint(month: month, value: Decimal.fromInt(2));
      final otherMonth = NetWorthPoint(
        month: DateTime.utc(2026, 10),
        value: Decimal.one,
      );

      expect(point, same);
      expect(point.hashCode, same.hashCode);
      expect(point, isNot(otherValue));
      expect(point, isNot(otherMonth));
      expect(point.toString(), contains('value: 1'));
    });

    test('changes compare by amount, percent and months', () {
      final change = NetWorthChange(
        amount: Decimal.one,
        percent: Decimal.fromInt(2),
        months: 3,
      );
      final same = NetWorthChange(
        amount: Decimal.one,
        percent: Decimal.fromInt(2),
        months: 3,
      );
      final otherAmount = NetWorthChange(
        amount: Decimal.fromInt(2),
        percent: Decimal.fromInt(2),
        months: 3,
      );
      final otherPercent = NetWorthChange(
        amount: Decimal.one,
        percent: null,
        months: 3,
      );
      final otherMonths = NetWorthChange(
        amount: Decimal.one,
        percent: Decimal.fromInt(2),
        months: 4,
      );

      expect(change, same);
      expect(change.hashCode, same.hashCode);
      expect(change, isNot(otherAmount));
      expect(change, isNot(otherPercent));
      expect(change, isNot(otherMonths));
      expect(change.toString(), contains('amount: 1'));
    });

    test('series compare by their points', () {
      final series = _pointsOf('1', '2');
      final same = _pointsOf('1', '2');
      final other = _pointsOf('1', '3');
      final shorter = NetWorthSeries(points: [series.points.first]);
      final flagged = NetWorthSeries(
        points: series.points,
        excludesDatedAhead: true,
      );

      expect(series, same);
      expect(series.hashCode, same.hashCode);
      expect(series, isNot(other));
      expect(series, isNot(shorter));
      expect(series, isNot(flagged));
      expect(flagged.toString(), contains('excludesDatedAhead: true'));
      expect(series, isNot(Object()));
      expect(series.toString(), contains('NetWorthPoint'));
    });

    test('points are unmodifiable and copied from the input', () {
      final input = [NetWorthPoint(month: month, value: Decimal.one)];
      final series = NetWorthSeries(points: input);
      input.clear();

      expect(series.points, hasLength(1));
      expect(series.points.clear, throwsUnsupportedError);
    });
  });
}
