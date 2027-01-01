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

end SpendWise
