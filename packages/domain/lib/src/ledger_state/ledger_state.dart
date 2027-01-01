import 'dart:collection';

import 'package:decimal/decimal.dart';
import 'package:domain/src/accounts/account.dart';
import 'package:domain/src/accounts/account_type.dart';
import 'package:domain/src/accounts/money_source.dart';
import 'package:domain/src/accounts/sub_pocket.dart';
import 'package:domain/src/async_transaction_body.dart';
import 'package:domain/src/attention/attention_item.dart';
import 'package:domain/src/budgets/budget.dart';
import 'package:domain/src/entries/category_kind.dart';
import 'package:domain/src/entries/category_resolution.dart';
import 'package:domain/src/entries/category_resolver.dart';
import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/entries/system_entry_kind.dart';
import 'package:domain/src/entries/transaction_category.dart';
import 'package:domain/src/ids.dart';
import 'package:domain/src/ledger_change.dart';
import 'package:domain/src/ledger_error.dart';
import 'package:domain/src/ledger_invariant_violation.dart';
import 'package:domain/src/lifecycle_state.dart';
import 'package:domain/src/plans/blocked_plan.dart';
import 'package:domain/src/plans/plan_failure.dart';
import 'package:domain/src/plans/plan_resolution.dart';
import 'package:domain/src/plans/plan_sweep.dart';
import 'package:domain/src/plans/recurring_plan.dart';
import 'package:domain/src/time/calendar_day.dart';

part 'mutators/ledger_state_accounts.dart';
part 'mutators/ledger_state_budgets.dart';
part 'mutators/ledger_state_categories.dart';
part 'mutators/ledger_state_entries.dart';
part 'mutators/ledger_state_entry_validation.dart';
part 'mutators/ledger_state_holders.dart';
part 'invariants/ledger_state_invariants.dart';
part 'invariants/ledger_state_invariants_budgets.dart';
part 'invariants/ledger_state_invariants_categories.dart';
part 'invariants/ledger_state_invariants_entries.dart';
part 'invariants/ledger_state_invariants_holders.dart';
part 'invariants/ledger_state_invariants_plans.dart';
part 'mutators/ledger_state_plan_resolution.dart';
part 'mutators/ledger_state_plans.dart';
part 'mutators/ledger_state_pockets.dart';
part 'mutators/ledger_state_purge.dart';
part 'queries/ledger_state_attention.dart';
part 'queries/ledger_state_plan_attention.dart';
part 'queries/ledger_state_queries.dart';
part 'mutators/ledger_state_replace.dart';
part 'mutators/ledger_state_replay.dart';
part 'mutators/ledger_state_transaction.dart';
part 'mutators/ledger_state_sweep.dart';

class LedgerView {
  LedgerView._(
    this._moneySources,
    this._entries,
    this._binnedEntries,
    this._categories,
    this._plans,
    this._budgets,
  );

  LedgerView.of(LedgerView source)
    : this._(
        source._moneySources,
        source._entries,
        source._binnedEntries,
        source._categories,
        source._plans,
        source._budgets,
      );

  final Map<String, MoneySource> _moneySources;

  final Map<String, Entry> _entries;

  final Map<String, Entry> _binnedEntries;

  final Map<String, TransactionCategory> _categories;

  final Map<String, RecurringPlan> _plans;

  final Map<String, Budget> _budgets;

  late final Map<String, MoneySource> moneySources = UnmodifiableMapView(
    _moneySources,
  );

  late final Map<String, Entry> entries = UnmodifiableMapView(_entries);

  late final Map<String, Entry> binnedEntries = UnmodifiableMapView(
    _binnedEntries,
  );

  late final Map<String, TransactionCategory> categories = UnmodifiableMapView(
    _categories,
  );

  late final Map<String, RecurringPlan> plans = UnmodifiableMapView(_plans);

  late final Map<String, Budget> budgets = UnmodifiableMapView(_budgets);

  LedgerState snapshot() => LedgerState(
    moneySources: _moneySources,
    entries: _entries,
    binnedEntries: _binnedEntries,
    categories: _categories,
    plans: _plans,
    budgets: _budgets,
  );
}

class LedgerState extends LedgerView {
  LedgerState({
    Map<String, MoneySource>? moneySources,
    Map<String, Entry>? entries,
    Map<String, Entry>? binnedEntries,
    Map<String, TransactionCategory>? categories,
    Map<String, RecurringPlan>? plans,
    Map<String, Budget>? budgets,
  }) : super._(
         {...?moneySources},
         {...?entries},
         {...?binnedEntries},
         {...?categories},
         {...?plans},
         {...?budgets},
       );

  LedgerState.replaying(List<LedgerChange> changes)
    : super._({}, {}, {}, {}, {}, {}) {
    apply(changes);

    assertInvariants();
  }

  Map<String, LifecycleState>? _lifecycleAtLastCheck;

  List<LedgerChange> _checked(List<LedgerChange> changes) {
    assert(() {
      _assertChecked();
      return true;
    }(), 'Invariants must hold after a mutation.');
    return changes;
  }

  PlanResolution _checkedResolution(PlanResolution resolution) {
    assert(() {
      _assertChecked();
      return true;
    }(), 'Invariants must hold after plan resolution.');
    return resolution;
  }

  LifecycleState _editableLifecycle(LifecycleState stored) => stored;
}
