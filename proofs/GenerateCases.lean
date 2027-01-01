import SpendWise.Balances.Cases
import SpendWise.Budgets.Cases
import SpendWise.MonthWindow.Cases
import SpendWise.NetWorth.Cases
import SpendWise.PlanSweep.Cases
import SpendWise.Recurrence.Cases
import SpendWise.Shares.Cases

def caseFiles : List (System.FilePath × String) := [
  ("packages/analysis/test/generated/share_cases.g.dart", SpendWise.Shares.Cases.dartFile),
  ("packages/analysis/test/generated/budget_cases.g.dart", SpendWise.Budgets.Cases.dartFile),
  ("packages/domain/test/generated/balance_cases.g.dart", SpendWise.Balances.Cases.dartFile),
  ("packages/domain/test/generated/month_window_cases.g.dart",
    SpendWise.MonthWindow.Cases.dartFile),
  ("packages/domain/test/generated/recurrence_cases.g.dart", SpendWise.Recurrence.Cases.dartFile),
  ("packages/domain/test/generated/net_worth_cases.g.dart", SpendWise.NetWorth.Cases.dartFile),
  ("packages/domain/test/generated/plan_sweep_cases.g.dart", SpendWise.PlanSweep.Cases.dartFile),
]

def main (args : List String) : IO UInt32 := do
  let [root] := args
    | IO.eprintln "usage: GenerateCases.lean <output root>"
      return 2
  for (path, contents) in caseFiles do
    let target := System.FilePath.mk root / path
    if let some folder := target.parent then IO.FS.createDirAll folder
    IO.FS.writeFile target contents
  return 0
