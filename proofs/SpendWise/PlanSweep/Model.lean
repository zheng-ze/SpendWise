import SpendWise.Recurrence.Model

namespace SpendWise.PlanSweep

open SpendWise.Recurrence

/-- The schedule fields of `RecurringPlan`. An entry is identified by its occurrence day. -/
structure Plan where
  frequency : Frequency
  anchor : Date
  valid : anchor.Valid
  endDate : Option Date

/-- Mirrors `RecurringPlan.isExhausted`. -/
def isExhausted (plan : Plan) (cursor : Date) (asOf : Instant) : Bool :=
  match plan.endDate with
  | none => false
  | some stop =>
    !decide ((startOfDay asOf).number < stop.number) && !decide (cursor.number < stop.number)

/-- The variables of the loop in `sweepPlan`, with the dates that `record` accepted. -/
structure Loop where
  cursor : Date
  added : List Date
  failed : List Date

/-- Mirrors one iteration of the loop in `sweepPlan`. -/
def visit (recorded : List Date) (accepts : Date → Bool) (loop : Loop) (date : Date) : Loop :=
  if date ∉ recorded ∧ accepts date = false then { loop with failed := loop.failed ++ [date] }
  else
    { cursor := if loop.failed.isEmpty then date else loop.cursor
      added := if date ∈ recorded then loop.added else loop.added ++ [date]
      failed := loop.failed }

/-- Mirrors `PlanOutcome`. -/
inductive Outcome where
  | retired
  | advanced (cursor : Date)
  | unchanged
  deriving DecidableEq

structure Sweep where
  added : List Date
  failed : List Date
  outcome : Outcome

def due (plan : Plan) (cursor : Date) (now : Instant) : List Date :=
  occurrences plan.frequency plan.anchor plan.valid plan.endDate ⟨cursor, 0⟩ now

def loopOver (plan : Plan) (recorded : List Date) (accepts : Date → Bool) (cursor : Date)
    (now : Instant) : Loop :=
  (due plan cursor now).foldl (visit recorded accepts) ⟨cursor, [], []⟩

/-- The cursor that `sweepPlan` passes to `resolvedAt`. -/
def resolvedCursor (loop : Loop) (now : Instant) : Date :=
  if loop.failed.isEmpty then startOfDay now else loop.cursor

/-- Mirrors `sweepPlan`. -/
def sweep (plan : Plan) (recorded : List Date) (accepts : Date → Bool) (cursor : Date)
    (now : Instant) : Sweep :=
  let loop := loopOver plan recorded accepts cursor now
  let advanced := resolvedCursor loop now
  { added := loop.added
    failed := loop.failed
    outcome :=
      if isExhausted plan advanced now then .retired
      else if (due plan cursor now).isEmpty then .unchanged
      else .advanced advanced }

/-- What `resolvePlans` keeps between calls for one plan. -/
structure State where
  recorded : List Date
  cursor : Date
  alive : Bool

structure Call where
  now : Instant
  accepts : Date → Bool

/-- One call of `resolvePlans`. A retired plan is no longer stored, so nothing changes. -/
def step (plan : Plan) (state : State) (call : Call) : State :=
  if state.alive then
    let result := sweep plan state.recorded call.accepts state.cursor call.now
    { recorded := state.recorded ++ result.added
      cursor := match result.outcome with
        | .advanced cursor => cursor
        | .retired | .unchanged => state.cursor
      alive := match result.outcome with
        | .retired => false
        | .advanced _ | .unchanged => true }
  else state

def run (plan : Plan) (state : State) (calls : List Call) : State :=
  calls.foldl (step plan) state

end SpendWise.PlanSweep
