import SpendWise.Shares.Model

namespace SpendWise.Shares

theorem floorQuotient_eq {numerator denominator : Int}
    (nonneg : 0 ≤ numerator) (positive : 0 < denominator) :
    floorQuotient numerator denominator = numerator / denominator := by
  have scalePositive : (0 : Int) < 10 ^ quotientScale := by decide
  have scaledNonneg : 0 ≤ numerator * 10 ^ quotientScale :=
    Int.mul_nonneg nonneg (Int.le_of_lt scalePositive)
  unfold floorQuotient
  rw [Int.tdiv_eq_ediv_of_nonneg scaledNonneg,
    Int.ediv_ediv_of_nonneg (Int.le_of_lt positive),
    Int.mul_ediv_mul_of_pos_left _ _ scalePositive]

def bases (amounts : List Int) (total : Int) : List Int :=
  amounts.map fun amount => amount * shareTenths / total

def remainders (amounts : List Int) (total : Int) : List Int :=
  amounts.map fun amount => amount * shareTenths % total

def leftover (amounts : List Int) : Nat :=
  (shareTenths - (bases amounts amounts.sum).sum).toNat

def order (amounts : List Int) (tieOrder : Nat → Nat → Int) : List Nat :=
  insertionSort (precedes (remainders amounts amounts.sum) tieOrder)
    (List.range amounts.length)

theorem roundedShares_eq (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (nonneg : ∀ amount ∈ amounts, 0 ≤ amount) (positive : 0 < amounts.sum) :
    roundedShares amounts tieOrder =
      ((order amounts tieOrder).take (leftover amounts)).foldl addOne
        (bases amounts amounts.sum) := by
  have basesEq : (amounts.map (· * shareTenths)).map (floorQuotient · amounts.sum) =
      bases amounts amounts.sum := by
    rw [List.map_map]
    refine List.map_congr_left fun amount member => ?_
    exact floorQuotient_eq (Int.mul_nonneg (nonneg amount member) (by decide)) positive
  have remaindersEq : List.zipWith (fun scaled base => scaled - amounts.sum * base)
      (amounts.map (· * shareTenths)) (bases amounts amounts.sum) =
        remainders amounts amounts.sum := by
    unfold bases remainders
    rw [List.zipWith_map, List.zipWith_self]
    refine List.map_congr_left fun amount _ => ?_
    exact (Int.emod_def _ _).symm
  unfold roundedShares
  simp only [basesEq, remaindersEq]
  rfl

theorem sum_remainders_add (amounts : List Int) (total : Int) :
    (remainders amounts total).sum + total * (bases amounts total).sum =
      amounts.sum * shareTenths := by
  induction amounts with
  | nil => simp [remainders, bases]
  | cons head tail hypothesis =>
    have split := Int.emod_add_mul_ediv (head * shareTenths) total
    simp only [remainders, bases, List.map_cons, List.sum_cons] at hypothesis ⊢
    rw [Int.mul_add, Int.add_mul]
    omega

theorem sum_le_count_mul (values : List Int) (bound : Int)
    (range : ∀ value ∈ values, 0 ≤ value ∧ value < bound) :
    values.sum ≤ (values.countP fun value => decide (0 < value) : Int) * bound := by
  induction values with
  | nil => simp
  | cons head tail hypothesis =>
    have headRange := range head List.mem_cons_self
    have tailBound := hypothesis fun value member => range value (List.mem_cons_of_mem _ member)
    by_cases positive : 0 < head
    · simp only [List.sum_cons, List.countP_cons, positive, decide_true, ite_true,
        Int.natCast_add, Int.natCast_one, Int.add_mul, Int.one_mul]
      omega
    · have zero : head = 0 := by omega
      simpa [zero] using tailBound

theorem insertBy_perm (before : Nat → Nat → Bool) (x : Nat) (list : List Nat) :
    (insertBy before x list).Perm (x :: list) := by
  induction list with
  | nil => exact .refl _
  | cons head tail hypothesis =>
    unfold insertBy
    split
    · exact .refl _
    · exact (hypothesis.cons head).trans (.swap x head tail)

theorem insertionSort_perm (before : Nat → Nat → Bool) (list : List Nat) :
    (insertionSort before list).Perm list := by
  induction list with
  | nil => exact .refl _
  | cons head tail hypothesis =>
    exact (insertBy_perm before head _).trans (hypothesis.cons head)

theorem insertBy_pairwise (before : Nat → Nat → Bool) (key : Nat → Int)
    (ofTrue : ∀ a b, before a b = true → key b ≤ key a)
    (ofFalse : ∀ a b, before a b = false → key a ≤ key b)
    (x : Nat) (list : List Nat) (sorted : list.Pairwise fun a b => key b ≤ key a) :
    (insertBy before x list).Pairwise fun a b => key b ≤ key a := by
  induction list with
  | nil => simp [insertBy]
  | cons head tail hypothesis =>
    have members := fun other => (insertBy_perm before x tail).mem_iff (a := other)
    have parts := List.pairwise_cons.mp sorted
    unfold insertBy
    split <;> grind [List.pairwise_cons]

theorem insertionSort_pairwise (before : Nat → Nat → Bool) (key : Nat → Int)
    (ofTrue : ∀ a b, before a b = true → key b ≤ key a)
    (ofFalse : ∀ a b, before a b = false → key a ≤ key b) (list : List Nat) :
    (insertionSort before list).Pairwise fun a b => key b ≤ key a := by
  induction list with
  | nil => exact .nil
  | cons head tail hypothesis =>
    exact insertBy_pairwise before key ofTrue ofFalse head _ hypothesis

theorem order_perm (amounts : List Int) (tieOrder : Nat → Nat → Int) :
    (order amounts tieOrder).Perm (List.range amounts.length) :=
  insertionSort_perm _ _

theorem order_sorted (amounts : List Int) (tieOrder : Nat → Nat → Int) :
    (order amounts tieOrder).Pairwise fun a b =>
      (remainders amounts amounts.sum).getD b 0 ≤ (remainders amounts amounts.sum).getD a 0 :=
  insertionSort_pairwise _ (fun index => (remainders amounts amounts.sum).getD index 0)
    (by grind [precedes]) (by grind [precedes]) _

theorem map_getD_range (values : List Int) :
    (List.range values.length).map (fun index => values.getD index 0) = values := by
  apply List.ext_getElem
  · simp
  · intro index _ inside
    simp [inside]

theorem mem_take_of_sorted (key : Nat → Int) (list : List Nat) (count : Nat)
    (sorted : list.Pairwise fun a b => key b ≤ key a)
    (enough : count ≤ list.countP fun index => decide (0 < key index)) :
    ∀ index ∈ list.take count, 0 < key index := by
  induction list generalizing count with
  | nil => simp
  | cons head tail hypothesis =>
    cases count with
    | zero => simp
    | succ count =>
      have parts := List.pairwise_cons.mp sorted
      obtain ⟨witness, member, positive⟩ :=
        List.countP_pos_iff.mp (Nat.lt_of_lt_of_le count.succ_pos enough)
      have headPositive : 0 < key head := by grind
      grind

theorem remainders_range (amounts : List Int) (total : Int) (positive : 0 < total) :
    ∀ value ∈ remainders amounts total, 0 ≤ value ∧ value < total := by
  intro value member
  obtain ⟨amount, _, rfl⟩ := List.mem_map.mp member
  exact ⟨Int.emod_nonneg _ (Int.ne_of_gt positive), Int.emod_lt_of_pos _ positive⟩

theorem sum_map_toNat (values : List Int) (nonneg : ∀ value ∈ values, 0 ≤ value) :
    ((values.map Int.toNat).sum : Int) = values.sum := by
  induction values with
  | nil => rfl
  | cons head tail hypothesis =>
    have first := nonneg head List.mem_cons_self
    have rest := hypothesis fun value member => nonneg value (List.mem_cons_of_mem _ member)
    rw [List.map_cons, List.sum_cons, List.sum_cons]
    omega

theorem leftover_spec (amounts : List Int) (positive : 0 < amounts.sum) :
    (leftover amounts : Int) = shareTenths - (bases amounts amounts.sum).sum ∧
      leftover amounts ≤
        (remainders amounts amounts.sum).countP fun value => decide (0 < value) := by
  have range := remainders_range amounts amounts.sum positive
  have bound := sum_le_count_mul _ _ range
  have total := sum_remainders_add amounts amounts.sum
  have nonneg : 0 ≤ (remainders amounts amounts.sum).sum := by
    rw [← sum_map_toNat _ fun value member => (range value member).1]
    exact Int.natCast_nonneg _
  have product : (remainders amounts amounts.sum).sum =
      (shareTenths - (bases amounts amounts.sum).sum) * amounts.sum := by
    rw [Int.sub_mul, Int.mul_comm shareTenths, Int.mul_comm (bases amounts amounts.sum).sum]
    omega
  have atLeast : 0 ≤ shareTenths - (bases amounts amounts.sum).sum :=
    Int.nonneg_of_mul_nonneg_left (product ▸ nonneg) positive
  have exact : (leftover amounts : Int) = shareTenths - (bases amounts amounts.sum).sum :=
    Int.toNat_of_nonneg atLeast
  refine ⟨exact, Int.ofNat_le.mp ?_⟩
  change (leftover amounts : Int) ≤ _
  rw [exact]
  exact Int.le_of_mul_le_mul_right (product ▸ bound) positive

theorem take_order_remainder (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (positive : 0 < amounts.sum) :
    ∀ index ∈ (order amounts tieOrder).take (leftover amounts),
      0 < (remainders amounts amounts.sum).getD index 0 := by
  refine mem_take_of_sorted (fun index => (remainders amounts amounts.sum).getD index 0)
    _ _ (order_sorted amounts tieOrder) ?_
  have sameLength : (remainders amounts amounts.sum).length = amounts.length := by
    simp [remainders]
  have counted : (order amounts tieOrder).countP
        (fun index => decide (0 < (remainders amounts amounts.sum).getD index 0)) =
      (remainders amounts amounts.sum).countP fun value => decide (0 < value) := by
    rw [(order_perm amounts tieOrder).countP_eq, ← sameLength]
    conv => rhs; rw [← map_getD_range (remainders amounts amounts.sum)]
    rw [List.countP_map]
    rfl
  rw [counted]
  exact (leftover_spec amounts positive).2

theorem length_foldl_addOne (indices : List Nat) (values : List Int) :
    (indices.foldl addOne values).length = values.length := by
  induction indices generalizing values with
  | nil => rfl
  | cons head tail hypothesis => simp [hypothesis, addOne]

theorem getElem?_foldl_addOne (indices : List Nat) (values : List Int) (position : Nat) :
    (indices.foldl addOne values)[position]? =
      values[position]?.map (· + (indices.count position : Int)) := by
  induction indices generalizing values with
  | nil => simp
  | cons head tail hypothesis =>
    rw [List.foldl_cons, hypothesis, addOne, List.getElem?_modify, List.count_cons]
    by_cases same : head = position
    · cases values[position]? <;> simp [same] <;> omega
    · cases values[position]? <;> simp [same]

theorem sum_addOne (values : List Int) (index : Nat) (inside : index < values.length) :
    (addOne values index).sum = values.sum + 1 := by
  have whole := congrArg List.sum (List.take_append_drop index values)
  rw [List.drop_eq_getElem_cons inside] at whole
  rw [addOne, List.modify_eq_take_cons_drop inside]
  simp only [List.sum_append, List.sum_cons] at whole ⊢
  omega

theorem sum_foldl_addOne (indices : List Nat) (values : List Int)
    (inside : ∀ index ∈ indices, index < values.length) :
    (indices.foldl addOne values).sum = values.sum + indices.length := by
  induction indices generalizing values with
  | nil => simp
  | cons head tail hypothesis =>
    have tailInside : ∀ index ∈ tail, index < (addOne values head).length := by
      intro index member
      simpa [addOne] using inside index (List.mem_cons_of_mem _ member)
    rw [List.foldl_cons, hypothesis _ tailInside, sum_addOne _ _ (inside head List.mem_cons_self),
      List.length_cons]
    omega

theorem order_nodup (amounts : List Int) (tieOrder : Nat → Nat → Int) :
    (order amounts tieOrder).Nodup :=
  (order_perm amounts tieOrder).nodup_iff.mpr List.nodup_range

theorem roundedShares_length (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (nonneg : ∀ amount ∈ amounts, 0 ≤ amount) (positive : 0 < amounts.sum) :
    (roundedShares amounts tieOrder).length = amounts.length := by
  rw [roundedShares_eq amounts tieOrder nonneg positive, length_foldl_addOne]
  simp [bases]

theorem roundedShares_sum (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (nonneg : ∀ amount ∈ amounts, 0 ≤ amount) (positive : 0 < amounts.sum) :
    (roundedShares amounts tieOrder).sum = shareTenths := by
  have spec := leftover_spec amounts positive
  have enough : leftover amounts ≤ (order amounts tieOrder).length := by
    have counted := List.countP_le_length (l := remainders amounts amounts.sum)
      (p := fun value => decide (0 < value))
    have sameLength : (remainders amounts amounts.sum).length = amounts.length := by
      simp [remainders]
    rw [(order_perm amounts tieOrder).length_eq, List.length_range]
    omega
  have inside : ∀ index ∈ (order amounts tieOrder).take (leftover amounts),
      index < (bases amounts amounts.sum).length := by
    intro index member
    have inRange := (order_perm amounts tieOrder).mem_iff.mp (List.mem_of_mem_take member)
    simpa [bases] using inRange
  rw [roundedShares_eq amounts tieOrder nonneg positive, sum_foldl_addOne _ _ inside,
    List.length_take, Nat.min_eq_left enough]
  omega

theorem roundedShares_getElem (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (nonneg : ∀ amount ∈ amounts, 0 ≤ amount) (positive : 0 < amounts.sum)
    (index : Nat) (inside : index < amounts.length) :
    ∃ extra : Int, (extra = 0 ∨ extra = 1 ∧ 0 < amounts[index] * shareTenths % amounts.sum) ∧
      (roundedShares amounts tieOrder)[index]? =
        some (amounts[index] * shareTenths / amounts.sum + extra) := by
  refine ⟨((order amounts tieOrder).take (leftover amounts)).count index, ?_, ?_⟩
  · have once := List.nodup_iff_count.mp
      ((order_nodup amounts tieOrder).sublist (List.take_sublist (leftover amounts) _)) index
    by_cases member : index ∈ (order amounts tieOrder).take (leftover amounts)
    · have counted := List.count_pos_iff.mpr member
      have positiveRemainder := take_order_remainder amounts tieOrder positive index member
      have value : (remainders amounts amounts.sum).getD index 0 =
          amounts[index] * shareTenths % amounts.sum := by
        simp [remainders, inside]
      omega
    · exact .inl (by rw [List.count_eq_zero.mpr member]; rfl)
  · rw [roundedShares_eq amounts tieOrder nonneg positive, getElem?_foldl_addOne]
    simp [bases, inside]

theorem roundedShares_nonneg (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (nonneg : ∀ amount ∈ amounts, 0 ≤ amount) (positive : 0 < amounts.sum) :
    ∀ share ∈ roundedShares amounts tieOrder, 0 ≤ share := by
  intro share member
  obtain ⟨index, inList, rfl⟩ := List.getElem_of_mem member
  have inside : index < amounts.length :=
    roundedShares_length amounts tieOrder nonneg positive ▸ inList
  obtain ⟨extra, small, value⟩ :=
    roundedShares_getElem amounts tieOrder nonneg positive index inside
  rw [List.getElem?_eq_getElem inList, Option.some.injEq] at value
  have base : 0 ≤ amounts[index] * shareTenths / amounts.sum :=
    Int.ediv_nonneg
      (Int.mul_nonneg (nonneg _ (List.getElem_mem inside)) (by decide))
      (Int.le_of_lt positive)
  omega

theorem sharePercents_eq (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (nonneg : ∀ amount ∈ amounts, 0 ≤ amount) (positive : 0 < amounts.sum) :
    sharePercents amounts tieOrder = .ok ((roundedShares amounts tieOrder).map Int.toNat) := by
  have notEmpty : amounts ≠ [] := by
    intro empty
    simp [empty] at positive
  have noNegative : amounts.any (fun amount => decide (amount < 0)) = false := by
    refine List.any_eq_false.mpr fun amount member => ?_
    simpa using nonneg amount member
  have notZero : amounts.sum ≠ 0 := Int.ne_of_gt positive
  simp [sharePercents, notEmpty, noNegative, notZero]

theorem sum_map_mul (values : List Int) (factor : Int) :
    (values.map (· * factor)).sum = values.sum * factor := by
  induction values with
  | nil => simp
  | cons head tail hypothesis => simp [hypothesis, Int.add_mul]

theorem floorQuotient_mul (numerator denominator factor : Int) (positive : 0 < factor) :
    floorQuotient (numerator * factor) (denominator * factor) =
      floorQuotient numerator denominator := by
  unfold floorQuotient
  rw [Int.mul_right_comm, Int.mul_tdiv_mul_of_pos_left _ _ positive]

theorem precedes_mul (values : List Int) (tieOrder : Nat → Nat → Int) (factor : Int)
    (positive : 0 < factor) :
    precedes (values.map (· * factor)) tieOrder = precedes values tieOrder := by
  funext a b
  have scaled : ∀ index, (values.map (· * factor)).getD index 0 = values.getD index 0 * factor := by
    intro index
    simp only [List.getD_eq_getElem?_getD, List.getElem?_map]
    cases values[index]? <;> simp
  unfold precedes
  simp only [scaled, Int.mul_eq_mul_right_iff (Int.ne_of_gt positive),
    Int.mul_lt_mul_right positive]

theorem roundedShares_mul (amounts : List Int) (tieOrder : Nat → Nat → Int) (factor : Int)
    (positive : 0 < factor) :
    roundedShares (amounts.map (· * factor)) tieOrder = roundedShares amounts tieOrder := by
  have scaled : (amounts.map (· * factor)).map (· * shareTenths) =
      (amounts.map (· * shareTenths)).map (· * factor) := by
    simp only [List.map_map]
    exact List.map_congr_left fun amount _ => Int.mul_right_comm _ _ _
  have sameBases : ((amounts.map (· * shareTenths)).map (· * factor)).map
        (floorQuotient · (amounts.sum * factor)) =
      (amounts.map (· * shareTenths)).map (floorQuotient · amounts.sum) := by
    rw [List.map_map]
    exact List.map_congr_left fun value _ => floorQuotient_mul _ _ _ positive
  have scaledRemainders : ∀ values quotients : List Int,
      List.zipWith (fun value base => value - amounts.sum * factor * base)
          (values.map (· * factor)) quotients =
        (List.zipWith (fun value base => value - amounts.sum * base) values quotients).map
          (· * factor) := by
    intro values quotients
    rw [List.zipWith_map_left, List.map_zipWith]
    congr 1
    funext value base
    rw [Int.sub_mul, Int.mul_right_comm]
  unfold roundedShares
  simp only [sum_map_mul, scaled, sameBases, scaledRemainders, List.length_map,
    precedes_mul _ _ _ positive]

end SpendWise.Shares
