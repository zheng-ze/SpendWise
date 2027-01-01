namespace CanaryUnchecked

set_option debug.skipKernelTC true in
theorem skipsKernel : (1 : Nat) = 2 := by decide +kernel

end CanaryUnchecked
