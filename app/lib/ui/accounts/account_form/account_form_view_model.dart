import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/command_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/accounts/account_fields.dart';
import 'package:spendwise/ui/accounts/account_form/account_form_logic.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/format/amount_parse.dart';

sealed class AccountFormStep;

class AccountFormPickParentRequested extends AccountFormStep;

class AccountFormSaved extends AccountFormStep;

class AccountFormViewState implements AccountFieldsState<AccountFormViewState> {
  const new({
    required this.kind,
    required this.name,
    required this.type,
    required this.statementDay,
    required this.parentId,
    required this.balanceText,
    required this.pocketableParents,
    this.error,
  });

  final AccountFormKind kind;
  @override
  final String name;
  @override
  final AccountType type;
  @override
  final int? statementDay;
  final String? parentId;
  @override
  final String balanceText;
  final List<Account> pocketableParents;
  final LedgerError? error;

  bool get isLockedToAccount => pocketableParents.isEmpty;

  AccountFormKind get effectiveKind =>
      isLockedToAccount ? AccountFormKind.account : kind;

  bool get canSave =>
      canSaveAccountForm(kind: effectiveKind, name: name, parentId: parentId);

  AccountFormViewState copyWith({
    AccountFormKind? kind,
    String? name,
    AccountType? type,
    int? Function()? statementDay,
    String? Function()? parentId,
    String? balanceText,
    List<Account>? pocketableParents,
    LedgerError? Function()? error,
  }) {
    return AccountFormViewState(
      kind: kind ?? this.kind,
      name: name ?? this.name,
      type: type ?? this.type,
      statementDay: statementDay == null ? this.statementDay : statementDay(),
      parentId: parentId == null ? this.parentId : parentId(),
      balanceText: balanceText ?? this.balanceText,
      pocketableParents: pocketableParents ?? this.pocketableParents,
      error: error == null ? this.error : error(),
    );
  }

  @override
  AccountFormViewState withFields({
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
  AccountFormViewState withError(LedgerError? Function() error) =>
      copyWith(error: error);
}

abstract class AccountFormViewModel implements AccountFieldsActions {
  void setKind(AccountFormKind kind);
  void requestPickParent();
  void applyPickedParent(String? id);
  Future<void> save();
}

class AccountFormNotifier extends AsyncNotifier<AccountFormViewState>
    with
        LedgerBackedNotifier<AccountFormViewState>,
        StepEmitter<AccountFormStep>,
        AccountFieldsEditing<AccountFormViewState>
    implements AccountFormViewModel {
  @override
  Future<AccountFormViewState> build() async {
    ref.watch(ledgerReadsProvider);
    return AccountFormViewState(
      kind: AccountFormKind.account,
      name: '',
      type: AccountType.cash,
      statementDay: null,
      parentId: null,
      balanceText: '',
      pocketableParents: pocketableParents(ledger.state),
    );
  }

  @override
  void setKind(AccountFormKind kind) {
    updateState(
      (s) => s.copyWith(
        kind: kind,
        parentId: kind == AccountFormKind.account ? () => null : null,
      ),
    );
  }

  @override
  void requestPickParent() => emitStep(AccountFormPickParentRequested());

  @override
  void applyPickedParent(String? id) {
    if (!ref.mounted) return;
    updateState((s) => s.copyWith(parentId: () => id));
  }

  @override
  Future<void> save() async {
    final current = state.value;
    if (current == null) return;

    final effectiveKind = current.effectiveKind;
    final name = current.name.trim();

    try {
      if (effectiveKind == AccountFormKind.subpocket) {
        final parentId = current.parentId;
        if (parentId == null) return;
        ref
            .read(accountCommandsProvider)
            .addPocket(SubPocket(name: name), parentId);
      } else {
        final isCard = current.type == AccountType.card;
        final account = Account(
          name: name,
          type: current.type,
          statementDay: isCard ? current.statementDay : null,
        );
        ref.read(accountCommandsProvider).addAccount(account);

        final balance = parseAmountInput(current.balanceText);
        if (balance != null && balance != Decimal.zero) {
          ref
              .read(entryCommandsProvider)
              .setOpeningBalance(
                balance,
                account.id,
                date: ref.read(todayProvider),
              );
        }
      }
      updateState((s) => s.copyWith(error: () => null));
      emitStep(AccountFormSaved());
    } on LedgerError catch (error) {
      recordError(error);
    }
  }
}

final AsyncNotifierProvider<AccountFormNotifier, AccountFormViewState>
accountFormViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      AccountFormNotifier,
      AccountFormViewState
    >(AccountFormNotifier.new);
