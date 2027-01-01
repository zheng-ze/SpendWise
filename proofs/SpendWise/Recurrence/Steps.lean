import SpendWise.Recurrence.Calendar

namespace SpendWise.Recurrence

/-- Mirrors `RecurrenceFrequency`. -/
inductive Frequency where
  | weekly
  | biweekly
  | monthly
  | quarterly
  | yearly
  deriving DecidableEq

def daysPerWeek : Int := 7
def monthsPerQuarter : Int := 3
def monthsPerYear : Int := 12

/-- Mirrors `_monthsBetween`. -/
def monthsBetween (first second : Date) : Int :=
  (second.year - first.year) * monthsPerYear + second.month - first.month

/-- Mirrors `_addMonths`. `tdiv` is Dart's `~/` and `%` is Dart's `%`. -/
def addMonths (anchor : Date) (months : Int) : Date :=
  let rawMonth := anchor.month - 1 + months
  let year := anchor.year +
    (if 0 ≤ rawMonth then rawMonth.tdiv monthsPerYear
      else (rawMonth - monthsPerYear + 1).tdiv monthsPerYear)
  let month := rawMonth % monthsPerYear + 1
  let lastDay := daysInMonth year month
  let day := if anchor.day < lastDay then anchor.day else lastDay
  ⟨year, month, day⟩

/-- Mirrors `RecurrenceFrequency.stepFrom`. -/
def stepFrom (frequency : Frequency) (anchor : Date) (stepCount : Int) : Date :=
  match frequency with
  | .weekly => addDays anchor (daysPerWeek * stepCount)
  | .biweekly => addDays anchor (2 * daysPerWeek * stepCount)
  | .monthly => addMonths anchor stepCount
  | .quarterly => addMonths anchor (monthsPerQuarter * stepCount)
  | .yearly => addMonths anchor (monthsPerYear * stepCount)

/-- Mirrors `RecurrenceFrequency.stepCountBefore`. -/
def stepCountBefore (frequency : Frequency) (anchor date : Date) : Int :=
  if ¬ anchor.number < date.number then 0
  else
    let estimate := match frequency with
      | .weekly => (daysBetween anchor date).tdiv daysPerWeek
      | .biweekly => (daysBetween anchor date).tdiv (2 * daysPerWeek)
      | .monthly => monthsBetween anchor date
      | .quarterly => (monthsBetween anchor date).tdiv monthsPerQuarter
      | .yearly => (monthsBetween anchor date).tdiv monthsPerYear
    if 0 < estimate then estimate - 1 else 0

end SpendWise.Recurrence
