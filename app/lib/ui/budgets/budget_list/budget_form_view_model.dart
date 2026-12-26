import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/command_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_scope_options.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/format/amount_parse.dart';

const _scopePlaceholder = 'Choose';
const _deletedCategoryLabel = '(category deleted)';

sealed class BudgetFormStep;

class BudgetFormPickCategoryRequested extends BudgetFormStep;

class BudgetFormSaved extends BudgetFormStep;

class BudgetFormViewState {
  const new({
    required this.scope,
    required this.amountText,
    required this.ledgerState,
    this.error,
  });

  final BudgetScopeChoice? scope;
  final String amountText;
  final LedgerView ledgerState;
  final LedgerError? error;

  Decimal? get parsedAmount => parseAmountInput(amountText);

  bool get canSave {
    final amount = parsedAmount;
    return scope != null && amount != null && amount > Decimal.zero;
  }

  String get scopeLabel => switch (scope) {
    null => _scopePlaceholder,
    AllSpendingChosen() => allSpendingLabel,
    CategoryChosen(:final categoryID) =>
      ledgerState.categories[categoryID]?.name ?? _deletedCategoryLabel,
  };

  BudgetFormViewState copyWith({
    BudgetScopeChoice? scope,
    String? amountText,
    LedgerError? Function()? error,
  }) {
    return BudgetFormViewState(
      scope: scope ?? this.scope,
      amountText: amountText ?? this.amountText,
      ledgerState: ledgerState,
      error: error == null ? this.error : error(),
    );
  }
}

class BudgetDraftKey {
  new();
}

abstract class BudgetFormViewModel {
  void setAmount(String raw);
  void requestPickCategory();
  void applyPickedScope(BudgetScopeChoice scope);
  void retry();
  Future<void> save();
}

class BudgetFormNotifier extends AsyncNotifier<BudgetFormViewState>
    with LedgerBackedNotifier<BudgetFormViewState>, StepEmitter<BudgetFormStep>
    implements BudgetFormViewModel {
  new(this.draftKey);

  final BudgetDraftKey draftKey;

  @override
  Future<BudgetFormViewState> build() async {
    ref.watch(ledgerReadsProvider);
    final ledgerState = ledger.state;
    final unscopedTaken = ledgerState.budgets.values.any(
      (budget) => budget.categoryID == null,
    );
    return BudgetFormViewState(
      scope: unscopedTaken ? null : const AllSpendingChosen(),
      amountText: '',
      ledgerState: ledgerState,
    );
  }

  @override
  void setAmount(String raw) => updateState((s) => s.copyWith(amountText: raw));

  @override
  void requestPickCategory() => emitStep(BudgetFormPickCategoryRequested());

  @override
  void applyPickedScope(BudgetScopeChoice scope) {
    updateState((s) => s.copyWith(scope: scope));
  }

  @override
  void retry() => ref.invalidateSelf();

  @override
  Future<void> save() async {
    final current = state.value;
    final scope = current?.scope;
    final amount = current?.parsedAmount;
    if (current == null || scope == null || amount == null) return;
    if (!current.canSave) return;

    try {
      ref.read(budgetCommandsProvider).addBudget(scope.categoryID, amount);
      updateState((s) => s.copyWith(error: () => null));
      emitStep(BudgetFormSaved());
    } on LedgerError catch (error) {
      updateState((s) => s.copyWith(error: () => error));
    }
  }
}

final AsyncNotifierProviderFamily<
  BudgetFormNotifier,
  BudgetFormViewState,
  BudgetDraftKey
>
budgetFormViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<BudgetFormNotifier, BudgetFormViewState, BudgetDraftKey>(
      BudgetFormNotifier.new,
      retry: (_, _) => null,
    );
