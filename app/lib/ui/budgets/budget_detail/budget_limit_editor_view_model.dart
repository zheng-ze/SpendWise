import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/command_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/format/amount_parse.dart';
import 'package:spendwise/ui/format/money_format.dart';

sealed class BudgetLimitEditorStep;

class BudgetLimitEditorSaved extends BudgetLimitEditorStep;

class BudgetLimitEditorState {
  const new({required this.amountText, this.error});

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

class BudgetLimitDraftKey {
  new({required this.budgetID, required this.initialLimit});

  final String budgetID;
  final Decimal initialLimit;
}

abstract class BudgetLimitEditorViewModel {
  void setAmount(String raw);
  void save();
}

class BudgetLimitEditorNotifier extends AsyncNotifier<BudgetLimitEditorState>
    with
        LedgerBackedNotifier<BudgetLimitEditorState>,
        StepEmitter<BudgetLimitEditorStep>
    implements BudgetLimitEditorViewModel {
  new(this.draftKey);

  final BudgetLimitDraftKey draftKey;

  @override
  BudgetLimitEditorState build() {
    ref.watch(ledgerReadsProvider);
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

final AsyncNotifierProviderFamily<
  BudgetLimitEditorNotifier,
  BudgetLimitEditorState,
  BudgetLimitDraftKey
>
budgetLimitEditorViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<
      BudgetLimitEditorNotifier,
      BudgetLimitEditorState,
      BudgetLimitDraftKey
    >(BudgetLimitEditorNotifier.new, retry: (_, _) => null);
