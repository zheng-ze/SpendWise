import SpendWise.Balances.Model
import SpendWise.MonthWindow.Model

namespace SpendWise.NetWorth

open SpendWise.MonthWindow (Instant isBefore)

inductive AccountType where
  | cash | checking | savings | card | prepaid | investment | insurance | other | loan | overdraft
  deriving DecidableEq

def AccountType.allowsTransfersAsExpense : AccountType → Bool
  | .cash | .checking | .card | .prepaid => false
  | .savings | .investment | .insurance | .other | .loan | .overdraft => true

inductive LifecycleState where
  | active | archived | referenceOnly | tombstoned
  deriving DecidableEq

def LifecycleState.isActive (state : LifecycleState) : Bool :=
  decide (state = .active)

structure Account (Id : Type) where
  id : Id
  type : AccountType
  subPocketIDs : List Id
  incomingTransfersAsExpenses : Bool
  includeInNetWorth : Bool
  lifecycle : LifecycleState

structure SubPocket (Id : Type) where
  id : Id
  incomingTransfersAsExpenses : Bool
  lifecycle : LifecycleState

/-- Mirrors `MoneySource`. -/
inductive Source (Id : Type) where
  | account (account : Account Id)
  | pocket (pocket : SubPocket Id)

variable {Id : Type}

def Source.id : Source Id → Id
  | .account owner => owner.id
  | .pocket held => held.id

def Source.incomingTransfersAsExpenses : Source Id → Bool
  | .account owner => owner.incomingTransfersAsExpenses
  | .pocket held => held.incomingTransfersAsExpenses

def Source.lifecycle : Source Id → LifecycleState
  | .account owner => owner.lifecycle
  | .pocket held => held.lifecycle

def Source.asAccount : Source Id → Option (Account Id)
  | .account owner => some owner
  | .pocket _ => none

structure Entry (Id : Type) extends Balances.Entry Id where
  date : Instant
  includeInAnalysis : Bool

/-- The parts of `LedgerView` that the functions read. `sources` holds the values of
`moneySources`, each under its own ID. -/
structure Ledger (Id : Type) where
  sources : List (Source Id)
  entries : List (Entry Id)

structure Worth where
  asset : Int
  liability : Int

structure Totals where
  income : Int
  expense : Int

variable [DecidableEq Id]

def sourceIDs (ledger : Ledger Id) : List Id :=
  ledger.sources.map Source.id

def activeSources (ledger : Ledger Id) : List Id :=
  (ledger.sources.filter fun source => source.lifecycle.isActive).map Source.id

def accounts (ledger : Ledger Id) : List (Account Id) :=
  ledger.sources.filterMap Source.asAccount

def lookup (ledger : Ledger Id) (holderID : Id) : Option (Source Id) :=
  ledger.sources.find? fun source => decide (source.id = holderID)

def owningAccount (ledger : Ledger Id) (pocketID : Id) : Option (Account Id) :=
  (accounts ledger).find? fun account => account.subPocketIDs.contains pocketID

/-- Mirrors `Accounting.accountTotal`. -/
def accountTotal (normalize : Id → Id) (account : Account Id) (entries : List (Balances.Entry Id))
    (sources activePockets : List Id) : Int :=
  account.subPocketIDs.foldl
    (fun total pocketID =>
      if !activePockets.contains pocketID then total
      else total + Balances.balance normalize pocketID entries sources)
    (Balances.balance normalize account.id entries sources)

/-- Assumed behavior of `startOfDayUtc` on a UTC instant. -/
def startOfDayUtc (date : Instant) : Instant :=
  { date with time := 0 }

def entriesBefore (entries : List (Entry Id)) : Option Instant → List (Entry Id)
  | none => entries
  | some before => entries.filter fun entry => isBefore entry.date (startOfDayUtc before)

def countedEntries (ledger : Ledger Id) (before : Option Instant) : List (Balances.Entry Id) :=
  (entriesBefore ledger.entries before).map Entry.toEntry

def counts (account : Account Id) : Bool :=
  account.lifecycle.isActive && account.includeInNetWorth

def addTotal (worth : Worth) (total : Int) : Worth :=
  if total < 0 then { worth with liability := worth.liability - total }
  else { worth with asset := worth.asset + total }

/-- Mirrors one pass of the loop in `Accounting.netWorth`. -/
def addSource (totalOf : Account Id → Int) (worth : Worth) (source : Source Id) : Worth :=
  match source.asAccount with
  | none => worth
  | some account => if !counts account then worth else addTotal worth (totalOf account)

/-- Mirrors `Accounting.netWorth`. -/
def netWorth (normalize : Id → Id) (ledger : Ledger Id) (before : Option Instant) : Worth :=
  let entries := countedEntries ledger before
  let totalOf := fun account =>
    accountTotal normalize account entries (sourceIDs ledger) (activeSources ledger)
  ledger.sources.foldl (addSource totalOf) ⟨0, 0⟩

/-- Mirrors `Accounting.expensingType`. -/
def expensingType (ledger : Ledger Id) (holderID : Option Id) : Option AccountType :=
  match holderID.bind (lookup ledger) with
  | none => none
  | some holder =>
    if !holder.incomingTransfersAsExpenses then none
    else
      let account := holder.asAccount <|> owningAccount ledger holder.id
      (account.map Account.type).filter AccountType.allowsTransfersAsExpense

/-- Mirrors `Accounting.totals`. -/
def totals (entry : Entry Id) (ledger : Ledger Id) (sources : List Id) : Totals :=
  if !Balances.applies entry.toEntry sources || !entry.includeInAnalysis then ⟨0, 0⟩
  else
    match entry.destinationID with
    | some destination =>
      ⟨if (expensingType ledger (some entry.sourceID)).isSome then entry.amount else 0,
        if (expensingType ledger (some destination)).isSome then entry.amount else 0⟩
    | none => if entry.amount < 0 then ⟨0, -entry.amount⟩ else ⟨entry.amount, 0⟩

end SpendWise.NetWorth
