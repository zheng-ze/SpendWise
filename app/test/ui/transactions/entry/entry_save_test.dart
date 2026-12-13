import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_save.dart';

void main() {
  final today = DateTime.utc(2026, 3, 10);
  final account = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Checking',
    type: AccountType.checking,
  );
  final category = TransactionCategory(
    id: 'c0000000-0000-0000-0000-000000000001',
    name: 'Coffee',
    kind: CategoryKind.expense,
    colorHex: '#FF0000',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'local_cafe',
  );

  Ledger buildLedger({List<Entry> entries = const []}) => Ledger(
    state: LedgerState(
      moneySources: {account.id: MoneySource.account(account)},
      categories: {category.id: category},
      entries: {for (final entry in entries) entry.id: entry},
    ),
  );

  Entry coffeeEntry({String? id, String name = 'Latte'}) => Entry(
    id: id,
    date: today,
    amount: Decimal.parse('-4'),
    name: name,
    categoryID: category.id,
    sourceID: account.id,
  );

  EntrySaveUseCase useCaseFor(Ledger ledger) =>
      EntrySaveUseCase(entries: ledger.commands, plans: ledger.commands);

  group('EntrySaveUseCase', () {
    test('adds a one-off entry', () {
      final ledger = buildLedger();
      final entry = coffeeEntry();

      useCaseFor(ledger)
          .run(entry: entry, isEditing: false, anchor: today, today: today);

      expect(ledger.state.entries[entry.id]?.name, 'Latte');
      expect(ledger.state.plans, isEmpty);
    });

    test('updates the stored entry when editing', () {
      final stored = coffeeEntry();
      final ledger = buildLedger(entries: [stored]);
      final edited = coffeeEntry(id: stored.id, name: 'Flat white');

      useCaseFor(ledger)
          .run(entry: edited, isEditing: true, anchor: today, today: today);

      expect(ledger.state.entries[stored.id]?.name, 'Flat white');
    });

    test(
      'a recurrence adds a plan and resolves it instead of adding an entry',
      () {
        final ledger = buildLedger();
        final entry = coffeeEntry();

        useCaseFor(ledger).run(
          entry: entry,
          isEditing: false,
          anchor: today,
          today: today,
          recurrence: RecurrenceFrequency.monthly,
        );

        expect(ledger.state.plans, hasLength(1));
        expect(ledger.state.entries.containsKey(entry.id), isFalse);
        expect(ledger.state.entries, isNotEmpty);
      },
    );

    test('the plan keeps the end date', () {
      final ledger = buildLedger();
      final end = DateTime.utc(2027, 3, 10);

      useCaseFor(ledger).run(
        entry: coffeeEntry(),
        isEditing: false,
        anchor: today,
        today: today,
        recurrence: RecurrenceFrequency.monthly,
        endDate: end,
      );

      expect(ledger.state.plans.values.single.endDate, end);
    });

    test('a rejected update surfaces the ledger error', () {
      final ledger = buildLedger();

      expect(
        () => useCaseFor(ledger).run(
          entry: coffeeEntry(),
          isEditing: true,
          anchor: today,
          today: today,
        ),
        throwsA(isA<LedgerError>()),
      );
    });
  });
}
