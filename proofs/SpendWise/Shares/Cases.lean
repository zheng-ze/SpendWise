import SpendWise.Shares.Model

namespace SpendWise.Shares.Cases

structure ShareCase where
  name : String
  amounts : List (Int × Nat)
  tieRanks : List Nat

def ascending (count : Nat) : List Nat := List.range count

def descending (count : Nat) : List Nat := (List.range count).reverse

def scattered (count step : Nat) : List Nat :=
  (List.range count).map fun index => index * step % count

def whole (amounts : List Int) : List (Int × Nat) :=
  amounts.map fun amount => (amount, 0)

def inOrder (name : String) (amounts : List Int) : ShareCase :=
  { name, amounts := whole amounts, tieRanks := ascending amounts.length }

def reversed (name : String) (amounts : List Int) : ShareCase :=
  { name, amounts := whole amounts, tieRanks := descending amounts.length }

def ranked (name : String) (amounts : List Int) (tieRanks : List Nat) : ShareCase :=
  { name, amounts := whole amounts, tieRanks }

def decimals (name : String) (amounts : List (Int × Nat)) : ShareCase :=
  { name, amounts, tieRanks := ascending amounts.length }

def generated (name : String) (count : Nat) (tieRanks : List Nat)
    (amount : Nat → Nat) (scale : Nat) : ShareCase :=
  let amounts := (List.range count).map fun index => (Int.ofNat (amount index), scale)
  { name, amounts, tieRanks }

def huge : Int := 10 ^ 35

def all : List ShareCase := [
  inOrder "empty" [],
  inOrder "single row" [5],
  inOrder "single large row" [123456789012345678901234567890],
  decimals "two rows" [(1, 0), (25, 1)],
  inOrder "two equal rows" [1, 1],
  inOrder "shares with no leftover" [1, 1, 2],
  inOrder "one third and two thirds" [1, 2],
  reversed "two thirds and one third" [2, 1],
  inOrder "one seventh and six sevenths" [1, 6],
  inOrder "two sevenths and five sevenths" [2, 5],
  inOrder "three ties ascending" [1, 1, 1],
  reversed "three ties descending" [1, 1, 1],
  ranked "three ties mixed" [1, 1, 1] [1, 2, 0],
  inOrder "six ties ascending" [4, 4, 4, 4, 4, 4],
  reversed "six ties descending" [4, 4, 4, 4, 4, 4],
  ranked "six ties mixed" [4, 4, 4, 4, 4, 4] [3, 0, 5, 1, 4, 2],
  inOrder "seven ties ascending" [1, 1, 1, 1, 1, 1, 1],
  reversed "seven ties descending" [1, 1, 1, 1, 1, 1, 1],
  ranked "two tie groups" [1, 2, 1, 2, 1, 2] [5, 4, 3, 2, 1, 0],
  inOrder "larger remainder beats tie order" [1, 1, 4],
  reversed "equal remainders with different amounts" [1, 4, 7, 2],
  inOrder "zero row in the middle" [1, 0, 2],
  inOrder "zero row among ties" [1, 0, 1, 1],
  reversed "zero row among reversed ties" [1, 0, 1, 1],
  ranked "zero rows ranked first" [0, 1, 1, 0, 1] [0, 2, 3, 1, 4],
  inOrder "one row and many zeros" [0, 0, 9, 0, 0],
  inOrder "single zero" [0],
  inOrder "all zero" [0, 0, 0],
  inOrder "negative single row" [-1],
  inOrder "negative with zero sum" [1, -1],
  inOrder "negative with positive sum" [5, -1, 3],
  inOrder "negative after zeros" [0, 0, -2],
  decimals "small negative decimal" [(10, 0), (-1, 4)],
  decimals "different decimal places" [(1, 0), (25, 1), (333, 3), (1, 8)],
  decimals "trailing zero places" [(100, 2), (1, 0), (1000, 3)],
  decimals "cents" [(1999, 2), (501, 2), (7, 2)],
  decimals "tiny amounts" [(1, 20), (2, 20)],
  inOrder "very large amounts" [123456789012345678901, 987654321098765432109, 1],
  inOrder "very large ties" [huge, huge, huge],
  decimals "very large beside very small" [(huge, 0), (1, 10)],
  inOrder "tiny remainder above an integer" [huge + 1, huge - 1],
  reversed "quotient just below an integer" [huge - 1, huge + 1],
  inOrder "repeating quotient just below one" [3 * 10 ^ 32 - 1, 3 * 10 ^ 35 - 3 * 10 ^ 32 + 1],
  inOrder "repeating quotient just above one" [3 * 10 ^ 32 + 1, 3 * 10 ^ 35 - 3 * 10 ^ 32 - 1],
  inOrder "remainders differing below the cut" [huge, huge + 1, huge + 2],
  generated "thirty equal rows" 30 (descending 30) (fun _ => 7) 0,
  generated "thirty rising rows" 30 (ascending 30) (fun index => index + 1) 2,
  generated "sixty four rows with repeats" 64 (scattered 64 37) (fun index => index % 5 + 1) 0,
  generated "ninety seven mixed rows" 97 (scattered 97 31)
    (fun index => index * 7919 % 1009 + 1) 2,
  generated "one hundred and one equal rows" 101 (scattered 101 44) (fun _ => 3) 1,
  generated "one hundred and fifty rows with zeros" 150 (descending 150)
    (fun index => if index % 4 = 0 then 0 else index * index % 211) 0,
  generated "two hundred equal rows" 200 (ascending 200) (fun _ => 11) 0,
  generated "two hundred mixed rows" 200 (scattered 200 73)
    (fun index => (index * 104729 + 17) % 100003) 3
]

def largestScale (amounts : List (Int × Nat)) : Nat :=
  amounts.foldl (fun largest amount => max largest amount.2) 0

def atOneScale (amounts : List (Int × Nat)) : List Int :=
  let scale := largestScale amounts
  amounts.map fun (mantissa, places) => mantissa * 10 ^ (scale - places)

def rankOrder (ranks : List Nat) (a b : Nat) : Int :=
  Int.ofNat (ranks.getD a 0) - Int.ofNat (ranks.getD b 0)

def decimalText : Int × Nat → String
  | (mantissa, 0) => toString mantissa
  | (mantissa, places) =>
    let sign := if mantissa < 0 then "-" else ""
    let digits := (toString mantissa.natAbs).toList.leftpad (places + 1) '0'
    let point := digits.length - places
    let units := String.ofList (digits.take point)
    let fraction := String.ofList (digits.drop point)
    s!"{sign}{units}.{fraction}"

def dartList (items : List String) : String :=
  "[" ++ ", ".intercalate items ++ "]"

def dartShares (shareCase : ShareCase) : String :=
  match sharePercents (atOneScale shareCase.amounts) (rankOrder shareCase.tieRanks) with
  | .ok shares => dartList (shares.map toString)
  | .error _ => "null"

def dartCase (shareCase : ShareCase) : String :=
  let amounts := dartList (shareCase.amounts.map fun amount => s!"'{decimalText amount}'")
  let tieRanks := dartList (shareCase.tieRanks.map toString)
  s!"  (name: '{shareCase.name}', amounts: {amounts}, tieRanks: {tieRanks}, " ++
    s!"shareTenths: {dartShares shareCase}),\n"

def dartHeader : String :=
"// GENERATED by tool/check_proofs.sh --update from proofs/SpendWise/Shares/Cases.lean. Do not edit.
// dart format off

typedef ShareCase = ({
  String name,
  List<String> amounts,
  List<int> tieRanks,
  List<int>? shareTenths,
});

const shareCases = <ShareCase>[
"

def dartFile : String :=
  dartHeader ++ String.join (all.map dartCase) ++ "];\n"

end SpendWise.Shares.Cases
