import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/format/amount_parse.dart';
import 'package:spendwise/ui/format/money_format.dart';

// MARK: - Steps
sealed class BudgetLimitEditorStep {}

class BudgetLimitEditorSaved extends BudgetLimitEditorStep {}

// MARK: - BudgetLimitEditorState
class BudgetLimitEditorState {
  const BudgetLimitEditorState({required this.amountText, this.error});

  final String amountText;
  final LedgerError? error;

  Decimal? get parsedAmount => parseAmountInput(amountText);

  bool get canSave {
    final amount = parsedAmount;
    return amount != null && amount > Decimal.zero;
  }

  BudgetLimitEditorState copyWith({
    String? amountText,
    LedgerError? Function()? error,
  }) {
    return BudgetLimitEditorState(
      amountText: amountText ?? this.amountText,
      error: error == null ? this.error : error(),
    );
  }
}

// MARK: - BudgetLimitDraftKey
class BudgetLimitDraftKey {
  BudgetLimitDraftKey({required this.budgetID, required this.initialLimit});

  final String budgetID;
  final Decimal initialLimit;
}

// MARK: - BudgetLimitEditorViewModel
abstract class BudgetLimitEditorViewModel {
  void setAmount(String raw);
  void save();
}

// MARK: - BudgetLimitEditorNotifier
class BudgetLimitEditorNotifier extends AsyncNotifier<BudgetLimitEditorState>
    with
        LedgerBackedNotifier<BudgetLimitEditorState>,
        StepEmitter<BudgetLimitEditorStep>
    implements BudgetLimitEditorViewModel {
  BudgetLimitEditorNotifier(this.draftKey);

  final BudgetLimitDraftKey draftKey;

  @override
  BudgetLimitEditorState build() {
    final _ = ledger;
    return BudgetLimitEditorState(
      amountText: formatPlainAmount(draftKey.initialLimit),
    );
  }

  @override
  void setAmount(String raw) => updateState((s) => s.copyWith(amountText: raw));

  @override
  void save() {
    final current = state.value;
    final amount = current?.parsedAmount;
    if (current == null || amount == null || !current.canSave) return;

    try {
      ref
          .read(budgetCommandsProvider)
          .updateBudgetLimit(draftKey.budgetID, amount);
      updateState((s) => s.copyWith(error: () => null));
      emitStep(BudgetLimitEditorSaved());
    } on LedgerError catch (error) {
      updateState((s) => s.copyWith(error: () => error));
    }
  }
}

// MARK: - Constants
final budgetLimitEditorViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<
      BudgetLimitEditorNotifier,
      BudgetLimitEditorState,
      BudgetLimitDraftKey
    >(BudgetLimitEditorNotifier.new, retry: (_, _) => null);
