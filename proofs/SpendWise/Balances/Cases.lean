import SpendWise.Balances.Model
import SpendWise.DartText

namespace SpendWise.Balances.Cases

open SpendWise.DartText

structure CaseEntry where
  amount : Int × Nat
  source : String
  destination : Option String

structure BalanceCase where
  name : String
  holders : List String
  entries : List CaseEntry
  extraQueries : List String := []

def spend (amount : Int) (source : String) : CaseEntry :=
  { amount := (amount, 0), source, destination := none }

def move (amount : Int) (source destination : String) : CaseEntry :=
  { amount := (amount, 0), source, destination := some destination }

def holders : List String := ["account-a", "account-b", "pocket-p", "pocket-q"]

def ordinary (name : String) (entries : List CaseEntry)
    (extraQueries : List String := []) : BalanceCase :=
  { name, holders, entries, extraQueries }

def all : List BalanceCase := [
  ordinary "no entries" [],
  ordinary "income and expense" [spend 1000 "account-a", spend (-200) "account-a"],
  ordinary "account to account" [move 300 "account-a" "account-b"],
  ordinary "account to pocket" [spend 1000 "account-a", move 400 "account-a" "pocket-p"],
  ordinary "pocket to account" [move 25 "pocket-p" "account-b"],
  ordinary "pocket to pocket" [move 70 "pocket-p" "pocket-q"],
  ordinary "transfer to the same holder" [spend 50 "account-a", move 30 "account-a" "account-a"],
  ordinary "negative transfer" [move (-45) "account-a" "account-b"],
  ordinary "zero transfer" [move 0 "account-a" "account-b"],
  ordinary "zero entry" [spend 0 "account-a"],
  ordinary "unknown source" [spend 10 "account-b", move 300 "unknown" "account-b"] ["unknown"],
  ordinary "unknown destination" [spend 10 "account-a", move 300 "account-a" "unknown"]
    ["unknown"],
  ordinary "both ends unknown" [move 300 "unknown" "other"] ["unknown", "other"],
  ordinary "unknown holder transfers to itself" [move 300 "unknown" "unknown"] ["unknown"],
  ordinary "expense of an unknown holder" [spend (-5) "unknown"] ["unknown"],
  ordinary "uppercase query"
    [spend 100 "account-a", move 40 "account-a" "pocket-p"] ["ACCOUNT-A", "Pocket-P"],
  ordinary "mixed decimal places" [
    { amount := (1, 1), source := "account-a", destination := none },
    { amount := (25, 3), source := "account-a", destination := some "pocket-p" },
    { amount := (-7, 2), source := "pocket-p", destination := none },
    { amount := (100000000000000000001, 20), source := "account-b",
      destination := some "account-a" }
  ],
  ordinary "very large amounts" [
    spend (10 ^ 30) "account-a", move (10 ^ 30 + 1) "account-a" "account-b"
  ],
  ordinary "many entries" [
    spend 900 "account-a", move 400 "account-a" "pocket-p", move 150 "pocket-p" "pocket-q",
    spend (-60) "pocket-q", move 500 "account-b" "account-a", move 20 "account-a" "unknown",
    spend 75 "account-b", move 10 "pocket-q" "account-b"
  ],
  ordinary "negative transfer to the same holder"
    [spend 50 "account-a", move (-30) "account-a" "account-a"],
  { name := "holder that is not lowercase", holders := ["Account-A"],
    entries := [spend 5 "account-a"], extraQueries := ["account-a"] },
  { name := "no holders", holders := [], entries := [spend 5 "account-a"],
    extraQueries := ["account-a"] }
]

def scaleOf (balanceCase : BalanceCase) : Nat :=
  largestScale (balanceCase.entries.map (·.amount))

def modelEntries (balanceCase : BalanceCase) : List (Entry String) :=
  let amounts := atOneScale (balanceCase.entries.map (·.amount))
  List.zipWith (fun amount entry => ⟨amount, entry.source, entry.destination⟩)
    amounts balanceCase.entries

def dartEntry (entry : CaseEntry) : String :=
  let destination := match entry.destination with
    | some holder => quoted holder
    | none => "null"
  s!"(amount: {quoted (decimalText entry.amount)}, source: {quoted entry.source}, " ++
    s!"destination: {destination})"

def dartBalance (balanceCase : BalanceCase) (query : String) : String :=
  let total := balance String.toLower query (modelEntries balanceCase) balanceCase.holders
  let text := decimalText (total, scaleOf balanceCase)
  s!"(holder: {quoted query}, balance: {quoted text})"

def dartCase (balanceCase : BalanceCase) : String :=
  let names := dartList (balanceCase.holders.map quoted)
  let entries := dartList (balanceCase.entries.map dartEntry)
  let applied := dartList ((modelEntries balanceCase).map fun entry =>
    toString (applies entry balanceCase.holders))
  let queries := balanceCase.holders ++ balanceCase.extraQueries
  let balances := dartList (queries.map (dartBalance balanceCase))
  s!"  (name: '{balanceCase.name}', holders: {names}, entries: {entries}, " ++
    s!"applied: {applied}, balances: {balances}),\n"

def dartTypedef : String :=
"typedef BalanceCase = ({
  String name,
  List<String> holders,
  List<({String amount, String source, String? destination})> entries,
  List<bool> applied,
  List<({String holder, String balance})> balances,
});
"

def dartFile : String :=
  caseFile "proofs/SpendWise/Balances/Cases.lean" dartTypedef
    "BalanceCase" "balanceCases" (all.map dartCase)

end SpendWise.Balances.Cases
