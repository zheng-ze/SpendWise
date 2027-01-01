import SpendWise.NetWorth.Model
import SpendWise.DartText

namespace SpendWise.NetWorth.Cases

open SpendWise.DartText
open SpendWise.MonthWindow (Instant)

/-- A day of March 2026 and the hour within it. -/
structure Moment where
  day : Nat
  hour : Nat := 0

structure CaseEntry where
  amount : Int × Nat
  source : String
  destination : Option String := none
  day : Nat := 1
  analyzed : Bool := true

structure WorthCase where
  name : String
  accounts : List (Account String)
  pockets : List (SubPocket String) := []
  entries : List CaseEntry
  before : Option Moment := none

def account (id : String) (type : AccountType := .cash) (pockets : List String := [])
    (expensing : Bool := false) (included : Bool := true)
    (lifecycle : LifecycleState := .active) : Account String :=
  ⟨id, type, pockets, expensing, included, lifecycle⟩

def pocket (id : String) (expensing : Bool := false)
    (lifecycle : LifecycleState := .active) : SubPocket String :=
  ⟨id, expensing, lifecycle⟩

def spend (amount : Int) (source : String) (day : Nat := 1) : CaseEntry :=
  { amount := (amount, 0), source, day }

def move (amount : Int) (source destination : String) (day : Nat := 1) : CaseEntry :=
  { amount := (amount, 0), source, destination := some destination, day }

def allTypes : List (String × AccountType) := [
  ("cash", .cash), ("checking", .checking), ("savings", .savings), ("card", .card),
  ("prepaid", .prepaid), ("investment", .investment), ("insurance", .insurance),
  ("other", .other), ("loan", .loan), ("overdraft", .overdraft)
]

def flagCase (name : String) (fromFlag toFlag : Bool) : WorthCase :=
  { name
    accounts := [account "a" .savings (expensing := fromFlag),
      account "b" .savings (expensing := toFlag)]
    entries := [spend 900 "a", move 300 "a" "b"] }

def pocketFlagCase (name : String) (type : AccountType) (ownerFlag pocketFlag : Bool) :
    WorthCase :=
  { name
    accounts := [account "a" type ["p"] (expensing := ownerFlag), account "b"]
    pockets := [pocket "p" pocketFlag]
    entries := [spend 900 "b", move 300 "b" "p", move 100 "p" "b"] }

def cutoffCase (name : String) (before : Moment) : WorthCase :=
  { name
    accounts := [account "a", account "b" (included := false)]
    entries := [spend 100 "a" 9, spend 50 "a" 10, move 20 "a" "b" 10, spend 7 "a" 11]
    before := some before }

def all : List WorthCase := [
  { name := "empty ledger", accounts := [], entries := [] },
  { name := "assets and liabilities are not netted"
    accounts := [account "a", account "b" .card, account "c"]
    entries := [spend 1000 "a", spend (-300) "b"] },
  { name := "excluded and inactive accounts"
    accounts := [account "a", account "b" (included := false),
      account "c" (lifecycle := .archived), account "d" (lifecycle := .referenceOnly)]
    entries := [spend 10 "a", spend 200 "b", spend 3000 "c", spend (-40000) "d",
      move 5 "a" "c", move 7 "d" "a"] },
  { name := "active and inactive pockets"
    accounts := [account "a" .savings ["p", "q", "r"]]
    pockets := [pocket "p", pocket "q" (lifecycle := .archived),
      pocket "r" (lifecycle := .referenceOnly)]
    entries := [spend 1000 "a", move 100 "a" "p", move 20 "a" "q", move 3 "a" "r"] },
  { name := "pocket makes its account negative"
    accounts := [account "a" .cash ["p"], account "b"]
    pockets := [pocket "p"]
    entries := [spend 100 "a", spend (-250) "p", spend 40 "b"] },
  { name := "pocket of an excluded account"
    accounts := [account "a" .cash ["p"] (included := false), account "b"]
    pockets := [pocket "p"]
    entries := [spend 500 "b", move 200 "b" "p"] },
  flagCase "neither end expensing" false false,
  flagCase "destination expensing" false true,
  flagCase "source expensing" true false,
  flagCase "both ends expensing" true true,
  { name := "every account type"
    accounts := account "z" :: allTypes.map fun (id, type) =>
      account id type (expensing := true)
    entries := allTypes.map fun (id, _) => move 10 "z" id },
  pocketFlagCase "pocket flag without owner flag" .savings false true,
  pocketFlagCase "owner flag without pocket flag" .savings true false,
  pocketFlagCase "pocket flag under an ineligible type" .checking false true,
  { name := "unknown holders and excluded entries"
    accounts := [account "a" .savings (expensing := true)]
    entries := [spend (-5) "a", move 300 "a" "x", move 20 "x" "a", spend 10 "x",
      { spend (-8) "a" with analyzed := false },
      { move 9 "a" "a" with analyzed := false }, move 4 "a" "a"] },
  { name := "negative transfer"
    accounts := [account "a" (included := false), account "b" .savings (expensing := true)]
    entries := [spend 100 "a", move (-30) "a" "b"] },
  { name := "mixed decimal places"
    accounts := [account "a", account "b"]
    entries := [{ amount := (1, 1), source := "a" },
      { amount := (-25, 3), source := "b" },
      { amount := (100000000000000000001, 20), source := "a", destination := some "b" }] },
  cutoffCase "cutoff at midnight" { day := 10 },
  cutoffCase "cutoff later in the day" { day := 10, hour := 18 },
  cutoffCase "cutoff after the entries" { day := 12 }
]

def instant (moment : Moment) : Instant :=
  ⟨2026, 3, moment.day, moment.hour * 3600000000⟩

def scaleOf (worthCase : WorthCase) : Nat :=
  largestScale (worthCase.entries.map (·.amount))

def modelLedger (worthCase : WorthCase) : Ledger String :=
  let amounts := atOneScale (worthCase.entries.map (·.amount))
  let entries := List.zipWith
    (fun amount (entry : CaseEntry) =>
      ⟨⟨amount, entry.source, entry.destination⟩, instant { day := entry.day }, entry.analyzed⟩)
    amounts worthCase.entries
  ⟨worthCase.accounts.map .account ++ worthCase.pockets.map .pocket, entries⟩

def typeName (type : AccountType) : String :=
  match allTypes.find? fun (_, found) => decide (found = type) with
  | some (name, _) => name
  | none => "unnamed"

def lifecycleName : LifecycleState → String
  | .active => "active"
  | .archived => "archived"
  | .referenceOnly => "referenceOnly"
  | .tombstoned => "tombstoned"

def dartMoment : Option Moment → String
  | some moment => s!"(day: {moment.day}, hour: {moment.hour})"
  | none => "null"

def dartAccount (account : Account String) : String :=
  s!"(id: {quoted account.id}, type: {quoted (typeName account.type)}, " ++
    s!"pockets: {dartList (account.subPocketIDs.map quoted)}, " ++
    s!"expensing: {account.incomingTransfersAsExpenses}, " ++
    s!"included: {account.includeInNetWorth}, " ++
    s!"lifecycle: {quoted (lifecycleName account.lifecycle)})"

def dartPocket (pocket : SubPocket String) : String :=
  s!"(id: {quoted pocket.id}, expensing: {pocket.incomingTransfersAsExpenses}, " ++
    s!"lifecycle: {quoted (lifecycleName pocket.lifecycle)})"

def dartEntry (entry : CaseEntry) : String :=
  s!"(amount: {quoted (decimalText entry.amount)}, source: {quoted entry.source}, " ++
    s!"destination: {quotedOrNull entry.destination}, " ++
    s!"day: {entry.day}, analyzed: {entry.analyzed})"

def dartAmount (worthCase : WorthCase) (value : Int) : String :=
  quoted (decimalText (value, scaleOf worthCase))

def dartTotal (worthCase : WorthCase) (ledger : Ledger String) (account : Account String) :
    String :=
  let entries := countedEntries ledger (worthCase.before.map instant)
  let total := accountTotal id account entries (sourceIDs ledger) (activeSources ledger)
  s!"(account: {quoted account.id}, total: {dartAmount worthCase total})"

def dartContribution (worthCase : WorthCase) (ledger : Ledger String) (entry : Entry String) :
    String :=
  let result := totals entry ledger (sourceIDs ledger)
  let typeOf (holder : Option String) := quotedOrNull ((expensingType ledger holder).map typeName)
  s!"(income: {dartAmount worthCase result.income}, " ++
    s!"expense: {dartAmount worthCase result.expense}, " ++
    s!"sourceType: {typeOf (some entry.sourceID)}, " ++
    s!"destinationType: {typeOf entry.destinationID})"

def dartCase (worthCase : WorthCase) : String :=
  let ledger := modelLedger worthCase
  let worth := netWorth id ledger (worthCase.before.map instant)
  s!"  (\n    name: '{worthCase.name}',\n" ++
    s!"    accounts: {dartList (worthCase.accounts.map dartAccount)},\n" ++
    s!"    pockets: {dartList (worthCase.pockets.map dartPocket)},\n" ++
    s!"    entries: {dartList (worthCase.entries.map dartEntry)},\n" ++
    s!"    before: {dartMoment worthCase.before},\n" ++
    s!"    asset: {dartAmount worthCase worth.asset},\n" ++
    s!"    liability: {dartAmount worthCase worth.liability},\n" ++
    s!"    totals: {dartList (worthCase.accounts.map (dartTotal worthCase ledger))},\n" ++
    s!"    contributions: {dartList (ledger.entries.map (dartContribution worthCase ledger))},\n  ),\n"

def dartTypedef : String :=
"typedef WorthCase = ({
  String name,
  List<
    ({
      String id,
      String type,
      List<String> pockets,
      bool expensing,
      bool included,
      String lifecycle,
    })
  >
  accounts,
  List<({String id, bool expensing, String lifecycle})> pockets,
  List<
    ({
      String amount,
      String source,
      String? destination,
      int day,
      bool analyzed,
    })
  >
  entries,
  ({int day, int hour})? before,
  String asset,
  String liability,
  List<({String account, String total})> totals,
  List<
    ({
      String income,
      String expense,
      String? sourceType,
      String? destinationType,
    })
  >
  contributions,
});
"

def dartFile : String :=
  caseFile "proofs/SpendWise/NetWorth/Cases.lean" dartTypedef
    "WorthCase" "worthCases" (all.map dartCase)

end SpendWise.NetWorth.Cases
