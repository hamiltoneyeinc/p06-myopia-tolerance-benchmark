import OptoFormalWave2.MyopiaTolerance
import Projects.P06StaticCert

namespace Projects.P06

open OptoFormalWave2

/-
Direct bridges to unmodified upstream FormalGen (84c9d2a5) static_maps certificate:
  P06StaticFG:
    O0: c0 = lam_ref (m)
    O1: c0 = Add_t (1/m), c1 = L_lag (1/m), c2 = R_p (m), c3 = r_c (m), c4 = rho_res (1)
    O3: c0 = Phi_dose (1/m), c1 = S_coh (1), c2 = U_hi (1)
-/

/-- Bridge 1 (Exact Static Output Identity on FormalGen Candidate):
    FormalGen's composed 2-map Candidate outputs match OptoFormalWave2's exact area-weighted
    defocus dose, asymptotic coherent Strehl ratio, and upper coherent amplitude envelope. -/
theorem bridge_p06_candidate_matches_wave2
    (p : P06StaticFG.LeanStaticComposition.O0) (x : P06StaticFG.LeanStaticComposition.O1) :
    let ft := concentricTreatFrac x.c3 x.c2
    (P06StaticFG.LeanStaticComposition.Candidate p x).c0 = areaWeightedDefocusDose ft x.c0 x.c1 ∧
    (P06StaticFG.LeanStaticComposition.Candidate p x).c1 = coherentStrehlAsymp ft ∧
    (P06StaticFG.LeanStaticComposition.Candidate p x).c2 = (1 - ft) + ft * x.c4 := by
  dsimp only [P06StaticFG.LeanStaticComposition.Candidate,
    P06StaticFG.LeanStaticComposition.map_0, P06StaticFG.LeanStaticComposition.map_1,
    concentricTreatFrac, areaWeightedDefocusDose, coherentStrehlAsymp]
  exact ⟨rfl, rfl, rfl⟩

/-- Bridge 2 (Accommodative-Lag Sign-Flip Directly on FormalGen's Candidate):
    For any valid FormalGen state with R_p > r_c (so f_t > 0), FormalGen's emitted retinal
    defocus dose Phi_dose stays strictly myopic (> 0) iff L_lag < Add_t and flips strictly
    hyperopic (< 0) iff Add_t < L_lag. -/
theorem bridge_p06_lag_sign_flip_iff
    (p : P06StaticFG.LeanStaticComposition.O0) (x : P06StaticFG.LeanStaticComposition.O1)
    (hx : P06StaticFG.LeanStaticComposition.ValidO1 p x)
    (hopen : x.c3 < x.c2) :
    (0 < (P06StaticFG.LeanStaticComposition.Candidate p x).c0 ↔ x.c1 < x.c0) ∧
    ((P06StaticFG.LeanStaticComposition.Candidate p x).c0 < 0 ↔ x.c0 < x.c1) := by
  simp only [P06StaticFG.LeanStaticComposition.ValidO1] at hx
  norm_num at hx
  rcases hx with ⟨_, _, _, _, _, _, _, _, _, _, hr_pos, _, _, _, _⟩
  rw [(bridge_p06_candidate_matches_wave2 p x).1]
  have hf_pos : 0 < concentricTreatFrac x.c3 x.c2 := by
    have h := concentric_treat_frac_bounds_mono x.c3 x.c3 x.c2 hr_pos le_rfl hopen
    linarith [h.2.1, h.2.2.2]
  exact accommodative_lag_sign_flip_iff (concentricTreatFrac x.c3 x.c2) x.c0 x.c1 hf_pos

/-- Bridge 3 (Coherent Strehl Penalty Directly on FormalGen's Candidate):
    For any valid FormalGen state with r_c < R_p, FormalGen's emitted asymptotic coherent Strehl
    S_coh is strictly smaller than the naive geometric carrier area fraction (1 - f_t). -/
theorem bridge_p06_coherent_strehl_below_geometric
    (p : P06StaticFG.LeanStaticComposition.O0) (x : P06StaticFG.LeanStaticComposition.O1)
    (hx : P06StaticFG.LeanStaticComposition.ValidO1 p x)
    (hopen : x.c3 < x.c2) :
    (P06StaticFG.LeanStaticComposition.Candidate p x).c1 < 1 - concentricTreatFrac x.c3 x.c2 := by
  simp only [P06StaticFG.LeanStaticComposition.ValidO1] at hx
  norm_num at hx
  rcases hx with ⟨_, _, _, _, _, _, _, _, _, _, hr_pos, _, _, _, _⟩
  rw [(bridge_p06_candidate_matches_wave2 p x).2.1]
  have h := concentric_treat_frac_bounds_mono x.c3 x.c3 x.c2 hr_pos le_rfl hopen
  have hf0 : 0 < concentricTreatFrac x.c3 x.c2 := by linarith [h.2.1, h.2.2.2]
  have hf1 : concentricTreatFrac x.c3 x.c2 < 1 := h.2.2.1
  exact (coherent_strehl_strictly_below_geometric (concentricTreatFrac x.c3 x.c2) hf0 hf1).1

/-- Bridge 4 (Pupil Dilation Dose Increase Directly on FormalGen's Candidate):
    Dilating pupil radius from R1 to R2 > R1 (with r_c <= R1) at fixed myopic Add_t > L_lag
    strictly increases FormalGen's emitted retinal defocus dose Phi_dose. -/
theorem bridge_p06_pupil_dilation_increases_dose
    (p : P06StaticFG.LeanStaticComposition.O0)
    (x1 x2 : P06StaticFG.LeanStaticComposition.O1)
    (hrc_eq : x2.c3 = x1.c3) (hAdd_eq : x2.c0 = x1.c0) (hLag_eq : x2.c1 = x1.c1)
    (hr_pos : 0 < x1.c3) (hR1 : x1.c3 ≤ x1.c2) (h12 : x1.c2 < x2.c2) (hmyop : x1.c1 < x1.c0) :
    (P06StaticFG.LeanStaticComposition.Candidate p x1).c0 <
      (P06StaticFG.LeanStaticComposition.Candidate p x2).c0 := by
  rw [(bridge_p06_candidate_matches_wave2 p x1).1, (bridge_p06_candidate_matches_wave2 p x2).1,
      hrc_eq, hAdd_eq, hLag_eq]
  have hf := (concentric_treat_frac_bounds_mono x1.c3 x1.c2 x2.c2 hr_pos hR1 h12).2.1
  exact (decentration_dose_loss (concentricTreatFrac x1.c3 x2.c2) (concentricTreatFrac x1.c3 x1.c2) x1.c0 x1.c1 hf hmyop).2

end Projects.P06
