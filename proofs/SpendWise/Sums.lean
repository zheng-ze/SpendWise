namespace SpendWise

variable {Id : Type}

theorem sum_map_mul (values : List Int) (factor : Int) :
    (values.map (· * factor)).sum = values.sum * factor := by
  induction values with
  | nil => simp
  | cons head tail hypothesis => simp [hypothesis, Int.add_mul]

theorem sum_map_add (items : List Id) (f g : Id → Int) :
    (items.map fun item => f item + g item).sum = (items.map f).sum + (items.map g).sum := by
  induction items with
  | nil => simp
  | cons head tail hypothesis =>
    simp only [List.map_cons, List.sum_cons, hypothesis]
    omega

theorem sum_map_zero (items : List Id) : (items.map fun _ => (0 : Int)).sum = 0 := by
  induction items <;> simp_all

theorem sum_swap {α β : Type} (rows : List α) (columns : List β) (f : α → β → Int) :
    (rows.map fun row => (columns.map (f row)).sum).sum =
      (columns.map fun column => (rows.map fun row => f row column).sum).sum := by
  induction rows with
  | nil => simp [sum_map_zero]
  | cons head tail hypothesis =>
    simp only [List.map_cons, List.sum_cons, hypothesis, sum_map_add]

theorem sum_le_sum {α : Type} (items : List α) (f g : α → Int)
    (each : ∀ item ∈ items, f item ≤ g item) : (items.map f).sum ≤ (items.map g).sum := by
  induction items with
  | nil => simp
  | cons head tail hypothesis =>
    have first := each head List.mem_cons_self
    have rest := hypothesis fun item member => each item (List.mem_cons_of_mem _ member)
    simp only [List.map_cons, List.sum_cons]
    omega

/-- When every matching item shares one key and keys are distinct, the matches add the value once. -/
theorem sum_one_match {α κ : Type} (items : List α) (key : α → κ) (matched : α → Bool)
    (value : Int) (distinct : (items.map key).Nodup)
    (same : ∀ a ∈ items, ∀ b ∈ items, matched a = true → matched b = true → key a = key b) :
    (items.map fun a => if matched a then value else 0).sum =
      if items.any matched then value else 0 := by
  induction items with
  | nil => rfl
  | cons head tail hypothesis =>
    rw [List.map_cons, List.nodup_cons] at distinct
    have rest := hypothesis distinct.2 fun a ma b mb =>
      same a (List.mem_cons_of_mem _ ma) b (List.mem_cons_of_mem _ mb)
    rw [List.map_cons, List.sum_cons, rest, List.any_cons]
    cases first : matched head with
    | false => simp
    | true =>
      have none : tail.any matched = false := by
        rw [List.any_eq_false]
        intro a member both
        refine distinct.1 ?_
        rw [same head List.mem_cons_self a (List.mem_cons_of_mem _ member) first both]
        exact List.mem_map_of_mem member
      simp [none]

theorem sum_filter {α : Type} (items : List α) (kept : α → Bool) (value : α → Int) :
    ((items.filter kept).map value).sum =
      (items.map fun a => if kept a then value a else 0).sum := by
  induction items with
  | nil => rfl
  | cons head tail hypothesis =>
    rw [List.filter_cons, List.map_cons, List.sum_cons, ← hypothesis]
    cases kept head <;> simp

end SpendWise
