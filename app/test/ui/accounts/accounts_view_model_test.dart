import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_commands.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';

import '../../support/ledger_overrides.dart';
import '../../support/step_recorder.dart';

void main() {
  final checking = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Main Checking',
    type: AccountType.checking,
    subPocketIDs: const {'a0000000-0000-0000-0000-000000000002'},
  );
  final rentPocket = SubPocket(
    id: 'a0000000-0000-0000-0000-000000000002',
    name: 'Rent',
  );
  final savings = Account(
    id: 'a0000000-0000-0000-0000-000000000003',
    name: 'Piggy Bank',
    type: AccountType.savings,
  );

  LedgerState buildState() {
    return LedgerState(
      moneySources: {
        checking.id: MoneySource.account(checking),
        rentPocket.id: MoneySource.pocket(rentPocket),
        savings.id: MoneySource.account(savings),
      },
    );
  }

  Ledger buildLedger() => Ledger(state: buildState());

  ProviderContainer buildContainer(Ledger ledger) {
    final container = ProviderContainer(overrides: ledgerOverrides(ledger));
    addTearDown(container.dispose);
    container.listen(accountsViewModelProvider, (previous, next) {});
    return container;
  }

  test(
    'toggleExpanded opens and closes an account, single-open at a time',
    () async {
      final container = buildContainer(buildLedger());
      final viewModel = container.read(accountsViewModelProvider.notifier)
        ..toggleExpanded(checking.id);
      expect(
        container.read(accountsViewModelProvider).value?.expandedAccountId,
        checking.id,
      );

      viewModel.toggleExpanded(savings.id);
      expect(
        container.read(accountsViewModelProvider).value?.expandedAccountId,
        savings.id,
      );

      viewModel.toggleExpanded(savings.id);
      expect(
        container.read(accountsViewModelProvider).value?.expandedAccountId,
        isNull,
      );
    },
  );

  test(
    'deleteAccount archives the account and collapses it when expanded',
    () async {
      final ledger = buildLedger();
      final container = buildContainer(ledger);
      final viewModel = container.read(accountsViewModelProvider.notifier)
        ..toggleExpanded(checking.id);
      expect(
        container.read(accountsViewModelProvider).value?.expandedAccountId,
        checking.id,
      );

      await viewModel.deleteAccount(checking.id);

      expect(
        ledger.state.moneySources[checking.id]!.lifecycle,
        LifecycleState.archived,
      );
      expect(
        container.read(accountsViewModelProvider).value?.expandedAccountId,
        isNull,
      );
    },
  );

  test('deleteAccount leaves an unrelated expansion alone', () async {
    final ledger = buildLedger();
    final container = buildContainer(ledger);
    final viewModel = container.read(accountsViewModelProvider.notifier)
      ..toggleExpanded(checking.id);
    await viewModel.deleteAccount(savings.id);

    expect(
      container.read(accountsViewModelProvider).value?.expandedAccountId,
      checking.id,
    );
  });

  test('a failing deleteAccount leaves the account expanded', () async {
    final container = buildContainer(ThrowingDeleteLedger(buildState()));
    final viewModel = container.read(accountsViewModelProvider.notifier)
      ..toggleExpanded(checking.id);

    await expectLater(viewModel.deleteAccount(checking.id), throwsStateError);

    expect(
      container.read(accountsViewModelProvider).value?.expandedAccountId,
      checking.id,
    );
  });

  test('deletePocket archives the pocket', () async {
    final ledger = buildLedger();
    final container = buildContainer(ledger);
    final viewModel = container.read(accountsViewModelProvider.notifier);

    await viewModel.deletePocket(rentPocket.id);

    expect(
      ledger.state.moneySources[rentPocket.id]!.lifecycle,
      LifecycleState.archived,
    );
  });

  test(
    'openAccount emits AccountOpened scoped to the account and its pockets',
    () async {
      final container = buildContainer(buildLedger());
      final viewModel = container.read(accountsViewModelProvider.notifier);
      final recorder = StepRecorder<AccountsStep>(viewModel);

      viewModel.openAccount(checking.id);

      final opened = recorder.single as AccountOpened;
      expect(opened.title, 'Main Checking');
      expect(opened.scopeIDs, {checking.id, rentPocket.id});
    },
  );

  test(
    'openAccountAlone emits AccountAloneOpened scoped to the account only',
    () async {
      final container = buildContainer(buildLedger());
      final viewModel = container.read(accountsViewModelProvider.notifier);
      final recorder = StepRecorder<AccountsStep>(viewModel);

      viewModel.openAccountAlone(checking.id);

      final opened = recorder.single as AccountAloneOpened;
      expect(opened.title, 'Main Checking');
      expect(opened.scopeIDs, {checking.id});
    },
  );

  test('openPocket emits PocketOpened scoped to the pocket alone', () async {
    final container = buildContainer(buildLedger());
    final viewModel = container.read(accountsViewModelProvider.notifier);
    final recorder = StepRecorder<AccountsStep>(viewModel);

    viewModel.openPocket(rentPocket.id);

    final opened = recorder.single as PocketOpened;
    expect(opened.title, 'Rent');
    expect(opened.scopeIDs, {rentPocket.id});
  });

  test('requestNewAccount emits AccountFormRequested', () async {
    final container = buildContainer(buildLedger());
    final viewModel = container.read(accountsViewModelProvider.notifier);
    final recorder = StepRecorder<AccountsStep>(viewModel);

    viewModel.requestNewAccount();

    expect(recorder.single, isA<AccountFormRequested>());
  });

  test('requestSourceEdit emits SourceEditRequested for the holder', () {
    final container = buildContainer(buildLedger());
    final viewModel = container.read(accountsViewModelProvider.notifier);
    final recorder = StepRecorder<AccountsStep>(viewModel);

    viewModel.requestSourceEdit(checking.id);

    final requested = recorder.single as SourceEditRequested;
    expect(requested.holderId, checking.id);
  });

  test('emitting without a listener does not throw and is not replayed', () {
    final container = buildContainer(buildLedger());
    final viewModel = container.read(accountsViewModelProvider.notifier);

    expect(viewModel.requestNewAccount, returnsNormally);

    final recorder = StepRecorder<AccountsStep>(viewModel);
    expect(recorder.steps, isEmpty);
  });

  test('an unmounted view model resets expansion and keeps the data', () async {
    final container = ProviderContainer(
      overrides: ledgerOverrides(buildLedger()),
    );
    addTearDown(container.dispose);
    final mounted = container.listen(accountsViewModelProvider, (_, _) {});
    container
        .read(accountsViewModelProvider.notifier)
        .toggleExpanded(checking.id);

    mounted.close();
    await container.pump();

    final remounted = container.read(accountsViewModelProvider);
    expect(remounted.value?.expandedAccountId, isNull);
    expect(remounted.value?.sections, isNotEmpty);
  });

  test('the ledger sections and net worth appear in the state', () {
    final container = buildContainer(buildLedger());

    final state = container.read(accountsViewModelProvider).requireValue;

    final ids = [
      for (final section in state.sections)
        for (final row in section.rows) row.id,
    ];
    expect(ids, unorderedEquals([checking.id, savings.id]));
    expect(state.netWorth, Accounting.netWorth(buildLedger().state));
  });

  test('builds with only the ledger reads bound', () {
    final salary = Entry(
      date: DateTime.utc(2026, 3),
      amount: Decimal.parse('100'),
      name: 'Salary',
      sourceID: checking.id,
    );
    final ledger = Ledger(
      state: LedgerState(
        moneySources: {checking.id: MoneySource.account(checking)},
        entries: {salary.id: salary},
      ),
    );
    final container = ProviderContainer(
      overrides: [ledgerReadsProvider.overrideWithValue(ledger)],
    );
    addTearDown(container.dispose);
    container.listen(accountsViewModelProvider, (_, _) {});

    final state = container.read(accountsViewModelProvider).requireValue;

    expect(state.sections.map((section) => section.type), [
      AccountType.checking,
    ]);
    final row = state.sections.single.rows.single;
    expect(row.id, checking.id);
    expect(row.name, 'Main Checking');
    expect(row.ownBalance, Decimal.parse('100'));
  });

  test('a ledger change updates the sections and net worth', () {
    final ledger = buildLedger();
    final container = buildContainer(ledger);

    ledger.commands.deleteAccount(savings.id);

    final state = container.read(accountsViewModelProvider).requireValue;
    final ids = [
      for (final section in state.sections)
        for (final row in section.rows) row.id,
    ];
    expect(ids, [checking.id]);
    expect(state.netWorth, Accounting.netWorth(ledger.state));
  });

  test('an unmounted view model stops listening to the ledger', () async {
    final ledger = ListenerTrackingLedger(buildState());
    final container = ProviderContainer(overrides: ledgerOverrides(ledger));
    addTearDown(container.dispose);
    final mounted = container.listen(accountsViewModelProvider, (_, _) {});
    expect(ledger.isListened, isTrue);

    mounted.close();
    await container.pump();

    expect(ledger.isListened, isFalse);
  });

  test('a ledger change keeps the expansion and emits no step', () {
    final ledger = buildLedger();
    final container = buildContainer(ledger);
    final viewModel = container.read(accountsViewModelProvider.notifier);
    final recorder = StepRecorder<AccountsStep>(viewModel);
    viewModel.toggleExpanded(checking.id);

    ledger.commands.deletePocket(rentPocket.id);

    final state = container.read(accountsViewModelProvider).value;
    expect(state?.expandedAccountId, checking.id);
    expect(recorder.steps, isEmpty);
  });
}

class _ThrowingDeleteCommands extends LedgerCommands {
  const new(super._commit, super._commitWhenUnlocked);

  @override
  List<LedgerChange> deleteAccount(String rawID) =>
      throw StateError('delete failed');
}

class ThrowingDeleteLedger extends Ledger {
  new(LedgerState state) : super(state: state);

  @override
  LedgerCommands createCommands(
    LedgerCommit commit,
    LedgerCommit commitWhenUnlocked,
  ) => _ThrowingDeleteCommands(commit, commitWhenUnlocked);
}

class ListenerTrackingLedger extends Ledger {
  new(LedgerState state) : super(state: state);

  bool get isListened => hasListeners;
}
