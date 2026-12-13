import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/accounts/account_fields.dart';
import 'package:spendwise/ui/accounts/accounts_steps.dart';
import 'package:spendwise/ui/accounts/source_edit/source_edit_form_logic.dart';
import 'package:spendwise/ui/common/base/ledger_backed_notifier.dart';
import 'package:spendwise/ui/common/base/step_emitting.dart';
import 'package:spendwise/ui/format/amount_parse.dart';
import 'package:spendwise/ui/format/money_format.dart';

// MARK: - SourceEditFormViewState
class SourceEditFormViewState
    implements
        HasStep<SourceEditFormViewState, AccountsStep>,
        AccountFieldsState<SourceEditFormViewState> {
  const SourceEditFormViewState({
    required this.holderID,
    required this.isAccount,
    required this.name,
    required this.type,
    required this.statementDay,
    required this.balanceText,
    required this.incomingTransfersAsExpenses,
    required this.includeInNetWorth,
    required this.showsTransferToggle,
    required this.currentBalance,
    this.error,
    this.step,
  });

  final String holderID;
  final bool isAccount;
  @override
  final String name;
  @override
  final AccountType type;
  @override
  final int? statementDay;
  @override
  final String balanceText;
  final bool incomingTransfersAsExpenses;
  final bool includeInNetWorth;
  final bool showsTransferToggle;
  final Decimal currentBalance;
  final LedgerError? error;
  @override
  final AccountsStep? step;

  Decimal? get parsedBalance => parseAmountInput(balanceText);

  bool get canSave => canSaveSourceEditForm(name: name, balance: parsedBalance);

  SourceEditFormViewState copyWith({
    String? name,
    AccountType? type,
    int? Function()? statementDay,
    String? balanceText,
    bool? incomingTransfersAsExpenses,
    bool? includeInNetWorth,
    bool? showsTransferToggle,
    Decimal? currentBalance,
    LedgerError? Function()? error,
    AccountsStep? Function()? step,
  }) {
    return SourceEditFormViewState(
      holderID: holderID,
      isAccount: isAccount,
      name: name ?? this.name,
      type: type ?? this.type,
      statementDay: statementDay == null ? this.statementDay : statementDay(),
      balanceText: balanceText ?? this.balanceText,
      incomingTransfersAsExpenses:
          incomingTransfersAsExpenses ?? this.incomingTransfersAsExpenses,
      includeInNetWorth: includeInNetWorth ?? this.includeInNetWorth,
      showsTransferToggle: showsTransferToggle ?? this.showsTransferToggle,
      currentBalance: currentBalance ?? this.currentBalance,
      error: error == null ? this.error : error(),
      step: step == null ? this.step : step(),
    );
  }

  @override
  SourceEditFormViewState withStep(AccountsStep? Function() step) =>
      copyWith(step: step);

  @override
  SourceEditFormViewState withFields({
    String? name,
    AccountType? type,
    int? Function()? statementDay,
    String? balanceText,
  }) => copyWith(
    name: name,
    type: type,
    statementDay: statementDay,
    balanceText: balanceText,
  );

  @override
  SourceEditFormViewState withError(LedgerError? Function() error) =>
      copyWith(error: error);
}

// MARK: - SourceEditFormViewModel
abstract class SourceEditFormViewModel implements AccountFieldsActions {
  void setIncomingTransfersAsExpenses(bool value);
  void setIncludeInNetWorth(bool value);
  Future<void> save();
  void clearStep();
}

// MARK: - SourceEditFormNotifier
class SourceEditFormNotifier extends AsyncNotifier<SourceEditFormViewState>
    with
        LedgerBackedNotifier<SourceEditFormViewState>,
        StepEmitting<SourceEditFormViewState, AccountsStep>,
        AccountFieldsEditing<SourceEditFormViewState>
    implements SourceEditFormViewModel {
  SourceEditFormNotifier(this._holderID);

  final String _holderID;

  Decimal _currentBalance(LedgerView ledgerState) {
    return Accounting.balance(
      of: _holderID,
      entries: ledgerState.entries.values.toList(),
      sourceIDs: ledgerState.moneySources.keys.toSet(),
    );
  }

  @override
  Future<SourceEditFormViewState> build() async {
    final source = ledger.state.moneySources[_holderID];
    final account = source?.asAccount;
    final pocket = account == null ? source?.asPocket : null;

    final eligibleType =
        account?.type ?? ledger.state.owningAccount(_holderID)?.type;

    return SourceEditFormViewState(
      holderID: _holderID,
      isAccount: account != null,
      name: account?.name ?? pocket?.name ?? '',
      type: account?.type ?? AccountType.cash,
      statementDay: account?.statementDay,
      balanceText: formatPlainAmount(_currentBalance(ledger.state)),
      incomingTransfersAsExpenses:
          account?.incomingTransfersAsExpenses ??
          pocket?.incomingTransfersAsExpenses ??
          false,
      includeInNetWorth: account?.includeInNetWorth ?? true,
      showsTransferToggle: eligibleType?.allowsTransfersAsExpense ?? false,
      currentBalance: _currentBalance(ledger.state),
    );
  }

  @override
  void setType(AccountType type) {
    updateState(
      (s) => s.copyWith(
        type: type,
        statementDay: type != AccountType.card ? () => null : null,
        showsTransferToggle: type.allowsTransfersAsExpense,
        incomingTransfersAsExpenses:
            type.allowsTransfersAsExpense && s.incomingTransfersAsExpenses,
      ),
    );
  }

  @override
  void setIncomingTransfersAsExpenses(bool value) =>
      updateState((s) => s.copyWith(incomingTransfersAsExpenses: value));

  @override
  void setIncludeInNetWorth(bool value) =>
      updateState((s) => s.copyWith(includeInNetWorth: value));

  @override
  Future<void> save() async {
    final current = state.value;
    if (current == null) return;
    final source = ledger.state.moneySources[_holderID];
    final account = source?.asAccount;
    final pocket = account == null ? source?.asPocket : null;

    final name = current.name.trim();
    final enteredBalance = current.parsedBalance ?? Decimal.zero;

    try {
      if (account != null) {
        ref
            .read(accountCommandsProvider)
            .updateAccount(
              Account(
                id: account.id,
                name: name,
                type: current.type,
                statementDay: current.type == AccountType.card
                    ? current.statementDay
                    : null,
                incomingTransfersAsExpenses:
                    current.incomingTransfersAsExpenses,
                includeInNetWorth: current.includeInNetWorth,
                lifecycle: account.lifecycle,
              ),
            );
      } else if (pocket != null) {
        ref
            .read(accountCommandsProvider)
            .updatePocket(
              SubPocket(
                id: pocket.id,
                name: name,
                incomingTransfersAsExpenses:
                    current.incomingTransfersAsExpenses,
                lifecycle: pocket.lifecycle,
              ),
            );
      }

      final adjustment = balanceAdjustmentEntry(
        enteredBalance: enteredBalance,
        currentBalance: current.currentBalance,
        holderID: _holderID,
        date: ref.read(todayProvider),
      );
      if (adjustment != null) {
        ref.read(entryCommandsProvider).addEntry(adjustment);
      }

      final savedBalance = _currentBalance(ledger.state);
      updateState(
        (s) => s.copyWith(
          balanceText: formatPlainAmount(savedBalance),
          currentBalance: savedBalance,
          error: () => null,
          step: SourceEditFormSaved.new,
        ),
      );
    } on LedgerError catch (error) {
      recordError(error);
    }
  }
}

// MARK: - Constants
final sourceEditFormViewModelProvider =
    AsyncNotifierProvider.family<
      SourceEditFormNotifier,
      SourceEditFormViewState,
      String
    >(SourceEditFormNotifier.new);
