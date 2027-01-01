import SpendWise.Recurrence.Lemmas

namespace SpendWise.Recurrence

/-- Mirrors `end != null && date.isAfter(end)`. -/
def pastEnd (endDate : Option Date) (date : Date) : Bool :=
  match endDate with
  | none => false
  | some last => decide (last.number < date.number)

/-- Mirrors the loop of `RecurringPlan.nextOccurrence`. -/
def nextFrom (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (endDate : Option Date) (reference : Date) (stepCount : Int) : Option Date :=
  let date := stepFrom frequency anchor stepCount
  if pastEnd endDate date then none
  else if _h : reference.number ≤ date.number then some date
  else nextFrom frequency anchor valid endDate reference (stepCount + 1)
termination_by (reference.number - (stepFrom frequency anchor stepCount).number).toNat
decreasing_by
  have := stepFrom_succ frequency anchor stepCount valid
  have : date.number = (stepFrom frequency anchor stepCount).number := rfl
  omega

/-- Mirrors `RecurringPlan.nextOccurrence`. -/
def nextOccurrence (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (endDate : Option Date) (onOrAfter : Instant) : Option Date :=
  let reference := startOfDay onOrAfter
  nextFrom frequency anchor valid endDate reference
    (stepCountBefore frequency anchor reference)

/-- Mirrors the loop of `RecurringPlan.occurrences`. -/
def occurrencesFrom (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (floor ceiling : Date) (stepCount : Int) : List Date :=
  let date := stepFrom frequency anchor stepCount
  if _h : ceiling.number < date.number then []
  else
    let rest := occurrencesFrom frequency anchor valid floor ceiling (stepCount + 1)
    if floor.number < date.number then date :: rest else rest
termination_by (ceiling.number + 1 - (stepFrom frequency anchor stepCount).number).toNat
decreasing_by
  have := stepFrom_succ frequency anchor stepCount valid
  have : date.number = (stepFrom frequency anchor stepCount).number := rfl
  omega

/-- Mirrors the `ceiling` of `RecurringPlan.occurrences`. -/
def ceilingOf (endDate : Option Date) (last : Date) : Date :=
  match endDate with
  | none => last
  | some stop => if last.number < stop.number then last else stop

/-- Mirrors `RecurringPlan.occurrences`. -/
def occurrences (frequency : Frequency) (anchor : Date) (valid : anchor.Valid)
    (endDate : Option Date) (after upTo : Instant) : List Date :=
  let floor := startOfDay after
  let ceiling := ceilingOf endDate (startOfDay upTo)
  if ceiling.number < anchor.number then []
  else occurrencesFrom frequency anchor valid floor ceiling
    (stepCountBefore frequency anchor floor)

end SpendWise.Recurrence
