namespace SpendWise.MonthWindow

/-- A UTC `DateTime` as its calendar fields. `time` counts microseconds since midnight. -/
structure Instant where
  year : Int
  month : Int
  day : Int
  time : Nat

/-- Mirrors `DateRange`. `stop` is the Dart `end`, which is a Lean keyword. -/
structure DateRange where
  start : Instant
  stop : Instant

/-- The order of UTC instants: fields compare from the year down. -/
def Before (a b : Instant) : Prop :=
  a.year < b.year ∨ a.year = b.year ∧
    (a.month < b.month ∨ a.month = b.month ∧
      (a.day < b.day ∨ a.day = b.day ∧ a.time < b.time))

instance (a b : Instant) : Decidable (Before a b) := by
  unfold Before
  infer_instance

/-- Assumed behavior of `DateTime.isBefore`. -/
def isBefore (a b : Instant) : Bool :=
  decide (Before a b)

/-- Assumed behavior of `DateTime.utc(year, month)`: a month outside 1 to 12 rolls into the year. -/
def utc (year month : Int) : Instant :=
  { year := year + (month - 1) / 12, month := (month - 1) % 12 + 1, day := 1, time := 0 }

def contains (range : DateRange) (date : Instant) : Bool :=
  !isBefore date range.start && isBefore date range.stop

def startOfMonthUtc (date : Instant) : Instant :=
  utc date.year date.month

def monthWindow (month : Instant) : DateRange :=
  { start := startOfMonthUtc month, stop := utc month.year (month.month + 1) }

end SpendWise.MonthWindow
