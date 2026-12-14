import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/scoped_trend_query.dart';
import 'package:analysis/summaries/month_spread.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'support/evaluate.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _mainID = 'bbbbbbbb-3333-3333-3333-333333333333';
const _childAID = 'aaaaaaaa-4444-4444-4444-444444444444';
const _childBID = '55555555-5555-5555-5555-555555555555';
const _childlessID = '66666666-6666-6666-6666-666666666666';
const _payID = '77777777-7777-7777-7777-777777777777';
const _literalUncategorizedMain = 'uncategorized';
const _prefixedUncategorizedMain = 'bucket:uncategorized';

const _janAllTotal = '10.00';
const _mayAllTotal = '31.00';
const _june2026AllTotal = '1.00';
const _monthAllTotal = '42.00';
const _yearAllTotal = '51.00';
const _mayUncategorizedTotal = '9.00';
const _mayIncomeTotal = '50.00';
const _childlessMayTotal = '100.00';

final _may = DateTime.utc(2027, 5, 1);
final _january = DateTime.utc(2027, 1, 1);
final _june = DateTime.utc(2027, 6, 1);
final _june2026 = DateTime.utc(2026, 6, 1);
final _december = DateTime.utc(2027, 12, 1);
final _yearPeriod = DateTime.utc(2027, 6, 15);

TransactionCategory _category(String id, String name, CategoryKind kind) {
  return TransactionCategory(
    id: id,
    name: name,
    kind: kind,
    colorHex: '#000000',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'tag',
  );
}

TransactionCategory _child(String id, String name) {
  return TransactionCategory(
    id: id,
    name: name,
    kind: CategoryKind.expense,
    colorHex: '#000000',
    includeInAnalysis: true,
    parentID: _mainID,
    symbol: 'tag',
  );
}

LedgerState _populated() {
  final state = LedgerState()
    ..addAccount(
      Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
    )
    ..addCategory(_category(_mainID, 'Main', CategoryKind.expense))
    ..addCategory(_child(_childAID, 'Child A'))
    ..addCategory(_child(_childBID, 'Child B'))
    ..addCategory(_category(_childlessID, 'Childless', CategoryKind.expense))
    ..addCategory(_category(_payID, 'Pay', CategoryKind.income));
  const prefix = 'e0000000-0000-0000-0000-';
  final bookings = <(String, DateTime, String?)>[
    ('-1.00', DateTime.utc(2026, 6, 1), _childAID),
    ('-2.00', DateTime.utc(2027, 1, 5), _childAID),
    ('-3.00', DateTime.utc(2027, 1, 6), _childBID),
    ('-5.00', DateTime.utc(2027, 1, 7), _mainID),
    ('-7.00', DateTime.utc(2027, 5, 10), _childAID),
    ('-11.00', DateTime.utc(2027, 5, 11), _childBID),
    ('-13.00', DateTime.utc(2027, 5, 12), _mainID),
    ('-100.00', DateTime.utc(2027, 5, 12), _childlessID),
    ('-4.00', DateTime.utc(2027, 6, 15), _childAID),
    ('-6.00', DateTime.utc(2027, 12, 20), _childBID),
    ('50.00', DateTime.utc(2027, 5, 10), _payID),
    ('-9.00', DateTime.utc(2027, 5, 14), null),
  ];
  for (var i = 0; i < bookings.length; i++) {
    final (amount, date, categoryID) = bookings[i];
    state.addEntry(
      Entry(
        id: '$prefix${(i + 1).toString().padLeft(12, '0')}',
        amount: Decimal.parse(amount),
        name: 'entry',
        sourceID: _checkingID,
        categoryID: categoryID,
        date: date,
      ),
    );
  }
  return state;
}

MonthSlot _slot(ScopedTrend trend, DateTime month) =>
    trend.slots.singleWhere((candidate) => candidate.month == month);

Decimal _slotsTotal(ScopedTrend trend) =>
    trend.slots.fold(Decimal.zero, (sum, slot) => sum + slot.total);

ScopedTrendQuery _query({
  DateTime? period,
  AnalysisPeriodMode mode = AnalysisPeriodMode.month,
  CategoryKind kind = CategoryKind.expense,
  String? mainBucketID = _mainID,
  AnalysisCategoryScope scope = const AnalysisCategoryScope.all(),
}) {
  return ScopedTrendQuery(
    period: period ?? _may,
    mode: mode,
    kind: kind,
    mainBucketID: mainBucketID,
    scope: scope,
  );
}

void main() {
  group('month mode', () {
    final state = _populated();

    ScopedTrend read(
      String? main,
      AnalysisCategoryScope scope, {
      CategoryKind kind = CategoryKind.expense,
    }) {
      return evaluate(
        _query(mainBucketID: main, scope: scope, kind: kind),
        state,
      );
    }

    test('all scope sums children and direct bookings per slot', () {
      final all = read(_mainID, const AnalysisCategoryScope.all());

      expect(all.endMonth, _may);
      expect(all.slots.map((slot) => slot.month).toList(), [
        for (var back = 11; back >= 0; back--) DateTime.utc(2027, 5 - back, 1),
      ]);
      expect(_slot(all, _june2026).total, Decimal.parse(_june2026AllTotal));
      expect(_slot(all, _june2026).itemCount, 1);
      expect(_slot(all, _january).total, Decimal.parse(_janAllTotal));
      expect(_slot(all, _january).itemCount, 3);
      expect(_slot(all, _may).total, Decimal.parse(_mayAllTotal));
      expect(_slot(all, _may).itemCount, 3);
      expect(_slot(all, DateTime.utc(2027, 2, 1)).total, Decimal.zero);
      expect(_slot(all, DateTime.utc(2027, 2, 1)).itemCount, 0);
      expect(_slotsTotal(all), Decimal.parse(_monthAllTotal));
    });

    test('a subcategory scope keeps only that child', () {
      final childA = read(
        _mainID,
        AnalysisCategoryScope.subcategory(_childAID),
      );
      expect(_slot(childA, _june2026).total, Decimal.parse('1.00'));
      expect(_slot(childA, _january).total, Decimal.parse('2.00'));
      expect(_slot(childA, _may).total, Decimal.parse('7.00'));
      expect(_slotsTotal(childA), Decimal.parse('10.00'));

      final childB = read(
        _mainID,
        AnalysisCategoryScope.subcategory(_childBID),
      );
      expect(_slot(childB, _january).total, Decimal.parse('3.00'));
      expect(_slot(childB, _may).total, Decimal.parse('11.00'));
      expect(_slotsTotal(childB), Decimal.parse('14.00'));
    });

    test('the direct scope keeps only bookings on the main category', () {
      final direct = read(_mainID, const AnalysisCategoryScope.direct());

      expect(_slot(direct, _june2026).total, Decimal.zero);
      expect(_slot(direct, _january).total, Decimal.parse('5.00'));
      expect(_slot(direct, _january).itemCount, 1);
      expect(_slot(direct, _may).total, Decimal.parse('13.00'));
      expect(_slotsTotal(direct), Decimal.parse('18.00'));
    });

    test(
      'another main, uncategorized and income mains read their own items',
      () {
        final otherMain = read(_childlessID, const AnalysisCategoryScope.all());
        expect(_slot(otherMain, _may).total, Decimal.parse(_childlessMayTotal));

        final uncategorized = read(null, const AnalysisCategoryScope.all());
        expect(
          _slot(uncategorized, _may).total,
          Decimal.parse(_mayUncategorizedTotal),
        );
        expect(_slot(uncategorized, _may).itemCount, 1);

        final income = read(
          _payID,
          const AnalysisCategoryScope.all(),
          kind: CategoryKind.income,
        );
        expect(_slot(income, _may).total, Decimal.parse(_mayIncomeTotal));
        expect(_slot(income, _may).itemCount, 1);
      },
    );

    test('literal uncategorized ids do not match uncategorized items', () {
      for (final main in [
        _literalUncategorizedMain,
        _prefixedUncategorizedMain,
      ]) {
        final trend = read(main, const AnalysisCategoryScope.all());

        expect(_slotsTotal(trend), Decimal.zero);
      }
    });
  });

  group('year mode', () {
    final state = _populated();

    ScopedTrend read(String? main, AnalysisCategoryScope scope) {
      return evaluate(
        _query(
          period: _yearPeriod,
          mode: AnalysisPeriodMode.year,
          mainBucketID: main,
          scope: scope,
        ),
        state,
      );
    }

    test('counts entries after today across all twelve months', () {
      final all = read(_mainID, const AnalysisCategoryScope.all());

      expect(all.endMonth, _december);
      expect(all.slots.map((slot) => slot.month).toList(), [
        for (var month = 1; month <= 12; month++) DateTime.utc(2027, month, 1),
      ]);
      expect(_slot(all, _january).total, Decimal.parse(_janAllTotal));
      expect(_slot(all, _january).itemCount, 3);
      expect(_slot(all, _may).total, Decimal.parse(_mayAllTotal));
      expect(_slot(all, _may).itemCount, 3);
      expect(_slot(all, _june).total, Decimal.parse('4.00'));
      expect(_slot(all, _june).itemCount, 1);
      expect(_slot(all, _december).total, Decimal.parse('6.00'));
      expect(_slot(all, _december).itemCount, 1);
      expect(_slot(all, DateTime.utc(2027, 3, 1)).total, Decimal.zero);
      expect(_slot(all, DateTime.utc(2027, 3, 1)).itemCount, 0);
      expect(_slotsTotal(all), Decimal.parse(_yearAllTotal));
    });

    test('scopes narrow the year totals', () {
      final childA = read(
        _mainID,
        AnalysisCategoryScope.subcategory(_childAID),
      );
      expect(_slotsTotal(childA), Decimal.parse('13.00'));

      final childB = read(
        _mainID,
        AnalysisCategoryScope.subcategory(_childBID),
      );
      expect(_slot(childB, _december).total, Decimal.parse('6.00'));
      expect(_slotsTotal(childB), Decimal.parse('20.00'));

      final direct = read(_mainID, const AnalysisCategoryScope.direct());
      expect(_slotsTotal(direct), Decimal.parse('18.00'));
    });

    test('the trend is unchanged when today rolls into the next day', () {
      final query = _query(period: _yearPeriod, mode: AnalysisPeriodMode.year);

      final before = evaluate(query, state, today: DateTime.utc(2027, 5, 31));
      final after = evaluate(query, state, today: DateTime.utc(2027, 6, 1));

      expect(after, before);
      expect(_slotsTotal(after), Decimal.parse(_yearAllTotal));
    });
  });

  group('query identity', () {
    test('equivalent inputs build equal queries', () {
      final first = _query();

      expect(_query(mainBucketID: _mainID.toUpperCase()), first);
      expect(_query(period: DateTime.utc(2027, 5, 20, 14, 45)), first);
      expect(_query(period: DateTime(2027, 5, 20, 14, 45)), first);
      expect(
        _query(scope: AnalysisCategoryScope.subcategory(_childAID)),
        _query(
          scope: AnalysisCategoryScope.subcategory(_childAID.toUpperCase()),
        ),
      );
    });

    test('every year period of the same year shares one anchor', () {
      final january = _query(
        period: DateTime.utc(2027, 1, 10),
        mode: AnalysisPeriodMode.year,
      );

      expect(january.period, _december);
      expect(
        _query(
          period: DateTime(2027, 12, 31, 23, 59),
          mode: AnalysisPeriodMode.year,
        ),
        january,
      );
    });

    test(
      'differing kind, mode, period, main or scope build different queries',
      () {
        final first = _query();
        final different = [
          _query(kind: CategoryKind.income),
          _query(mode: AnalysisPeriodMode.year),
          _query(period: _june),
          _query(mainBucketID: _childlessID),
          _query(mainBucketID: null),
          _query(scope: const AnalysisCategoryScope.direct()),
          _query(scope: AnalysisCategoryScope.subcategory(_childAID)),
        ];

        for (final query in different) {
          expect(query, isNot(first));
        }
        expect(
          _query(scope: AnalysisCategoryScope.subcategory(_childAID)),
          isNot(_query(scope: AnalysisCategoryScope.subcategory(_childBID))),
        );
      },
    );

    test('month and year mode anchor differently for the same period', () {
      final month = _query(period: _january);
      final year = _query(period: _january, mode: AnalysisPeriodMode.year);

      expect(month.period, _january);
      expect(year.period, _december);
      expect(month, isNot(year));
    });

    test('null, literal and prefixed uncategorized mains stay distinct', () {
      final nullMain = _query(mainBucketID: null);

      expect(_query(mainBucketID: _literalUncategorizedMain), isNot(nullMain));
      expect(_query(mainBucketID: _prefixedUncategorizedMain), isNot(nullMain));
      expect(
        _query(mainBucketID: _prefixedUncategorizedMain),
        isNot(_query(mainBucketID: _literalUncategorizedMain)),
      );
    });
  });

  group('invalid input', () {
    final state = _populated();

    test('a future month period throws only for that query', () {
      expect(() => evaluate(_query(period: _june), state), throwsArgumentError);
      expect(evaluate(_query(), state).endMonth, _may);
    });

    test('a subcategory outside the main throws', () {
      final invalid = _query(
        mainBucketID: _childlessID,
        scope: AnalysisCategoryScope.subcategory(_childAID),
      );

      expect(() => evaluate(invalid, state), throwsArgumentError);
    });
  });
}
