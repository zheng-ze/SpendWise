namespace SpendWise.Recurrence

/-- A calendar day. Stands in for a UTC midnight `DateTime`. -/
structure Date where
  year : Int
  month : Int
  day : Int
  deriving DecidableEq

def isLeapYear (year : Int) : Bool :=
  decide (year % 4 = 0 ∧ (year % 100 ≠ 0 ∨ year % 400 = 0))

def daysInMonth (year month : Int) : Int :=
  if month = 2 then (if isLeapYear year then 29 else 28)
  else if month = 4 ∨ month = 6 ∨ month = 9 ∨ month = 11 then 30
  else 31

def daysBeforeMonth (year month : Int) : Int :=
  let leapDay := if isLeapYear year then 1 else 0
  if month = 1 then 0
  else if month = 2 then 31
  else if month = 3 then 59 + leapDay
  else if month = 4 then 90 + leapDay
  else if month = 5 then 120 + leapDay
  else if month = 6 then 151 + leapDay
  else if month = 7 then 181 + leapDay
  else if month = 8 then 212 + leapDay
  else if month = 9 then 243 + leapDay
  else if month = 10 then 273 + leapDay
  else if month = 11 then 304 + leapDay
  else 334 + leapDay

def daysBeforeYear (year : Int) : Int :=
  365 * year + (year - 1) / 4 - (year - 1) / 100 + (year - 1) / 400

/-- Position of a day on the time line. Orders dates as `DateTime` does. -/
def Date.number (date : Date) : Int :=
  daysBeforeYear date.year + daysBeforeMonth date.year date.month + date.day

def Date.Valid (date : Date) : Prop :=
  1 ≤ date.month ∧ date.month ≤ 12 ∧ 1 ≤ date.day ∧ date.day ≤ daysInMonth date.year date.month

instance (date : Date) : Decidable date.Valid :=
  inferInstanceAs (Decidable (_ ∧ _ ∧ _ ∧ _))

def Date.next (date : Date) : Date :=
  if date.day < daysInMonth date.year date.month then { date with day := date.day + 1 }
  else if date.month < 12 then ⟨date.year, date.month + 1, 1⟩
  else ⟨date.year + 1, 1, 1⟩

def Date.previous (date : Date) : Date :=
  if 1 < date.day then { date with day := date.day - 1 }
  else if 1 < date.month then
    ⟨date.year, date.month - 1, daysInMonth date.year (date.month - 1)⟩
  else ⟨date.year - 1, 12, 31⟩

def repeated (step : Date → Date) : Nat → Date → Date
  | 0, date => date
  | count + 1, date => repeated step count (step date)

/-- Mirrors `addDays`, whose day overflow `DateTime.utc` resolves. -/
def addDays (date : Date) (days : Int) : Date :=
  if 0 ≤ days then repeated Date.next days.toNat date
  else repeated Date.previous (-days).toNat date

/-- Mirrors `daysBetween`. -/
def daysBetween (first second : Date) : Int := second.number - first.number

/-- A `DateTime` argument: a calendar day and a time of day. -/
structure Instant where
  date : Date
  microsecondOfDay : Nat

/-- Mirrors `startOfDayUtc`. -/
def startOfDay (instant : Instant) : Date := instant.date

end SpendWise.Recurrence
