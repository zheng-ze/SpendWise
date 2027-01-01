import SpendWise.Budgets.Model

namespace SpendWise.Budgets

variable {Id : Type} [DecidableEq Id]

/-! The product rules, written without the classification that the model mirrors. -/

def isCounted (month : YearMonth) (state : State Id) (entry : Entry Id) : Bool :=
  state.sourceIDs.contains entry.sourceID &&
    entry.destinationID.all state.sourceIDs.contains &&
    entry.includeInAnalysis &&
    entry.date.year == month.year && entry.date.month == month.month

def isExcluded (state : State Id) (categoryID : Option Id) : Bool :=
  (categoryOf state categoryID).any (!·.includeInAnalysis) ||
    (categoryOf state (parentOf state categoryID)).any (!·.includeInAnalysis)

def isInScope (scope : Option Id) (state : State Id) (categoryID : Option Id) : Bool :=
  match scope with
  | none => true
  | some scope =>
    (categoryOf state categoryID).any fun category =>
      categoryID == some scope || category.parentID == some scope

/-- Whether an entry is listed under a budget in a month. -/
def isCharged (budget : Budget Id) (month : YearMonth) (state : State Id) (entry : Entry Id) :
    Bool :=
  isCounted month state entry &&
    match entry.destinationID with
    | some destination => budget.categoryID.isNone && state.expenses destination
    | none =>
      decide (entry.amount < 0) && !isExcluded state entry.categoryID &&
        isInScope budget.categoryID state entry.categoryID

def cost (budget : Budget Id) (month : YearMonth) (state : State Id) (entry : Entry Id) : Int :=
  if isCharged budget month state entry then
    if entry.destinationID.isSome then entry.amount else -entry.amount
  else 0

def totalCost (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entries : List (Entry Id)) : Int :=
  (entries.map (cost budget month state)).sum

def scopedTo (categoryID : Id) : Budget Id := ⟨some categoryID, 0⟩

def unscoped : Budget Id := ⟨none, 0⟩

/-- What the entries filed exactly under `categoryID` cost its budget. -/
def directCost (categoryID : Id) (month : YearMonth) (state : State Id)
    (entries : List (Entry Id)) : Int :=
  totalCost (scopedTo categoryID) month state
    (entries.filter fun entry => entry.categoryID == some categoryID)

/-- Whether a category or its parent is the scope of one of the budgets. -/
def isBudgeted (budgets : List (Budget Id)) (state : State Id) (categoryID : Option Id) : Bool :=
  budgets.any fun budget => isInScope budget.categoryID state categoryID

end SpendWise.Budgets
