import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/accounts/account_sections.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';

void main() {
  final checking = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Main Checking',
    type: AccountType.checking,
  );
  final savings = Account(
    id: 'a0000000-0000-0000-0000-000000000003',
    name: 'Piggy Bank',
    type: AccountType.savings,
  );
  final card = Account(
    id: 'a0000000-0000-0000-0000-000000000004',
    name: 'Visa',
    type: AccountType.card,
    statementDay: 10,
  );
  final purchase = Entry(
    date: DateTime.utc(2026, 5, 5),
    amount: Decimal.parse('-40'),
    name: 'groceries',
    sourceID: card.id,
  );

  Ledger buildLedger() {
    return Ledger(
      state: LedgerState(
        moneySources: {
          checking.id: MoneySource.account(checking),
          savings.id: MoneySource.account(savings),
          card.id: MoneySource.account(card),
        },
        entries: {purchase.id: purchase},
      ),
    );
  }

  ProviderContainer buildContainer(Ledger ledger) {
    final container = ProviderContainer(
      overrides: [ledgerProvider.overrideWithValue(ledger)],
    );
    addTearDown(container.dispose);
    return container;
  }

  AccountRow? rowFor(AccountsViewState viewState, String id) {
    final rows = [for (final section in viewState.sections) ...section.rows];
    return rows.where((row) => row.id == id).firstOrNull;
  }

  Decimal? cycleAmountOf(AccountRow? row) =>
      (row?.amount as CardAmounts?)?.cycleAmount;

  test('groups active accounts into sections and computes net worth', () {
    final container = buildContainer(buildLedger());

    final viewState = container.read(accountsViewModelProvider).requireValue;

    expect(rowFor(viewState, checking.id), isNotNull);
    expect(rowFor(viewState, savings.id), isNotNull);
    expect(viewState.netWorth, Accounting.netWorth(buildLedger().state));
  });

  test('a ledger change refreshes sections and net worth', () {
    final ledger = buildLedger();
    final container = buildContainer(ledger)
      ..listen(accountsViewModelProvider, (previous, next) {});

    ledger.commands.deleteAccount(savings.id);

    final viewState = container.read(accountsViewModelProvider).requireValue;
    expect(rowFor(viewState, savings.id), isNull);
    expect(viewState.netWorth, Accounting.netWorth(ledger.state));
  });

  test('advancing today refreshes the card statement cycle', () {
    var now = DateTime.utc(2026, 5, 9);
    final container = ProviderContainer(
      overrides: [
        ledgerProvider.overrideWithValue(buildLedger()),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    container.listen(accountsViewModelProvider, (previous, next) {});
    final before = rowFor(
      container.read(accountsViewModelProvider).requireValue,
      card.id,
    );

    now = DateTime.utc(2026, 5, 11);
    container.invalidate(todayProvider);

    final after = rowFor(
      container.read(accountsViewModelProvider).requireValue,
      card.id,
    );
    expect(cycleAmountOf(before), Decimal.parse('40'));
    expect(cycleAmountOf(after), Decimal.zero);
  });
}
