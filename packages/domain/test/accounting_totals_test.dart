import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

void main() {
  final a = uuid(1);
  final b = uuid(2);

  group('Accounting.totals', () {
    test('a saved flag on a pocket of an ineligible account is ignored', () {
      final ledger = LedgerState.replaying([
        UpsertAccount(
          account(a, type: AccountType.checking, subPocketIDs: {uuid(3)}),
        ),
        UpsertPocket(pocket(uuid(3), incomingTransfersAsExpenses: true)),
        UpsertAccount(account(b)),
      ]);
      final sourceIDs = ledger.moneySources.keys.toSet();

      for (final transfer in [
        entry(amount: money(40), sourceID: b, destinationID: uuid(3)),
        entry(amount: money(40), sourceID: uuid(3), destinationID: b),
      ]) {
        final result = Accounting.totals(
          transfer,
          ledger,
          sourceIDs: sourceIDs,
        );

        expect(result, (income: Decimal.zero, expense: Decimal.zero));
      }
    });

    test('a plain expense counts as expense', () {
      final ledger = LedgerState()..addAccount(account(a));
      final e = entry(amount: money(-50), sourceID: a);

      final result = Accounting.totals(
        e,
        ledger,
        sourceIDs: ledger.moneySources.keys.toSet(),
      );

      expect(result.income, Decimal.zero);
      expect(result.expense, money(50));
    });

    test('a plain income counts as income', () {
      final ledger = LedgerState()..addAccount(account(a));
      final e = entry(amount: money(1000), sourceID: a);

      final result = Accounting.totals(
        e,
        ledger,
        sourceIDs: ledger.moneySources.keys.toSet(),
      );

      expect(result.income, money(1000));
      expect(result.expense, Decimal.zero);
    });

    test('a transfer with neither holder flagged counts as neither', () {
      final ledger = LedgerState()
        ..addAccount(account(a))
        ..addAccount(account(b));
      final e = entry(amount: money(200), sourceID: a, destinationID: b);

      final result = Accounting.totals(
        e,
        ledger,
        sourceIDs: ledger.moneySources.keys.toSet(),
      );

      expect(result.income, Decimal.zero);
      expect(result.expense, Decimal.zero);
    });

    test(
      'a transfer into a treat-as-expense destination counts as expense',
      () {
        final ledger = LedgerState()
          ..addAccount(account(a))
          ..addAccount(account(b, incomingTransfersAsExpenses: true));
        final e = entry(amount: money(300), sourceID: a, destinationID: b);

        final result = Accounting.totals(
          e,
          ledger,
          sourceIDs: ledger.moneySources.keys.toSet(),
        );

        expect(result.income, Decimal.zero);
        expect(result.expense, money(300));
      },
    );

    test('a transfer out of a treat-as-expense source counts as income', () {
      final ledger = LedgerState()
        ..addAccount(account(a, incomingTransfersAsExpenses: true))
        ..addAccount(account(b));
      final e = entry(amount: money(300), sourceID: a, destinationID: b);

      final result = Accounting.totals(
        e,
        ledger,
        sourceIDs: ledger.moneySources.keys.toSet(),
      );

      expect(result.income, money(300));
      expect(result.expense, Decimal.zero);
    });

    test('a transfer between two treat-as-expense holders counts as both', () {
      final ledger = LedgerState()
        ..addAccount(account(a, incomingTransfersAsExpenses: true))
        ..addAccount(account(b, incomingTransfersAsExpenses: true));
      final e = entry(amount: money(300), sourceID: a, destinationID: b);

      final result = Accounting.totals(
        e,
        ledger,
        sourceIDs: ledger.moneySources.keys.toSet(),
      );

      expect(result.income, money(300));
      expect(result.expense, money(300));
    });

    test('an entry excluded from analysis counts as neither', () {
      final ledger = LedgerState()..addAccount(account(a));
      final e = entry(
        amount: money(-50),
        sourceID: a,
        includeInAnalysis: false,
      );

      final result = Accounting.totals(
        e,
        ledger,
        sourceIDs: ledger.moneySources.keys.toSet(),
      );

      expect(result.income, Decimal.zero);
      expect(result.expense, Decimal.zero);
    });

    test('an expense whose source holder was removed counts as neither', () {
      final ledger = LedgerState();
      final e = entry(amount: money(-50), sourceID: a);

      final result = Accounting.totals(
        e,
        ledger,
        sourceIDs: ledger.moneySources.keys.toSet(),
      );

      expect(result.income, Decimal.zero);
      expect(result.expense, Decimal.zero);
    });

    test(
      'a transfer whose destination holder was removed counts as neither',
      () {
        final ledger = LedgerState()
          ..addAccount(account(a, incomingTransfersAsExpenses: true));
        final e = entry(amount: money(300), sourceID: a, destinationID: b);

        final result = Accounting.totals(
          e,
          ledger,
          sourceIDs: ledger.moneySources.keys.toSet(),
        );

        expect(result.income, Decimal.zero);
        expect(result.expense, Decimal.zero);
      },
    );
  });
}
