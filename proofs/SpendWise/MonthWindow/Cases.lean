import SpendWise.DartText
import SpendWise.MonthWindow.Model

namespace SpendWise.MonthWindow.Cases

open SpendWise.DartText

structure WindowCase where
  name : String
  date : Instant
  probes : List Instant

def lastTime : Nat := 24 * 60 * 60 * 1000000 - 1

def noon : Nat := 12 * 60 * 60 * 1000000

def monthCases (name : String) (year month lastDay previousLastDay : Int) : List WindowCase :=
  let first := utc year month
  let last := { first with day := lastDay, time := lastTime }
  let probes :=
    [ { utc year (month - 1) with day := previousLastDay, time := lastTime },
      first, last, utc year (month + 1) ]
  [ { name := s!"{name}, first instant", date := first, probes },
    { name := s!"{name}, middle", date := { first with day := 15, time := noon }, probes },
    { name := s!"{name}, last instant", date := last, probes } ]

def all : List WindowCase :=
  List.flatten [
    monthCases "December 2026" 2026 12 31 30,
    monthCases "January 2027" 2027 1 31 31,
    monthCases "December 1999" 1999 12 31 30,
    monthCases "January 2000" 2000 1 31 31,
    monthCases "February in leap year 2028" 2028 2 29 31,
    monthCases "March in leap year 2028" 2028 3 31 29,
    monthCases "February in common year 2027" 2027 2 28 31,
    monthCases "March in common year 2027" 2027 3 31 28,
    monthCases "February in leap century 2000" 2000 2 29 31,
    monthCases "February in common century 2100" 2100 2 28 31,
    monthCases "April 2027" 2027 4 30 31,
    monthCases "July 2027" 2027 7 31 30,
    monthCases "August 2027" 2027 8 31 31
  ]

def dartInstant (instant : Instant) : String :=
  s!"(year: {instant.year}, month: {instant.month}, day: {instant.day}, " ++
    s!"microsecond: {instant.time})"

def dartProbe (range : DateRange) (probe : Instant) : String :=
  s!"      (at: {dartInstant probe}, contained: {contains range probe}),\n"

def dartCase (windowCase : WindowCase) : String :=
  let range := monthWindow windowCase.date
  s!"  (\n    name: {quoted windowCase.name},\n" ++
    s!"    date: {dartInstant windowCase.date},\n" ++
    s!"    start: {dartInstant range.start},\n" ++
    s!"    end: {dartInstant range.stop},\n" ++
    "    probes: [\n" ++
    String.join (windowCase.probes.map (dartProbe range)) ++
    "    ],\n  ),\n"

def dartTypedefs : String :=
"typedef CaseInstant = ({int year, int month, int day, int microsecond});

typedef MonthWindowCase = ({
  String name,
  CaseInstant date,
  CaseInstant start,
  CaseInstant end,
  List<({CaseInstant at, bool contained})> probes,
});
"

def dartFile : String :=
  caseFile "proofs/SpendWise/MonthWindow/Cases.lean" dartTypedefs
    "MonthWindowCase" "monthWindowCases" (all.map dartCase)

end SpendWise.MonthWindow.Cases
