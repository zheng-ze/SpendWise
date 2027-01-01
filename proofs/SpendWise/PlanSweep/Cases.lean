import SpendWise.PlanSweep.Model
import SpendWise.Recurrence.Cases

namespace SpendWise.PlanSweep.Cases

open SpendWise.DartText
open SpendWise.Recurrence
open SpendWise.Recurrence.Cases

structure Subject where
  name : String
  frequency : Frequency
  frequencyName : String
  anchor : Anchor

def subjects : List Subject := [
  ⟨"weekly", .weekly, "weekly", anchor 2024 2 22⟩,
  ⟨"biweekly", .biweekly, "biweekly", anchor 2023 12 18⟩,
  ⟨"monthly", .monthly, "monthly", anchor 2024 1 31⟩,
  ⟨"quarterly", .quarterly, "quarterly", anchor 2023 11 30⟩,
  ⟨"yearly", .yearly, "yearly", anchor 2024 2 29⟩
]

def Subject.step (subject : Subject) (count : Int) : Date :=
  stepFrom subject.frequency subject.anchor.date count

structure Input where
  now : Instant
  rejected : List Date

structure Scenario where
  name : String
  endDate : Option Date
  cursor : Date
  recorded : List Date
  calls : List Input

def Subject.scenarios (subject : Subject) : List Scenario :=
  let s := subject.step
  let start := (dayBefore (s 0)).date
  let on (count : Int) (rejected : List Date := []) : Input := ⟨midnight (s count), rejected⟩
  let after (count : Int) (rejected : List Date := []) : Input := ⟨dayAfter (s count), rejected⟩
  let between := (dayAfter (s 2)).date
  let all := [s 0, s 1, s 2, s 3]
  let open_ (name : String) (cursor : Date) (recorded : List Date) (calls : List Input) :
      Scenario := ⟨name, none, cursor, recorded, calls⟩
  [ open_ "several due, then repeated" start [] [on 3, on 3],
    open_ "one date failing, then retried" start [] [on 3 [s 1], on 3 [s 1], on 3],
    open_ "every date failing, then accepted" start [] [on 3 all, after 3],
    open_ "first date failing" start [] [on 3 [s 0]],
    open_ "recorded before and after a failure" start [s 0, s 2] [on 3 [s 1]],
    open_ "a recorded date is rejected" start [s 0] [on 1 [s 0]],
    open_ "recorded only after a failure" start [s 2] [on 3 [s 1], on 3],
    open_ "called at each date" start [] [on 0, on 1, on 2, on 3, on 3],
    open_ "nothing due between dates" (s 0) [s 0] [after 0, on 1],
    open_ "before the anchor" (dayBefore start).date [] [⟨midnight start, []⟩, on 0],
    open_ "time earlier than the cursor" (s 3) [] [on 1, on 4],
    open_ "with a time of day" start [] [⟨tenOClock (s 1), []⟩, ⟨lateEvening (s 2), []⟩],
    ⟨"ending on a date", some (s 2), start, [], [on 1, on 2, on 3]⟩,
    ⟨"ending on a date, late that day", some (s 2), start, [], [⟨lateEvening (s 2), []⟩]⟩,
    ⟨"ending between dates", some between, start, [], [on 2, after 2, on 3]⟩,
    ⟨"ending before the next date", some between, s 2, [], [on 2, after 2]⟩,
    ⟨"last date fails past the end", some (s 2), start, [], [on 3 [s 2], on 3, on 4]⟩,
    ⟨"middle date fails past the end", some (s 2), start, [], [on 3 [s 1], on 3]⟩,
    ⟨"cursor past the end", some (s 1), s 3, [], [on 0, on 2]⟩,
    ⟨"ending before the anchor", some start, (dayBefore start).date, [], [on 0]⟩ ]

def outcomeName : Outcome → String
  | .retired => "retired"
  | .advanced _ => "advanced"
  | .unchanged => "unchanged"

def daysText (dates : List Date) : String := dartList (dates.map dateText)

def callRows (plan : Plan) : State → List Input → List String
  | _, [] => []
  | state, input :: rest =>
    let call : Call := ⟨input.now, fun date => decide (date ∉ input.rejected)⟩
    let result := sweep plan state.recorded call.accepts state.cursor call.now
    let next := step plan state call
    let added := if state.alive then result.added else []
    let failed := if state.alive then result.failed else []
    let outcome := if state.alive then outcomeName result.outcome else "gone"
    let row := s!"    (now: {instantText input.now}, rejected: {daysText input.rejected}, " ++
      s!"added: {daysText added}, failed: {daysText failed}, outcome: {quoted outcome}, " ++
      s!"cursor: {dateText next.cursor}),\n"
    row :: callRows plan next rest

def Subject.caseRow (subject : Subject) (scenario : Scenario) : String :=
  let plan : Plan :=
    ⟨subject.frequency, subject.anchor.date, subject.anchor.valid, scenario.endDate⟩
  let state : State := ⟨scenario.recorded, scenario.cursor, true⟩
  s!"  (name: {quoted (subject.name ++ ", " ++ scenario.name)}, " ++
    s!"frequency: RecurrenceFrequency.{subject.frequencyName}, " ++
    s!"anchor: {dateText subject.anchor.date}, endDate: {optionalText scenario.endDate}, " ++
    s!"cursor: {dateText scenario.cursor}, recorded: {daysText scenario.recorded}, calls: [\n" ++
    String.join (callRows plan state scenario.calls) ++ "  ]),\n"

def dartTypedefs : String :=
"import 'package:domain/domain.dart';

typedef CaseDate = (int year, int month, int day, int hour, int minute);

typedef SweepCall = ({
  CaseDate now,
  List<CaseDate> rejected,
  List<CaseDate> added,
  List<CaseDate> failed,
  String outcome,
  CaseDate cursor,
});

typedef SweepCase = ({
  String name,
  RecurrenceFrequency frequency,
  CaseDate anchor,
  CaseDate? endDate,
  CaseDate cursor,
  List<CaseDate> recorded,
  List<SweepCall> calls,
});
"

def dartFile : String :=
  caseFile "proofs/SpendWise/PlanSweep/Cases.lean" dartTypedefs "SweepCase" "sweepCases"
    (subjects.flatMap fun subject => subject.scenarios.map subject.caseRow)

end SpendWise.PlanSweep.Cases
