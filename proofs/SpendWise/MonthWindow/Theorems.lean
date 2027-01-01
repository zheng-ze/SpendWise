import SpendWise.MonthWindow.Model

namespace SpendWise.MonthWindow

/-- The fields that every real date has. -/
def Valid (date : Instant) : Prop :=
  1 ≤ date.month ∧ date.month ≤ 12 ∧ 1 ≤ date.day

example : Valid { year := 2028, month := 2, day := 29, time := 86399999999 } := by
  unfold Valid
  decide

theorem contains_iff (range : DateRange) (date : Instant) :
    contains range date = true ↔ ¬Before date range.start ∧ Before date range.stop := by
  simp [contains, isBefore]

theorem window_nonempty (month : Instant) :
    isBefore (monthWindow month).start (monthWindow month).stop = true := by
  simp only [isBefore, decide_eq_true_eq, Before, monthWindow, startOfMonthUtc, utc]
  omega

theorem window_ends_at_next_start (year month : Int) :
    (monthWindow (utc year month)).stop = (monthWindow (utc year (month + 1))).start := by
  simp only [monthWindow, startOfMonthUtc, utc, Instant.mk.injEq, and_true]
  omega

theorem date_in_own_window (date : Instant) (valid : Valid date) :
    contains (monthWindow date) date = true := by
  unfold Valid at valid
  simp only [contains_iff, Before, monthWindow, startOfMonthUtc, utc]
  omega

theorem only_own_window (date month : Instant) (valid : Valid date) :
    contains (monthWindow month) date = true ↔ monthWindow month = monthWindow date := by
  unfold Valid at valid
  simp only [contains_iff, Before, monthWindow, startOfMonthUtc, utc, DateRange.mk.injEq,
    Instant.mk.injEq, and_true]
  omega

/-- A real date is in a month's window exactly when it has that year and month. -/
theorem contains_month (year month : Int) (date : Instant) (first : 1 ≤ month)
    (last : month ≤ 12) (valid : Valid date) :
    contains (monthWindow (utc year month)) date =
      (date.year == year && date.month == month) := by
  unfold Valid at valid
  rw [Bool.eq_iff_iff, contains_iff]
  simp only [monthWindow, startOfMonthUtc, utc, Before, Bool.and_eq_true, beq_iff_eq]
  omega

end SpendWise.MonthWindow
