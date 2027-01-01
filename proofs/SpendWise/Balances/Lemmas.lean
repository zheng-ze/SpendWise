import SpendWise.Balances.Model
import SpendWise.Sums

namespace SpendWise.Balances

variable {Id : Type} [DecidableEq Id]

/-- What one entry adds to one holder. -/
def change (holderID : Id) (sourceIDs : List Id) (entry : Entry Id) : Int :=
  step holderID sourceIDs 0 entry

theorem step_eq (holderID : Id) (sourceIDs : List Id) (total : Int) (entry : Entry Id) :
    step holderID sourceIDs total entry = total + change holderID sourceIDs entry := by
  unfold change step
  dsimp only
  (repeat' split) <;> omega

theorem foldl_step (holderID : Id) (sourceIDs : List Id) (entries : List (Entry Id))
    (start : Int) :
    entries.foldl (step holderID sourceIDs) start =
      start + (entries.map (change holderID sourceIDs)).sum := by
  induction entries generalizing start with
  | nil => simp
  | cons head tail hypothesis =>
    rw [List.foldl_cons, hypothesis, step_eq]
    simp only [List.map_cons, List.sum_cons]
    omega

theorem balance_eq (normalize : Id → Id) (of : Id) (entries : List (Entry Id))
    (sourceIDs : List Id) :
    balance normalize of entries sourceIDs =
      (entries.map (change (normalize of) sourceIDs)).sum := by
  simp [balance, foldl_step]

theorem sum_absent (holders : List Id) (target : Id) (amount : Int) (absent : target ∉ holders) :
    (holders.map fun id => if target = id then amount else 0).sum = 0 := by
  have zero : (holders.map fun id => if target = id then amount else 0) =
      holders.map fun _ => 0 := by
    refine List.map_congr_left fun id inHolders => ?_
    have different : target ≠ id := fun equal => absent (equal ▸ inHolders)
    simp [different]
  rw [zero, sum_map_zero]

theorem sum_single (holders : List Id) (target : Id) (amount : Int)
    (nodup : holders.Nodup) (member : target ∈ holders) :
    (holders.map fun id => if target = id then amount else 0).sum = amount := by
  induction holders with
  | nil => simp at member
  | cons head tail hypothesis =>
    rw [List.nodup_cons] at nodup
    rw [List.map_cons, List.sum_cons]
    by_cases same : target = head
    · subst same
      simp [sum_absent tail target amount nodup.1]
    · have inTail : target ∈ tail := (List.mem_cons.mp member).resolve_left same
      rw [hypothesis nodup.2 inTail]
      simp [same]

theorem change_transfer (holderID : Id) (sourceIDs : List Id) (entry : Entry Id) (target : Id)
    (isTransfer : entry.destinationID = some target)
    (applied : applies entry sourceIDs = true) :
    change holderID sourceIDs entry =
      (if target = holderID then entry.amount else 0) +
        (if entry.sourceID = holderID then -entry.amount else 0) := by
  simp only [change, step, applied, isTransfer, Option.isSome_some, Option.some.injEq]
  (repeat' split) <;> simp_all <;> omega

/-- What one entry adds to the sum of all balances. -/
def netAmount (sourceIDs : List Id) (entry : Entry Id) : Int :=
  if applies entry sourceIDs && entry.destinationID.isNone then entry.amount else 0

theorem sum_changes (entry : Entry Id) (sourceIDs : List Id) (nodup : sourceIDs.Nodup) :
    (sourceIDs.map fun id => change id sourceIDs entry).sum = netAmount sourceIDs entry := by
  obtain ⟨amount, source, destination⟩ := entry
  cases applied : applies ⟨amount, source, destination⟩ sourceIDs with
  | false => simp [change, step, netAmount, applied, sum_map_zero]
  | true =>
    cases destination with
    | none =>
      have known : source ∈ sourceIDs := by
        simpa [applies] using applied
      simp [change, step, netAmount, applied, sum_single _ _ _ nodup known]
    | some target =>
      have known : source ∈ sourceIDs ∧ target ∈ sourceIDs := by
        simpa [applies] using applied
      have each : (fun id => change id sourceIDs ⟨amount, source, some target⟩) =
          fun id => (if target = id then amount else 0) +
            (if source = id then -amount else 0) :=
        funext fun id => change_transfer id sourceIDs _ target rfl applied
      rw [each, sum_map_add, sum_single _ _ _ nodup known.2, sum_single _ _ _ nodup known.1]
      simp [netAmount, Int.add_right_neg]

theorem sum_balances (entries : List (Entry Id)) (sourceIDs : List Id)
    (nodup : sourceIDs.Nodup) :
    (sourceIDs.map fun id => (entries.map (change id sourceIDs)).sum).sum =
      ((entries.filter fun entry =>
        applies entry sourceIDs && entry.destinationID.isNone).map (·.amount)).sum := by
  induction entries with
  | nil => simp [sum_map_zero]
  | cons head tail hypothesis =>
    simp only [List.map_cons, List.sum_cons, List.filter_cons]
    rw [sum_map_add, hypothesis, sum_changes head sourceIDs nodup, netAmount]
    split <;> simp

end SpendWise.Balances
