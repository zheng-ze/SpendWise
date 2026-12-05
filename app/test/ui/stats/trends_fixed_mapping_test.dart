import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_fixed_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

final DateTime _windowStart = DateTime.utc(2025, 4, 1);
final DateTime _endMonth = DateTime.utc(2026, 3, 1);
final DateTime _windowEnd = DateTime.utc(2026, 4, 1);

const int _fullTenths = 1000;

Decimal _d(String value) => Decimal.parse(value);

FixedVsFlexible _read({
  String total = '200',
  String planned = '50',
  String everyday = '150',
  String? plannedShare = '25.0',
  String? everydayShare = '75.0',
}) {
  return FixedVsFlexible(
    endMonth: _endMonth,
    window: DateRange(_windowStart, _windowEnd),
    total: _d(total),
    plannedRecurring: _d(planned),
    everyday: _d(everyday),
    plannedSharePercent: plannedShare == null ? null : _d(plannedShare),
    everydaySharePercent: everydayShare == null ? null : _d(everydayShare),
  );
}

FixedVsFlexible _sharesRead(String plannedShare, String everydayShare) =>
    _read(plannedShare: plannedShare, everydayShare: everydayShare);

int _tenthsSum(TrendsFixedVsFlexible mapped) =>
    mapped.planned!.flexTenths + mapped.everyday!.flexTenths;

void main() {
  test('zero total gives the empty message and nothing else', () {
    final mapped = mapFixedVsFlexible(
      _read(
        total: '0',
        planned: '0',
        everyday: '0',
        plannedShare: null,
        everydayShare: null,
      ),
    );

    expect(mapped.emptyMessage, isNotNull);
    expect(mapped.aside, isNull);
    expect(mapped.planned, isNull);
    expect(mapped.everyday, isNull);
    expect(mapped.qualifier, isNull);
  });

  test('amounts and labels come from the read through the money format', () {
    final read = _read(planned: '50', everyday: '150');

    final mapped = mapFixedVsFlexible(read);

    expect(mapped.planned!.label, 'Planned recurring');
    expect(mapped.everyday!.label, 'Everyday spending');
    expect(
      mapped.planned!.amount,
      formatSignedMoney(read.plannedRecurring, kind: AmountKind.expense),
    );
    expect(
      mapped.everyday!.amount,
      formatSignedMoney(read.everyday, kind: AmountKind.expense),
    );
    expect(mapped.emptyMessage, isNull);
    expect(mapped.qualifier, isNotNull);
  });

  test('shares show one decimal and a percent sign', () {
    final mapped = mapFixedVsFlexible(_sharesRead('33.3', '66.7'));

    expect(mapped.planned!.share, '33.3%');
    expect(mapped.everyday!.share, '66.7%');
  });

  test('a whole-number share still shows one decimal', () {
    final mapped = mapFixedVsFlexible(_sharesRead('25', '75'));

    expect(mapped.planned!.share, '25.0%');
    expect(mapped.everyday!.share, '75.0%');
  });

  test('flex tenths of the two parts always sum to the full width', () {
    const pairs = [
      ['33.3', '66.7'],
      ['0.0', '100.0'],
      ['100.0', '0.0'],
      ['12.5', '87.5'],
      ['33.35', '66.65'],
      ['0.05', '99.95'],
    ];

    for (final pair in pairs) {
      final mapped = mapFixedVsFlexible(_sharesRead(pair[0], pair[1]));
      expect(_tenthsSum(mapped), _fullTenths, reason: pair.join(' / '));
    }
  });

  test('flex tenths follow the share in tenths of a percent', () {
    final mapped = mapFixedVsFlexible(_sharesRead('33.3', '66.7'));

    expect(mapped.planned!.flexTenths, 333);
    expect(mapped.everyday!.flexTenths, 667);
  });

  test('net-negative everyday spending shows the read shares unclamped', () {
    final mapped = mapFixedVsFlexible(
      _read(
        total: '100',
        planned: '120.0',
        everyday: '-20.0',
        plannedShare: '120.0',
        everydayShare: '-20.0',
      ),
    );

    expect(mapped.planned!.share, '120.0%');
    expect(mapped.everyday!.share, '-20.0%');
    expect(mapped.planned!.flexTenths, _fullTenths);
    expect(mapped.everyday!.flexTenths, 0);
    expect(_tenthsSum(mapped), _fullTenths);
  });

  test('aside joins the window start month and the end month', () {
    final read = _read();

    final mapped = mapFixedVsFlexible(read);

    final start = formatMonthLabel(read.window.start);
    final end = formatMonthLabel(read.endMonth);
    expect(mapped.aside, '$start - $end');
  });
}
