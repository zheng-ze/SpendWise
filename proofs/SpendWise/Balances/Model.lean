namespace SpendWise.Balances

/-- The fields of the Dart `Entry` that `Accounting.applies` and `Accounting.balance` read. -/
structure Entry (Id : Type) where
  amount : Int
  sourceID : Id
  destinationID : Option Id

variable {Id : Type} [DecidableEq Id]

/-- Mirrors `Accounting.applies`. -/
def applies (entry : Entry Id) (sourceIDs : List Id) : Bool :=
  if !sourceIDs.contains entry.sourceID then false
  else
    match entry.destinationID with
    | none => true
    | some destination => sourceIDs.contains destination

/-- Mirrors one pass of the loop in `Accounting.balance`. -/
def step (holderID : Id) (sourceIDs : List Id) (total : Int) (entry : Entry Id) : Int :=
  if !applies entry sourceIDs then total
  else if entry.destinationID.isSome then
    let received :=
      if entry.destinationID = some holderID then total + entry.amount else total
    if entry.sourceID = holderID then received - entry.amount else received
  else if entry.sourceID = holderID then total + entry.amount
  else total

/-- Mirrors `Accounting.balance`, with `normalize` standing for `normalizedID`. -/
def balance (normalize : Id → Id) (of : Id) (entries : List (Entry Id))
    (sourceIDs : List Id) : Int :=
  entries.foldl (step (normalize of) sourceIDs) 0

end SpendWise.Balances
