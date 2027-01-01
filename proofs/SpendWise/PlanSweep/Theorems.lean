import SpendWise.PlanSweep.Lemmas

namespace SpendWise.PlanSweep

open SpendWise.Recurrence

/-- A sweep adds an occurrence exactly when it is due, unrecorded and accepted. -/
theorem mem_added (plan : Plan) (recorded : List Date) (accepts : Date → Bool) (cursor : Date)
    (now : Instant) (valid : cursor.Valid) (date : Date) :
    date ∈ (sweep plan recorded accepts cursor now).added ↔
      Scheduled plan date ∧ cursor.number < date.number ∧ date.number ≤ now.date.number ∧
        date ∉ recorded ∧ accepts date = true := by
  simp only [sweep, loopOver, foldl_added, List.nil_append, List.mem_filter, decide_eq_true_eq,
    mem_due _ _ _ valid, and_assoc]

/-- A sweep reports a failure exactly when an occurrence is due, unrecorded and rejected. -/
theorem mem_failed (plan : Plan) (recorded : List Date) (accepts : Date → Bool) (cursor : Date)
    (now : Instant) (valid : cursor.Valid) (date : Date) :
    date ∈ (sweep plan recorded accepts cursor now).failed ↔
      Scheduled plan date ∧ cursor.number < date.number ∧ date.number ≤ now.date.number ∧
        date ∉ recorded ∧ accepts date = false := by
  simp only [sweep, loopOver, foldl_failed, List.nil_append, List.mem_filter, decide_eq_true_eq,
    mem_due _ _ _ valid, and_assoc]

private theorem cursor_spec (plan : Plan) (recorded : List Date) (accepts : Date → Bool)
    (cursor : Date) (now : Instant) (valid : cursor.Valid) :
    let result := (loopOver plan recorded accepts cursor now).cursor
    (result = cursor ∨ result ∈ due plan cursor now) ∧ cursor.number ≤ result.number ∧
      ∀ date ∈ due plan cursor now, (date.number ≤ result.number ↔
        ∀ other ∈ due plan cursor now,
          other.number ≤ date.number → Passes recorded accepts other) :=
  foldl_cursor recorded accepts (due plan cursor now) ⟨cursor, [], []⟩ rfl
    (due_ascending _ _ _) (fun date member => ((mem_due _ _ _ valid date).mp member).2.1)

/-- A plan is retired exactly when its end date has arrived and nothing failed. -/
theorem retires_iff (plan : Plan) (recorded : List Date) (accepts : Date → Bool) (cursor : Date)
    (now : Instant) (valid : cursor.Valid) :
    (sweep plan recorded accepts cursor now).outcome = .retired ↔
      (∃ stop, plan.endDate = some stop ∧ stop.number ≤ now.date.number) ∧
        (sweep plan recorded accepts cursor now).failed = [] := by
  have exhausted : (sweep plan recorded accepts cursor now).outcome = .retired ↔
      isExhausted plan (resolvedCursor (loopOver plan recorded accepts cursor now) now) now =
        true := by
    simp only [sweep]
    split
    case isTrue done => simp [done]
    case isFalse open_ => split <;> simp [open_]
  have failures : (sweep plan recorded accepts cursor now).failed =
      (loopOver plan recorded accepts cursor now).failed := rfl
  rw [exhausted, failures]
  unfold isExhausted resolvedCursor startOfDay
  cases ending : plan.endDate with
  | none => simp
  | some stop =>
    cases outcome : (loopOver plan recorded accepts cursor now).failed with
    | nil => simp
    | cons first rest =>
      have member : first ∈ (sweep plan recorded accepts cursor now).failed := by
        rw [failures, outcome]
        exact List.mem_cons_self ..
      obtain ⟨scheduled, after, upTo, unknown, rejected⟩ :=
        (mem_failed _ _ _ _ _ valid _).mp member
      have open_ := scheduled.2
      rw [ending] at open_
      simp only [pastEnd, decide_eq_false_iff_not] at open_
      have behind : (loopOver plan recorded accepts cursor now).cursor.number < first.number := by
        apply Int.not_le.mp
        intro reached
        have isDue := (mem_due plan cursor now valid first).mpr ⟨scheduled, after, upTo⟩
        have spec := (cursor_spec plan recorded accepts cursor now valid).2.2 first isDue
        rcases spec.mp reached first isDue (Int.le_refl _) with known | accepted
        · exact unknown known
        · rw [rejected] at accepted
          contradiction
      have short : (loopOver plan recorded accepts cursor now).cursor.number < stop.number := by
        omega
      simp [short]

/-- Every occurrence after `cursor` up to `date` is due by `now` and passes. -/
def Covered (plan : Plan) (recorded : List Date) (accepts : Date → Bool) (cursor : Date)
    (now : Instant) (date : Date) : Prop :=
  date.number ≤ now.date.number ∧
    ∀ other, Scheduled plan other → cursor.number < other.number → other.number ≤ date.number →
      Passes recorded accepts other

private def nextCursor (plan : Plan) (state : State) (call : Call) : Date :=
  (step plan state call).cursor

private theorem step_dead (plan : Plan) (state : State) (call : Call)
    (dead : state.alive = false) : step plan state call = state := by
  simp [step, dead]

private theorem step_recorded (plan : Plan) (state : State) (call : Call)
    (alive : state.alive = true) :
    (step plan state call).recorded =
      state.recorded ++ (sweep plan state.recorded call.accepts state.cursor call.now).added := by
  simp [step, alive]

private theorem mem_step (plan : Plan) (state : State) (call : Call) (alive : state.alive = true)
    (valid : state.cursor.Valid) (date : Date) :
    date ∈ (step plan state call).recorded ↔
      date ∈ state.recorded ∨
        (Scheduled plan date ∧ state.cursor.number < date.number ∧
          date.number ≤ call.now.date.number ∧ call.accepts date = true) := by
  rw [step_recorded _ _ _ alive, List.mem_append, mem_added _ _ _ _ _ valid]
  by_cases known : date ∈ state.recorded <;> simp [known]

private theorem step_alive (plan : Plan) (state : State) (call : Call)
    (alive : state.alive = true) :
    (step plan state call).alive = false ↔
      (sweep plan state.recorded call.accepts state.cursor call.now).outcome = .retired := by
  simp only [step, alive, ite_true]
  split <;> simp_all

private theorem cursor_cases (plan : Plan) (state : State) (call : Call)
    (alive : state.alive = true) (stays : (step plan state call).alive = true) :
    (due plan state.cursor call.now = [] ∧ (step plan state call).cursor = state.cursor) ∨
      (due plan state.cursor call.now ≠ [] ∧
        (step plan state call).cursor =
          resolvedCursor
            (loopOver plan state.recorded call.accepts state.cursor call.now) call.now) := by
  have kept : (sweep plan state.recorded call.accepts state.cursor call.now).outcome ≠
      .retired := by
    intro retired
    rw [(step_alive _ _ _ alive).mpr retired] at stays
    contradiction
  simp only [step, alive, ite_true]
  simp only [sweep] at kept ⊢
  split at kept
  case isTrue => contradiction
  case isFalse open_ =>
    rw [ite_eq_right open_]
    by_cases empty : due plan state.cursor call.now = []
    · exact .inl ⟨empty, by simp [empty]⟩
    · refine .inr ⟨empty, ?_⟩
      have some_ : (due plan state.cursor call.now).isEmpty = false := by simpa using empty
      simp [some_]

private theorem cursor_valid (plan : Plan) (state : State) (call : Call)
    (valid : state.cursor.Valid) (nowValid : call.now.date.Valid) :
    (step plan state call).cursor.Valid := by
  cases alive : state.alive
  case false => rwa [step_dead _ _ _ alive]
  cases stays : (step plan state call).alive
  case false =>
    have retired := (step_alive _ _ _ alive).mp stays
    simpa [step, alive, retired] using valid
  rcases cursor_cases plan state call alive stays with ⟨_, same⟩ | ⟨_, moved⟩
  · rwa [same]
  rw [moved]
  unfold resolvedCursor startOfDay
  split
  · exact nowValid
  rcases (cursor_spec plan state.recorded call.accepts state.cursor call.now valid).1 with
    same | member
  · rwa [same]
  · exact scheduled_valid _ _ ((mem_due _ _ _ valid _).mp member).1

/-- The new cursor is before exactly the occurrences that the call did not cover. -/
private theorem after_iff (plan : Plan) (state : State) (call : Call) (alive : state.alive = true)
    (valid : state.cursor.Valid) (stays : (step plan state call).alive = true)
    (date : Date) (scheduled : Scheduled plan date) :
    (step plan state call).cursor.number < date.number ↔
      state.cursor.number < date.number ∧
        ¬Covered plan state.recorded call.accepts state.cursor call.now date := by
  have isDue : ∀ other, Scheduled plan other → state.cursor.number < other.number →
      other.number ≤ call.now.date.number → other ∈ due plan state.cursor call.now :=
    fun other known after upTo => (mem_due _ _ _ valid _).mpr ⟨known, after, upTo⟩
  rcases cursor_cases plan state call alive stays with ⟨empty, same⟩ | ⟨some_, moved⟩
  · rw [same]
    refine ⟨fun after => ⟨after, fun covered => ?_⟩, And.left⟩
    have member := isDue date scheduled after covered.1
    rw [empty] at member
    exact absurd member (List.not_mem_nil)
  obtain ⟨first, member⟩ := List.exists_mem_of_ne_nil _ some_
  have bounds := (mem_due _ _ _ valid _).mp member
  rw [moved]
  unfold resolvedCursor startOfDay
  split
  case isTrue clean =>
    have passing : ∀ other, Scheduled plan other → state.cursor.number < other.number →
        other.number ≤ call.now.date.number → Passes state.recorded call.accepts other := by
      intro other known after upTo
      by_cases recorded : other ∈ state.recorded
      · exact .inl recorded
      cases answer : call.accepts other
      case true => exact .inr answer
      have failed :=
        (mem_failed plan state.recorded call.accepts state.cursor call.now valid other).mpr
          ⟨known, after, upTo, recorded, answer⟩
      have none_ :
          (sweep plan state.recorded call.accepts state.cursor call.now).failed = [] := by
        simpa [sweep] using clean
      rw [none_] at failed
      exact absurd failed (List.not_mem_nil)
    constructor
    · intro later
      refine ⟨by omega, fun covered => ?_⟩
      have := covered.1
      omega
    · rintro ⟨after, uncovered⟩
      apply Int.not_le.mp
      intro upTo
      exact uncovered ⟨upTo, fun other known from_ low => passing other known from_ (by omega)⟩
  case isFalse =>
    obtain ⟨_, reached, spec⟩ :=
      cursor_spec plan state.recorded call.accepts state.cursor call.now valid
    constructor
    · intro later
      refine ⟨by omega, fun covered => ?_⟩
      have member := isDue date scheduled (by omega) covered.1
      have within := (spec date member).mpr fun other otherDue low => by
        have parts := (mem_due _ _ _ valid _).mp otherDue
        exact covered.2 other parts.1 parts.2.1 low
      omega
    · rintro ⟨after, uncovered⟩
      apply Int.not_le.mp
      intro behind
      apply uncovered
      have upTo : date.number ≤ call.now.date.number := by
        rcases (cursor_spec plan state.recorded call.accepts state.cursor call.now valid).1 with
          same | inDue
        · rw [same] at behind
          omega
        · have := ((mem_due _ _ _ valid _).mp inDue).2.2
          omega
      refine ⟨upTo, fun other known from_ low => ?_⟩
      have member := isDue date scheduled after upTo
      exact (spec date member).mp behind other (isDue other known from_ (by omega)) low

/-- A sweep never adds an occurrence that is already recorded. -/
theorem added_not_recorded (plan : Plan) (recorded : List Date) (accepts : Date → Bool)
    (cursor : Date) (now : Instant) (valid : cursor.Valid) (date : Date)
    (added : date ∈ (sweep plan recorded accepts cursor now).added) : date ∉ recorded :=
  ((mem_added _ _ _ _ _ valid _).mp added).2.2.2.1

/-- One sweep adds each occurrence at most once. -/
theorem added_nodup (plan : Plan) (recorded : List Date) (accepts : Date → Bool)
    (cursor : Date) (now : Instant) :
    (sweep plan recorded accepts cursor now).added.Nodup := by
  have distinct : (due plan cursor now).Nodup :=
    (due_ascending plan cursor now).imp fun earlier same => by
      rw [same] at earlier
      omega
  simp only [sweep, loopOver, foldl_added, List.nil_append]
  exact distinct.filter _

/-- Calling again at the same time with the same answers changes nothing. -/
theorem sweep_repeat (plan : Plan) (state : State) (call : Call) (valid : state.cursor.Valid)
    (nowValid : call.now.date.Valid) :
    step plan (step plan state call) call = step plan state call := by
  cases alive : state.alive
  case false => rw [step_dead _ _ _ alive, step_dead _ _ _ alive]
  cases stays : (step plan state call).alive
  case false => exact step_dead _ _ _ stays
  have nextValid := cursor_valid plan state call valid nowValid
  have uncovered : ∀ date ∈ due plan (step plan state call).cursor call.now,
      Scheduled plan date ∧ state.cursor.number < date.number ∧
        date.number ≤ call.now.date.number ∧
        ¬Covered plan state.recorded call.accepts state.cursor call.now date := by
    intro date member
    have parts := (mem_due _ _ _ nextValid _).mp member
    have split := (after_iff plan state call alive valid stays date parts.1).mp parts.2.1
    exact ⟨parts.1, split.1, parts.2.2, split.2⟩
  have nothing : (sweep plan (step plan state call).recorded call.accepts
      (step plan state call).cursor call.now).added = [] := by
    rw [List.eq_nil_iff_forall_not_mem]
    intro date added
    obtain ⟨scheduled, after, upTo, unknown, accepted⟩ :=
      (mem_added _ _ _ _ _ nextValid _).mp added
    have member := (mem_due _ _ _ nextValid _).mpr ⟨scheduled, after, upTo⟩
    have from_ := (uncovered date member).2.1
    exact unknown ((mem_step _ _ _ alive valid _).mpr (.inr ⟨scheduled, from_, upTo, accepted⟩))
  have recordedSame : (step plan (step plan state call) call).recorded =
      (step plan state call).recorded := by
    rw [step_recorded _ _ _ stays, nothing, List.append_nil]
  have blocked : due plan (step plan state call).cursor call.now ≠ [] →
      (sweep plan (step plan state call).recorded call.accepts (step plan state call).cursor
        call.now).failed ≠ [] ∧
      (loopOver plan (step plan state call).recorded call.accepts (step plan state call).cursor
        call.now).cursor = (step plan state call).cursor := by
    intro some_
    have ascending := due_ascending plan (step plan state call).cursor call.now
    cases dates : due plan (step plan state call).cursor call.now with
    | nil => exact absurd dates some_
    | cons first rest =>
      have member : first ∈ due plan (step plan state call).cursor call.now := by
        rw [dates]
        exact List.mem_cons_self ..
      have smallest : ∀ other ∈ due plan (step plan state call).cursor call.now,
          first.number ≤ other.number := by
        intro other otherMember
        rw [dates] at otherMember ascending
        rcases List.mem_cons.mp otherMember with same | later
        · rw [same]
          exact Int.le_refl _
        · exact Int.le_of_lt ((List.pairwise_cons.mp ascending).1 other later)
      have parts := (mem_due _ _ _ nextValid _).mp member
      obtain ⟨scheduled, from_, upTo, notCovered⟩ := uncovered first member
      have fails : first ∉ (step plan state call).recorded ∧ call.accepts first = false := by
        apply Classical.byContradiction
        intro passes
        apply notCovered
        refine ⟨upTo, fun other known after low => ?_⟩
        by_cases recorded : other ∈ state.recorded
        · exact .inl recorded
        cases answer : call.accepts other
        case true => exact .inr answer
        have stillAfter : (step plan state call).cursor.number < other.number := by
          refine (after_iff plan state call alive valid stays other known).mpr ⟨after, ?_⟩
          intro covered
          rcases covered.2 other known after (Int.le_refl _) with already | accepted
          · exact recorded already
          · rw [answer] at accepted
            contradiction
        have otherDue := (mem_due plan _ call.now nextValid other).mpr
          ⟨known, stillAfter, by omega⟩
        have equal : other.number = first.number := by
          have := smallest other otherDue
          omega
        have same : other = first := by
          rw [dates] at otherDue ascending
          rcases List.mem_cons.mp otherDue with same | later
          · exact same
          · have := (List.pairwise_cons.mp ascending).1 other later
            omega
        rw [same] at answer recorded
        exfalso
        apply passes
        refine ⟨fun stored => ?_, answer⟩
        rcases (mem_step _ _ _ alive valid _).mp stored with already | added
        · exact recorded already
        · rw [answer] at added
          exact absurd added.2.2.2 (by simp)
      have failed := (mem_failed plan (step plan state call).recorded call.accepts
        (step plan state call).cursor call.now nextValid first).mpr
          ⟨parts.1, parts.2.1, parts.2.2, fails.1, fails.2⟩
      refine ⟨List.ne_nil_of_mem failed, ?_⟩
      obtain ⟨from_, _, spec⟩ := cursor_spec plan (step plan state call).recorded call.accepts
        (step plan state call).cursor call.now nextValid
      rcases from_ with same | inDue
      · exact same
      have low := smallest _ inDue
      have reached := (spec first member).mp low first member (Int.le_refl _)
      rcases reached with already | accepted
      · exact absurd already fails.1
      · rw [fails.2] at accepted
        contradiction
  have aliveSame : (step plan (step plan state call) call).alive = true := by
    cases again : (step plan (step plan state call) call).alive
    case true => rfl
    have retired := (step_alive _ _ _ stays).mp again
    obtain ⟨⟨stop, ending, arrived⟩, clean⟩ :=
      (retires_iff _ _ _ _ _ nextValid).mp retired
    by_cases empty : due plan (step plan state call).cursor call.now = []
    · have first : (sweep plan state.recorded call.accepts state.cursor call.now).outcome ≠
          .retired := by
        intro done
        rw [(step_alive _ _ _ alive).mpr done] at stays
        contradiction
      apply absurd ((retires_iff _ _ _ _ _ valid).mpr ⟨⟨stop, ending, arrived⟩, ?_⟩) first
      rw [List.eq_nil_iff_forall_not_mem]
      intro date failed
      obtain ⟨scheduled, after, upTo, unknown, rejected⟩ :=
        (mem_failed _ _ _ _ _ valid _).mp failed
      have stillAfter : (step plan state call).cursor.number < date.number := by
        refine (after_iff plan state call alive valid stays date scheduled).mpr ⟨after, ?_⟩
        intro covered
        rcases covered.2 date scheduled after (Int.le_refl _) with already | accepted
        · exact unknown already
        · rw [rejected] at accepted
          contradiction
      have member := (mem_due plan _ call.now nextValid date).mpr ⟨scheduled, stillAfter, upTo⟩
      rw [empty] at member
      exact absurd member (List.not_mem_nil)
    · exact absurd clean (blocked empty).1
  have cursorSame : (step plan (step plan state call) call).cursor =
      (step plan state call).cursor := by
    rcases cursor_cases plan _ call stays aliveSame with ⟨_, same⟩ | ⟨some_, moved⟩
    · exact same
    obtain ⟨failed, kept⟩ := blocked some_
    have nonempty : (loopOver plan (step plan state call).recorded call.accepts
        (step plan state call).cursor call.now).failed.isEmpty = false := by
      simpa [sweep] using failed
    rw [moved]
    simp [resolvedCursor, nonempty, kept]
  generalize step plan (step plan state call) call = again at recordedSame cursorSame aliveSame
  generalize step plan state call = once at recordedSame cursorSame stays ⊢
  obtain ⟨_, _, _⟩ := again
  obtain ⟨_, _, _⟩ := once
  simp only at recordedSame cursorSame aliveSame stays
  rw [recordedSame, cursorSame, aliveSame, stays]

/-- Every occurrence after `start` and up to the cursor is recorded, and a retired plan has all of
its occurrences recorded. -/
def Complete (plan : Plan) (start : Date) (state : State) : Prop :=
  state.cursor.Valid ∧ start.number ≤ state.cursor.number ∧
    (∀ date, Scheduled plan date → start.number < date.number →
      date.number ≤ state.cursor.number → date ∈ state.recorded) ∧
    (state.alive = false →
      ∀ date, Scheduled plan date → start.number < date.number → date ∈ state.recorded)

theorem complete_initial (plan : Plan) (state : State) (valid : state.cursor.Valid)
    (alive : state.alive = true) : Complete plan state.cursor state :=
  ⟨valid, Int.le_refl _, fun _ _ after upTo => by omega, fun dead => by
    rw [alive] at dead
    contradiction⟩

theorem complete_step (plan : Plan) (start : Date) (state : State) (call : Call)
    (complete : Complete plan start state) (nowValid : call.now.date.Valid) :
    Complete plan start (step plan state call) := by
  cases alive : state.alive
  case false => rwa [step_dead _ _ _ alive]
  obtain ⟨valid, above, upToCursor, _⟩ := complete
  have keeps : ∀ date, date ∈ state.recorded → date ∈ (step plan state call).recorded :=
    fun date known => (mem_step _ _ _ alive valid _).mpr (.inl known)
  cases stays : (step plan state call).alive
  case false =>
    have retired := (step_alive _ _ _ alive).mp stays
    obtain ⟨⟨stop, ending, arrived⟩, clean⟩ := (retires_iff _ _ _ _ _ valid).mp retired
    have all : ∀ date, Scheduled plan date → start.number < date.number →
        date ∈ (step plan state call).recorded := by
      intro date scheduled after
      by_cases old : date.number ≤ state.cursor.number
      · exact keeps _ (upToCursor date scheduled after old)
      by_cases known : date ∈ state.recorded
      · exact keeps _ known
      have open_ := scheduled.2
      rw [ending] at open_
      simp only [pastEnd, decide_eq_false_iff_not] at open_
      cases answer : call.accepts date
      case true =>
        exact (mem_step _ _ _ alive valid _).mpr
          (.inr ⟨scheduled, by omega, by omega, answer⟩)
      have failed :=
        (mem_failed plan state.recorded call.accepts state.cursor call.now valid date).mpr
          ⟨scheduled, by omega, by omega, known, answer⟩
      rw [clean] at failed
      exact absurd failed (List.not_mem_nil)
    have same : (step plan state call).cursor = state.cursor := by
      simp [step, alive, retired]
    refine ⟨by rwa [same], by rwa [same], fun date scheduled after _ => all date scheduled after,
      fun _ => all⟩
  have nextValid := cursor_valid plan state call valid nowValid
  have forward : state.cursor.number ≤ (step plan state call).cursor.number := by
    rcases cursor_cases plan state call alive stays with ⟨_, same⟩ | ⟨some_, moved⟩
    · rw [same]
      exact Int.le_refl _
    obtain ⟨first, member⟩ := List.exists_mem_of_ne_nil _ some_
    have bounds := (mem_due _ _ _ valid _).mp member
    rw [moved]
    unfold resolvedCursor startOfDay
    split
    · omega
    · exact (cursor_spec plan state.recorded call.accepts state.cursor call.now valid).2.1
  refine ⟨nextValid, by omega, fun date scheduled after upTo => ?_, fun dead => by
    rw [stays] at dead
    contradiction⟩
  by_cases old : date.number ≤ state.cursor.number
  · exact keeps _ (upToCursor date scheduled after old)
  have covered : Covered plan state.recorded call.accepts state.cursor call.now date := by
    apply Classical.byContradiction
    intro uncovered
    have := (after_iff plan state call alive valid stays date scheduled).mpr
      ⟨by omega, uncovered⟩
    omega
  rcases covered.2 date scheduled (by omega) (Int.le_refl _) with known | accepted
  · exact keeps _ known
  · exact (mem_step _ _ _ alive valid _).mpr (.inr ⟨scheduled, by omega, covered.1, accepted⟩)

theorem complete_run (plan : Plan) (start : Date) (state : State) (calls : List Call)
    (complete : Complete plan start state) (valid : ∀ call ∈ calls, call.now.date.Valid) :
    Complete plan start (run plan state calls) := by
  induction calls generalizing state with
  | nil => exact complete
  | cons call rest step_ =>
    exact step_ _ (complete_step _ _ _ _ complete (valid call (List.mem_cons_self ..)))
      fun other member => valid other (List.mem_cons_of_mem _ member)

/-- After any calls, one call that accepts everything records every occurrence then due. -/
theorem nothing_lost (plan : Plan) (state : State) (calls : List Call) (last : Call)
    (valid : state.cursor.Valid) (alive : state.alive = true)
    (callsValid : ∀ call ∈ calls, call.now.date.Valid)
    (accepting : ∀ date, last.accepts date = true) (date : Date)
    (scheduled : Scheduled plan date) (after : state.cursor.number < date.number)
    (upTo : date.number ≤ last.now.date.number) :
    date ∈ (step plan (run plan state calls) last).recorded := by
  have complete := complete_run plan _ _ calls (complete_initial plan state valid alive) callsValid
  generalize run plan state calls = reached at complete ⊢
  obtain ⟨reachedValid, _, upToCursor, retired⟩ := complete
  cases stays : reached.alive
  case false =>
    rw [step_dead _ _ _ stays]
    exact retired stays date scheduled after
  refine (mem_step _ _ _ stays reachedValid _).mpr ?_
  by_cases old : date.number ≤ reached.cursor.number
  · exact .inl (upToCursor date scheduled after old)
  · exact .inr ⟨scheduled, by omega, upTo, accepting date⟩

/-- A plan is retired only once every one of its occurrences is recorded. -/
theorem retired_complete (plan : Plan) (state : State) (calls : List Call)
    (valid : state.cursor.Valid) (alive : state.alive = true)
    (callsValid : ∀ call ∈ calls, call.now.date.Valid)
    (dead : (run plan state calls).alive = false) (date : Date) (scheduled : Scheduled plan date)
    (after : state.cursor.number < date.number) : date ∈ (run plan state calls).recorded :=
  (complete_run plan _ _ calls (complete_initial plan state valid alive) callsValid).2.2.2 dead
    date scheduled after

/-- Two states that no later call can tell apart. -/
def Same (plan : Plan) (first second : State) : Prop :=
  first.alive = second.alive ∧ (∀ date, date ∈ first.recorded ↔ date ∈ second.recorded) ∧
    first.cursor.Valid ∧ second.cursor.Valid ∧
    (first.alive = true → ∀ date, Scheduled plan date →
      (first.cursor.number < date.number ↔ second.cursor.number < date.number))

theorem same_refl (plan : Plan) (state : State) (valid : state.cursor.Valid) :
    Same plan state state :=
  ⟨rfl, fun _ => .rfl, valid, valid, fun _ _ _ => .rfl⟩

theorem same_trans (plan : Plan) (first second third : State) (one : Same plan first second)
    (two : Same plan second third) : Same plan first third :=
  ⟨one.1.trans two.1, fun date => (one.2.1 date).trans (two.2.1 date), one.2.2.1, two.2.2.2.1,
    fun alive date scheduled => (one.2.2.2.2 alive date scheduled).trans
      (two.2.2.2.2 (one.1 ▸ alive) date scheduled)⟩

/-- Calls on states that are the same report the same additions and failures. -/
theorem same_sweeps (plan : Plan) (first second : State) (call : Call)
    (same : Same plan first second) (alive : first.alive = true) (date : Date) :
    (date ∈ (sweep plan first.recorded call.accepts first.cursor call.now).added ↔
      date ∈ (sweep plan second.recorded call.accepts second.cursor call.now).added) ∧
    (date ∈ (sweep plan first.recorded call.accepts first.cursor call.now).failed ↔
      date ∈ (sweep plan second.recorded call.accepts second.cursor call.now).failed) := by
  obtain ⟨_, recorded, firstValid, secondValid, cursors⟩ := same
  rw [mem_added _ _ _ _ _ firstValid, mem_added _ _ _ _ _ secondValid,
    mem_failed _ _ _ _ _ firstValid, mem_failed _ _ _ _ _ secondValid]
  by_cases scheduled : Scheduled plan date
  · simp only [cursors alive date scheduled, recorded, and_self]
  · simp [scheduled]

theorem same_step (plan : Plan) (first second : State) (call : Call)
    (same : Same plan first second) (nowValid : call.now.date.Valid) :
    Same plan (step plan first call) (step plan second call) := by
  have whole := same
  obtain ⟨alives, recorded, firstValid, secondValid, cursors⟩ := same
  cases alive : first.alive
  case false =>
    rw [step_dead _ _ _ alive, step_dead _ _ _ (alives ▸ alive)]
    exact whole
  have alive' : second.alive = true := alives ▸ alive
  have sweeps := same_sweeps plan first second call whole alive
  have clean : (sweep plan first.recorded call.accepts first.cursor call.now).failed = [] ↔
      (sweep plan second.recorded call.accepts second.cursor call.now).failed = [] := by
    simp only [List.eq_nil_iff_forall_not_mem, (sweeps _).2]
  have retires : (step plan first call).alive = (step plan second call).alive := by
    rw [Bool.eq_iff_iff, ← Bool.not_eq_false, ← Bool.not_eq_false, step_alive _ _ _ alive,
      step_alive _ _ _ alive', retires_iff _ _ _ _ _ firstValid,
      retires_iff _ _ _ _ _ secondValid, clean]
  refine ⟨retires, fun date => ?_, cursor_valid _ _ _ firstValid nowValid,
    cursor_valid _ _ _ secondValid nowValid, fun stays date scheduled => ?_⟩
  · rw [step_recorded _ _ _ alive, step_recorded _ _ _ alive', List.mem_append, List.mem_append,
      recorded, (sweeps date).1]
  have covered : Covered plan first.recorded call.accepts first.cursor call.now date ↔
      Covered plan second.recorded call.accepts second.cursor call.now date := by
    unfold Covered Passes
    constructor
    all_goals intro ⟨upTo, passing⟩
    all_goals refine ⟨upTo, fun other known after low => ?_⟩
    · rw [← recorded]
      exact passing other known ((cursors alive other known).mpr after) low
    · rw [recorded]
      exact passing other known ((cursors alive other known).mp after) low
  rw [after_iff plan first call alive firstValid stays date scheduled,
    after_iff plan second call alive' secondValid (retires ▸ stays) date scheduled,
    cursors alive date scheduled, covered]

theorem same_run (plan : Plan) (first second : State) (calls : List Call)
    (same : Same plan first second) (valid : ∀ call ∈ calls, call.now.date.Valid) :
    Same plan (run plan first calls) (run plan second calls) := by
  induction calls generalizing first second with
  | nil => exact same
  | cons call rest step_ =>
    exact step_ _ _ (same_step _ _ _ _ same (valid call (List.mem_cons_self ..)))
      fun other member => valid other (List.mem_cons_of_mem _ member)

/-- A call is absorbed by a later call that gives the same answers. -/
private theorem same_absorb (plan : Plan) (state : State) (early last : Call)
    (valid : state.cursor.Valid) (earlyValid : early.now.date.Valid)
    (lastValid : last.now.date.Valid) (answers : early.accepts = last.accepts)
    (notLater : early.now.date.number ≤ last.now.date.number) :
    Same plan (step plan (step plan state early) last) (step plan state last) := by
  have bothValid := cursor_valid plan _ last (cursor_valid plan state early valid earlyValid)
    lastValid
  have onceValid := cursor_valid plan state last valid lastValid
  cases alive : state.alive
  case false =>
    rw [step_dead _ _ _ alive, step_dead _ _ _ alive]
    exact same_refl _ _ valid
  cases stays : (step plan state early).alive
  case false =>
    have retired := (step_alive _ _ _ alive).mp stays
    obtain ⟨⟨stop, ending, arrived⟩, clean⟩ := (retires_iff _ _ _ _ _ valid).mp retired
    have reached : ∀ date, Scheduled plan date → date.number ≤ early.now.date.number := by
      intro date scheduled
      have open_ := scheduled.2
      rw [ending] at open_
      simp only [pastEnd, decide_eq_false_iff_not] at open_
      omega
    have lastClean : (sweep plan state.recorded last.accepts state.cursor last.now).failed = [] := by
      rw [List.eq_nil_iff_forall_not_mem]
      intro date failed
      obtain ⟨scheduled, after, _, unknown, rejected⟩ :=
        (mem_failed _ _ _ _ _ valid _).mp failed
      have before := (mem_failed plan state.recorded early.accepts state.cursor early.now valid
        date).mpr ⟨scheduled, after, reached date scheduled, unknown, answers ▸ rejected⟩
      rw [clean] at before
      exact absurd before (List.not_mem_nil)
    have dies : (step plan state last).alive = false :=
      (step_alive _ _ _ alive).mpr
        ((retires_iff _ _ _ _ _ valid).mpr ⟨⟨stop, ending, by omega⟩, lastClean⟩)
    rw [step_dead _ _ _ stays] at bothValid ⊢
    refine ⟨by rw [stays, dies], fun date => ?_, bothValid, onceValid, fun impossible => by
      rw [stays] at impossible
      contradiction⟩
    rw [mem_step _ _ _ alive valid, mem_step _ _ _ alive valid, answers]
    constructor
    all_goals rintro (known | ⟨scheduled, after, upTo, accepted⟩)
    · exact .inl known
    · exact .inr ⟨scheduled, after, by omega, accepted⟩
    · exact .inl known
    · exact .inr ⟨scheduled, after, reached date scheduled, accepted⟩
  have nextValid := cursor_valid plan state early valid earlyValid
  have after := after_iff plan state early alive valid stays
  have records : ∀ date, date ∈ (step plan (step plan state early) last).recorded ↔
      date ∈ (step plan state last).recorded := by
    intro date
    rw [mem_step _ _ _ stays nextValid, mem_step _ _ _ alive valid,
      mem_step _ _ _ alive valid, answers]
    constructor
    · rintro ((known | ⟨scheduled, from_, upTo, accepted⟩) | ⟨scheduled, from_, upTo, accepted⟩)
      · exact .inl known
      · exact .inr ⟨scheduled, from_, by omega, accepted⟩
      · exact .inr ⟨scheduled, ((after date scheduled).mp from_).1, upTo, accepted⟩
    · rintro (known | ⟨scheduled, from_, upTo, accepted⟩)
      · exact .inl (.inl known)
      by_cases beyond : (step plan state early).cursor.number < date.number
      · exact .inr ⟨scheduled, beyond, upTo, accepted⟩
      have covered : Covered plan state.recorded early.accepts state.cursor early.now date := by
        apply Classical.byContradiction
        intro uncovered
        exact beyond ((after date scheduled).mpr ⟨from_, uncovered⟩)
      exact .inl (.inr ⟨scheduled, from_, covered.1, accepted⟩)
  have passes : ∀ date, Passes (step plan state early).recorded last.accepts date ↔
      Passes state.recorded last.accepts date := by
    intro date
    unfold Passes
    rw [mem_step _ _ _ alive valid, answers]
    constructor
    · rintro ((known | added) | accepted)
      · exact .inl known
      · exact .inr added.2.2.2
      · exact .inr accepted
    · rintro (known | accepted)
      · exact .inl (.inl known)
      · exact .inr accepted
  have clean : (sweep plan (step plan state early).recorded last.accepts
        (step plan state early).cursor last.now).failed = [] ↔
      (sweep plan state.recorded last.accepts state.cursor last.now).failed = [] := by
    simp only [List.eq_nil_iff_forall_not_mem]
    constructor
    · intro none_ date failed
      obtain ⟨scheduled, from_, upTo, unknown, rejected⟩ :=
        (mem_failed _ _ _ _ _ valid _).mp failed
      have beyond : (step plan state early).cursor.number < date.number := by
        refine (after date scheduled).mpr ⟨from_, fun covered => ?_⟩
        rcases covered.2 date scheduled from_ (Int.le_refl _) with known | accepted
        · exact unknown known
        · rw [answers, rejected] at accepted
          contradiction
      refine none_ date ((mem_failed _ _ _ _ _ nextValid _).mpr
        ⟨scheduled, beyond, upTo, fun stored => ?_, rejected⟩)
      rcases (passes date).mp (.inl stored) with known | accepted
      · exact unknown known
      · rw [rejected] at accepted
        contradiction
    · intro none_ date failed
      obtain ⟨scheduled, from_, upTo, unknown, rejected⟩ :=
        (mem_failed _ _ _ _ _ nextValid _).mp failed
      exact none_ date ((mem_failed _ _ _ _ _ valid _).mpr
        ⟨scheduled, ((after date scheduled).mp from_).1, upTo,
          fun known => unknown ((mem_step _ _ _ alive valid _).mpr (.inl known)), rejected⟩)
  have retires : (step plan (step plan state early) last).alive =
      (step plan state last).alive := by
    rw [Bool.eq_iff_iff, ← Bool.not_eq_false, ← Bool.not_eq_false, step_alive _ _ _ stays,
      step_alive _ _ _ alive, retires_iff _ _ _ _ _ nextValid, retires_iff _ _ _ _ _ valid, clean]
  refine ⟨retires, records, bothValid, onceValid, fun survives date scheduled => ?_⟩
  rw [after_iff plan _ last stays nextValid survives date scheduled,
    after_iff plan state last alive valid (retires ▸ survives) date scheduled, after date scheduled]
  constructor
  · rintro ⟨⟨from_, _⟩, uncovered⟩
    refine ⟨from_, fun covered => uncovered ⟨covered.1, fun other known beyond low => ?_⟩⟩
    exact (passes other).mpr (covered.2 other known ((after other known).mp beyond).1 low)
  · rintro ⟨from_, uncovered⟩
    refine ⟨⟨from_, fun covered => ?_⟩, fun covered => ?_⟩
    · exact uncovered ⟨by have := covered.1; omega, fun other known above low =>
        answers ▸ covered.2 other known above low⟩
    refine uncovered ⟨covered.1, fun other known above low => ?_⟩
    by_cases beyond : (step plan state early).cursor.number < other.number
    · exact (passes other).mp (covered.2 other known beyond low)
    have before : Covered plan state.recorded early.accepts state.cursor early.now other := by
      apply Classical.byContradiction
      intro missed
      exact beyond ((after other known).mpr ⟨above, missed⟩)
    exact answers ▸ before.2 other known above (Int.le_refl _)

/-- With fixed answers, calling at several times and calling once at the latest time end in states
that no later call can tell apart. -/
theorem timing_independent (plan : Plan) (state : State) (accepts : Date → Bool)
    (times : List Instant) (last : Instant) (valid : state.cursor.Valid)
    (lastValid : last.date.Valid)
    (earlier : ∀ time ∈ times, time.date.Valid ∧ time.date.number ≤ last.date.number) :
    Same plan (run plan state ((times ++ [last]).map fun time => ⟨time, accepts⟩))
      (step plan state ⟨last, accepts⟩) := by
  induction times generalizing state with
  | nil => exact same_refl _ _ (cursor_valid _ _ _ valid lastValid)
  | cons time rest step_ =>
    have first := earlier time (List.mem_cons_self ..)
    have others := fun other member => earlier other (List.mem_cons_of_mem _ member)
    refine same_trans _ _ _ _ (step_ _ (cursor_valid _ _ _ valid first.1) others) ?_
    exact same_absorb plan state ⟨time, accepts⟩ ⟨last, accepts⟩ valid first.1 lastValid rfl
      first.2

private def monthEnd : Date := ⟨2024, 1, 31⟩
private def leapDay : Date := ⟨2024, 2, 29⟩
private def example_ : Plan := ⟨.monthly, monthEnd, by decide, some leapDay⟩
private def fresh : State := ⟨[], ⟨2024, 1, 30⟩, true⟩
private def accepting : Call := ⟨⟨⟨2024, 3, 15⟩, 0⟩, fun _ => true⟩

example : Scheduled example_ leapDay := ⟨⟨1, by decide, by decide⟩, by decide⟩

example : fresh.cursor.Valid ∧ accepting.now.date.Valid := by decide

example : leapDay ∈ (step example_ (run example_ fresh []) accepting).recorded :=
  nothing_lost _ _ _ _ (by decide) rfl (by simp) (fun _ => rfl) _
    ⟨⟨1, by decide, by decide⟩, by decide⟩ (by decide) (by decide)

example : (run example_ fresh [accepting]).alive = false := by
  have dies : (step example_ fresh accepting).alive = false := by
    refine (step_alive _ _ _ rfl).mpr ((retires_iff _ _ _ _ _ (by decide)).mpr
      ⟨⟨leapDay, rfl, by decide⟩, ?_⟩)
    rw [List.eq_nil_iff_forall_not_mem]
    intro date failed
    have rejected := ((mem_failed _ _ _ _ _ (by decide) _).mp failed).2.2.2.2
    simp [accepting] at rejected
  exact dies

example : Same example_
    (run example_ fresh ((([⟨⟨2024, 2, 1⟩, 0⟩] : List Instant) ++ [accepting.now]).map
      fun time => Call.mk time accepting.accepts))
    (step example_ fresh accepting) :=
  timing_independent _ _ _ _ _ (by decide) (by decide) (by decide)

end SpendWise.PlanSweep
