import Mathlib
import Static
noncomputable section
namespace LeanStaticComposition
set_option maxHeartbeats 4000000
set_option linter.unusedVariables false
set_option linter.unusedTactic false
set_option linter.unreachableTactic false
set_option linter.unnecessarySeqFocus false
@[ext] structure O0 where
  c0 : ℝ
@[ext] structure O1 where
  c0 : ℝ
  c1 : ℝ
  c2 : ℝ
  c3 : ℝ
  c4 : ℝ
@[ext] structure O2 where
  c0 : ℝ
  c1 : ℝ
  c2 : ℝ
@[ext] structure O3 where
  c0 : ℝ
  c1 : ℝ
  c2 : ℝ
def ValidParameters (p : O0) : Prop := (p.c0 ≥ (4e-07 : ℝ)) ∧ (p.c0 ≤ (7e-07 : ℝ)) ∧ (p.c0 > (0 : ℝ))
def ValidO1 (p : O0) (x : O1) : Prop := (x.c0 ≥ (1.0 : ℝ)) ∧ (x.c0 ≤ (5.0 : ℝ)) ∧ (x.c1 ≥ (0.0 : ℝ)) ∧ (x.c1 ≤ (3.0 : ℝ)) ∧ (x.c2 ≥ (0.002 : ℝ)) ∧ (x.c2 ≤ (0.004 : ℝ)) ∧ (x.c3 ≥ (0.001 : ℝ)) ∧ (x.c3 ≤ (0.002 : ℝ)) ∧ (x.c4 ≥ (0.0 : ℝ)) ∧ (x.c4 ≤ (1.0 : ℝ)) ∧ (x.c3 > (0 : ℝ)) ∧ (x.c2 > (0 : ℝ)) ∧ (x.c0 > (0 : ℝ)) ∧ (x.c1 ≥ (0 : ℝ)) ∧ (x.c4 ≥ (0 : ℝ))
def ValidO2 (p : O0) (x : O2) : Prop := (x.c0 ≥ (-(2.0 : ℝ))) ∧ (x.c0 ≤ (5.0 : ℝ)) ∧ (x.c1 ≥ (0.0 : ℝ)) ∧ (x.c1 ≤ (1.0 : ℝ)) ∧ (x.c2 ≥ (0.0 : ℝ)) ∧ (x.c2 ≤ (1.0 : ℝ)) ∧ (x.c1 ≥ (0 : ℝ)) ∧ (x.c2 ≥ (0 : ℝ))
def ValidO3 (p : O0) (x : O3) : Prop := (x.c0 ≥ (-(2.0 : ℝ))) ∧ (x.c0 ≤ (5.0 : ℝ)) ∧ (x.c1 ≥ (0.0 : ℝ)) ∧ (x.c1 ≤ (1.0 : ℝ)) ∧ (x.c2 ≥ (0.0 : ℝ)) ∧ (x.c2 ≤ (1.0 : ℝ)) ∧ (x.c1 ≥ (0 : ℝ)) ∧ (x.c2 ≥ (0 : ℝ))
def map_0 (p : O0) (x : O1) : O2 := ⟨(x.c0 - x.c1), ((1 : ℝ) - ((x.c3 / x.c2) ^ (2 : ℕ))), x.c4⟩
def map_1 (p : O0) (x : O2) : O3 := ⟨(x.c1 * x.c0), (((1 : ℝ) - x.c1) ^ (2 : ℕ)), (((1 : ℝ) - x.c1) + (x.c1 * x.c2))⟩
def Candidate (p : O0) (x : O1) : O3 := (map_1 p (map_0 p x))
def FrozenReference (p : O0) (x : O1) : O3 := ⟨(((1 : ℝ) - ((x.c3 / x.c2) ^ (2 : ℕ))) * (x.c0 - x.c1)), (((1 : ℝ) - ((1 : ℝ) - ((x.c3 / x.c2) ^ (2 : ℕ)))) ^ (2 : ℕ)), (((1 : ℝ) - ((1 : ℝ) - ((x.c3 / x.c2) ^ (2 : ℕ)))) + (((1 : ℝ) - ((x.c3 / x.c2) ^ (2 : ℕ))) * x.c4))⟩
theorem defined_map_0 (p : O0) (x : O1) (hp : ValidParameters p) (hx : ValidO1 p x) : (x.c2 ≠ (0 : ℝ)) := by
  set_option maxHeartbeats 100000 in
    simp only [ValidParameters, ValidO1, ValidO2, ValidO3, map_0, map_1] at hp hx
    rcases hp with ⟨hp0, hp1, hp2⟩
    rcases hx with ⟨hx0, hx1, hx2, hx3, hx4, hx5, hx6, hx7, hx8, hx9, hx10, hx11, hx12, hx13, hx14⟩
    try simp only [ValidParameters, ValidO1, ValidO2, ValidO3, map_0, map_1]
    all_goals repeat' apply And.intro
    all_goals first
      | assumption
      | trivial
      | positivity
theorem preserves_map_0 (p : O0) (x : O1) (hp : ValidParameters p) (hx : ValidO1 p x) : ValidO2 p (map_0 p x) := by
  simp only [ValidParameters, ValidO1, ValidO2, map_0] at hp hx ⊢
  norm_num at hp hx
  rcases hx with ⟨hA_lo, hA_hi, hL_lo, hL_hi, hR_lo, hR_hi, hr_lo, hr_hi, hrh_lo, hrh_hi, hr_pos, hR_pos, hA_pos, hL_nn, hrh_nn⟩
  have hq_pos : (0 : ℝ) < x.c3 / x.c2 := div_pos hr_pos hR_pos
  have hq_le : x.c3 / x.c2 ≤ 1 := (div_le_one hR_pos).mpr (by linarith only [hr_hi, hR_lo])
  have hf_lo : (0 : ℝ) ≤ 1 - (x.c3 / x.c2) ^ (2 : ℕ) := by nlinarith only [hq_pos, hq_le]
  have hf_hi : 1 - (x.c3 / x.c2) ^ (2 : ℕ) ≤ 1 := by nlinarith only [hq_pos]
  exact ⟨by norm_num; linarith only [hA_lo, hL_hi], by norm_num; linarith only [hA_hi, hL_lo], by change (0.0 : ℝ) ≤ _; norm_num [hf_lo], by change _ ≤ (1.0 : ℝ); norm_num [hf_hi], by norm_num; linarith only [hrh_lo], by norm_num; linarith only [hrh_hi], hf_lo, hrh_nn⟩
theorem defined_map_1 (p : O0) (x : O2) (hp : ValidParameters p) (hx : ValidO2 p x) : True := by
  set_option maxHeartbeats 100000 in
    simp only [ValidParameters, ValidO1, ValidO2, ValidO3, map_0, map_1] at hp hx
    rcases hp with ⟨hp0, hp1, hp2⟩
    rcases hx with ⟨hx0, hx1, hx2, hx3, hx4, hx5, hx6, hx7⟩
    try simp only [ValidParameters, ValidO1, ValidO2, ValidO3, map_0, map_1]
    all_goals repeat' apply And.intro
    all_goals first
      | assumption
      | trivial
      | positivity
      | (norm_num at *; done)
      | (ring; done)
      | (field_simp; ring; done)
      | linarith
      | nlinarith
      | (simp only [sub_pos, Real.exp_lt_exp, neg_lt_neg_iff]; linarith)
      | (simp only [gt_iff_lt, ge_iff_le, div_mul_eq_mul_div]; first | (apply (lt_div_iff (by positivity)).2; nlinarith) | (apply (div_lt_iff (by positivity)).2; nlinarith) | (cancel_denoms; nlinarith))
      | aesop (rule_sets := [Bound, -default]) (config := { enableSimp := false, maxRuleHeartbeats := 10000 })
theorem preserves_map_1 (p : O0) (x : O2) (hp : ValidParameters p) (hx : ValidO2 p x) : ValidO3 p (map_1 p x) := by
  simp only [ValidParameters, ValidO2, ValidO3, map_1] at hp hx ⊢
  norm_num at hp hx
  rcases hx with ⟨hD_lo, hD_hi, hf_lo, hf_hi, hrh_lo, hrh_hi, hf_nn, hrh_nn⟩
  have hP_lo : (-2 : ℝ) ≤ x.c1 * x.c0 := by nlinarith only [hf_lo, hf_hi, hD_lo]
  have hP_hi : x.c1 * x.c0 ≤ 5 := by nlinarith only [hf_lo, hf_hi, hD_hi]
  have hS_lo : (0 : ℝ) ≤ (1 - x.c1) ^ (2 : ℕ) := by nlinarith only [hf_lo, hf_hi]
  have hS_hi : (1 - x.c1) ^ (2 : ℕ) ≤ 1 := by nlinarith only [hf_lo, hf_hi]
  have hU_lo : (0 : ℝ) ≤ 1 - x.c1 + x.c1 * x.c2 := by nlinarith only [hf_lo, hf_hi, hrh_lo]
  have hU_hi : 1 - x.c1 + x.c1 * x.c2 ≤ 1 := by nlinarith only [hf_lo, hf_hi, hrh_hi]
  exact ⟨by norm_num; linarith only [hP_lo], by norm_num; linarith only [hP_hi], by change (0.0 : ℝ) ≤ _; norm_num [hS_lo], by change _ ≤ (1.0 : ℝ); norm_num [hS_hi], by norm_num; linarith only [hU_lo], by norm_num; linarith only [hU_hi], hS_lo, hU_lo⟩
theorem defined_reference (p : O0) (x : O1) (hp : ValidParameters p) (hx : ValidO1 p x) : (x.c2 ≠ (0 : ℝ)) := by
  set_option maxHeartbeats 100000 in
    simp only [ValidParameters, ValidO1, ValidO2, ValidO3, map_0, map_1] at hp hx
    rcases hp with ⟨hp0, hp1, hp2⟩
    rcases hx with ⟨hx0, hx1, hx2, hx3, hx4, hx5, hx6, hx7, hx8, hx9, hx10, hx11, hx12, hx13, hx14⟩
    try simp only [ValidParameters, ValidO1, ValidO2, ValidO3, map_0, map_1]
    all_goals repeat' apply And.intro
    all_goals first
      | assumption
      | trivial
      | positivity
theorem nonempty_O1 : ∃ p : O0, ∃ x : O1, ValidParameters p ∧ ValidO1 p x := by
  refine ⟨⟨555 / 1000000000⟩, ⟨2, 1, 5 / 2000, 3 / 2000, 1 / 10⟩, ?_⟩
  norm_num [ValidParameters, ValidO1]
theorem nonempty_O2 : ∃ p : O0, ∃ x : O2, ValidParameters p ∧ ValidO2 p x := by
  set_option maxHeartbeats 100000 in
    obtain ⟨p, x, hp, hx⟩ := nonempty_O1
    exact ⟨p, map_0 p x, hp, preserves_map_0 p x hp hx⟩
theorem nonempty_O3 : ∃ p : O0, ∃ x : O3, ValidParameters p ∧ ValidO3 p x := by
  set_option maxHeartbeats 100000 in
    obtain ⟨p, x, hp, hx⟩ := nonempty_O2
    exact ⟨p, map_1 p x, hp, preserves_map_1 p x hp hx⟩
theorem units_0 : (((0 : Fin 6 → ℚ) - (![1, 0, 0, 0, 0, 0] : Fin 6 → ℚ))) = (((0 : Fin 6 → ℚ) - (![1, 0, 0, 0, 0, 0] : Fin 6 → ℚ))) := by
  set_option maxHeartbeats 100000 in
    ext i
    fin_cases i <;> norm_num
theorem units_1 : ((0 : Fin 6 → ℚ)) = (((2 : ℚ) • ((![1, 0, 0, 0, 0, 0] : Fin 6 → ℚ) - (![1, 0, 0, 0, 0, 0] : Fin 6 → ℚ)))) := by
  set_option maxHeartbeats 100000 in
    ext i
    fin_cases i <;> norm_num
theorem units_2 : ((0 : Fin 6 → ℚ)) = ((0 : Fin 6 → ℚ)) := by
  set_option maxHeartbeats 100000 in
    ext i
    fin_cases i <;> norm_num
theorem units_3 : (((0 : Fin 6 → ℚ) + ((0 : Fin 6 → ℚ) - (![1, 0, 0, 0, 0, 0] : Fin 6 → ℚ)))) = (((0 : Fin 6 → ℚ) - (![1, 0, 0, 0, 0, 0] : Fin 6 → ℚ))) := by
  set_option maxHeartbeats 100000 in
    ext i
    fin_cases i <;> norm_num
theorem units_4 : (((2 : ℚ) • (0 : Fin 6 → ℚ))) = ((0 : Fin 6 → ℚ)) := by
  set_option maxHeartbeats 100000 in
    ext i
    fin_cases i <;> norm_num
theorem units_5 : ((0 : Fin 6 → ℚ)) = (((0 : Fin 6 → ℚ) + (0 : Fin 6 → ℚ))) := by
  set_option maxHeartbeats 100000 in
    ext i
    fin_cases i <;> norm_num
theorem candidate_equals_reference (p : O0) (x : O1) (hp : ValidParameters p) (hx : ValidO1 p x) : Candidate p x = FrozenReference p x := by
  ext <;> rfl
end LeanStaticComposition

namespace LeanStaticComposition
open CategoryTheory
set_option maxHeartbeats 4000000
abbrev Parameters := {p : O0 // ValidParameters p}
theorem identity_O1 (p : O0) (x : O1) (hx : ValidO1 p x) : ValidO1 p (id x) := hx
def family_O1 : FormalGen.StaticFamily Parameters := FormalGen.StaticFamily.ofFamily (fun p => {x : O1 // ValidO1 p.val x})
theorem identity_O2 (p : O0) (x : O2) (hx : ValidO2 p x) : ValidO2 p (id x) := hx
def family_O2 : FormalGen.StaticFamily Parameters := FormalGen.StaticFamily.ofFamily (fun p => {x : O2 // ValidO2 p.val x})
theorem identity_O3 (p : O0) (x : O3) (hx : ValidO3 p x) : ValidO3 p (id x) := hx
def family_O3 : FormalGen.StaticFamily Parameters := FormalGen.StaticFamily.ofFamily (fun p => {x : O3 // ValidO3 p.val x})
def admissible_map_0 (p : O0) (hp : ValidParameters p) : {x : O1 // ValidO1 p x} → {y : O2 // ValidO2 p y} := fun x => ⟨map_0 p x.val, preserves_map_0 p x.val hp x.property⟩
theorem left_identity_map_0 (p : O0) (hp : ValidParameters p) : (admissible_map_0 p hp) ∘ id = admissible_map_0 p hp := rfl
theorem right_identity_map_0 (p : O0) (hp : ValidParameters p) : id ∘ (admissible_map_0 p hp) = admissible_map_0 p hp := rfl
def family_map_0 : family_O1 ⟶ family_O2 := FormalGen.StaticFamily.ofMap (fun p => admissible_map_0 p.val p.property)
theorem family_map_0_value (p : Parameters) (x : {x : O1 // ValidO1 p.val x}) : (family_map_0.app ⟨p⟩ x).val = map_0 p.val x.val := rfl
def admissible_map_1 (p : O0) (hp : ValidParameters p) : {x : O2 // ValidO2 p x} → {y : O3 // ValidO3 p y} := fun x => ⟨map_1 p x.val, preserves_map_1 p x.val hp x.property⟩
theorem left_identity_map_1 (p : O0) (hp : ValidParameters p) : (admissible_map_1 p hp) ∘ id = admissible_map_1 p hp := rfl
theorem right_identity_map_1 (p : O0) (hp : ValidParameters p) : id ∘ (admissible_map_1 p hp) = admissible_map_1 p hp := rfl
def family_map_1 : family_O2 ⟶ family_O3 := FormalGen.StaticFamily.ofMap (fun p => admissible_map_1 p.val p.property)
theorem family_map_1_value (p : Parameters) (x : {x : O2 // ValidO2 p.val x}) : (family_map_1.app ⟨p⟩ x).val = map_1 p.val x.val := rfl
def candidate_family : family_O1 ⟶ family_O3 := family_map_0 ≫ family_map_1
theorem candidate_family_value (p : Parameters) (x : {x : O1 // ValidO1 p.val x}) : (candidate_family.app ⟨p⟩ x).val = Candidate p.val x.val := by
  simp only [candidate_family, NatTrans.comp_app, types_comp_apply, family_map_0_value, family_map_1_value, Candidate]
def reference_family : family_O1 ⟶ family_O3 := FormalGen.StaticFamily.ofMap (fun p x => ⟨FrozenReference p.val x.val, by
  rw [← candidate_equals_reference p.val x.val p.property x.property]
  rw [← candidate_family_value p x]
  exact (candidate_family.app ⟨p⟩ x).property⟩)
theorem family_commutes : candidate_family = reference_family := by
  apply NatTrans.ext
  funext p x
  apply Subtype.ext
  change (candidate_family.app ⟨p.as⟩ x).val = FrozenReference p.as.val x.val
  rw [candidate_family_value]
  exact candidate_equals_reference p.as.val x.val p.as.property x.property
theorem composition_associative {A B C D : Type} (f : A → B) (g : B → C) (h : C → D) : (h ∘ g) ∘ f = h ∘ (g ∘ f) := rfl
end LeanStaticComposition

#print axioms LeanStaticComposition.ValidParameters
#print axioms LeanStaticComposition.ValidO1
#print axioms LeanStaticComposition.ValidO2
#print axioms LeanStaticComposition.ValidO3
#print axioms LeanStaticComposition.map_0
#print axioms LeanStaticComposition.map_1
#print axioms LeanStaticComposition.Candidate
#print axioms LeanStaticComposition.FrozenReference
#print axioms LeanStaticComposition.defined_map_0
#print axioms LeanStaticComposition.preserves_map_0
#print axioms LeanStaticComposition.defined_map_1
#print axioms LeanStaticComposition.preserves_map_1
#print axioms LeanStaticComposition.defined_reference
#print axioms LeanStaticComposition.nonempty_O1
#print axioms LeanStaticComposition.nonempty_O2
#print axioms LeanStaticComposition.nonempty_O3
#print axioms LeanStaticComposition.units_0
#print axioms LeanStaticComposition.units_1
#print axioms LeanStaticComposition.units_2
#print axioms LeanStaticComposition.units_3
#print axioms LeanStaticComposition.units_4
#print axioms LeanStaticComposition.units_5
#print axioms LeanStaticComposition.candidate_equals_reference
#print axioms LeanStaticComposition.Parameters
#print axioms LeanStaticComposition.identity_O1
#print axioms LeanStaticComposition.family_O1
#print axioms LeanStaticComposition.identity_O2
#print axioms LeanStaticComposition.family_O2
#print axioms LeanStaticComposition.identity_O3
#print axioms LeanStaticComposition.family_O3
#print axioms LeanStaticComposition.admissible_map_0
#print axioms LeanStaticComposition.left_identity_map_0
#print axioms LeanStaticComposition.right_identity_map_0
#print axioms LeanStaticComposition.family_map_0
#print axioms LeanStaticComposition.family_map_0_value
#print axioms LeanStaticComposition.admissible_map_1
#print axioms LeanStaticComposition.left_identity_map_1
#print axioms LeanStaticComposition.right_identity_map_1
#print axioms LeanStaticComposition.family_map_1
#print axioms LeanStaticComposition.family_map_1_value
#print axioms LeanStaticComposition.candidate_family
#print axioms LeanStaticComposition.candidate_family_value
#print axioms LeanStaticComposition.reference_family
#print axioms LeanStaticComposition.family_commutes
#print axioms LeanStaticComposition.composition_associative
#print axioms FormalGen.StaticFamily.ofMap_id
#print axioms FormalGen.StaticFamily.ofMap_comp
#print axioms FormalGen.StaticFamily.ofMap_eq
#print axioms FormalGen.StaticFamily.product_fiber
#print axioms FormalGen.StaticFamily.copy
#print axioms FormalGen.StaticFamily.discard
#print axioms FormalGen.StaticFamily.monoidal
#print axioms FormalGen.StaticFamily.symmetric
