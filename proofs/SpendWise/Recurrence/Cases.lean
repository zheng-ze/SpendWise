import SpendWise.DartText
import SpendWise.Recurrence.Model

namespace SpendWise.Recurrence.Cases

open SpendWise.DartText

structure Anchor where
  date : Date
  valid : date.Valid

def anchor (year month day : Int) (valid : (Date.mk year month day).Valid := by decide) : Anchor :=
  ⟨⟨year, month, day⟩, valid⟩

def anchors : List Anchor := [
  anchor 2024 1 29,
  anchor 2024 1 30,
  anchor 2024 1 31,
  anchor 2024 2 29,
  anchor 2023 11 30,
  anchor 1896 2 29,
  anchor 2096 2 29,
  anchor 1900 1 31,
  anchor 2000 1 31,
  anchor 2100 1 31
]

def dayStrideAnchors : List Anchor := [
  anchor 2023 11 30,
  anchor 1900 1 31,
  anchor 2000 1 31,
  anchor 2100 1 31
]

def anchorsFor : Frequency → List Anchor
  | .weekly | .biweekly => dayStrideAnchors
  | .monthly | .quarterly | .yearly => anchors

def frequencies : List (String × Frequency) := [
  ("weekly", .weekly),
  ("biweekly", .biweekly),
  ("monthly", .monthly),
  ("quarterly", .quarterly),
  ("yearly", .yearly)
]

def stepCounts : List Int := [-13, -3, -1, 0, 1, 2, 4, 12, 13]

def padded (width : Nat) (value : Int) : String :=
  String.ofList ((toString value).toList.leftpad width '0')

def dayText (date : Date) : String :=
  s!"{padded 4 date.year}-{padded 2 date.month}-{padded 2 date.day}"

def instantText (instant : Instant) : String :=
  let minutes : Int := instant.microsecondOfDay / 60000000
  s!"({instant.date.year}, {instant.date.month}, {instant.date.day}, " ++
    s!"{minutes / 60}, {minutes % 60})"

def midnight (date : Date) : Instant := ⟨date, 0⟩

def dayBefore (date : Date) : Instant := midnight (addDays date (-1))

def dayAfter (date : Date) : Instant := midnight (addDays date 1)

def tenOClock (date : Date) : Instant := ⟨date, 36000000000⟩

def lateEvening (date : Date) : Instant := ⟨date, 84600000000⟩

def dateText (date : Date) : String := instantText (midnight date)

def optionalText : Option Date → String
  | none => "null"
  | some date => dateText date

structure Subject where
  name : String
  frequency : Frequency
  frequencyName : String
  anchor : Anchor

def subjects : List Subject :=
  frequencies.flatMap fun (frequencyName, frequency) =>
    (anchorsFor frequency).map fun start =>
      { name := s!"{frequencyName} from {dayText start.date}", frequency, frequencyName,
        anchor := start }

def Subject.step (subject : Subject) (count : Int) : Date :=
  stepFrom subject.frequency subject.anchor.date count

def Subject.fields (subject : Subject) (label : String) : String :=
  s!"name: {quoted (subject.name ++ ", " ++ label)}, " ++
    s!"frequency: RecurrenceFrequency.{subject.frequencyName}, " ++
    s!"anchor: {dateText subject.anchor.date}"

def Subject.stepCase (subject : Subject) (count : Int) : String :=
  let date := subject.step count
  let before := stepCountBefore subject.frequency subject.anchor.date date
  s!"  ({subject.fields s!"step {count}"}, stepCount: {count}, date: {dateText date}, " ++
    s!"countBefore: {before}),\n"

def Subject.references (subject : Subject) : List (String × Option Date × Instant) :=
  let step := subject.step
  let first := subject.anchor.date
  let second := step 2
  let between := (dayAfter second).date
  let open_ (label : String) (reference : Instant) : String × Option Date × Instant :=
    (label, none, reference)
  [ open_ "over a year before the anchor" (midnight (addDays first (-400))),
    open_ "on the anchor" (midnight first),
    open_ "on step 1" (midnight (step 1)),
    open_ "on step 2" (midnight second),
    open_ "on step 4" (midnight (step 4)),
    open_ "the day before step 1" (dayBefore (step 1)),
    open_ "the day before step 2" (dayBefore second),
    open_ "the day before step 4" (dayBefore (step 4)),
    open_ "the day after step 1" (dayAfter (step 1)),
    open_ "the day after step 4" (dayAfter (step 4)),
    open_ "at ten on step 2" (tenOClock second),
    ("ending on step 2, on it", some second, tenOClock second),
    ("ending on step 2, after it", some second, dayAfter second),
    ("ending between steps, on step 2", some between, midnight second),
    ("ending between steps, after step 2", some between, dayAfter second),
    ("ending before the anchor", some (dayBefore first).date, midnight first) ]

def Subject.nextCases (subject : Subject) : List String :=
  subject.references.map fun (label, endDate, reference) =>
    let next := nextOccurrence subject.frequency subject.anchor.date subject.anchor.valid
      endDate reference
    s!"  ({subject.fields label}, endDate: {optionalText endDate}, " ++
      s!"onOrAfter: {instantText reference}, next: {optionalText next}),\n"

def Subject.windows (subject : Subject) : List (String × Option Date × Instant × Instant) :=
  let step := subject.step
  let first := subject.anchor.date
  let second := step 2
  let start := dayBefore first
  let open_ (label : String) (after upTo : Instant) : String × Option Date × Instant × Instant :=
    (label, none, after, upTo)
  [ open_ "from before the anchor" start (midnight (step 4)),
    open_ "after a step, up to a step" (midnight (step 1)) (midnight (step 3)),
    open_ "after the eve of a step" (dayBefore (step 1)) (dayBefore (step 3)),
    open_ "after the eve of a later step" (dayBefore (step 4)) (midnight (step 6)),
    open_ "with times of day" (lateEvening (step 1)) (tenOClock (step 3)),
    open_ "after past up to" (midnight (step 3)) (midnight (step 1)),
    open_ "up to before the anchor" (midnight (addDays first (-40))) start,
    ("ending on a step", some second, start, midnight (step 4)),
    ("ending between steps", some (dayAfter second).date, start, midnight (step 4)),
    ("ending past up to", some (step 6), start, midnight (step 3)) ]

def Subject.occurrenceCases (subject : Subject) : List String :=
  subject.windows.map fun (label, endDate, after, upTo) =>
    let dates := occurrences subject.frequency subject.anchor.date subject.anchor.valid
      endDate after upTo
    s!"  ({subject.fields label}, endDate: {optionalText endDate}, " ++
      s!"after: {instantText after}, upTo: {instantText upTo}, " ++
      s!"dates: {dartList (dates.map dateText)}),\n"

def dartTypedefs : String :=
"import 'package:domain/domain.dart';

typedef CaseDate = (int year, int month, int day, int hour, int minute);

typedef StepCase = ({
  String name,
  RecurrenceFrequency frequency,
  CaseDate anchor,
  int stepCount,
  CaseDate date,
  int countBefore,
});

typedef NextCase = ({
  String name,
  RecurrenceFrequency frequency,
  CaseDate anchor,
  CaseDate? endDate,
  CaseDate onOrAfter,
  CaseDate? next,
});

typedef OccurrenceCase = ({
  String name,
  RecurrenceFrequency frequency,
  CaseDate anchor,
  CaseDate? endDate,
  CaseDate after,
  CaseDate upTo,
  List<CaseDate> dates,
});
"

def dartFile : String :=
  generatedHeader "proofs/SpendWise/Recurrence/Cases.lean" ++ dartTypedefs ++
    constList "StepCase" "stepCases"
      (subjects.flatMap fun subject => stepCounts.map subject.stepCase) ++
    constList "NextCase" "nextCases" (subjects.flatMap Subject.nextCases) ++
    constList "OccurrenceCase" "occurrenceCases" (subjects.flatMap Subject.occurrenceCases)

end SpendWise.Recurrence.Cases
