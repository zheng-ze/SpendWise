import SpendWise.Recurrence.Steps

namespace SpendWise.Recurrence

theorem daysInMonth_bounds (year month : Int) :
    28 ≤ daysInMonth year month ∧ daysInMonth year month ≤ 31 := by
  unfold daysInMonth
  repeat' split
  all_goals omega

theorem daysBeforeMonth_succ (year month : Int) (low : 1 ≤ month) (high : month < 12) :
    daysBeforeMonth year (month + 1) = daysBeforeMonth year month + daysInMonth year month := by
  have cases : month = 1 ∨ month = 2 ∨ month = 3 ∨ month = 4 ∨ month = 5 ∨ month = 6 ∨
      month = 7 ∨ month = 8 ∨ month = 9 ∨ month = 10 ∨ month = 11 := by omega
  rcases cases with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  all_goals simp [daysBeforeMonth, daysInMonth]
  all_goals split <;> omega

theorem daysBeforeYear_succ (year : Int) :
    daysBeforeYear (year + 1) =
      daysBeforeYear year + (if isLeapYear year then 366 else 365) := by
  unfold daysBeforeYear isLeapYear
  simp only [decide_eq_true_eq]
  split <;> omega

theorem next_spec (date : Date) (valid : date.Valid) :
    date.next.Valid ∧ date.next.number = date.number + 1 := by
  obtain ⟨year, month, day⟩ := date
  obtain ⟨low, high, first, last⟩ := valid
  simp only at low high first last
  have bounds := daysInMonth_bounds year month
  unfold Date.next
  simp only
  split
  case isTrue inMonth =>
    refine ⟨⟨low, high, ?_, ?_⟩, ?_⟩
    all_goals simp only [Date.number]
    all_goals omega
  case isFalse atEnd =>
    split
    case isTrue inYear =>
      have nextBounds := daysInMonth_bounds year (month + 1)
      have shift := daysBeforeMonth_succ year month low inYear
      refine ⟨⟨?_, ?_, ?_, ?_⟩, ?_⟩
      all_goals simp only [Date.number]
      all_goals omega
    case isFalse december =>
      have isDecember : month = 12 := by omega
      subst isDecember
      have januaryBounds := daysInMonth_bounds (year + 1) 1
      refine ⟨⟨by simp, by simp, by simp, by simp only; omega⟩, ?_⟩
      have shift := daysBeforeYear_succ year
      have full : daysInMonth year 12 = 31 := by simp [daysInMonth]
      simp only [Date.number, daysBeforeMonth]
      split at shift <;> simp_all <;> omega

theorem previous_spec (date : Date) (valid : date.Valid) :
    date.previous.Valid ∧ date.previous.number = date.number - 1 := by
  obtain ⟨year, month, day⟩ := date
  obtain ⟨low, high, first, last⟩ := valid
  simp only at low high first last
  unfold Date.previous
  simp only
  split
  case isTrue inMonth =>
    refine ⟨⟨low, high, ?_, ?_⟩, ?_⟩
    all_goals simp only [Date.number]
    all_goals omega
  case isFalse atStart =>
    split
    case isTrue inYear =>
      have bounds := daysInMonth_bounds year (month - 1)
      have shift := daysBeforeMonth_succ year (month - 1) (by omega) (by omega)
      have back : month - 1 + 1 = month := by omega
      rw [back] at shift
      refine ⟨⟨?_, ?_, ?_, ?_⟩, ?_⟩
      all_goals simp only [Date.number]
      all_goals omega
    case isFalse january =>
      have isJanuary : month = 1 := by omega
      subst isJanuary
      have shift := daysBeforeYear_succ (year - 1)
      have back : year - 1 + 1 = year := by omega
      rw [back] at shift
      refine ⟨⟨by simp, by simp, by simp, by simp [daysInMonth]⟩, ?_⟩
      simp only [Date.number, daysBeforeMonth]
      split at shift <;> simp_all <;> omega

theorem repeated_next (count : Nat) (date : Date) (valid : date.Valid) :
    (repeated Date.next count date).Valid ∧
      (repeated Date.next count date).number = date.number + count := by
  induction count generalizing date with
  | zero => simpa [repeated] using valid
  | succ count step =>
    have one := next_spec date valid
    have rest := step date.next one.1
    refine ⟨rest.1, ?_⟩
    simp only [repeated]
    omega

theorem repeated_previous (count : Nat) (date : Date) (valid : date.Valid) :
    (repeated Date.previous count date).Valid ∧
      (repeated Date.previous count date).number = date.number - count := by
  induction count generalizing date with
  | zero => simpa [repeated] using valid
  | succ count step =>
    have one := previous_spec date valid
    have rest := step date.previous one.1
    refine ⟨rest.1, ?_⟩
    simp only [repeated]
    omega

theorem addDays_spec (date : Date) (days : Int) (valid : date.Valid) :
    (addDays date days).Valid ∧ (addDays date days).number = date.number + days := by
  unfold addDays
  split
  case isTrue forward =>
    have result := repeated_next days.toNat date valid
    exact ⟨result.1, by omega⟩
  case isFalse backward =>
    have result := repeated_previous (-days).toNat date valid
    exact ⟨result.1, by omega⟩

def monthIndex (date : Date) : Int := date.year * 12 + date.month - 1

def monthStart (index : Int) : Int :=
  daysBeforeYear (index / 12) + daysBeforeMonth (index / 12) (index % 12 + 1)

theorem monthStart_succ (index : Int) :
    monthStart (index + 1) = monthStart index + daysInMonth (index / 12) (index % 12 + 1) := by
  unfold monthStart
  by_cases december : index % 12 = 11
  case pos =>
    have year : (index + 1) / 12 = index / 12 + 1 := by omega
    have month : (index + 1) % 12 = 0 := by omega
    rw [year, month, december, daysBeforeYear_succ]
    simp [daysBeforeMonth, daysInMonth]
    split <;> omega
  case neg =>
    have year : (index + 1) / 12 = index / 12 := by omega
    have month : (index + 1) % 12 + 1 = index % 12 + 1 + 1 := by omega
    rw [year, month, daysBeforeMonth_succ _ _ (by omega) (by omega)]
    omega

theorem monthStart_mono (index : Int) (gap : Nat) :
    monthStart index ≤ monthStart (index + gap) := by
  induction gap with
  | zero => simp
  | succ gap step =>
    have shift := monthStart_succ (index + gap)
    have bounds := daysInMonth_bounds ((index + gap) / 12) ((index + gap) % 12 + 1)
    have regroup : index + ((gap + 1 : Nat) : Int) = index + gap + 1 := by omega
    rw [regroup]
    omega

theorem monthIndex_parts (date : Date) (valid : date.Valid) :
    monthIndex date / 12 = date.year ∧ monthIndex date % 12 + 1 = date.month := by
  obtain ⟨low, high, _, _⟩ := valid
  unfold monthIndex
  omega

theorem number_eq_monthStart (date : Date) (valid : date.Valid) :
    date.number = monthStart (monthIndex date) + date.day := by
  obtain ⟨year, month⟩ := monthIndex_parts date valid
  unfold monthStart Date.number
  rw [year, month]

theorem number_lt_of_monthIndex_lt (first second : Date) (firstValid : first.Valid)
    (secondValid : second.Valid) (earlier : monthIndex first < monthIndex second) :
    first.number < second.number := by
  rw [number_eq_monthStart first firstValid, number_eq_monthStart second secondValid]
  obtain ⟨year, month⟩ := monthIndex_parts first firstValid
  have shift := monthStart_succ (monthIndex first)
  rw [year, month] at shift
  have rest := monthStart_mono (monthIndex first + 1)
    (monthIndex second - (monthIndex first + 1)).toNat
  have reach : monthIndex first + 1 +
      ((monthIndex second - (monthIndex first + 1)).toNat : Int) = monthIndex second := by omega
  rw [reach] at rest
  have := firstValid.2.2.2
  have := secondValid.2.2.1
  omega

theorem tdiv_of_negative (value : Int) (negative : value < 0) :
    (value - 12 + 1).tdiv 12 = value / 12 := by
  have flipped : value - 12 + 1 = -(11 - value) := by omega
  rw [flipped, Int.neg_tdiv, Int.tdiv_eq_ediv_of_nonneg (by omega)]
  omega

theorem addMonths_spec (anchor : Date) (months : Int) (valid : anchor.Valid) :
    (addMonths anchor months).Valid ∧
      monthIndex (addMonths anchor months) = monthIndex anchor + months := by
  obtain ⟨_, _, first, _⟩ := valid
  have yearOffset :
      (if 0 ≤ anchor.month - 1 + months then (anchor.month - 1 + months).tdiv 12
        else (anchor.month - 1 + months - 12 + 1).tdiv 12) =
      (anchor.month - 1 + months) / 12 := by
    split
    case isTrue forward => exact Int.tdiv_eq_ediv_of_nonneg forward
    case isFalse backward => exact tdiv_of_negative _ (by omega)
  unfold addMonths Date.Valid monthIndex
  simp only [monthsPerYear, yearOffset]
  have bounds := daysInMonth_bounds (anchor.year + (anchor.month - 1 + months) / 12)
    ((anchor.month - 1 + months) % 12 + 1)
  refine ⟨⟨by omega, by omega, ?_, ?_⟩, by omega⟩
  all_goals split <;> omega

theorem stepFrom_valid (frequency : Frequency) (anchor : Date) (stepCount : Int)
    (valid : anchor.Valid) : (stepFrom frequency anchor stepCount).Valid := by
  unfold stepFrom
  cases frequency
  case weekly => exact (addDays_spec _ _ valid).1
  case biweekly => exact (addDays_spec _ _ valid).1
  all_goals exact (addMonths_spec _ _ valid).1

theorem stepFrom_succ (frequency : Frequency) (anchor : Date) (stepCount : Int)
    (valid : anchor.Valid) :
    (stepFrom frequency anchor stepCount).number <
      (stepFrom frequency anchor (stepCount + 1)).number := by
  have days : ∀ first second : Int, first < second →
      (addDays anchor first).number < (addDays anchor second).number := by
    intro first second earlier
    rw [(addDays_spec _ _ valid).2, (addDays_spec _ _ valid).2]
    omega
  have months : ∀ first second : Int, first < second →
      (addMonths anchor first).number < (addMonths anchor second).number := by
    intro first second earlier
    have one := addMonths_spec anchor first valid
    have two := addMonths_spec anchor second valid
    exact number_lt_of_monthIndex_lt _ _ one.1 two.1 (by omega)
  cases frequency with
  | weekly => exact days _ _ (by simp only [daysPerWeek]; omega)
  | biweekly => exact days _ _ (by simp only [daysPerWeek]; omega)
  | monthly => exact months _ _ (by omega)
  | quarterly => exact months _ _ (by simp only [monthsPerQuarter]; omega)
  | yearly => exact months _ _ (by simp only [monthsPerYear]; omega)

theorem stepFrom_strict (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (first second : Int) (earlier : first < second) :
    (stepFrom frequency anchor first).number < (stepFrom frequency anchor second).number := by
  have grows : ∀ gap : Nat, (stepFrom frequency anchor first).number <
      (stepFrom frequency anchor (first + 1 + gap)).number := by
    intro gap
    induction gap with
    | zero => simpa using stepFrom_succ frequency anchor first valid
    | succ gap step =>
      have one := stepFrom_succ frequency anchor (first + 1 + gap) valid
      have regroup : first + 1 + ((gap + 1 : Nat) : Int) = first + 1 + gap + 1 := by omega
      rw [regroup]
      omega
  have reach : first + 1 + ((second - (first + 1)).toNat : Int) = second := by omega
  have grown := grows (second - (first + 1)).toNat
  rwa [reach] at grown

theorem stepFrom_mono (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (first second : Int) (notLater : first ≤ second) :
    (stepFrom frequency anchor first).number ≤ (stepFrom frequency anchor second).number := by
  rcases Int.lt_or_eq_of_le notLater with earlier | same
  · exact Int.le_of_lt (stepFrom_strict frequency anchor valid _ _ earlier)
  · rw [same]
    exact Int.le_refl _

theorem stepFrom_zero (frequency : Frequency) (anchor : Date) (valid : anchor.Valid) :
    stepFrom frequency anchor 0 = anchor := by
  have noDays : addDays anchor 0 = anchor := by simp [addDays, repeated]
  have noMonths : addMonths anchor 0 = anchor := by
    obtain ⟨year, month, day⟩ := anchor
    obtain ⟨low, high, first, last⟩ := valid
    simp only at low high first last
    have forward : 0 ≤ month - 1 := by omega
    have sameYear : (month - 1).tdiv 12 = 0 := by
      rw [Int.tdiv_eq_ediv_of_nonneg forward]
      omega
    have sameMonth : (month - 1) % 12 + 1 = month := by omega
    simp only [addMonths, monthsPerYear, Int.add_zero, ite_eq_left forward, sameYear, sameMonth,
      Date.mk.injEq, true_and]
    split <;> omega
  cases frequency
  all_goals simp [stepFrom, noDays, noMonths]

theorem stepCountBefore_nonneg (frequency : Frequency) (anchor date : Date) :
    0 ≤ stepCountBefore frequency anchor date := by
  unfold stepCountBefore
  split
  · omega
  · simp only
    split <;> split <;> omega

/-- The core of the proof: the estimate starts before the reference day. -/
theorem stepFrom_before (frequency : Frequency) (anchor date : Date) (anchorValid : anchor.Valid)
    (dateValid : date.Valid) (stepCount : Int) (low : 0 ≤ stepCount)
    (high : stepCount < stepCountBefore frequency anchor date) :
    (stepFrom frequency anchor stepCount).number < date.number := by
  unfold stepCountBefore at high
  split at high
  case isTrue => omega
  case isFalse later =>
    have forward : 0 ≤ daysBetween anchor date := by unfold daysBetween; omega
    have days : ∀ offset : Int, offset < daysBetween anchor date →
        (addDays anchor offset).number < date.number := by
      intro offset short
      rw [(addDays_spec _ _ anchorValid).2]
      unfold daysBetween at short
      omega
    have months : ∀ offset : Int, offset < monthsBetween anchor date →
        (addMonths anchor offset).number < date.number := by
      intro offset short
      have moved := addMonths_spec anchor offset anchorValid
      refine number_lt_of_monthIndex_lt _ _ moved.1 dateValid ?_
      unfold monthsBetween monthsPerYear at short
      unfold monthIndex at moved ⊢
      omega
    have between : 0 ≤ monthsBetween anchor date := by
      apply Int.not_lt.mp
      intro backwards
      have : monthIndex date < monthIndex anchor := by
        unfold monthsBetween monthsPerYear at backwards
        unfold monthIndex
        omega
      have := number_lt_of_monthIndex_lt _ _ dateValid anchorValid this
      omega
    have bound : ∀ estimate : Int,
        stepCount < (if 0 < estimate then estimate - 1 else 0) → stepCount < estimate - 1 := by
      intro estimate short
      split at short <;> omega
    cases frequency with
    | weekly =>
      dsimp only at high
      have short := bound _ high
      rw [Int.tdiv_eq_ediv_of_nonneg forward] at short
      simp only [daysPerWeek] at short
      exact days _ (by simp only [daysPerWeek]; omega)
    | biweekly =>
      dsimp only at high
      have short := bound _ high
      rw [Int.tdiv_eq_ediv_of_nonneg forward] at short
      simp only [daysPerWeek, show (2 : Int) * 7 = 14 from rfl] at short
      exact days _ (by simp only [daysPerWeek]; omega)
    | monthly =>
      dsimp only at high
      have short := bound _ high
      exact months _ (by omega)
    | quarterly =>
      dsimp only at high
      have short := bound _ high
      rw [Int.tdiv_eq_ediv_of_nonneg between] at short
      simp only [monthsPerQuarter] at short
      exact months _ (by simp only [monthsPerQuarter]; omega)
    | yearly =>
      dsimp only at high
      have short := bound _ high
      rw [Int.tdiv_eq_ediv_of_nonneg between] at short
      simp only [monthsPerYear] at short
      exact months _ (by simp only [monthsPerYear]; omega)

end SpendWise.Recurrence
