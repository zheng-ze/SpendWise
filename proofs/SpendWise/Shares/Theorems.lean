import SpendWise.Shares.Lemmas

namespace SpendWise.Shares

/-- Non-negative amounts with a positive sum give one share per amount. -/
theorem sharePercents_ok (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (nonneg : ∀ amount ∈ amounts, 0 ≤ amount) (positive : 0 < amounts.sum) :
    ∃ shares, sharePercents amounts tieOrder = .ok shares ∧ shares.length = amounts.length := by
  refine ⟨_, sharePercents_eq amounts tieOrder nonneg positive, ?_⟩
  rw [List.length_map, roundedShares_length amounts tieOrder nonneg positive]

/-- The shares add up to exactly 100.0 percent. -/
theorem shares_sum (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (nonneg : ∀ amount ∈ amounts, 0 ≤ amount) (positive : 0 < amounts.sum)
    (shares : List Nat) (result : sharePercents amounts tieOrder = .ok shares) :
    shares.sum = 1000 := by
  rw [sharePercents_eq amounts tieOrder nonneg positive, Except.ok.injEq] at result
  have converted := sum_map_toNat _ (roundedShares_nonneg amounts tieOrder nonneg positive)
  rw [result, roundedShares_sum amounts tieOrder nonneg positive] at converted
  exact Int.ofNat_inj.mp converted

/-- Every share is less than one tenth of a percent away from the exact share. -/
theorem share_close (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (nonneg : ∀ amount ∈ amounts, 0 ≤ amount) (positive : 0 < amounts.sum)
    (shares : List Nat) (result : sharePercents amounts tieOrder = .ok shares)
    (i : Nat) (inAmounts : i < amounts.length) (inShares : i < shares.length) :
    -amounts.sum < (shares[i] : Int) * amounts.sum - amounts[i] * 1000 ∧
      (shares[i] : Int) * amounts.sum - amounts[i] * 1000 < amounts.sum := by
  rw [sharePercents_eq amounts tieOrder nonneg positive, Except.ok.injEq] at result
  subst result
  obtain ⟨extra, small, value⟩ :=
    roundedShares_getElem amounts tieOrder nonneg positive i inAmounts
  have inRounded : i < (roundedShares amounts tieOrder).length := by simpa using inShares
  rw [List.getElem?_eq_getElem inRounded, Option.some.injEq] at value
  have shareNonneg := roundedShares_nonneg amounts tieOrder nonneg positive _
    (List.getElem_mem inRounded)
  rw [List.getElem_map, Int.toNat_of_nonneg shareNonneg, value, Int.add_mul,
    Int.mul_comm (_ / _)]
  have split := Int.emod_add_mul_ediv (amounts[i] * shareTenths) amounts.sum
  have low := Int.emod_nonneg (amounts[i] * shareTenths) (Int.ne_of_gt positive)
  have high := Int.emod_lt_of_pos (amounts[i] * shareTenths) positive
  have tenths : amounts[i] * 1000 = amounts[i] * shareTenths := rfl
  rcases small with rfl | ⟨rfl, remainderPositive⟩
  all_goals omega

/-- Writing every amount with `k` more decimal places changes nothing. -/
theorem sharePercents_scale (amounts : List Int) (tieOrder : Nat → Nat → Int) (k : Nat) :
    sharePercents (amounts.map (· * 10 ^ k)) tieOrder = sharePercents amounts tieOrder := by
  have positive : (0 : Int) < 10 ^ k := Int.pow_pos (by decide)
  have sameSign : (amounts.map (· * 10 ^ k)).any (fun amount => decide (amount < 0)) =
      amounts.any (fun amount => decide (amount < 0)) := by
    rw [List.any_map]
    congr 1
    funext amount
    have keepsSign : amount * 10 ^ k < 0 ↔ amount < 0 := by
      simpa using Int.mul_lt_mul_right (b := amount) (c := 0) positive
    exact decide_eq_decide.mpr keepsSign
  have sameZero : amounts.sum * 10 ^ k = 0 ↔ amounts.sum = 0 := by
    simp [Int.mul_eq_zero, Int.ne_of_gt positive]
  unfold sharePercents
  simp only [List.map_eq_nil_iff, sameSign, sum_map_mul, sameZero,
    roundedShares_mul _ _ _ positive]

/-- A non-empty list is rejected exactly when an amount is negative or the sum is zero. -/
theorem sharePercents_rejects (amounts : List Int) (tieOrder : Nat → Nat → Int)
    (notEmpty : amounts ≠ []) :
    (∃ error, sharePercents amounts tieOrder = .error error) ↔
      (∃ amount ∈ amounts, amount < 0) ∨ amounts.sum = 0 := by
  have negative : amounts.any (fun amount => decide (amount < 0)) = true ↔
      ∃ amount ∈ amounts, amount < 0 := by
    simp
  unfold sharePercents
  rw [ite_eq_right notEmpty, ← negative]
  split
  case isTrue found => simp [found]
  case isFalse none =>
    split
    case isTrue zero => simp [zero]
    case isFalse nonzero => simp [none, nonzero]

def exampleTieOrder (_ _ : Nat) : Int := 0

example : ∃ shares, sharePercents [1, 2] exampleTieOrder = .ok shares ∧ shares.length = 2 :=
  sharePercents_ok [1, 2] exampleTieOrder (by decide) (by decide)

example : [333, 667].sum = 1000 :=
  shares_sum [1, 2] exampleTieOrder (by decide) (by decide) [333, 667] (by rfl)

example : -3 < (333 : Int) * 3 - 1 * 1000 ∧ (333 : Int) * 3 - 1 * 1000 < 3 :=
  share_close [1, 2] exampleTieOrder (by decide) (by decide) [333, 667] (by rfl)
    0 (by decide) (by decide)

example : ∃ error, sharePercents [1, -1] exampleTieOrder = .error error :=
  (sharePercents_rejects [1, -1] exampleTieOrder (by decide)).mpr (.inr (by decide))

end SpendWise.Shares
