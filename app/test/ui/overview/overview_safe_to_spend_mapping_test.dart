import 'package:analysis/read_models/safe_to_spend.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_safe_to_spend_mapping.dart';

Decimal _dec(String value) => Decimal.parse(value);

SafeToSpend _safeToSpend({required Decimal amount, DateTime? anchor}) {
  return SafeToSpend(
    spendableBalance: _dec('1234.5'),
    cardsOwed: _dec('200'),
    plannedOutflows: _dec('80.25'),
    window: DateRange(DateTime.utc(2026, 12, 4), DateTime.utc(2026, 12, 25)),
    incomeAnchor: anchor,
    amount: amount,
  );
}

void main() {
  group('overviewSafeToSpend', () {
    test('formats each figure from the domain value', () {
      final figures = overviewSafeToSpend(_safeToSpend(amount: _dec('954.25')));

      expect(figures.spendableBalance, formatMoney(_dec('1234.5')));
      expect(figures.cardsOwed, formatMoney(_dec('200')));
      expect(figures.plannedOutflows, formatMoney(_dec('80.25')));
      expect(figures.amount, formatMoney(_dec('954.25')));
    });

    test('keeps a negative amount signed', () {
      final figures = overviewSafeToSpend(_safeToSpend(amount: _dec('-42.5')));

      expect(figures.amount, formatMoney(_dec('-42.5')));
      expect(figures.amount, startsWith('-'));
    });

    test('names the income anchor in the note', () {
      final anchor = DateTime.utc(2026, 12, 25);
      final figures = overviewSafeToSpend(
        _safeToSpend(amount: _dec('1'), anchor: anchor),
      );

      expect(
        figures.note,
        'Card balances count as committed. Until the '
        '${formatDayMonthLong(anchor)} salary; savings pockets stay out.',
      );
    });

    test('drops the salary clause without an income anchor', () {
      final figures = overviewSafeToSpend(_safeToSpend(amount: _dec('1')));

      expect(
        figures.note,
        'Card balances count as committed; savings pockets stay out.',
      );
    });
  });
}
