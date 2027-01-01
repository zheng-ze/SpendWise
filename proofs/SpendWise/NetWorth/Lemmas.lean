import SpendWise.NetWorth.Model
import SpendWise.Balances.Lemmas

namespace SpendWise.NetWorth

open SpendWise.MonthWindow (Instant)

variable {Id : Type} [DecidableEq Id]

def countedAccounts (ledger : Ledger Id) : List (Account Id) :=
  (accounts ledger).filter counts

def countedPockets (ledger : Ledger Id) (account : Account Id) : List Id :=
  account.subPocketIDs.filter (activeSources ledger).contains

/-- The holders whose balances make up net worth. -/
def holdings (ledger : Ledger Id) : List Id :=
  (countedAccounts ledger).flatMap fun account => account.id :: countedPockets ledger account

def includedTotals (normalize : Id → Id) (ledger : Ledger Id)
    (entries : List (Balances.Entry Id)) : List Int :=
  (countedAccounts ledger).map fun account =>
    accountTotal normalize account entries (sourceIDs ledger) (activeSources ledger)

def positiveSum (values : List Int) : Int :=
  (values.filter fun value => decide (0 ≤ value)).sum

def negativeSum (values : List Int) : Int :=
  (values.filter fun value => decide (value < 0)).sum

omit [DecidableEq Id] in
theorem entriesBefore_append (first second : List (Entry Id)) (before : Option Instant) :
    entriesBefore (first ++ second) before =
      entriesBefore first before ++ entriesBefore second before := by
  cases before with
  | none => rfl
  | some day => simp [entriesBefore, List.filter_append]

omit [DecidableEq Id] in
theorem foldl_addSource (totalOf : Account Id → Int) (sources : List (Source Id))
    (start : Worth) :
    sources.foldl (addSource totalOf) start =
      let values := ((sources.filterMap Source.asAccount).filter counts).map totalOf
      ⟨start.asset + positiveSum values, start.liability - negativeSum values⟩ := by
  induction sources generalizing start with
  | nil => simp [positiveSum, negativeSum]
  | cons head tail hypothesis =>
    rw [List.foldl_cons, hypothesis]
    cases head with
    | pocket pocket => simp [addSource, Source.asAccount, List.filterMap_cons]
    | account account =>
      cases included : counts account with
      | false => simp [addSource, Source.asAccount, included]
      | true =>
        by_cases negative : totalOf account < 0
        · have notPositive : ¬0 ≤ totalOf account := by omega
          simp [addSource, addTotal, Source.asAccount, included, negative, notPositive,
            positiveSum, negativeSum]
          omega
        · have positive : 0 ≤ totalOf account := by omega
          simp [addSource, addTotal, Source.asAccount, included, negative, positive,
            positiveSum, negativeSum]
          omega

omit [DecidableEq Id] in
theorem positiveSum_nonneg (values : List Int) : 0 ≤ positiveSum values := by
  induction values with
  | nil => simp [positiveSum]
  | cons head tail hypothesis =>
    unfold positiveSum at *
    by_cases positive : 0 ≤ head <;> simp [positive] <;> omega

omit [DecidableEq Id] in
theorem negativeSum_nonpos (values : List Int) : negativeSum values ≤ 0 := by
  induction values with
  | nil => simp [negativeSum]
  | cons head tail hypothesis =>
    unfold negativeSum at *
    by_cases negative : head < 0 <;> simp [negative] <;> omega

omit [DecidableEq Id] in
theorem sum_split (values : List Int) : positiveSum values + negativeSum values = values.sum := by
  induction values with
  | nil => simp [positiveSum, negativeSum]
  | cons head tail hypothesis =>
    unfold positiveSum negativeSum at *
    by_cases negative : head < 0
    · have notPositive : ¬0 ≤ head := by omega
      simp [negative, notPositive]
      omega
    · have positive : 0 ≤ head := by omega
      simp [negative, positive]
      omega

theorem accountTotal_eq (normalize : Id → Id) (ledger : Ledger Id) (account : Account Id)
    (entries : List (Balances.Entry Id)) :
    accountTotal normalize account entries (sourceIDs ledger) (activeSources ledger) =
      ((account.id :: countedPockets ledger account).map fun holder =>
        Balances.balance normalize holder entries (sourceIDs ledger)).sum := by
  have folded (pockets : List Id) (start : Int) :
      pockets.foldl
          (fun total pocketID =>
            if !(activeSources ledger).contains pocketID then total
            else total + Balances.balance normalize pocketID entries (sourceIDs ledger))
          start =
        start + ((pockets.filter (activeSources ledger).contains).map fun holder =>
          Balances.balance normalize holder entries (sourceIDs ledger)).sum := by
    induction pockets generalizing start with
    | nil => simp
    | cons head tail hypothesis =>
      rw [List.foldl_cons, hypothesis]
      cases active : (activeSources ledger).contains head with
      | false =>
        rw [List.filter_cons_of_neg (by simpa using active)]
        simp
      | true =>
        rw [List.filter_cons_of_pos active]
        simp
        omega
  rw [accountTotal, folded, List.map_cons, List.sum_cons, countedPockets]

omit [DecidableEq Id] in
theorem sum_flatMap_map (items : List (Account Id)) (parts : Account Id → List Id)
    (value : Id → Int) :
    (items.map fun item => ((parts item).map value).sum).sum =
      ((items.flatMap parts).map value).sum := by
  induction items with
  | nil => simp
  | cons head tail hypothesis => simp [hypothesis]

theorem sum_includedTotals (normalize : Id → Id) (ledger : Ledger Id)
    (entries : List (Balances.Entry Id)) :
    (includedTotals normalize ledger entries).sum =
      ((holdings ledger).map fun holder =>
        Balances.balance normalize holder entries (sourceIDs ledger)).sum := by
  simp only [includedTotals, accountTotal_eq, holdings]
  exact sum_flatMap_map _ _ _

theorem holding_known (ledger : Ledger Id) (holder : Id) (member : holder ∈ holdings ledger) :
    holder ∈ sourceIDs ledger := by
  simp only [holdings, List.mem_flatMap, List.mem_cons] at member
  obtain ⟨account, counted, same | pocket⟩ := member
  · have listed := (List.mem_filter.mp counted).1
    obtain ⟨source, inSources, isAccount⟩ := List.mem_filterMap.mp listed
    cases source with
    | pocket pocket => simp [Source.asAccount] at isAccount
    | account found =>
      simp only [Source.asAccount, Option.some.injEq] at isAccount
      subst isAccount same
      exact List.mem_map.mpr ⟨_, inSources, rfl⟩
  · have active : holder ∈ activeSources ledger := by
      simpa using (List.mem_filter.mp pocket).2
    obtain ⟨source, inSources, sameID⟩ := List.mem_map.mp active
    exact List.mem_map.mpr ⟨source, (List.mem_filter.mp inSources).1, sameID⟩

theorem sum_indicator (holders : List Id) (target : Id) (amount : Int) (nodup : holders.Nodup) :
    (holders.map fun id => if target = id then amount else 0).sum =
      if target ∈ holders then amount else 0 := by
  by_cases member : target ∈ holders
  · rw [ite_eq_left member, Balances.sum_single _ _ _ nodup member]
  · rw [ite_eq_right member, Balances.sum_absent _ _ _ member]

omit [DecidableEq Id] in
theorem accounts_nodup (ledger : Ledger Id) (nodup : (sourceIDs ledger).Nodup) :
    ((accounts ledger).map Account.id).Nodup := by
  have kept (sources : List (Source Id)) :
      ((sources.filterMap Source.asAccount).map Account.id).Sublist (sources.map Source.id) := by
    induction sources with
    | nil => simp
    | cons head tail hypothesis =>
      cases head with
      | account account => exact hypothesis.cons_cons _
      | pocket pocket => exact hypothesis.cons _
  exact nodup.sublist (kept ledger.sources)

end SpendWise.NetWorth
