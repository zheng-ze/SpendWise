import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'support/builders.dart';

Decimal money(int value) => Decimal.fromInt(value);

void main() {
  final a = uuid(1);
  final b = uuid(2);
  final p = uuid(3);

  test('net worth splits by sign, not by type', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a, type: AccountType.savings));
    ledger.addAccount(account(b, type: AccountType.card));
    ledger.addEntry(entry(amount: money(1000), sourceID: a));
    ledger.addEntry(entry(amount: money(-300), sourceID: b));

    final worth = Accounting.netWorth(ledger);

    expect(worth.asset, money(1000));
    expect(worth.liability, money(300));
  });

  test('a card in credit is an asset', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a, type: AccountType.card));
    ledger.addEntry(entry(amount: money(250), sourceID: a));

    expect(Accounting.netWorth(ledger), NetWorth(money(250), Decimal.zero));
  });

  test('net worth excludes an account flagged out of it', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a));
    ledger.addAccount(account(b, includeInNetWorth: false));
    ledger.addEntry(entry(amount: money(1000), sourceID: a));
    ledger.addEntry(entry(amount: money(5000), sourceID: b));

    expect(Accounting.netWorth(ledger).asset, money(1000));
  });

  test('net worth counts pocket balances through the parent', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a));
    ledger.addPocket(pocket(p), a);
    ledger.addEntry(entry(amount: money(1000), sourceID: a));
    ledger.addEntry(entry(amount: money(400), sourceID: a, destinationID: p));

    final worth = Accounting.netWorth(ledger);

    expect(worth.asset, money(1000));
    expect(worth.liability, Decimal.zero);
  });

  test('net worth excludes an archived account', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a));
    ledger.addAccount(account(b));
    ledger.addEntry(entry(amount: money(1000), sourceID: a));
    ledger.addEntry(entry(amount: money(5000), sourceID: b));
    ledger.deleteAccount(b);

    expect(Accounting.netWorth(ledger).asset, money(1000));
  });

  test('an archived account still counts as a transfer endpoint', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a));
    ledger.addAccount(account(b));
    ledger.addEntry(entry(amount: money(1000), sourceID: a));
    ledger.addEntry(entry(amount: money(400), sourceID: a, destinationID: b));

    expect(Accounting.netWorth(ledger).asset, money(1000));

    ledger.deleteAccount(b);

    final worth = Accounting.netWorth(ledger);
    expect(worth.asset, money(600));
    expect(worth.liability, Decimal.zero);
    expect(
      Accounting.balance(
        of: a,
        entries: ledger.entries.values.toList(),
        sourceIDs: ledger.moneySources.keys.toSet(),
      ),
      money(600),
    );
  });

  test('an account-to-account transfer is zero sum for net worth', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a));
    ledger.addAccount(account(b));
    ledger.addEntry(entry(amount: money(1000), sourceID: a));
    ledger.addEntry(entry(amount: money(400), sourceID: a, destinationID: b));

    expect(Accounting.netWorth(ledger).asset, money(1000));
  });

  test('an archived pocket leaves its parent total', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a));
    ledger.addPocket(pocket(p), a);
    ledger.addEntry(entry(amount: money(1000), sourceID: a));
    ledger.addEntry(entry(amount: money(400), sourceID: a, destinationID: p));
    ledger.deletePocket(p);

    expect(Accounting.netWorth(ledger).asset, money(600));
  });

  test('an empty ledger has zero net worth', () {
    final worth = Accounting.netWorth(LedgerState());

    expect(worth.asset, Decimal.zero);
    expect(worth.liability, Decimal.zero);
  });

  test('a pocket is never counted at top level', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a, includeInNetWorth: false));
    ledger.addPocket(pocket(p), a);
    ledger.addEntry(entry(amount: money(1000), sourceID: a));
    ledger.addEntry(entry(amount: money(400), sourceID: a, destinationID: p));

    expect(Accounting.netWorth(ledger).asset, Decimal.zero);
  });

  test('a liability pocket contributes through its active parent account', () {
    final ledger = LedgerState();
    ledger.addAccount(account(a));
    ledger.addPocket(pocket(p), a);
    ledger.addEntry(entry(amount: money(1000), sourceID: a));
    ledger.addEntry(entry(amount: money(-150), sourceID: p));

    expect(Accounting.netWorth(ledger), NetWorth(money(850), Decimal.zero));
  });

  group('net worth before a date', () {
    final cutoff = DateTime.utc(2026, 3, 10);
    final dayBefore = DateTime.utc(2026, 3, 9);

    LedgerState ledgerWithTwoAccounts() {
      final ledger = LedgerState();
      ledger.addAccount(account(a));
      ledger.addAccount(account(b));
      return ledger;
    }

    test('an entry on the cutoff day is excluded', () {
      final ledger = ledgerWithTwoAccounts();
      ledger.addEntry(entry(amount: money(100), sourceID: a, date: dayBefore));
      ledger.addEntry(entry(amount: money(50), sourceID: a, date: cutoff));

      expect(Accounting.netWorth(ledger, before: cutoff).asset, money(100));
    });

    test('the entry on the day before is included', () {
      final ledger = ledgerWithTwoAccounts();
      ledger.addEntry(entry(amount: money(100), sourceID: a, date: dayBefore));

      expect(Accounting.netWorth(ledger, before: cutoff).asset, money(100));
    });

    test('a time-of-day cutoff normalises to its named day', () {
      final ledger = ledgerWithTwoAccounts();
      ledger.addEntry(entry(amount: money(100), sourceID: a, date: dayBefore));
      ledger.addEntry(entry(amount: money(50), sourceID: a, date: cutoff));

      final worth = Accounting.netWorth(
        ledger,
        before: DateTime.utc(2026, 3, 10, 18, 30),
      );

      expect(worth.asset, money(100));
    });

    test('a local cutoff normalises to its named day', () {
      final ledger = ledgerWithTwoAccounts();
      ledger.addEntry(entry(amount: money(100), sourceID: a, date: dayBefore));
      ledger.addEntry(entry(amount: money(50), sourceID: a, date: cutoff));

      final worth = Accounting.netWorth(
        ledger,
        before: DateTime(2026, 3, 10, 23, 59),
      );

      expect(worth.asset, money(100));
    });

    test('a transfer dated before the cutoff keeps both endpoints', () {
      final ledger = ledgerWithTwoAccounts();
      ledger.addEntry(entry(amount: money(1000), sourceID: a, date: dayBefore));
      ledger.addEntry(
        entry(
          amount: money(400),
          sourceID: a,
          destinationID: b,
          date: dayBefore,
        ),
      );

      final worth = Accounting.netWorth(ledger, before: cutoff);

      expect(worth, NetWorth(money(1000), Decimal.zero));
    });

    test('a transfer dated on the cutoff is excluded from both endpoints', () {
      final ledger = ledgerWithTwoAccounts();
      ledger.addEntry(entry(amount: money(1000), sourceID: a, date: dayBefore));
      ledger.addEntry(
        entry(amount: money(400), sourceID: a, destinationID: b, date: cutoff),
      );

      final worth = Accounting.netWorth(ledger, before: cutoff);

      expect(worth, NetWorth(money(1000), Decimal.zero));
    });

    test('without a cutoff every entry counts', () {
      final ledger = ledgerWithTwoAccounts();
      ledger.addEntry(entry(amount: money(100), sourceID: a, date: dayBefore));
      ledger.addEntry(entry(amount: money(50), sourceID: a, date: cutoff));

      expect(Accounting.netWorth(ledger).asset, money(150));
    });
  });

  group('NetWorth value equality', () {
    test('holds by field', () {
      expect(NetWorth(money(10), money(2)), NetWorth(money(10), money(2)));
      expect(
        NetWorth(money(10), money(2)).hashCode,
        NetWorth(money(10), money(2)).hashCode,
      );
      expect(
        NetWorth(money(10), money(2)),
        isNot(NetWorth(money(2), money(10))),
      );
    });

    test('a differing asset alone breaks equality', () {
      expect(
        NetWorth(money(10), money(2)),
        isNot(NetWorth(money(11), money(2))),
      );
    });

    test('a differing liability alone breaks equality', () {
      expect(
        NetWorth(money(10), money(2)),
        isNot(NetWorth(money(10), money(3))),
      );
    });

    test('a differing liability alone changes the hash', () {
      expect(
        NetWorth(money(10), money(2)).hashCode,
        isNot(NetWorth(money(10), money(3)).hashCode),
      );
    });
  });

  group('NetWorth description', () {
    test('describes its asset and liability', () {
      expect(
        NetWorth(money(10), money(3)).toString(),
        'NetWorth(asset: 10, liability: 3)',
      );
    });
  });
}
