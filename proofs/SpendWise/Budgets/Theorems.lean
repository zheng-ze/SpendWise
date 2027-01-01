import SpendWise.Budgets.Lemmas

namespace SpendWise.Budgets

open SpendWise.MonthWindow (Instant)

variable {Id : Type} [DecidableEq Id]

/-- Budget spend is what the product rules charge the entries. -/
theorem spend_eq_cost (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entries : List (Entry Id)) (real : RealMonth month) (dated : ∀ e ∈ entries, Dated e) :
    budgetSpend budget month (analysisItems state entries) state =
      totalCost budget month state entries := by
  unfold budgetSpend budgetItems analysisItems totalCost
  induction entries with
  | nil => simp [total]
  | cons head tail hypothesis =>
    have split (a b : List (Item Id)) : total (a ++ b) = total a + total b := by
      simp [total]
    rw [List.flatMap_cons, List.filter_append, split,
      total_classify _ _ _ _ real (dated head List.mem_cons_self),
      hypothesis fun e member => dated e (List.mem_cons_of_mem _ member)]
    simp

/-- The listed entries are exactly the charged ones, once each, in order, each with its cost. -/
theorem counted_rows (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entries : List (Entry Id)) (real : RealMonth month) (dated : ∀ e ∈ entries, Dated e) :
    budgetCountedEntries budget month state entries =
      (entries.filter (isCharged budget month state)).map fun entry =>
        ⟨entry, cost budget month state entry⟩ := by
  unfold budgetCountedEntries
  induction entries with
  | nil => rfl
  | cons head tail hypothesis =>
    rw [List.filterMap_cons,
      countedEntry_eq _ _ _ _ real (dated head List.mem_cons_self),
      hypothesis fun e member => dated e (List.mem_cons_of_mem _ member), List.filter_cons]
    cases isCharged budget month state head <;> simp

/-- The total under the listed entries is the budget spend. -/
theorem counted_total_eq_spend (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entries : List (Entry Id)) (real : RealMonth month) (dated : ∀ e ∈ entries, Dated e) :
    budgetCountedTotal (budgetCountedEntries budget month state entries) =
      budgetSpend budget month (analysisItems state entries) state := by
  rw [spend_eq_cost _ _ _ _ real dated, counted_rows _ _ _ _ real dated]
  unfold budgetCountedTotal totalCost
  rw [List.map_map, sum_filter]
  congr 1
  refine List.map_congr_left fun entry _ => ?_
  cases charged : isCharged budget month state entry <;> simp [cost, charged]

/-- A budget on a top category counts what is filed under it and under each subcategory, once. -/
theorem category_spend_splits (parent : Id) (children : List Id) (month : YearMonth)
    (state : State Id) (entries : List (Entry Id)) (real : RealMonth month)
    (dated : ∀ e ∈ entries, Dated e)
    (top : (state.categories parent).any (·.parentID.isNone) = true) (nodup : children.Nodup)
    (exact : ∀ child, child ∈ children ↔ parentOf state (some child) = some parent)
    (leaves : ∀ child ∈ children, ∀ other, parentOf state (some other) ≠ some child) :
    budgetSpend (scopedTo parent) month (analysisItems state entries) state =
      directCost parent month state entries +
        (children.map fun child =>
          budgetSpend (scopedTo child) month (analysisItems state entries) state).sum := by
  simp only [spend_eq_cost _ _ _ _ real dated]
  exact splits parent children month state entries top nodup exact leaves

/-- The derived cap adds the limits of exactly the budgets with no budget on their parent. -/
theorem cap_adds_unparented (budgets : List (Budget Id)) (state : State Id)
    (allScoped : ∀ budget ∈ budgets, budget.categoryID ≠ none) (nonempty : budgets ≠ []) :
    derivedAllSpendingCap budgets state =
      .some ((budgets.filter fun budget =>
        decide (∀ other ∈ budgets, ∀ parent, parentOf state budget.categoryID = .some parent →
          other.categoryID ≠ .some parent)).map (·.limit)).sum := by
  have unlisted : Option.none ∉ budgetedScopes budgets := fun h => by
    obtain ⟨budget, member, scope⟩ := List.mem_map.mp h
    exact allScoped budget member scope
  have same : cappedBudgets budgets state = budgets.filter fun budget =>
      decide (∀ other ∈ budgets, ∀ parent, parentOf state budget.categoryID = .some parent →
        other.categoryID ≠ .some parent) := by
    refine List.filter_congr fun budget _ => ?_
    rw [Bool.eq_iff_iff]
    cases above : parentOf state budget.categoryID <;> simp [budgetedScopes] at unlisted ⊢
    exact unlisted
  have present : budgets.isEmpty = false := by simpa using nonempty
  simp [derivedAllSpendingCap, present, same]

/-- The budgets in the derived cap together count each budgeted expense exactly once. -/
theorem capped_spend_counts_once (budgets : List (Budget Id)) (month : YearMonth)
    (state : State Id) (entries : List (Entry Id)) (real : RealMonth month)
    (dated : ∀ e ∈ entries, Dated e) (allScoped : ∀ budget ∈ budgets, budget.categoryID ≠ none)
    (distinct : (budgetedScopes budgets).Nodup)
    (shallow : ∀ id parent, parentOf state (some id) = some parent →
      parentOf state (some parent) = none) :
    ((cappedBudgets budgets state).map fun budget =>
        budgetSpend budget month (analysisItems state entries) state).sum =
      totalCost unscoped month state
        (entries.filter fun entry =>
          entry.destinationID.isNone && isBudgeted budgets state entry.categoryID) := by
  simp only [spend_eq_cost _ _ _ _ real dated]
  unfold totalCost
  rw [sum_swap, sum_filter]
  congr 1
  refine List.map_congr_left fun entry _ => ?_
  cases destination : entry.destinationID with
  | none =>
    rw [capped_entry_sum _ _ _ _ allScoped distinct destination,
      capped_covers budgets state allScoped shallow]
    simp
  | some holder =>
    rw [capped_transfer_sum _ _ _ _ allScoped (by simp [destination])]
    simp

/-- An all-spending budget's spend is the month's spend. -/
theorem unscoped_eq_month (budget : Budget Id) (month : YearMonth) (state : State Id)
    (items : List (Item Id)) (all : budget.categoryID = none) :
    budgetSpend budget month items state = monthExpenseSpend month items := by
  unfold budgetSpend budgetItems monthExpenseSpend
  congr 2
  funext item
  simp [budgetCountsItem, budgetMatches, all]

/-- The budgets in the derived cap never count more than the month's spend. -/
theorem capped_spend_le_month (budgets : List (Budget Id)) (month : YearMonth)
    (state : State Id) (entries : List (Entry Id)) (real : RealMonth month)
    (dated : ∀ e ∈ entries, Dated e) (allScoped : ∀ budget ∈ budgets, budget.categoryID ≠ none)
    (distinct : (budgetedScopes budgets).Nodup)
    (transfers : ∀ e ∈ entries, e.destinationID.isSome → 0 ≤ e.amount) :
    ((cappedBudgets budgets state).map fun budget =>
        budgetSpend budget month (analysisItems state entries) state).sum ≤
      monthExpenseSpend month (analysisItems state entries) := by
  rw [← unscoped_eq_month unscoped month state _ rfl]
  simp only [spend_eq_cost _ _ _ _ real dated]
  unfold totalCost
  rw [sum_swap]
  refine sum_le_sum _ _ _ fun entry member => ?_
  have nonneg : 0 ≤ cost unscoped month state entry := by
    unfold cost
    split
    · rename_i charged
      cases destination : entry.destinationID with
      | some holder => simpa using transfers entry member (by simp [destination])
      | none =>
        simp only [isCharged, destination, Bool.and_eq_true, decide_eq_true_eq] at charged
        simp only [Option.isSome_none, Bool.false_eq_true, ite_false]
        omega
    · omega
  cases destination : entry.destinationID with
  | none =>
    rw [capped_entry_sum _ _ _ _ allScoped distinct destination]
    split <;> omega
  | some holder =>
    rw [capped_transfer_sum _ _ _ _ allScoped (by simp [destination])]
    exact nonneg

/-- Writing every amount at a finer scale scales spend by the same factor. -/
theorem spend_scale (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entries : List (Entry Id)) (real : RealMonth month) (dated : ∀ e ∈ entries, Dated e)
    (factor : Int) (positive : 0 < factor) :
    budgetSpend budget month
        (analysisItems state
          (entries.map fun e => { e with amount := e.amount * factor })) state =
      budgetSpend budget month (analysisItems state entries) state * factor := by
  have scaledDated : ∀ e ∈ entries.map fun e => { e with amount := e.amount * factor }, Dated e := by
    intro e member
    obtain ⟨original, found, rfl⟩ := List.mem_map.mp member
    exact dated original found
  rw [spend_eq_cost _ _ _ _ real scaledDated, spend_eq_cost _ _ _ _ real dated]
  unfold totalCost
  rw [← sum_map_mul, List.map_map, List.map_map]
  congr 1
  refine List.map_congr_left fun entry _ => ?_
  have sign : (entry.amount * factor < 0) = (entry.amount < 0) := by
    refine propext ⟨fun scaled => ?_, fun negative => Int.mul_neg_of_neg_of_pos negative positive⟩
    refine Decidable.byContradiction fun nonneg => ?_
    have := Int.mul_nonneg (a := entry.amount) (b := factor) (by omega) (by omega)
    omega
  have same : isCharged budget month state { entry with amount := entry.amount * factor } =
      isCharged budget month state entry := by
    simp only [isCharged, isCounted, sign]
  simp only [Function.comp_apply, cost, same]
  cases isCharged budget month state entry <;> cases entry.destinationID <;> simp [Int.neg_mul]

/-! Each theorem with preconditions, applied to one ledger that satisfies them. -/

namespace Example

def state : State Nat where
  sourceIDs := [1, 2]
  categories id :=
    if id = 10 then some ⟨none, true⟩
    else if id = 11 then some ⟨some 10, true⟩
    else none
  expenses id := id == 2

def day : MonthWindow.Instant := ⟨2026, 3, 31, 0⟩

def entries : List (Entry Nat) :=
  [⟨-5, day, 1, none, some 10, true⟩, ⟨-7, day, 1, none, some 11, true⟩,
    ⟨100, day, 1, some 2, none, true⟩]

def month : YearMonth := ⟨2026, 3⟩

def budgets : List (Budget Nat) := [⟨some 10, 100⟩, ⟨some 11, 40⟩]

theorem real : RealMonth month := by unfold RealMonth month; decide

theorem dated : ∀ e ∈ entries, Dated e := by
  intro e member
  simp only [entries, List.mem_cons, List.not_mem_nil, or_false] at member
  rcases member with rfl | rfl | rfl <;> (unfold Dated MonthWindow.Valid day; decide)

theorem allScoped : ∀ budget ∈ budgets, budget.categoryID ≠ none := by
  simp [budgets]

theorem distinct : (budgetedScopes budgets).Nodup := by decide

theorem parents (id parent : Nat) (found : parentOf state (some id) = some parent) :
    id = 11 ∧ parent = 10 := by
  simp only [parentOf, categoryOf, state, Option.bind_some] at found
  split at found
  · simp at found
  · split at found <;> simp_all

theorem shallow (id parent : Nat) (found : parentOf state (some id) = some parent) :
    parentOf state (some parent) = none := by
  rw [(parents id parent found).2]
  decide

theorem transfers : ∀ e ∈ entries, e.destinationID.isSome → 0 ≤ e.amount := by decide

example : budgetSpend (scopedTo 10) month (analysisItems state entries) state = 12 := by decide

example : budgetSpend (scopedTo 10) month (analysisItems state entries) state =
    totalCost (scopedTo 10) month state entries :=
  spend_eq_cost _ _ _ _ real dated

example : budgetCountedEntries unscoped month state entries =
    (entries.filter (isCharged unscoped month state)).map fun entry =>
      ⟨entry, cost unscoped month state entry⟩ :=
  counted_rows _ _ _ _ real dated

example : budgetCountedTotal (budgetCountedEntries unscoped month state entries) =
    budgetSpend unscoped month (analysisItems state entries) state :=
  counted_total_eq_spend _ _ _ _ real dated

example : budgetSpend (scopedTo 10) month (analysisItems state entries) state =
    directCost 10 month state entries +
      ([11].map fun child =>
        budgetSpend (scopedTo child) month (analysisItems state entries) state).sum := by
  refine category_spend_splits 10 [11] month state entries real dated (by decide) (by decide)
    (fun child => ⟨fun member => ?_, fun found => ?_⟩) fun child member other found => ?_
  · simp only [List.mem_singleton] at member
    subst member
    decide
  · simp [(parents child 10 found).1]
  · simp only [List.mem_singleton] at member
    subst member
    exact absurd (parents other 11 found).2 (by decide)

example : derivedAllSpendingCap budgets state = some 100 := by decide

example : derivedAllSpendingCap budgets state =
    some ((budgets.filter fun budget =>
      decide (∀ other ∈ budgets, ∀ parent, parentOf state budget.categoryID = some parent →
        other.categoryID ≠ some parent)).map (·.limit)).sum :=
  cap_adds_unparented budgets state allScoped (by simp [budgets])

example : ((cappedBudgets budgets state).map fun budget =>
      budgetSpend budget month (analysisItems state entries) state).sum =
    totalCost unscoped month state
      (entries.filter fun entry =>
        entry.destinationID.isNone && isBudgeted budgets state entry.categoryID) :=
  capped_spend_counts_once budgets month state entries real dated allScoped distinct shallow

example : ((cappedBudgets budgets state).map fun budget =>
      budgetSpend budget month (analysisItems state entries) state).sum ≤
    monthExpenseSpend month (analysisItems state entries) :=
  capped_spend_le_month budgets month state entries real dated allScoped distinct transfers

example : budgetSpend unscoped month (analysisItems state entries) state =
    monthExpenseSpend month (analysisItems state entries) :=
  unscoped_eq_month _ _ _ _ rfl

example : budgetSpend unscoped month
      (analysisItems state (entries.map fun e => { e with amount := e.amount * 10 })) state =
    budgetSpend unscoped month (analysisItems state entries) state * 10 :=
  spend_scale _ _ _ _ real dated 10 (by decide)

end Example

end SpendWise.Budgets
