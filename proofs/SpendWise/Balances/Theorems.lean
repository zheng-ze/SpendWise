import SpendWise.Balances.Lemmas

namespace SpendWise.Balances

variable {Id : Type} [DecidableEq Id]

def totalBalance (normalize : Id → Id) (entries : List (Entry Id)) (sourceIDs : List Id) :
    Int :=
  (sourceIDs.map fun id => balance normalize id entries sourceIDs).sum

/-- The balances add up to the amounts of the applied entries that are not transfers. -/
theorem balances_sum (normalize : Id → Id) (entries : List (Entry Id)) (sourceIDs : List Id)
    (nodup : sourceIDs.Nodup) (normalized : ∀ id ∈ sourceIDs, normalize id = id) :
    totalBalance normalize entries sourceIDs =
      ((entries.filter fun entry =>
        applies entry sourceIDs && entry.destinationID.isNone).map (·.amount)).sum := by
  have each : (sourceIDs.map fun id => balance normalize id entries sourceIDs) =
      sourceIDs.map fun id => (entries.map (change id sourceIDs)).sum := by
    refine List.map_congr_left fun id member => ?_
    rw [balance_eq, normalized id member]
  unfold totalBalance
  rw [each, sum_balances entries sourceIDs nodup]

/-- A transfer added anywhere leaves the sum of all balances unchanged. -/
theorem transfer_conserves_total (normalize : Id → Id) (before after : List (Entry Id))
    (amount : Int) (source destination : Id) (sourceIDs : List Id)
    (nodup : sourceIDs.Nodup) (normalized : ∀ id ∈ sourceIDs, normalize id = id) :
    totalBalance normalize (before ++ ⟨amount, source, some destination⟩ :: after) sourceIDs =
      totalBalance normalize (before ++ after) sourceIDs := by
  rw [balances_sum _ _ _ nodup normalized, balances_sum _ _ _ nodup normalized]
  simp [List.filter_append]

/-- A transfer naming an unknown holder changes no balance. -/
theorem unknown_transfer_changes_nothing (normalize : Id → Id) (of : Id)
    (before after : List (Entry Id)) (amount : Int) (source destination : Id)
    (sourceIDs : List Id) (unknown : source ∉ sourceIDs ∨ destination ∉ sourceIDs) :
    balance normalize of (before ++ ⟨amount, source, some destination⟩ :: after) sourceIDs =
      balance normalize of (before ++ after) sourceIDs := by
  have skipped : applies ⟨amount, source, some destination⟩ sourceIDs = false := by
    rcases unknown with missing | missing <;> simp [applies, missing]
  have unchanged (total : Int) :
      step (normalize of) sourceIDs total ⟨amount, source, some destination⟩ = total := by
    simp [step, skipped]
  simp only [balance, List.foldl_append, List.foldl_cons, unchanged]

/-- Writing every amount at a finer scale scales every balance by the same factor. -/
theorem balance_scale (normalize : Id → Id) (of : Id) (entries : List (Entry Id))
    (sourceIDs : List Id) (factor : Int) :
    balance normalize of
        (entries.map fun entry => { entry with amount := entry.amount * factor }) sourceIDs =
      balance normalize of entries sourceIDs * factor := by
  have scaled (entry : Entry Id) :
      change (normalize of) sourceIDs { entry with amount := entry.amount * factor } =
        change (normalize of) sourceIDs entry * factor := by
    have same : applies { entry with amount := entry.amount * factor } sourceIDs =
        applies entry sourceIDs := rfl
    simp only [change, step, same]
    (repeat' split) <;> simp [Int.sub_eq_add_neg, Int.neg_mul]
  rw [balance_eq, balance_eq, ← sum_map_mul, List.map_map, List.map_map]
  simp only [Function.comp_def, scaled]

def exampleHolders : List Nat := [1, 2]

def exampleNormalize (id : Nat) : Nat := id % 10

def exampleEntries : List (Entry Nat) := [⟨100, 1, none⟩, ⟨30, 1, some 2⟩]

example : totalBalance exampleNormalize exampleEntries exampleHolders = 100 :=
  balances_sum exampleNormalize exampleEntries exampleHolders (by decide) (by decide)

example : totalBalance exampleNormalize exampleEntries exampleHolders =
    totalBalance exampleNormalize [⟨100, 1, none⟩] exampleHolders :=
  transfer_conserves_total exampleNormalize [⟨100, 1, none⟩] [] 30 1 2 exampleHolders
    (by decide) (by decide)

example : totalBalance exampleNormalize [⟨100, 1, none⟩, ⟨-30, 1, some 1⟩] exampleHolders =
    totalBalance exampleNormalize [⟨100, 1, none⟩] exampleHolders :=
  transfer_conserves_total exampleNormalize [⟨100, 1, none⟩] [] (-30) 1 1 exampleHolders
    (by decide) (by decide)

example : balance exampleNormalize 12 exampleEntries exampleHolders = 30 := by decide

example : balance exampleNormalize 1 [⟨100, 1, none⟩, ⟨30, 1, some 3⟩] exampleHolders =
    balance exampleNormalize 1 [⟨100, 1, none⟩] exampleHolders :=
  unknown_transfer_changes_nothing exampleNormalize 1 [⟨100, 1, none⟩] [] 30 1 3 exampleHolders
    (.inr (by decide))

end SpendWise.Balances
