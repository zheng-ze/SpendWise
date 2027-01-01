import SpendWise.PlanSweep.Model
import SpendWise.Recurrence.Theorems

namespace SpendWise.PlanSweep

open SpendWise.Recurrence

/-- A day of the schedule that is not past the end date. -/
def Scheduled (plan : Plan) (date : Date) : Prop :=
  (∃ n, 0 ≤ n ∧ stepFrom plan.frequency plan.anchor n = date) ∧ pastEnd plan.endDate date = false

/-- The occurrence needs no new failure: it is already recorded or `record` accepts it. -/
def Passes (recorded : List Date) (accepts : Date → Bool) (date : Date) : Prop :=
  date ∈ recorded ∨ accepts date = true

theorem scheduled_valid (plan : Plan) (date : Date) (scheduled : Scheduled plan date) :
    date.Valid := by
  obtain ⟨⟨n, _, value⟩, _⟩ := scheduled
  rw [← value]
  unfold stepFrom
  cases plan.frequency
  case weekly => exact (addDays_spec _ _ plan.valid).1
  case biweekly => exact (addDays_spec _ _ plan.valid).1
  all_goals exact (addMonths_spec _ _ plan.valid).1

theorem mem_due (plan : Plan) (cursor : Date) (now : Instant) (valid : cursor.Valid)
    (date : Date) :
    date ∈ due plan cursor now ↔
      Scheduled plan date ∧ cursor.number < date.number ∧ date.number ≤ now.date.number := by
  unfold due Scheduled
  rw [occurrences_mem _ _ _ _ _ _ valid]
  simp only
  constructor
  · rintro ⟨step, after, upTo, open_⟩
    exact ⟨⟨step, open_⟩, after, upTo⟩
  · rintro ⟨⟨step, open_⟩, after, upTo⟩
    exact ⟨step, after, upTo, open_⟩

theorem due_ascending (plan : Plan) (cursor : Date) (now : Instant) :
    (due plan cursor now).Pairwise (fun first second => first.number < second.number) :=
  occurrences_ascending _ _ _ _ _ _

theorem foldl_failed (recorded : List Date) (accepts : Date → Bool) (dates : List Date)
    (loop : Loop) :
    (dates.foldl (visit recorded accepts) loop).failed =
      loop.failed ++ dates.filter (fun date => decide (date ∉ recorded ∧ accepts date = false)) := by
  induction dates generalizing loop with
  | nil => simp
  | cons head tail step =>
    rw [List.foldl_cons, step, List.filter_cons]
    unfold visit
    by_cases known : head ∈ recorded
    · simp [known]
    · cases answer : accepts head <;> simp [known]

theorem foldl_added (recorded : List Date) (accepts : Date → Bool) (dates : List Date)
    (loop : Loop) :
    (dates.foldl (visit recorded accepts) loop).added =
      loop.added ++ dates.filter (fun date => decide (date ∉ recorded ∧ accepts date = true)) := by
  induction dates generalizing loop with
  | nil => simp
  | cons head tail step =>
    rw [List.foldl_cons, step, List.filter_cons]
    unfold visit
    by_cases known : head ∈ recorded
    · simp [known]
    · cases answer : accepts head <;> simp [known]

theorem foldl_cursor_after_failure (recorded : List Date) (accepts : Date → Bool)
    (dates : List Date) (loop : Loop) (failed : loop.failed ≠ []) :
    (dates.foldl (visit recorded accepts) loop).cursor = loop.cursor := by
  induction dates generalizing loop with
  | nil => rfl
  | cons head tail step =>
    have kept : (visit recorded accepts loop head).failed ≠ [] := by
      unfold visit
      split
      · simp
      · exact failed
    have same : (visit recorded accepts loop head).cursor = loop.cursor := by
      have some_ : loop.failed.isEmpty = false := by simpa using failed
      unfold visit
      split
      · rfl
      · simp [some_]
    rw [List.foldl_cons, step _ kept, same]

/-- The cursor of the loop sits just before the first occurrence that fails. -/
theorem foldl_cursor (recorded : List Date) (accepts : Date → Bool) (dates : List Date)
    (loop : Loop) (clean : loop.failed = [])
    (ascending : dates.Pairwise (fun first second => first.number < second.number))
    (above : ∀ date ∈ dates, loop.cursor.number < date.number) :
    let result := (dates.foldl (visit recorded accepts) loop).cursor
    (result = loop.cursor ∨ result ∈ dates) ∧ loop.cursor.number ≤ result.number ∧
      ∀ date ∈ dates, (date.number ≤ result.number ↔
        ∀ other ∈ dates, other.number ≤ date.number → Passes recorded accepts other) := by
  induction dates generalizing loop with
  | nil => simp
  | cons head tail step =>
    obtain ⟨headFirst, tailAscending⟩ := List.pairwise_cons.mp ascending
    have headAbove := above head (List.mem_cons_self ..)
    simp only [List.foldl_cons]
    by_cases fails : head ∉ recorded ∧ accepts head = false
    · have visited : visit recorded accepts loop head =
          { loop with failed := loop.failed ++ [head] } := by
        unfold visit
        exact ite_eq_left fails
      rw [visited, foldl_cursor_after_failure _ _ _ _ (by simp)]
      refine ⟨.inl rfl, Int.le_refl _, fun date member => ?_⟩
      have past := above date member
      refine ⟨fun low => by simp only at low; omega, fun passing => ?_⟩
      have headLow : head.number ≤ date.number := by
        rcases List.mem_cons.mp member with rfl | inTail
        · exact Int.le_refl _
        · exact Int.le_of_lt (headFirst date inTail)
      rcases passing head (List.mem_cons_self ..) headLow with known | accepted
      · exact absurd known fails.1
      · rw [fails.2] at accepted
        contradiction
    · have passes : Passes recorded accepts head := by
        by_cases known : head ∈ recorded
        · exact .inl known
        · refine .inr ?_
          cases answer : accepts head
          · exact absurd ⟨known, answer⟩ fails
          · rfl
      have kept : (visit recorded accepts loop head).failed = [] := by
        unfold visit
        rw [ite_eq_right fails]
        exact clean
      have moved : (visit recorded accepts loop head).cursor = head := by
        unfold visit
        rw [ite_eq_right fails]
        simp [clean]
      have rest := step (visit recorded accepts loop head) kept tailAscending
        (by rw [moved]; exact headFirst)
      simp only [moved] at rest
      obtain ⟨from_, reached, spec⟩ := rest
      refine ⟨.inr ?_, by omega, fun date member => ?_⟩
      · rcases from_ with same | inTail
        · rw [same]
          exact List.mem_cons_self ..
        · exact List.mem_cons_of_mem _ inTail
      rcases List.mem_cons.mp member with same | inTail
      · subst same
        refine ⟨fun _ other otherMember low => ?_, fun _ => reached⟩
        rcases List.mem_cons.mp otherMember with equal | later
        · rw [equal]
          exact passes
        · have := headFirst other later
          omega
      · rw [spec date inTail]
        constructor
        · intro passing other otherMember low
          rcases List.mem_cons.mp otherMember with equal | later
          · rw [equal]
            exact passes
          · exact passing other later low
        · exact fun passing other later low => passing other (List.mem_cons_of_mem _ later) low

end SpendWise.PlanSweep
