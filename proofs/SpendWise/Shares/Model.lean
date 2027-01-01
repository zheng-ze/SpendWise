namespace SpendWise.Shares

/-- Mirrors `_shareTenths`. -/
def shareTenths : Int := 1000

/-- Mirrors `_quotientScale`. -/
def quotientScale : Nat := 30

/-- Mirrors the two `InvalidAnalysisInput` rejections. -/
inductive InvalidShares where
  | negativeAmount
  | zeroTotal

/-- Mirrors `floorQuotient` and `_quotient`: truncate at 30 decimal places, then floor. -/
def floorQuotient (numerator denominator : Int) : Int :=
  (numerator * 10 ^ quotientScale).tdiv denominator / 10 ^ quotientScale

/-- Mirrors the sort comparator: larger remainder first, then `tieOrder`. -/
def precedes (remainders : List Int) (tieOrder : Nat → Nat → Int) (a b : Nat) : Bool :=
  if remainders.getD a 0 = remainders.getD b 0 then decide (tieOrder a b ≤ 0)
  else decide (remainders.getD b 0 < remainders.getD a 0)

def insertBy (before : Nat → Nat → Bool) (x : Nat) : List Nat → List Nat
  | [] => [x]
  | y :: ys => if before x y then x :: y :: ys else y :: insertBy before x ys

def insertionSort (before : Nat → Nat → Bool) : List Nat → List Nat
  | [] => []
  | x :: xs => insertBy before x (insertionSort before xs)

def addOne (bases : List Int) (index : Nat) : List Int :=
  bases.modify index (· + 1)

/-- Mirrors the body of `largestRemainderSharePercents` once the inputs are accepted. -/
def roundedShares (amounts : List Int) (tieOrder : Nat → Nat → Int) : List Int :=
  let total := amounts.sum
  let scaledAmounts := amounts.map (· * shareTenths)
  let bases := scaledAmounts.map (floorQuotient · total)
  let remainders := List.zipWith (fun scaled base => scaled - total * base) scaledAmounts bases
  let leftover := (shareTenths - bases.sum).toNat
  let order := insertionSort (precedes remainders tieOrder) (List.range amounts.length)
  (order.take leftover).foldl addOne bases

/-- Mirrors `largestRemainderSharePercents`, with shares in tenths of a percent. -/
def sharePercents (amounts : List Int) (tieOrder : Nat → Nat → Int) :
    Except InvalidShares (List Nat) :=
  if amounts = [] then .ok []
  else if amounts.any (fun amount => decide (amount < 0)) then .error .negativeAmount
  else if amounts.sum = 0 then .error .zeroTotal
  else .ok ((roundedShares amounts tieOrder).map Int.toNat)

end SpendWise.Shares
