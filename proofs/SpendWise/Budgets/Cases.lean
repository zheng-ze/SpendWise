import SpendWise.Budgets.Model
import SpendWise.NetWorth.Cases

namespace SpendWise.Budgets.Cases

open SpendWise.DartText
open SpendWise.MonthWindow (Instant)

structure Holder where
  id : String
  type : NetWorth.AccountType := .cash
  flagged : Bool := false
  pocketOf : Option String := none

structure CaseCategory where
  id : String
  parent : Option String := none
  included : Bool := true
  income : Bool := false

structure CaseEntry where
  amount : Int × Nat
  date : Int × Int × Int := (2026, 3, 15)
  time : Nat := 0
  source : String := "cash"
  destination : Option String := none
  category : Option String := none
  included : Bool := true

structure CaseBudget where
  category : Option String
  limit : Int × Nat := (100, 0)

structure BudgetCase where
  name : String
  entries : List CaseEntry
  budgets : List CaseBudget
  month : YearMonth := ⟨2026, 3⟩

def holders : List Holder := [
  { id := "cash" },
  { id := "bank", type := .checking },
  { id := "savings", type := .savings, flagged := true },
  { id := "broker", type := .investment, flagged := true },
  { id := "unflagged", type := .savings },
  { id := "card", type := .card, flagged := true },
  { id := "goal", flagged := true, pocketOf := some "savings" },
  { id := "jar", flagged := true, pocketOf := some "bank" },
  { id := "envelope", pocketOf := some "savings" }
]

def categories : List CaseCategory := [
  { id := "food" },
  { id := "hawker", parent := some "food" },
  { id := "cafe", parent := some "food" },
  { id := "transport" },
  { id := "bus", parent := some "transport" },
  { id := "hidden", included := false },
  { id := "under-hidden", parent := some "hidden" },
  { id := "fun" },
  { id := "secret", parent := some "fun", included := false },
  { id := "salary", income := true }
]

def spend (amount : Int) (category : Option String)
    (date : Int × Int × Int := (2026, 3, 15)) : CaseEntry :=
  { amount := (-amount, 0), category, date }

def move (amount : Int) (source destination : String) : CaseEntry :=
  { amount := (amount, 0), source, destination := some destination }

def budgetsOn (scopes : List (Option String)) : List CaseBudget :=
  scopes.map fun category => { category }

def usualBudgets : List CaseBudget :=
  budgetsOn [none, some "food", some "hawker", some "cafe", some "transport", some "hidden",
    some "under-hidden", some "fun"]

def ordinary (name : String) (entries : List CaseEntry)
    (budgets : List CaseBudget := usualBudgets) (month : YearMonth := ⟨2026, 3⟩) : BudgetCase :=
  { name, entries, budgets, month }

def familyEntries : List CaseEntry :=
  [spend 5 (some "food"), spend 7 (some "hawker"), spend 11 (some "cafe"),
    spend 13 (some "transport"), spend 17 (some "bus")]

def all : List BudgetCase := [
  ordinary "no entries" [],
  ordinary "no budgets" familyEntries [],
  ordinary "parent and subcategories" familyEntries,
  ordinary "child budget listed before its parent" familyEntries
    (budgetsOn [some "hawker", some "food", some "bus"]),
  ordinary "children without a parent budget" familyEntries
    (budgetsOn [some "hawker", some "cafe", some "transport"]),
  ordinary "without a category"
    [spend 5 none, spend 7 (some "deleted"), spend 11 (some "food")],
  ordinary "excluded categories" [spend 5 (some "hidden"), spend 7 (some "under-hidden"),
    spend 11 (some "fun"), spend 13 (some "secret")],
  ordinary "left out of analysis"
    [{ amount := (-5, 0), category := some "food", included := false }, spend 7 (some "food")],
  ordinary "income" [{ amount := (500, 0), category := some "salary" },
    { amount := (20, 0), category := some "food" }, { amount := (30, 0) }],
  ordinary "month boundaries" [
    spend 1 (some "food") (2026, 2, 28), spend 2 (some "food") (2026, 3, 1),
    spend 4 (some "food") (2026, 3, 31), spend 8 (some "food") (2026, 4, 1),
    spend 16 (some "food") (2025, 3, 15),
    { amount := (-32, 0), category := some "food", date := (2026, 3, 31),
      time := 86399999999 }
  ],
  ordinary "december" [spend 1 none (2026, 12, 31), spend 2 none (2027, 1, 1),
    spend 4 none (2026, 12, 1), spend 8 none (2026, 11, 30)] usualBudgets ⟨2026, 12⟩,
  ordinary "january" [spend 1 none (2026, 12, 31), spend 2 none (2027, 1, 1)]
    usualBudgets ⟨2027, 1⟩,
  ordinary "leap day" [spend 1 none (2028, 2, 29), spend 2 none (2028, 3, 1)]
    usualBudgets ⟨2028, 2⟩,
  ordinary "transfers counted as expenses" [
    move 100 "cash" "savings", move 200 "cash" "broker", move 400 "cash" "goal",
    spend 7 (some "food")
  ],
  ordinary "transfers not counted as expenses" [
    move 100 "cash" "bank", move 200 "cash" "unflagged", move 400 "cash" "card",
    move 800 "cash" "jar", move 1600 "cash" "envelope"
  ],
  ordinary "transfers out of a flagged holder" [move 100 "savings" "cash",
    move 200 "savings" "broker"],
  ordinary "unusual transfers" [
    move (-25) "cash" "savings", move 0 "cash" "savings", move 30 "savings" "savings",
    { amount := (40, 0), destination := some "savings", category := some "food" }
  ],
  ordinary "unknown holders" [
    { amount := (-5, 0), source := "closed", category := some "food" },
    move 100 "closed" "savings", move 200 "cash" "closed"
  ],
  ordinary "zero expense" [{ amount := (0, 0), category := some "food" }],
  ordinary "mixed decimal places" [
    { amount := (-1, 1), category := some "food" },
    { amount := (-25, 3), category := some "hawker" },
    { amount := (-100000000000000000001, 20), category := some "cafe" },
    { amount := (7, 2), destination := some "savings" }
  ] [{ category := some "food", limit := (1005, 2) },
    { category := some "transport", limit := (1, 3) }],
  ordinary "very large amounts" [spend (10 ^ 30) (some "food"), spend (10 ^ 30 + 1) none]
]

def scaleOf (budgetCase : BudgetCase) : Nat :=
  largestScale (budgetCase.entries.map (·.amount))

def limitScaleOf (budgetCase : BudgetCase) : Nat :=
  largestScale (budgetCase.budgets.map (·.limit))

def modelEntries (budgetCase : BudgetCase) : List (Entry String) :=
  let amounts := atOneScale (budgetCase.entries.map (·.amount))
  List.zipWith
    (fun amount entry =>
      let (year, month, day) := entry.date
      ⟨⟨⟨amount, entry.source, entry.destination⟩, ⟨year, month, day, entry.time⟩,
        entry.included⟩, entry.category⟩)
    amounts budgetCase.entries

def holderSource (holder : Holder) : NetWorth.Source String :=
  match holder.pocketOf with
  | some _ => .pocket ⟨holder.id, holder.flagged, .active⟩
  | none =>
    let pockets := (holders.filter (·.pocketOf == some holder.id)).map (·.id)
    .account ⟨holder.id, holder.type, pockets, holder.flagged, true, .active⟩

def holderLedger : NetWorth.Ledger String :=
  ⟨holders.map holderSource, []⟩

def modelState : State String where
  sourceIDs := holders.map (·.id)
  categories id :=
    (categories.find? (·.id == id)).map fun category => ⟨category.parent, category.included⟩
  expenses id := (NetWorth.expensingType holderLedger (some id)).isSome

def modelBudgets (budgetCase : BudgetCase) : List (Budget String) :=
  let limits := atOneScale (budgetCase.budgets.map (·.limit))
  List.zipWith (fun limit budget => ⟨budget.category, limit⟩) limits budgetCase.budgets

def dartHolder (holder : Holder) : String :=
  s!"(id: {quoted holder.id}, type: {quoted (NetWorth.Cases.typeName holder.type)}, flagged: {holder.flagged}, " ++
    s!"pocketOf: {quotedOrNull holder.pocketOf})"

def dartCategory (category : CaseCategory) : String :=
  s!"(id: {quoted category.id}, parent: {quotedOrNull category.parent}, " ++
    s!"included: {category.included}, income: {category.income})"

def dartEntry (entry : CaseEntry) : String :=
  let (year, month, day) := entry.date
  s!"(amount: {quoted (decimalText entry.amount)}, year: {year}, month: {month}, day: {day}, " ++
    s!"microsecond: {entry.time}, source: {quoted entry.source}, " ++
    s!"destination: {quotedOrNull entry.destination}, category: {quotedOrNull entry.category}, " ++
    s!"included: {entry.included})"

/-- The counted rows, each as the position of its entry in the case and its amount. -/
def dartRows (budgetCase : BudgetCase) (budget : Budget String) : List String :=
  let month := budgetCase.month
  (modelEntries budgetCase).zipIdx.flatMap fun (entry, index) =>
    (budgetCountedEntries budget month modelState [entry]).map fun row =>
      s!"(entry: {index}, amount: {quoted (decimalText (row.amount, scaleOf budgetCase))})"

def dartBudget (budgetCase : BudgetCase) (budget : Budget String) (source : CaseBudget) :
    String :=
  let month := budgetCase.month
  let state := modelState
  let items := analysisItems state (modelEntries budgetCase)
  let spent := decimalText (budgetSpend budget month items state, scaleOf budgetCase)
  s!"(category: {quotedOrNull source.category}, limit: {quoted (decimalText source.limit)}, " ++
    s!"spend: {quoted spent}, rows: {dartList (dartRows budgetCase budget)})"

def dartCase (budgetCase : BudgetCase) : String :=
  let month := budgetCase.month
  let state := modelState
  let items := analysisItems state (modelEntries budgetCase)
  let monthSpend := decimalText (monthExpenseSpend month items, scaleOf budgetCase)
  let categoryBudgets := (modelBudgets budgetCase).filter (·.categoryID.isSome)
  let cap := (derivedAllSpendingCap categoryBudgets state).map fun total =>
    decimalText (total, limitScaleOf budgetCase)
  let budgets := List.zipWith (dartBudget budgetCase) (modelBudgets budgetCase) budgetCase.budgets
  s!"  (name: '{budgetCase.name}', year: {month.year}, month: {month.month}, " ++
    s!"entries: {dartList (budgetCase.entries.map dartEntry)}, " ++
    s!"budgets: {dartList budgets}, monthSpend: {quoted monthSpend}, cap: {quotedOrNull cap}),\n"

def dartTypedef : String :=
"typedef HolderCase = ({
  String id,
  String type,
  bool flagged,
  String? pocketOf,
});

typedef CategoryCase = ({
  String id,
  String? parent,
  bool included,
  bool income,
});

typedef EntryCase = ({
  String amount,
  int year,
  int month,
  int day,
  int microsecond,
  String source,
  String? destination,
  String? category,
  bool included,
});

typedef CountedRowCase = ({int entry, String amount});

typedef BudgetScopeCase = ({
  String? category,
  String limit,
  String spend,
  List<CountedRowCase> rows,
});

typedef BudgetCase = ({
  String name,
  int year,
  int month,
  List<EntryCase> entries,
  List<BudgetScopeCase> budgets,
  String monthSpend,
  String? cap,
});
"

def dartFile : String :=
  let row (literal : String) := s!"  {literal},\n"
  caseFile "proofs/SpendWise/Budgets/Cases.lean" dartTypedef
      "BudgetCase" "budgetCases" (all.map dartCase) ++
    constList "HolderCase" "budgetHolders" (holders.map (row ∘ dartHolder)) ++
    constList "CategoryCase" "budgetCategories" (categories.map (row ∘ dartCategory))

end SpendWise.Budgets.Cases
