import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_safe_to_spend_mapping.dart';

const _savingsID = 'a0000000-0000-4000-8000-00000000000a';
const _checkingID = 'a0000000-0000-4000-8000-00000000000b';
const _cardID = 'a0000000-0000-4000-8000-00000000000c';
const _walletID = 'a0000000-0000-4000-8000-00000000000d';
const _emergencyID = 'b0000000-0000-4000-8000-00000000000a';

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

Account _account(
  String id,
  String name,
  AccountType type, {
  Set<String> pockets = const {},
}) => Account(id: id, name: name, type: type, subPocketIDs: pockets);

LedgerState _ledger() => LedgerState(
  moneySources: {
    _savingsID: MoneySource.account(
      _account(
        _savingsID,
        'Savings',
        AccountType.savings,
        pockets: {_emergencyID},
      ),
    ),
    _cardID: MoneySource.account(_account(_cardID, 'Card', AccountType.card)),
    _checkingID: MoneySource.account(
      _account(_checkingID, 'Checking', AccountType.checking),
    ),
    _walletID: MoneySource.account(
      _account(_walletID, 'Wallet', AccountType.cash),
    ),
    _emergencyID: MoneySource.pocket(
      SubPocket(id: _emergencyID, name: 'Emergency'),
    ),
  },
);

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

  group('overviewSpendableChoices', () {
    test('drops cards and pockets and keeps Money list order', () {
      final choices = overviewSpendableChoices(_ledger());

      final expected = overviewAccountChoices(_ledger())
          .where((choice) => !choice.isPocket && choice.id != _cardID)
          .toList();

      expect(choices, expected);
      expect(choices, hasLength(3));
      expect(choices.any((choice) => choice.isPocket), isFalse);
    });

    test('keeps the existing account total', () {
      final state = _ledger();
      final all = overviewAccountChoices(state);
      final choices = overviewSpendableChoices(state);

      for (final choice in choices) {
        expect(all.contains(choice), isTrue);
      }
    });
  });
}
