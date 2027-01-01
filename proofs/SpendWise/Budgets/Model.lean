import SpendWise.Balances.Model
import SpendWise.MonthWindow.Model

namespace SpendWise.Budgets

open SpendWise.MonthWindow (Instant monthWindow contains utc)

/-- The fields of the Dart `Entry` that the budget functions read. -/
structure Entry (Id : Type) where
  amount : Int
  date : Instant
  sourceID : Id
  destinationID : Option Id
  categoryID : Option Id
  includeInAnalysis : Bool

structure Category (Id : Type) where
  parentID : Option Id
  includeInAnalysis : Bool

/-- The parts of the Dart `LedgerView` that the budget functions read. `expenses` stands for
`Accounting.expensingType` returning a type for the holder. -/
structure State (Id : Type) where
  sourceIDs : List Id
  categories : Id → Option (Category Id)
  expenses : Id → Bool

/-- A category ID, or the synthetic bucket of a transfer counted as an expense. -/
inductive Bucket (Id : Type) where
  | category (id : Id)
  | transferExpense
  deriving DecidableEq

inductive Kind where
  | income
  | expense
  deriving DecidableEq

structure Item (Id : Type) where
  bucket : Option (Bucket Id)
  amount : Int
  date : Instant
  kind : Kind

structure Budget (Id : Type) where
  categoryID : Option Id
  limit : Int

structure YearMonth where
  year : Int
  month : Int

inductive Resolution (Id : Type) where
  | excluded
  | uncategorized
  | inCategory (id : Id)

structure CountedEntry (Id : Type) where
  entry : Entry Id
  amount : Int

variable {Id : Type} [DecidableEq Id]

def categoryOf (state : State Id) (id : Option Id) : Option (Category Id) :=
  id.bind state.categories

def parentOf (state : State Id) (id : Option Id) : Option Id :=
  (categoryOf state id).bind (·.parentID)

/-- Mirrors `resolveEntryCategory`. -/
def resolveCategory (entry : Entry Id) (state : State Id) : Resolution Id :=
  match entry.categoryID with
  | none => .uncategorized
  | some categoryID =>
    match state.categories categoryID with
    | none => .uncategorized
    | some category =>
      if !category.includeInAnalysis then .excluded
      else if (categoryOf state category.parentID).map (·.includeInAnalysis) = some false then
        .excluded
      else .inCategory categoryID

def applies (entry : Entry Id) (sourceIDs : List Id) : Bool :=
  Balances.applies ⟨entry.amount, entry.sourceID, entry.destinationID⟩ sourceIDs

def transferItems (entry : Entry Id) (destination : Id) (state : State Id) : List (Item Id) :=
  (if state.expenses destination then
    [⟨some .transferExpense, entry.amount, entry.date, .expense⟩]
  else []) ++
  (if state.expenses entry.sourceID then [⟨none, entry.amount, entry.date, .income⟩] else [])

def categorizedItems (entry : Entry Id) (state : State Id) (kind : Kind) : List (Item Id) :=
  let item (bucket : Option (Bucket Id)) : Item Id :=
    ⟨bucket, entry.amount.natAbs, entry.date, kind⟩
  match resolveCategory entry state with
  | .excluded => []
  | .uncategorized => [item none]
  | .inCategory id => [item (some (.category id))]

/-- Mirrors `classify`. The branch on the destination is `Entry.kind`. -/
def classify (state : State Id) (entry : Entry Id) : List (Item Id) :=
  if !applies entry state.sourceIDs || !entry.includeInAnalysis then []
  else
    match entry.destinationID with
    | some destination => transferItems entry destination state
    | none =>
      categorizedItems entry state (if entry.amount < 0 then .expense else .income)

def analysisItems (state : State Id) (entries : List (Entry Id)) : List (Item Id) :=
  entries.flatMap (classify state)

def isMonthExpense (item : Item Id) (window : MonthWindow.DateRange) : Bool :=
  contains window item.date && item.kind == .expense

def budgetMatches (budget : Budget Id) (item : Item Id) (state : State Id) : Bool :=
  match budget.categoryID with
  | none => true
  | some categoryID =>
    match item.bucket with
    | some (.category bucket) =>
      bucket == categoryID || parentOf state (some bucket) == some categoryID
    | _ => false

def windowOf (month : YearMonth) : MonthWindow.DateRange :=
  monthWindow (utc month.year month.month)

def budgetCountsItem (budget : Budget Id) (month : YearMonth) (state : State Id)
    (item : Item Id) : Bool :=
  isMonthExpense item (windowOf month) && budgetMatches budget item state

def budgetItems (budget : Budget Id) (month : YearMonth) (items : List (Item Id))
    (state : State Id) : List (Item Id) :=
  items.filter (budgetCountsItem budget month state)

def total (items : List (Item Id)) : Int :=
  (items.map (·.amount)).sum

def budgetSpend (budget : Budget Id) (month : YearMonth) (items : List (Item Id))
    (state : State Id) : Int :=
  total (budgetItems budget month items state)

def monthExpenseSpend (month : YearMonth) (items : List (Item Id)) : Int :=
  total (items.filter (isMonthExpense · (windowOf month)))

/-- Mirrors one pass of the loop in `budgetCountedEntries`. -/
def countedEntry (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entry : Entry Id) : Option (CountedEntry Id) :=
  let matching := (classify state entry).filter (budgetCountsItem budget month state)
  if matching.isEmpty then none else some ⟨entry, total matching⟩

def budgetCountedEntries (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entries : List (Entry Id)) : List (CountedEntry Id) :=
  entries.filterMap (countedEntry budget month state)

def budgetCountedTotal (counted : List (CountedEntry Id)) : Int :=
  (counted.map (·.amount)).sum

def budgetedScopes (budgets : List (Budget Id)) : List (Option Id) :=
  budgets.map (·.categoryID)

def cappedBudgets (budgets : List (Budget Id)) (state : State Id) : List (Budget Id) :=
  budgets.filter fun budget =>
    !(budgetedScopes budgets).contains (parentOf state budget.categoryID)

def derivedAllSpendingCap (budgets : List (Budget Id)) (state : State Id) : Option Int :=
  if budgets.isEmpty then none
  else some ((cappedBudgets budgets state).map (·.limit)).sum

end SpendWise.Budgets
