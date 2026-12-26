import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_mapping.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_view_model.dart';

import '../../../support/ledger_overrides.dart';

const _accountID = '11111111-1111-4111-8111-111111111111';
const _excludedAccountID = '44444444-4444-4444-8444-444444444444';
const _categoryID = '22222222-2222-4222-8222-222222222222';
final _today = DateTime.utc(2026, 10, 3);

Ledger _ledger() {
  final state = LedgerState()
    ..addAccount(
      Account(id: _accountID, name: 'Main', type: AccountType.checking),
    )
    ..addCategory(
      TransactionCategory(
        id: _categoryID,
        name: 'Salary',
        kind: CategoryKind.income,
        colorHex: '#000000',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    );
  return Ledger(state: state);
}

var _entryCount = 0;

void _deposit(Ledger ledger, DateTime date, {String sourceID = _accountID}) {
  _entryCount += 1;
  final suffix = _entryCount.toString().padLeft(12, '0');
  ledger.commands.addEntry(
    Entry(
      id: '33333333-3333-4333-8333-$suffix',
      amount: Decimal.parse('100'),
      name: 'deposit',
      sourceID: sourceID,
      categoryID: _categoryID,
      date: date,
    ),
  );
}

ProviderContainer _setup(Ledger ledger) {
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(ledger),
      ...analysisOverrides(),
      analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
      clockProvider.overrideWithValue(() => _today),
    ],
  );
  addTearDown(container.dispose);
  container.listen(netWorthTrendViewModelProvider, (_, _) {});
  return container;
}

NetWorthTrendTileView? _tile(ProviderContainer container) =>
    container.read(netWorthTrendViewModelProvider).requireValue;

void main() {
  setUp(() => _entryCount = 0);

  test('hidesTheTileForAnEmptyLedger', () {
    final container = _setup(_ledger());

    expect(_tile(container), isNull);
  });

  test('hidesTheTileWhenOnlyTheCurrentMonthHasRecords', () {
    final ledger = _ledger();
    _deposit(ledger, DateTime.utc(2026, 10));
    final container = _setup(ledger);

    expect(_tile(container), isNull);
  });

  test('showsTheTileFromTwoValuedMonths', () {
    final ledger = _ledger();
    _deposit(ledger, DateTime.utc(2026, 8));
    final container = _setup(ledger);

    expect(_tile(container)!.aside, 'Aug 2026 - Oct 2026');
  });

  test('showsTheTileOnceAnEarlierEntryIsAdded', () async {
    final ledger = _ledger();
    _deposit(ledger, DateTime.utc(2026, 10));
    final container = _setup(ledger);

    _deposit(ledger, DateTime.utc(2026, 9));
    await container.pump();

    expect(_tile(container)!.aside, 'Sep 2026 - Oct 2026');
  });

  test('notesTheExclusionWhenAnEntryIsDatedAhead', () {
    final ledger = _ledger();
    _deposit(ledger, DateTime.utc(2026, 8));
    _deposit(ledger, DateTime.utc(2026, 11));
    final container = _setup(ledger);

    expect(_tile(container)!.note, 'Excludes dated-ahead entries');
  });

  test('hasNoNoteWhenNothingIsDatedAhead', () {
    final ledger = _ledger();
    _deposit(ledger, DateTime.utc(2026, 8));
    final container = _setup(ledger);

    expect(_tile(container)!.note, isNull);
  });

  test('hasNoNoteWhenTheDatedAheadEntryIsOutsideNetWorth', () {
    final ledger = _ledger();
    ledger.commands.addAccount(
      Account(
        id: _excludedAccountID,
        name: 'Tracked',
        type: AccountType.checking,
        includeInNetWorth: false,
      ),
    );
    _deposit(ledger, DateTime.utc(2026, 8));
    _deposit(ledger, DateTime.utc(2026, 11), sourceID: _excludedAccountID);
    final container = _setup(ledger);

    expect(_tile(container)!.note, isNull);
  });
}
