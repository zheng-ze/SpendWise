namespace Canary

theorem usesSorry : 1 + 1 = 3 := sorry

axiom onePlusOneIsThree : 1 + 1 = 3

theorem usesCustomAxiom : 1 + 1 = 3 := onePlusOneIsThree

theorem usesNativeDecide : 1 + 1 = 2 := by native_decide

end Canary
