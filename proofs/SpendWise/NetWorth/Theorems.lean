import SpendWise.NetWorth.Lemmas

namespace SpendWise.NetWorth

open SpendWise.MonthWindow (Instant isBefore)

variable {Id : Type} [DecidableEq Id]

def net (worth : Worth) : Int :=
  worth.asset - worth.liability

/-- Assets are the positive account totals and liabilities the negative ones, never netted. -/
theorem netWorth_split (normalize : Id → Id) (ledger : Ledger Id) (before : Option Instant) :
    let values := includedTotals normalize ledger (countedEntries ledger before)
    (netWorth normalize ledger before).asset = positiveSum values ∧
      (netWorth normalize ledger before).liability = -negativeSum values := by
  simp [netWorth, foldl_addSource, includedTotals, countedAccounts, countedEntries, accounts]

theorem netWorth_nonneg (normalize : Id → Id) (ledger : Ledger Id) (before : Option Instant) :
    0 ≤ (netWorth normalize ledger before).asset ∧
      0 ≤ (netWorth normalize ledger before).liability := by
  obtain ⟨asset, liability⟩ := netWorth_split normalize ledger before
  have positive := positiveSum_nonneg
    (includedTotals normalize ledger (countedEntries ledger before))
  have negative := negativeSum_nonpos
    (includedTotals normalize ledger (countedEntries ledger before))
  omega

theorem netWorth_difference (normalize : Id → Id) (ledger : Ledger Id)
    (before : Option Instant) :
    net (netWorth normalize ledger before) =
      (includedTotals normalize ledger (countedEntries ledger before)).sum := by
  obtain ⟨asset, liability⟩ := netWorth_split normalize ledger before
  have split := sum_split (includedTotals normalize ledger (countedEntries ledger before))
  unfold net
  omega

/-- Unique source IDs and pocket links that name one pocket once, never an account, give unique
holdings. -/
theorem holdings_nodup (ledger : Ledger Id) (unique : (sourceIDs ledger).Nodup)
    (links : ∀ account ∈ accounts ledger, account.subPocketIDs.Nodup)
    (exclusive : (accounts ledger).Pairwise fun first second =>
      ∀ pocket ∈ first.subPocketIDs, pocket ∉ second.subPocketIDs)
    (pockets : ∀ account ∈ accounts ledger, ∀ pocket ∈ account.subPocketIDs,
      ∀ other ∈ accounts ledger, pocket ≠ other.id) :
    (holdings ledger).Nodup := by
  have listed (account) (member : account ∈ countedAccounts ledger) :
      account ∈ accounts ledger := (List.mem_filter.mp member).1
  have linked (account : Account Id) (pocket) (member : pocket ∈ countedPockets ledger account) :
      pocket ∈ account.subPocketIDs := (List.mem_filter.mp member).1
  have different : (accounts ledger).Pairwise fun first second => first.id ≠ second.id :=
    List.pairwise_map.mp (accounts_nodup ledger unique)
  unfold holdings List.Nodup
  rw [List.pairwise_flatMap]
  constructor
  · intro account member
    refine List.nodup_cons.mpr ⟨fun inside => ?_, ?_⟩
    · exact pockets account (listed _ member) _ (linked _ _ inside) account (listed _ member) rfl
    · exact (links account (listed _ member)).sublist List.filter_sublist
  · refine List.Pairwise.imp_of_mem ?_
      ((different.and exclusive).sublist List.filter_sublist)
    intro first second inFirst inSecond ⟨ids, shared⟩ left inLeft right inRight equal
    subst equal
    rcases List.mem_cons.mp inLeft with ownFirst | pocketFirst <;>
      rcases List.mem_cons.mp inRight with ownSecond | pocketSecond
    · exact ids (ownFirst.symm.trans ownSecond)
    · exact pockets second (listed _ inSecond) _ (linked _ _ pocketSecond) first
        (listed _ inFirst) ownFirst
    · exact pockets first (listed _ inFirst) _ (linked _ _ pocketFirst) second
        (listed _ inSecond) ownSecond
    · exact shared _ (linked _ _ pocketFirst) (linked _ _ pocketSecond)

/-- A transfer between known holders moves net worth only when it crosses the holdings. -/
theorem transfer_changes_net (normalize : Id → Id) (ledger : Ledger Id)
    (earlier later : List (Entry Id)) (transfer : Entry Id) (destination : Id)
    (before : Option Instant)
    (isTransfer : transfer.destinationID = some destination)
    (fromKnown : transfer.sourceID ∈ sourceIDs ledger)
    (toKnown : destination ∈ sourceIDs ledger)
    (dated : ∀ day, before = some day → isBefore transfer.date (startOfDayUtc day) = true)
    (nodup : (holdings ledger).Nodup)
    (normalized : ∀ id ∈ sourceIDs ledger, normalize id = id) :
    net (netWorth normalize { ledger with entries := earlier ++ transfer :: later } before) =
      net (netWorth normalize { ledger with entries := earlier ++ later } before) +
        transfer.amount * ((if destination ∈ holdings ledger then 1 else 0) -
          (if transfer.sourceID ∈ holdings ledger then 1 else 0)) := by
  have kept : entriesBefore [transfer] before = [transfer] := by
    cases before with
    | none => rfl
    | some day => simp [entriesBefore, dated day rfl]
  have split : earlier ++ transfer :: later = earlier ++ ([transfer] ++ later) := rfl
  have applied : Balances.applies transfer.toEntry (sourceIDs ledger) = true := by
    simp [Balances.applies, isTransfer, fromKnown, toKnown]
  have moved : ((holdings ledger).map fun holder =>
        Balances.change holder (sourceIDs ledger) transfer.toEntry).sum =
      transfer.amount * ((if destination ∈ holdings ledger then 1 else 0) -
        (if transfer.sourceID ∈ holdings ledger then 1 else 0)) := by
    have each : (fun holder => Balances.change holder (sourceIDs ledger) transfer.toEntry) =
        fun holder => (if destination = holder then transfer.amount else 0) +
          (if transfer.sourceID = holder then -transfer.amount else 0) :=
      funext fun holder =>
        Balances.change_transfer holder (sourceIDs ledger) _ destination isTransfer applied
    rw [each, sum_map_add, sum_indicator _ _ _ nodup, sum_indicator _ _ _ nodup]
    (repeat' split) <;> omega
  have balances (entries : List (Balances.Entry Id)) :
      ((holdings ledger).map fun holder =>
          Balances.balance normalize holder entries (sourceIDs ledger)) =
        (holdings ledger).map fun holder =>
          (entries.map (Balances.change holder (sourceIDs ledger))).sum := by
    refine List.map_congr_left fun holder member => ?_
    rw [Balances.balance_eq, normalized holder (holding_known ledger holder member)]
  have same (entries : List (Entry Id)) :
      holdings { ledger with entries := entries } = holdings ledger ∧
        sourceIDs { ledger with entries := entries } = sourceIDs ledger := ⟨rfl, rfl⟩
  simp only [netWorth_difference, sum_includedTotals, same, countedEntries, split,
    entriesBefore_append, kept, balances, List.map_append, List.map_cons, List.map_nil,
    List.sum_append, List.sum_cons, List.sum_nil, sum_map_add, sum_map_zero, moved]
  omega

/-- An entry on or after the cutoff day has no effect. -/
theorem entry_outside_cutoff (normalize : Id → Id) (ledger : Ledger Id)
    (earlier later : List (Entry Id)) (entry : Entry Id) (day : Instant)
    (outside : isBefore entry.date (startOfDayUtc day) = false) :
    netWorth normalize { ledger with entries := earlier ++ entry :: later } (some day) =
      netWorth normalize { ledger with entries := earlier ++ later } (some day) := by
  have dropped : entriesBefore [entry] (some day) = [] := by
    simp [entriesBefore, outside]
  have split : earlier ++ entry :: later = earlier ++ ([entry] ++ later) := rfl
  have same : entriesBefore (earlier ++ entry :: later) (some day) =
      entriesBefore (earlier ++ later) (some day) := by
    simp only [split, entriesBefore_append, dropped, List.nil_append]
  simp only [netWorth, countedEntries, same]
  rfl

theorem netWorth_before (normalize : Id → Id) (ledger : Ledger Id) (day : Instant) :
    netWorth normalize ledger (some day) =
      netWorth normalize
        { ledger with
          entries := ledger.entries.filter fun entry =>
            isBefore entry.date (startOfDayUtc day) }
        none := rfl

theorem totals_skipped (entry : Entry Id) (ledger : Ledger Id) (sources : List Id)
    (skipped : Balances.applies entry.toEntry sources = false ∨
      entry.includeInAnalysis = false) :
    totals entry ledger sources = ⟨0, 0⟩ := by
  rcases skipped with reason | reason <;> simp [totals, reason]

theorem totals_income (entry : Entry Id) (ledger : Ledger Id) (sources : List Id)
    (applied : Balances.applies entry.toEntry sources = true)
    (included : entry.includeInAnalysis = true) (single : entry.destinationID = none)
    (positive : 0 ≤ entry.amount) :
    totals entry ledger sources = ⟨entry.amount, 0⟩ := by
  have notNegative : ¬entry.amount < 0 := by omega
  simp [totals, applied, included, single, notNegative]

theorem totals_expense (entry : Entry Id) (ledger : Ledger Id) (sources : List Id)
    (applied : Balances.applies entry.toEntry sources = true)
    (included : entry.includeInAnalysis = true) (single : entry.destinationID = none)
    (negative : entry.amount < 0) :
    totals entry ledger sources = ⟨0, -entry.amount⟩ := by
  simp [totals, applied, included, single, negative]

theorem totals_transfer (entry : Entry Id) (ledger : Ledger Id) (sources : List Id)
    (destination : Id) (applied : Balances.applies entry.toEntry sources = true)
    (included : entry.includeInAnalysis = true)
    (isTransfer : entry.destinationID = some destination) :
    totals entry ledger sources =
      ⟨if (expensingType ledger (some entry.sourceID)).isSome then entry.amount else 0,
        if (expensingType ledger (some destination)).isSome then entry.amount else 0⟩ := by
  simp [totals, applied, included, isTransfer]

/-- An account expenses incoming transfers by its own flag and type. -/
theorem expensing_account (ledger : Ledger Id) (holderID : Id) (account : Account Id)
    (found : lookup ledger holderID = some (.account account)) :
    (expensingType ledger (some holderID)).isSome =
      (account.incomingTransfersAsExpenses && account.type.allowsTransfersAsExpense) := by
  cases flagged : account.incomingTransfersAsExpenses <;>
    cases allowed : account.type.allowsTransfersAsExpense <;>
    simp [expensingType, found, Source.incomingTransfersAsExpenses, Source.asAccount,
      Option.filter, flagged, allowed]

/-- A pocket expenses incoming transfers by its own flag and its owner's type. -/
theorem expensing_pocket (ledger : Ledger Id) (holderID : Id) (pocket : SubPocket Id)
    (found : lookup ledger holderID = some (.pocket pocket)) :
    (expensingType ledger (some holderID)).isSome =
      (pocket.incomingTransfersAsExpenses &&
        (owningAccount ledger pocket.id).any fun owner =>
          owner.type.allowsTransfersAsExpense) := by
  cases flagged : pocket.incomingTransfersAsExpenses with
  | false => simp [expensingType, found, Source.incomingTransfersAsExpenses, flagged]
  | true =>
    cases owned : owningAccount ledger pocket.id with
    | none =>
      simp [expensingType, found, Source.incomingTransfersAsExpenses, Source.asAccount,
        Source.id, flagged, owned]
    | some owner =>
      cases allowed : owner.type.allowsTransfersAsExpense <;>
        simp [expensingType, found, Source.incomingTransfersAsExpenses, Source.asAccount,
          Source.id, Option.filter, flagged, owned, allowed]

theorem expensing_unknown (ledger : Ledger Id) (holderID : Id)
    (unknown : lookup ledger holderID = none) :
    expensingType ledger (some holderID) = none := by
  simp [expensingType, unknown]

theorem totals_nonneg (entry : Entry Id) (ledger : Ledger Id) (sources : List Id)
    (transfers : entry.destinationID.isSome = true → 0 ≤ entry.amount) :
    0 ≤ (totals entry ledger sources).income ∧ 0 ≤ (totals entry ledger sources).expense := by
  unfold totals
  split
  · simp
  · split
    · rename_i destination isTransfer
      have positive : 0 ≤ entry.amount := transfers (by simp [isTransfer])
      constructor <;> dsimp only <;> split <;> omega
    · split <;> constructor <;> dsimp only <;> omega

def exampleAccount : Account Nat := ⟨1, .savings, [3], true, true, .active⟩

def examplePocket : SubPocket Nat := ⟨3, true, .active⟩

def exampleLedger : Ledger Nat :=
  ⟨[.account exampleAccount, .account ⟨2, .cash, [], false, false, .active⟩,
    .pocket examplePocket], []⟩

def exampleDay : Instant := ⟨2026, 3, 10, 0⟩

def exampleTransfer : Entry Nat := ⟨⟨30, 2, some 1⟩, ⟨2026, 3, 9, 0⟩, true⟩

def exampleSpend : Entry Nat := ⟨⟨-5, 1, none⟩, ⟨2026, 3, 10, 0⟩, true⟩

example : (holdings exampleLedger).Nodup :=
  holdings_nodup exampleLedger (by decide) (by decide) (by decide) (by decide)

example : net (netWorth id { exampleLedger with entries := [exampleTransfer] }
      (some exampleDay)) =
    net (netWorth id { exampleLedger with entries := [] } (some exampleDay)) + 30 * (1 - 0) :=
  transfer_changes_net id exampleLedger [] [] exampleTransfer 1 (some exampleDay) rfl
    (by decide) (by decide) (by intro day same; cases same; decide) (by decide) (by decide)

example : netWorth id { exampleLedger with entries := [exampleSpend] } (some exampleDay) =
    netWorth id { exampleLedger with entries := [] } (some exampleDay) :=
  entry_outside_cutoff id exampleLedger [] [] exampleSpend exampleDay (by decide)

example : totals exampleSpend exampleLedger [1] = ⟨0, 5⟩ :=
  totals_expense exampleSpend exampleLedger [1] (by decide) rfl rfl (by decide)

example : totals { exampleSpend with amount := 5 } exampleLedger [1] = ⟨5, 0⟩ :=
  totals_income _ exampleLedger [1] (by decide) rfl rfl (by decide)

example : totals exampleSpend exampleLedger [] = ⟨0, 0⟩ :=
  totals_skipped exampleSpend exampleLedger [] (.inl (by decide))

example : totals exampleTransfer exampleLedger [1, 2] = ⟨0, 30⟩ :=
  totals_transfer exampleTransfer exampleLedger [1, 2] 1 (by decide) rfl rfl

example : (expensingType exampleLedger (some 1)).isSome = true :=
  expensing_account exampleLedger 1 exampleAccount rfl

example : (expensingType exampleLedger (some 3)).isSome = true :=
  expensing_pocket exampleLedger 3 examplePocket rfl

example : expensingType exampleLedger (some 9) = none :=
  expensing_unknown exampleLedger 9 rfl

example : 0 ≤ (totals exampleTransfer exampleLedger [1, 2]).income ∧
    0 ≤ (totals exampleTransfer exampleLedger [1, 2]).expense :=
  totals_nonneg exampleTransfer exampleLedger [1, 2] (by decide)

end SpendWise.NetWorth
