import Lean

open Lean

def sourceRoot : System.FilePath := "SpendWise"

def allowedAxioms : List Name := [``propext, ``Classical.choice, ``Quot.sound]

def mainTheorems : List Name := [
  `SpendWise.Shares.sharePercents_ok,
  `SpendWise.Shares.shares_sum,
  `SpendWise.Shares.share_close,
  `SpendWise.Shares.sharePercents_scale,
  `SpendWise.Shares.sharePercents_rejects,
  `SpendWise.Balances.balances_sum,
  `SpendWise.Balances.transfer_conserves_total,
  `SpendWise.Balances.unknown_transfer_changes_nothing,
  `SpendWise.Balances.balance_scale,
  `SpendWise.MonthWindow.window_nonempty,
  `SpendWise.MonthWindow.window_ends_at_next_start,
  `SpendWise.MonthWindow.date_in_own_window,
  `SpendWise.MonthWindow.only_own_window,
  `SpendWise.Recurrence.number_lt_iff,
  `SpendWise.Recurrence.addDays_moves,
  `SpendWise.Recurrence.before_estimate,
  `SpendWise.Recurrence.stepFrom_increasing,
  `SpendWise.Recurrence.nextOccurrence_some,
  `SpendWise.Recurrence.nextOccurrence_none,
  `SpendWise.Recurrence.occurrences_mem,
  `SpendWise.Recurrence.occurrences_ascending,
  `SpendWise.NetWorth.netWorth_split,
  `SpendWise.NetWorth.netWorth_nonneg,
  `SpendWise.NetWorth.netWorth_difference,
  `SpendWise.NetWorth.holdings_nodup,
  `SpendWise.NetWorth.transfer_changes_net,
  `SpendWise.NetWorth.entry_outside_cutoff,
  `SpendWise.NetWorth.netWorth_before,
  `SpendWise.NetWorth.totals_skipped,
  `SpendWise.NetWorth.totals_income,
  `SpendWise.NetWorth.totals_expense,
  `SpendWise.NetWorth.totals_transfer,
  `SpendWise.NetWorth.expensing_account,
  `SpendWise.NetWorth.expensing_pocket,
  `SpendWise.NetWorth.expensing_unknown,
  `SpendWise.NetWorth.totals_nonneg,
  `SpendWise.Budgets.spend_eq_cost,
  `SpendWise.Budgets.counted_rows,
  `SpendWise.Budgets.counted_total_eq_spend,
  `SpendWise.Budgets.category_spend_splits,
  `SpendWise.Budgets.cap_adds_unparented,
  `SpendWise.Budgets.capped_spend_counts_once,
  `SpendWise.Budgets.unscoped_eq_month,
  `SpendWise.Budgets.capped_spend_le_month,
  `SpendWise.Budgets.spend_scale,
  `SpendWise.PlanSweep.mem_added,
  `SpendWise.PlanSweep.mem_failed,
  `SpendWise.PlanSweep.retires_iff,
  `SpendWise.PlanSweep.added_not_recorded,
  `SpendWise.PlanSweep.added_nodup,
  `SpendWise.PlanSweep.sweep_repeat,
  `SpendWise.PlanSweep.nothing_lost,
  `SpendWise.PlanSweep.retired_complete,
  `SpendWise.PlanSweep.same_sweeps,
  `SpendWise.PlanSweep.same_run,
  `SpendWise.PlanSweep.timing_independent
]

def sourceModules : IO (List Name) := do
  let modules ← IO.mkRef []
  forEachModuleInDir sourceRoot fun module => modules.modify ((`SpendWise ++ module) :: ·)
  modules.get

def declarationsIn (env : Environment) (modules : List Name) : List ConstantInfo :=
  let indices := modules.filterMap env.getModuleIdx?
  indices.flatMap fun index => (env.header.moduleData[index.toNat]!).constants.toList

def axiomsOf (env : Environment) (name : Name) : IO (List Name) := do
  let context : Core.Context := { fileName := "Audit.lean", fileMap := default }
  let axioms ← (collectAxioms name : CoreM (Array Name)).toIO' context { env }
  return axioms.toList

def violationsOf (env : Environment) (name : Name) : IO (List String) := do
  let axioms ← axiomsOf env name
  let disallowed := axioms.filter fun used => !allowedAxioms.contains used
  return disallowed.map fun used => s!"disallowed axiom: {name} uses {used}"

def reportMainTheorem (env : Environment) (name : Name) : IO Bool := do
  let some (.thmInfo _) := env.find? name
    | IO.println s!"missing main theorem: {name}"
      return false
  IO.println s!"{name}: {← axiomsOf env name}"
  return true

def main (args : List String) : IO UInt32 := do
  initSearchPath (← findSysroot)
  let modules ← if args.isEmpty then sourceModules else pure (args.map String.toName)
  let imports := modules.toArray.map fun module => { module : Import }
  let env ← importModules imports {}
  let declarations := declarationsIn env modules
  let theorems := declarations.filter fun info => info matches .thmInfo _
  if theorems.isEmpty then
    IO.println "no theorems found to audit"
    return 1
  let violations := (← declarations.mapM fun info => violationsOf env info.name).flatten
  violations.forM IO.println
  IO.println s!"audited {declarations.length} declarations, {theorems.length} of them theorems, \
    in {modules.length} modules"
  let mut complete := true
  if args.isEmpty then
    for name in mainTheorems do
      complete := (← reportMainTheorem env name) && complete
  return if violations.isEmpty && complete then 0 else 1
