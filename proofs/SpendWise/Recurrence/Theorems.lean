import SpendWise.MonthWindow.Model
import SpendWise.Recurrence.Model

namespace SpendWise.Recurrence

def Date.atMidnight (date : Date) : MonthWindow.Instant :=
  { year := date.year, month := date.month, day := date.day, time := 0 }

/-- `Date.number` orders days as `MonthWindow.Before` orders their midnights. -/
theorem number_lt_iff (first second : Date) (firstValid : first.Valid)
    (secondValid : second.Valid) :
    first.number < second.number ↔ MonthWindow.Before first.atMidnight second.atMidnight := by
  simp only [MonthWindow.Before, Date.atMidnight, Nat.lt_irrefl, and_false, or_false]
  have firstMonths : 1 ≤ first.month ∧ first.month ≤ 12 := ⟨firstValid.1, firstValid.2.1⟩
  have secondMonths : 1 ≤ second.month ∧ second.month ≤ 12 := ⟨secondValid.1, secondValid.2.1⟩
  rcases Int.lt_trichotomy (monthIndex first) (monthIndex second) with earlier | same | later
  · have := number_lt_of_monthIndex_lt _ _ firstValid secondValid earlier
    unfold monthIndex at earlier
    omega
  · have one := number_eq_monthStart first firstValid
    have two := number_eq_monthStart second secondValid
    rw [same] at one
    unfold monthIndex at same
    omega
  · have := number_lt_of_monthIndex_lt _ _ secondValid firstValid later
    unfold monthIndex at later
    omega

/-- Adding days moves a valid date that many days along the time line. -/
theorem addDays_moves (date : Date) (days : Int) (valid : date.Valid) :
    (addDays date days).Valid ∧ (addDays date days).number = date.number + days :=
  addDays_spec date days valid

/-- Every step before the estimate falls before the reference day. -/
theorem before_estimate (frequency : Frequency) (anchor date : Date) (anchorValid : anchor.Valid)
    (dateValid : date.Valid) (stepCount : Int) (low : 0 ≤ stepCount)
    (high : stepCount < stepCountBefore frequency anchor date) :
    (stepFrom frequency anchor stepCount).number < date.number :=
  stepFrom_before frequency anchor date anchorValid dateValid stepCount low high

/-- Later steps fall on later days. -/
theorem stepFrom_increasing (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (first second : Int) (earlier : first < second) :
    (stepFrom frequency anchor first).number < (stepFrom frequency anchor second).number :=
  stepFrom_strict frequency anchor valid first second earlier

theorem nextFrom_some (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (endDate : Option Date) (reference : Date) (start : Int) (result : Date)
    (found : nextFrom frequency anchor valid endDate reference start = some result) :
    ∃ n, start ≤ n ∧ stepFrom frequency anchor n = result ∧ reference.number ≤ result.number ∧
      pastEnd endDate result = false ∧
      ∀ k, start ≤ k → reference.number ≤ (stepFrom frequency anchor k).number → n ≤ k := by
  fun_induction nextFrom frequency anchor valid endDate reference start
  case case1 => simp at found
  case case2 count date open_ reached =>
    have same := Option.some.inj found
    subst same
    exact ⟨count, Int.le_refl _, rfl, reached, by simpa using open_, fun k low _ => low⟩
  case case3 count date _ short step =>
    obtain ⟨n, low, value, reached, open_, first⟩ := step found
    refine ⟨n, by omega, value, reached, open_, fun k from_ later => first k ?_ later⟩
    have : k ≠ count := by
      intro same
      subst same
      exact short later
    omega

theorem nextFrom_none (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (endDate : Option Date) (reference : Date) (start : Int)
    (missing : nextFrom frequency anchor valid endDate reference start = none) :
    endDate.isSome ∧ ∀ k, start ≤ k → reference.number ≤ (stepFrom frequency anchor k).number →
      pastEnd endDate (stepFrom frequency anchor k) = true := by
  fun_induction nextFrom frequency anchor valid endDate reference start
  case case1 count date over =>
    cases endDate with
    | none => simp [pastEnd] at over
    | some last =>
      refine ⟨rfl, fun k low _ => ?_⟩
      simp only [pastEnd, decide_eq_true_eq] at over ⊢
      have : date.number ≤ (stepFrom frequency anchor k).number :=
        stepFrom_mono frequency anchor valid _ _ low
      omega
  case case2 => simp at missing
  case case3 count date _ short step =>
    obtain ⟨some_, rest⟩ := step missing
    refine ⟨some_, fun k low later => rest k ?_ later⟩
    have : k ≠ count := by
      intro same
      subst same
      exact short later
    omega

/-- A step on or after the reference day is never skipped by starting at the estimate. -/
theorem estimate_le (frequency : Frequency) (anchor date : Date) (anchorValid : anchor.Valid)
    (dateValid : date.Valid) (k : Int) (low : 0 ≤ k)
    (later : date.number ≤ (stepFrom frequency anchor k).number) :
    stepCountBefore frequency anchor date ≤ k := by
  apply Int.not_lt.mp
  intro short
  have := stepFrom_before frequency anchor date anchorValid dateValid k low short
  omega

/-- A result is the earliest occurrence on or after the reference day, within the end date. -/
theorem nextOccurrence_some (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (endDate : Option Date) (onOrAfter : Instant) (referenceValid : onOrAfter.date.Valid)
    (result : Date) :
    nextOccurrence frequency anchor valid endDate onOrAfter = some result ↔
      pastEnd endDate result = false ∧ onOrAfter.date.number ≤ result.number ∧
        ∃ n, 0 ≤ n ∧ stepFrom frequency anchor n = result ∧
          ∀ k, 0 ≤ k → onOrAfter.date.number ≤ (stepFrom frequency anchor k).number → n ≤ k := by
  have start := stepCountBefore_nonneg frequency anchor onOrAfter.date
  have skipped := estimate_le frequency anchor onOrAfter.date valid referenceValid
  unfold nextOccurrence startOfDay
  constructor
  · intro found
    obtain ⟨n, low, value, reached, open_, first⟩ := nextFrom_some _ _ _ _ _ _ _ found
    refine ⟨open_, reached, n, by omega, value, fun k nonneg later => ?_⟩
    exact first k (skipped k nonneg later) later
  · rintro ⟨open_, reached, n, nonneg, value, first⟩
    have atStart := skipped n nonneg (by rw [value]; exact reached)
    cases outcome : nextFrom frequency anchor valid endDate onOrAfter.date
        (stepCountBefore frequency anchor onOrAfter.date) with
    | none =>
      have over := (nextFrom_none _ _ _ _ _ _ outcome).2 n atStart (by rw [value]; exact reached)
      rw [value, open_] at over
      contradiction
    | some other =>
      obtain ⟨m, low, same, later, _, least⟩ := nextFrom_some _ _ _ _ _ _ _ outcome
      have one := first m (by omega) (by rw [same]; exact later)
      have two := least n atStart (by rw [value]; exact reached)
      have equal : m = n := by omega
      rw [← same, ← value, equal]

/-- There is no result exactly when every occurrence on or after the reference day is past the
end date. -/
theorem nextOccurrence_none (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (endDate : Option Date) (onOrAfter : Instant) (referenceValid : onOrAfter.date.Valid) :
    nextOccurrence frequency anchor valid endDate onOrAfter = none ↔
      endDate.isSome ∧ ∀ k, 0 ≤ k →
        onOrAfter.date.number ≤ (stepFrom frequency anchor k).number →
        pastEnd endDate (stepFrom frequency anchor k) = true := by
  have start := stepCountBefore_nonneg frequency anchor onOrAfter.date
  have skipped := estimate_le frequency anchor onOrAfter.date valid referenceValid
  constructor
  · intro missing
    have outcome := nextFrom_none _ _ _ _ _ _ missing
    exact ⟨outcome.1, fun k nonneg later => outcome.2 k (skipped k nonneg later) later⟩
  · rintro ⟨_, over⟩
    cases outcome : nextOccurrence frequency anchor valid endDate onOrAfter with
    | none => rfl
    | some result =>
      obtain ⟨open_, reached, n, nonneg, value, _⟩ :=
        (nextOccurrence_some _ _ _ _ _ referenceValid _).mp outcome
      have := over n nonneg (by rw [value]; exact reached)
      rw [value, open_] at this
      contradiction

theorem occurrencesFrom_mem (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (floor ceiling : Date) (start : Int) (result : Date) :
    result ∈ occurrencesFrom frequency anchor valid floor ceiling start ↔
      ∃ n, start ≤ n ∧ stepFrom frequency anchor n = result ∧ floor.number < result.number ∧
        result.number ≤ ceiling.number := by
  fun_induction occurrencesFrom frequency anchor valid floor ceiling start
  case case1 count date over =>
    refine ⟨by simp, fun ⟨n, low, value, _, within⟩ => ?_⟩
    have : date.number ≤ result.number := by
      rw [← value]
      exact stepFrom_mono frequency anchor valid _ _ low
    omega
  case case2 count date within rest above step =>
    rw [List.mem_cons, step]
    constructor
    · rintro (same | ⟨n, low, value, high, capped⟩)
      · subst same
        exact ⟨count, Int.le_refl _, rfl, above, by omega⟩
      · exact ⟨n, by omega, value, high, capped⟩
    · rintro ⟨n, low, value, high, capped⟩
      rcases Int.lt_or_eq_of_le low with earlier | same
      · exact .inr ⟨n, by omega, value, high, capped⟩
      · subst same
        exact .inl value.symm
  case case3 count date within rest below step =>
    rw [step]
    constructor
    · rintro ⟨n, low, value, high, capped⟩
      exact ⟨n, by omega, value, high, capped⟩
    · rintro ⟨n, low, value, high, capped⟩
      rcases Int.lt_or_eq_of_le low with earlier | same
      · exact ⟨n, by omega, value, high, capped⟩
      · subst same
        rw [← value] at high
        exact absurd high below

theorem occurrencesFrom_ascending (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (floor ceiling : Date) (start : Int) :
    (occurrencesFrom frequency anchor valid floor ceiling start).Pairwise
      (fun first second => first.number < second.number) := by
  fun_induction occurrencesFrom frequency anchor valid floor ceiling start
  case case1 => exact .nil
  case case2 count date _ rest _ step =>
    refine .cons (fun other member => ?_) step
    obtain ⟨n, low, value, _, _⟩ := (occurrencesFrom_mem _ _ _ _ _ _ _).mp member
    rw [← value]
    exact stepFrom_strict frequency anchor valid _ _ (by omega)
  case case3 step => exact step

theorem le_ceilingOf (endDate : Option Date) (last date : Date) :
    date.number ≤ (ceilingOf endDate last).number ↔
      date.number ≤ last.number ∧ pastEnd endDate date = false := by
  cases endDate with
  | none => simp [ceilingOf, pastEnd]
  | some stop =>
    simp only [ceilingOf, pastEnd, decide_eq_false_iff_not]
    split <;> omega

/-- The list holds exactly the occurrences after `after`, up to `upTo` and the end date. -/
theorem occurrences_mem (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (endDate : Option Date) (after upTo : Instant) (afterValid : after.date.Valid)
    (result : Date) :
    result ∈ occurrences frequency anchor valid endDate after upTo ↔
      (∃ n, 0 ≤ n ∧ stepFrom frequency anchor n = result) ∧ after.date.number < result.number ∧
        result.number ≤ upTo.date.number ∧ pastEnd endDate result = false := by
  have start := stepCountBefore_nonneg frequency anchor after.date
  have within := le_ceilingOf endDate upTo.date result
  unfold occurrences startOfDay
  simp only
  split
  case isTrue early =>
    refine ⟨by simp, fun ⟨⟨n, nonneg, value⟩, _, last, open_⟩ => ?_⟩
    have : anchor.number ≤ result.number := by
      have := stepFrom_mono frequency anchor valid _ _ nonneg
      rwa [stepFrom_zero _ _ valid, value] at this
    have := within.mpr ⟨last, open_⟩
    omega
  case isFalse =>
    rw [occurrencesFrom_mem]
    constructor
    · rintro ⟨n, low, value, above, capped⟩
      obtain ⟨last, open_⟩ := within.mp capped
      exact ⟨⟨n, by omega, value⟩, above, last, open_⟩
    · rintro ⟨⟨n, nonneg, value⟩, above, last, open_⟩
      refine ⟨n, ?_, value, above, within.mpr ⟨last, open_⟩⟩
      exact estimate_le frequency anchor after.date valid afterValid n nonneg
        (by rw [value]; omega)

/-- The list ascends strictly, so it holds each occurrence once. -/
theorem occurrences_ascending (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (endDate : Option Date) (after upTo : Instant) :
    (occurrences frequency anchor valid endDate after upTo).Pairwise
      (fun first second => first.number < second.number) := by
  unfold occurrences
  simp only
  split
  · exact .nil
  · exact occurrencesFrom_ascending _ _ _ _ _ _

private def monthEnd : Date := ⟨2024, 1, 31⟩
private def leapDay : Date := ⟨2024, 2, 29⟩

example : monthEnd.Valid ∧ leapDay.Valid := by decide

example : 0 < stepCountBefore .monthly monthEnd ⟨2024, 6, 15⟩ := by decide

example : stepFrom .monthly monthEnd 1 = leapDay := by decide

example : nextOccurrence .monthly monthEnd (by decide) none ⟨⟨2024, 2, 1⟩, 0⟩ = some leapDay :=
  (nextOccurrence_some _ _ _ _ _ (by decide) _).mpr
    ⟨rfl, by decide, 1, by decide, by decide, fun k low later => by
      apply Int.not_lt.mp
      intro short
      have none_ : k = 0 := by omega
      subst none_
      revert later
      decide⟩

example : leapDay ∈ occurrences .monthly monthEnd (by decide) (some leapDay)
    ⟨monthEnd, 0⟩ ⟨⟨2024, 12, 31⟩, 0⟩ :=
  (occurrences_mem _ _ _ _ _ _ (by decide) _).mpr
    ⟨⟨1, by decide, by decide⟩, by decide, by decide, by decide⟩

example : nextOccurrence .monthly monthEnd (by decide) (some monthEnd) ⟨leapDay, 0⟩ = none :=
  (nextOccurrence_none _ _ _ _ _ (by decide)).mpr
    ⟨rfl, fun k low later => by
      have after_ : 0 < k := by
        apply Int.not_le.mp
        intro short
        have none_ : k = 0 := by omega
        subst none_
        revert later
        decide
      have := stepFrom_strict .monthly monthEnd (by decide) 0 k after_
      rw [stepFrom_zero _ _ (by decide)] at this
      simpa [pastEnd] using this⟩

end SpendWise.Recurrence
