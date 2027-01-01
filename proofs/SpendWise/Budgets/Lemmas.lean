import SpendWise.Budgets.Spec
import SpendWise.MonthWindow.Theorems
import SpendWise.Sums

namespace SpendWise.Budgets

open SpendWise.MonthWindow (Instant Before contains utc monthWindow)

variable {Id : Type} [DecidableEq Id]

def RealMonth (month : YearMonth) : Prop :=
  1 ≤ month.month ∧ month.month ≤ 12

abbrev Dated (entry : Entry Id) : Prop :=
  MonthWindow.Valid entry.date

omit [DecidableEq Id] in
theorem resolveCategory_eq (entry : Entry Id) (state : State Id) :
    resolveCategory entry state =
      if isExcluded state entry.categoryID then .excluded
      else
        match entry.categoryID with
        | none => .uncategorized
        | some id => if (state.categories id).isSome then .inCategory id else .uncategorized := by
  have off (category : Option (Category Id)) :
      (category.map (·.includeInAnalysis) = some false) =
        (category.any (!·.includeInAnalysis) = true) := by
    cases category <;> simp
  unfold resolveCategory isExcluded parentOf
  cases entry.categoryID with
  | none => simp [categoryOf]
  | some id =>
    cases found : state.categories id with
    | none => simp [categoryOf, found]
    | some category =>
      have own : categoryOf state (some id) = some category := by simp [categoryOf, found]
      cases included : category.includeInAnalysis <;> simp [found, own, included, off]

omit [DecidableEq Id] in
theorem parentOf_eq (state : State Id) (id : Option Id) (category : Category Id)
    (filed : categoryOf state id = some category) : parentOf state id = category.parentID := by
  simp [parentOf, filed]

theorem inScope_iff (scope : Id) (state : State Id) (categoryID : Option Id) :
    isInScope (some scope) state categoryID = true ↔
      (categoryOf state categoryID).isSome ∧
        (categoryID = some scope ∨ parentOf state categoryID = some scope) := by
  cases filed : categoryOf state categoryID <;> simp [isInScope, parentOf, filed]

theorem budgetMatches_category (budget : Budget Id) (state : State Id) (id : Id)
    (known : (state.categories id).isSome) (amount : Int) (date : Instant) (kind : Kind) :
    budgetMatches budget ⟨some (.category id), amount, date, kind⟩ state =
      isInScope budget.categoryID state (some id) := by
  obtain ⟨category, found⟩ := Option.isSome_iff_exists.mp known
  unfold budgetMatches isInScope parentOf
  cases budget.categoryID <;> simp [categoryOf, found]

theorem budgetMatches_uncategorized (budget : Budget Id) (state : State Id)
    (categoryID : Option Id) (unknown : categoryOf state categoryID = none) (amount : Int)
    (date : Instant) (kind : Kind) :
    budgetMatches budget ⟨none, amount, date, kind⟩ state =
      isInScope budget.categoryID state categoryID := by
  unfold budgetMatches isInScope
  cases budget.categoryID <;> simp [unknown]

/-- The one item of an entry that a budget counts, when the product rules charge the entry. -/
theorem matching_amounts (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entry : Entry Id) (real : RealMonth month) (dated : Dated entry) :
    ((classify state entry).filter (budgetCountsItem budget month state)).map (·.amount) =
      if isCharged budget month state entry then [cost budget month state entry] else [] := by
  have window : contains (windowOf month) entry.date =
      (entry.date.year == month.year && entry.date.month == month.month) :=
    MonthWindow.contains_month month.year month.month entry.date real.1 real.2 dated
  have applied : applies entry state.sourceIDs =
      (state.sourceIDs.contains entry.sourceID &&
        entry.destinationID.all state.sourceIDs.contains) := by
    unfold applies Balances.applies
    cases state.sourceIDs.contains entry.sourceID <;> cases entry.destinationID <;> simp
  have counts (bucket : Option (Bucket Id)) (amount : Int) (kind : Kind) :
      budgetCountsItem budget month state ⟨bucket, amount, entry.date, kind⟩ =
        ((entry.date.year == month.year && entry.date.month == month.month) &&
          kind == .expense && budgetMatches budget ⟨bucket, amount, entry.date, kind⟩ state) := by
    simp only [budgetCountsItem, isMonthExpense, window]
  unfold cost isCharged isCounted classify
  rw [applied]
  cases state.sourceIDs.contains entry.sourceID <;>
    cases entry.destinationID.all state.sourceIDs.contains <;>
    cases entry.includeInAnalysis <;>
    simp only [Bool.and_true, Bool.and_false, Bool.true_and, Bool.false_and, Bool.not_true,
      Bool.not_false, Bool.or_true, Bool.or_false, Bool.or_self, ite_true,
      Bool.false_eq_true, ite_false, List.filter_nil, List.map_nil]
  cases inMonth : (entry.date.year == month.year && entry.date.month == month.month) with
  | false =>
    simp only [Bool.false_and, Bool.false_eq_true, ite_false, List.map_eq_nil_iff,
      List.filter_eq_nil_iff]
    intro item member
    have dates : item.date = entry.date := by
      revert member
      unfold transferItems categorizedItems
      cases entry.destinationID <;> dsimp only <;> (repeat' split) <;> intro member <;>
        simp at member <;> (try rcases member with member | member) <;> simp_all
    simp [budgetCountsItem, isMonthExpense, dates, window, inMonth]
  | true =>
    cases destination : entry.destinationID with
    | some holder =>
      cases scope : budget.categoryID <;> cases toExpense : state.expenses holder <;>
        cases fromExpense : state.expenses entry.sourceID <;>
        simp [transferItems, toExpense, fromExpense, counts, inMonth, budgetMatches, scope]
    | none =>
      by_cases negative : entry.amount < 0
      · have size : (entry.amount.natAbs : Int) = -entry.amount := by omega
        simp only [categorizedItems, resolveCategory_eq, negative, decide_true,
          Bool.true_and, size]
        cases excluded : isExcluded state entry.categoryID with
        | true => simp
        | false =>
          cases categoryID : entry.categoryID with
          | none =>
            have matched := budgetMatches_uncategorized budget state none rfl
            cases inScope : isInScope budget.categoryID state none <;>
              simp [counts, inMonth, matched, inScope]
          | some id =>
            cases found : state.categories id with
            | none =>
              have unknown : categoryOf state (some id) = none := by simp [categoryOf, found]
              have matched := budgetMatches_uncategorized budget state (some id) unknown
              cases inScope : isInScope budget.categoryID state (some id) <;>
                simp [found, counts, inMonth, matched, inScope]
            | some category =>
              have known : (state.categories id).isSome := by simp [found]
              have matched := budgetMatches_category budget state id known
              cases inScope : isInScope budget.categoryID state (some id) <;>
                simp [found, counts, inMonth, matched, inScope]
      · simp only [categorizedItems, negative, decide_false, Bool.false_and,
          Bool.and_false, Bool.false_eq_true, ite_false]
        cases resolveCategory entry state <;> simp [counts, inMonth]

theorem total_classify (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entry : Entry Id) (real : RealMonth month) (dated : Dated entry) :
    total ((classify state entry).filter (budgetCountsItem budget month state)) =
      cost budget month state entry := by
  unfold total
  rw [matching_amounts budget month state entry real dated]
  unfold cost
  split <;> simp

theorem countedEntry_eq (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entry : Entry Id) (real : RealMonth month) (dated : Dated entry) :
    countedEntry budget month state entry =
      if isCharged budget month state entry then some ⟨entry, cost budget month state entry⟩
      else none := by
  have amounts := matching_amounts budget month state entry real dated
  have sum := total_classify budget month state entry real dated
  have empty : ((classify state entry).filter (budgetCountsItem budget month state)).isEmpty =
      !isCharged budget month state entry := by
    rw [← List.isEmpty_map (f := (·.amount)), amounts]
    split <;> simp [*]
  unfold countedEntry
  dsimp only
  rw [empty, sum]
  cases isCharged budget month state entry <;> rfl

/-- What makes an entry without a destination an expense of the month. -/
def isSpending (month : YearMonth) (state : State Id) (entry : Entry Id) : Bool :=
  isCounted month state entry && decide (entry.amount < 0) && !isExcluded state entry.categoryID

theorem cost_of_transfer (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entry : Entry Id) (transfer : entry.destinationID.isSome)
    (allScoped : budget.categoryID ≠ none) : cost budget month state entry = 0 := by
  obtain ⟨destination, found⟩ := Option.isSome_iff_exists.mp transfer
  have not : budget.categoryID.isNone = false := by
    cases scope : budget.categoryID <;> simp_all
  simp [cost, isCharged, found, not]

theorem cost_of_spending (budget : Budget Id) (month : YearMonth) (state : State Id)
    (entry : Entry Id) (single : entry.destinationID = none) :
    cost budget month state entry =
      if isInScope budget.categoryID state entry.categoryID then
        if isSpending month state entry then -entry.amount else 0
      else 0 := by
  unfold cost isCharged isSpending
  simp only [single]
  cases isInScope budget.categoryID state entry.categoryID <;> simp [and_assoc]

theorem entry_splits (parent : Id) (children : List Id) (month : YearMonth) (state : State Id)
    (entry : Entry Id) (top : (state.categories parent).any (·.parentID.isNone) = true)
    (nodup : children.Nodup)
    (exact : ∀ child, child ∈ children ↔ parentOf state (some child) = some parent)
    (leaves : ∀ child ∈ children, ∀ other, parentOf state (some other) ≠ some child) :
    cost (scopedTo parent) month state entry =
      (if entry.categoryID == some parent then cost (scopedTo parent) month state entry else 0) +
        (children.map fun child => cost (scopedTo child) month state entry).sum := by
  cases destination : entry.destinationID with
  | some holder =>
    have transfer : entry.destinationID.isSome := by simp [destination]
    have zero (id : Id) : cost (scopedTo id) month state entry = 0 :=
      cost_of_transfer _ _ _ _ transfer (by simp [scopedTo])
    simp [zero, sum_map_zero]
  | none =>
    have rootless : parentOf state (some parent) = none := by
      cases found : state.categories parent <;> simp_all [parentOf, categoryOf]
    have outside : parent ∉ children := fun member => by
      rw [exact, rootless] at member
      cases member
    have known : (categoryOf state (some parent)).isSome := by
      cases found : state.categories parent <;> simp_all [categoryOf]
    simp only [cost_of_spending _ _ _ _ destination, scopedTo]
    generalize (if isSpending month state entry then -entry.amount else 0) = value
    cases filed : categoryOf state entry.categoryID with
    | none =>
      have unfiled : entry.categoryID ≠ some parent := fun h => by
        rw [h] at filed
        simp [filed] at known
      simp [isInScope, filed, unfiled, sum_map_zero]
    | some category =>
      obtain ⟨id, categoryID⟩ : ∃ id, entry.categoryID = some id := by
        cases h : entry.categoryID <;> simp_all [categoryOf]
      have above : parentOf state (some id) = category.parentID := by
        simp [parentOf, ← categoryID, filed]
      have within (scope : Id) : isInScope (some scope) state entry.categoryID =
          (id == scope || parentOf state (some id) == some scope) := by
        unfold isInScope
        rw [above]
        simp only [filed]
        simp [categoryID]
      simp only [within]
      simp only [categoryID]
      by_cases own : id = parent
      · subst own
        have none : ∀ child ∈ children,
            (if (id == child || parentOf state (some id) == some child) = true then value else 0) =
              0 := by
          intro child member
          have differs : id ≠ child := fun h => outside (h ▸ member)
          simp [differs, rootless]
        rw [List.map_congr_left none, sum_map_zero]
        simp
      · have unfiled : ¬(some id = some parent) := by simpa using own
        have each : ∀ child ∈ children,
            (if (id == child || parentOf state (some id) == some child) = true then value else 0) =
              if id == child then value else 0 := by
          intro child member
          have differs : parentOf state (some id) ≠ some child := leaves child member id
          simp [differs]
        rw [List.map_congr_left each, sum_one_match children (fun c => c) (id == ·) value
          (by simpa using nodup) (by simp_all)]
        have listed : children.any (id == ·) = (parentOf state (some id) == some parent) := by
          rw [Bool.eq_iff_iff]
          simp [exact]
        simp [listed, own]

theorem splits (parent : Id) (children : List Id) (month : YearMonth) (state : State Id)
    (entries : List (Entry Id)) (top : (state.categories parent).any (·.parentID.isNone) = true)
    (nodup : children.Nodup)
    (exact : ∀ child, child ∈ children ↔ parentOf state (some child) = some parent)
    (leaves : ∀ child ∈ children, ∀ other, parentOf state (some other) ≠ some child) :
    totalCost (scopedTo parent) month state entries =
      directCost parent month state entries +
        (children.map fun child => totalCost (scopedTo child) month state entries).sum := by
  unfold directCost totalCost
  rw [sum_filter, sum_swap children entries, ← sum_map_add]
  congr 1
  exact List.map_congr_left fun entry _ =>
    entry_splits parent children month state entry top nodup ‹_› leaves

theorem capped_subset (budgets : List (Budget Id)) (state : State Id) (budget : Budget Id)
    (member : budget ∈ cappedBudgets budgets state) : budget ∈ budgets :=
  (List.mem_filter.mp member).1

theorem capped_distinct (budgets : List (Budget Id)) (state : State Id)
    (distinct : (budgetedScopes budgets).Nodup) :
    ((cappedBudgets budgets state).map (·.categoryID)).Nodup :=
  (List.filter_sublist.map _).nodup distinct

/-- Two capped budgets cannot both cover one category: the one on the child is not capped. -/
theorem capped_one_scope (budgets : List (Budget Id)) (state : State Id)
    (allScoped : ∀ budget ∈ budgets, budget.categoryID ≠ none) (categoryID : Option Id)
    (a b : Budget Id) (first : a ∈ cappedBudgets budgets state)
    (second : b ∈ cappedBudgets budgets state)
    (covers : isInScope a.categoryID state categoryID = true)
    (also : isInScope b.categoryID state categoryID = true) : a.categoryID = b.categoryID := by
  simp only [cappedBudgets, budgetedScopes, List.mem_filter, Bool.not_eq_true',
    List.contains_eq_mem, decide_eq_false_iff_not, List.mem_map, not_exists, not_and]
    at first second
  obtain ⟨x, scopeA⟩ := Option.ne_none_iff_exists'.mp (allScoped a first.1)
  obtain ⟨y, scopeB⟩ := Option.ne_none_iff_exists'.mp (allScoped b second.1)
  rw [scopeA, inScope_iff] at covers
  rw [scopeB, inScope_iff] at also
  have := first.2 b second.1
  have := second.2 a first.1
  rcases covers.2 with own | up <;> rcases also.2 with own' | up' <;> simp_all

theorem capped_entry_sum (budgets : List (Budget Id)) (month : YearMonth) (state : State Id)
    (entry : Entry Id) (allScoped : ∀ budget ∈ budgets, budget.categoryID ≠ none)
    (distinct : (budgetedScopes budgets).Nodup) (single : entry.destinationID = none) :
    ((cappedBudgets budgets state).map fun budget => cost budget month state entry).sum =
      if (cappedBudgets budgets state).any
          (fun budget => isInScope budget.categoryID state entry.categoryID) then
        cost unscoped month state entry
      else 0 := by
  have whole : cost unscoped month state entry =
      if isSpending month state entry then -entry.amount else 0 := by
    rw [cost_of_spending _ _ _ _ single]
    simp [unscoped, isInScope]
  rw [List.map_congr_left fun budget _ => cost_of_spending budget month state entry single, whole]
  exact sum_one_match _ (·.categoryID) _ _ (capped_distinct budgets state distinct)
    fun a first b second covers also =>
      capped_one_scope budgets state allScoped entry.categoryID a b first second covers also

theorem capped_covering (budgets : List (Budget Id)) (state : State Id)
    (allScoped : ∀ budget ∈ budgets, budget.categoryID ≠ none)
    (shallow : ∀ id parent, parentOf state (some id) = some parent →
      parentOf state (some parent) = none)
    (categoryID : Option Id) (budget : Budget Id) (member : budget ∈ budgets)
    (covers : isInScope budget.categoryID state categoryID = true) :
    ∃ capped ∈ cappedBudgets budgets state,
      isInScope capped.categoryID state categoryID = true := by
  cases capped : !(budgetedScopes budgets).contains (parentOf state budget.categoryID) with
  | true => exact ⟨budget, List.mem_filter.mpr ⟨member, capped⟩, covers⟩
  | false =>
    obtain ⟨above, aboveMember, aboveScope⟩ :
        ∃ a ∈ budgets, a.categoryID = parentOf state budget.categoryID := by
      simpa [budgetedScopes] using capped
    obtain ⟨x, scope⟩ := Option.ne_none_iff_exists'.mp (allScoped budget member)
    obtain ⟨q, up⟩ := Option.ne_none_iff_exists'.mp (allScoped above aboveMember)
    have parentOfX : parentOf state (some x) = some q := by rw [← scope, ← aboveScope, up]
    have root := shallow x q parentOfX
    rw [scope, inScope_iff] at covers
    refine ⟨above, List.mem_filter.mpr ⟨aboveMember, ?_⟩, ?_⟩
    · simpa [up, root, budgetedScopes] using allScoped
    · rw [up, inScope_iff]
      refine ⟨covers.1, .inr ?_⟩
      rcases covers.2 with own | parent
      · rw [own, parentOfX]
      · cases categoryID with
        | none => simp [parentOf, categoryOf] at parent
        | some c => simp [shallow c x parent] at parentOfX

/-- With two category levels, every covering budget has a capped budget that covers too. -/
theorem capped_covers (budgets : List (Budget Id)) (state : State Id)
    (allScoped : ∀ budget ∈ budgets, budget.categoryID ≠ none)
    (shallow : ∀ id parent, parentOf state (some id) = some parent →
      parentOf state (some parent) = none)
    (categoryID : Option Id) :
    (cappedBudgets budgets state).any
        (fun budget => isInScope budget.categoryID state categoryID) =
      isBudgeted budgets state categoryID := by
  rw [Bool.eq_iff_iff]
  unfold isBudgeted
  simp only [List.any_eq_true]
  constructor
  · rintro ⟨budget, member, covers⟩
    exact ⟨budget, capped_subset budgets state budget member, covers⟩
  · rintro ⟨budget, member, covers⟩
    exact capped_covering budgets state allScoped shallow categoryID budget member covers

theorem capped_transfer_sum (budgets : List (Budget Id)) (month : YearMonth) (state : State Id)
    (entry : Entry Id) (allScoped : ∀ budget ∈ budgets, budget.categoryID ≠ none)
    (transfer : entry.destinationID.isSome) :
    ((cappedBudgets budgets state).map fun budget => cost budget month state entry).sum = 0 := by
  have zero : ∀ budget ∈ cappedBudgets budgets state, cost budget month state entry = 0 :=
    fun budget member => cost_of_transfer _ _ _ _ transfer
      (allScoped budget (capped_subset budgets state budget member))
  rw [List.map_congr_left zero, sum_map_zero]

end SpendWise.Budgets
