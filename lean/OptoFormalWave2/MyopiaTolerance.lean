import Mathlib.Analysis.Complex.Basic
import Mathlib.Tactic

namespace OptoFormalWave2

noncomputable section

/-- Open-pupil treatment-zone area fraction for a concentric dual-focus lens with clear central
    carrier radius r_c > 0 inside pupil radius R_p >= r_c: f_t(r_c, R_p) = 1 - (r_c / R_p)^2. -/
def concentricTreatFrac (r_c R_p : ℝ) : ℝ := 1 - (r_c / R_p) ^ 2

/-- Piecewise physical concentric treatment-zone area fraction across ALL positive pupil radii R_p > 0:
    identically 0 when R_p <= r_c (photopic blackout), and 1 - (r_c / R_p)^2 when R_p > r_c. -/
def physicalConcentricTreatFrac (r_c R_p : ℝ) : ℝ :=
  if R_p ≤ r_c then 0 else 1 - (r_c / R_p) ^ 2

/-- Photopic Blackout & Open-Pupil Bridge Theorem:
    (1) For EVERY positive pupil radius 0 < R_p <= r_c, physicalConcentricTreatFrac vanishes identically.
    (2) For EVERY R_p > r_c, physicalConcentricTreatFrac agrees identically with FormalGen's concentricTreatFrac. -/
theorem physical_photopic_blackout_and_bridge (r_c R_p : ℝ) :
    (R_p ≤ r_c → physicalConcentricTreatFrac r_c R_p = 0) ∧
    (r_c < R_p → physicalConcentricTreatFrac r_c R_p = concentricTreatFrac r_c R_p) := by
  unfold physicalConcentricTreatFrac concentricTreatFrac
  constructor
  · intro h; simp [h]
  · intro h; simp [not_le.mpr h]

/-- Area-weighted net myopic retinal defocus dose (D): Phi = f_t * (Add_t - L_lag).
    Positive values indicate net myopic defocus; negative values indicate hyperopic defocus. -/
def areaWeightedDefocusDose (f_t Add_t L_lag : ℝ) : ℝ := f_t * (Add_t - L_lag)

/-- Asymptotic coherent-optics on-axis distance Strehl ratio when pupil fraction f_t is
    strongly defocused (orthogonal treatment field) and 1 - f_t is in focus: S_coh = (1 - f_t)^2. -/
def coherentStrehlAsymp (f_t : ℝ) : ℝ := (1 - f_t) ^ 2

/-- Concentric Pupil-Gating Bounds & Strict Monotonicity Theorem (two-zone unbounded ring r > r_c):
    For 0 < r_c <= R_1 < R_2, f_t lies in [0, 1) and increases strictly with pupil dilation R_p.
    At the photopic blackout boundary R_p = r_c, f_t = 0 identically. -/
theorem concentric_treat_frac_bounds_mono (r_c R_1 R_2 : ℝ)
    (hrc : 0 < r_c) (hR1 : r_c ≤ R_1) (h12 : R_1 < R_2) :
    0 ≤ concentricTreatFrac r_c R_1 ∧
    concentricTreatFrac r_c R_1 < concentricTreatFrac r_c R_2 ∧
    concentricTreatFrac r_c R_2 < 1 ∧
    concentricTreatFrac r_c r_c = 0 := by
  have hR1p : 0 < R_1 := hrc.trans_le hR1
  have hR2p : 0 < R_2 := hR1p.trans h12
  have hq1 : r_c / R_1 ≤ 1 := (div_le_one hR1p).mpr hR1
  have hq1_pos : 0 < r_c / R_1 := div_pos hrc hR1p
  have hq2_pos : 0 < r_c / R_2 := div_pos hrc hR2p
  have hq_lt : r_c / R_2 < r_c / R_1 := div_lt_div_of_pos_left hrc hR1p h12
  unfold concentricTreatFrac
  refine ⟨?_, ?_, ?_, ?_⟩
  · nlinarith only [hq1, hq1_pos]
  · nlinarith only [hq_lt, hq1_pos, hq2_pos]
  · nlinarith only [hq2_pos]
  · rw [div_self hrc.ne']; ring

/-- Accommodative-Lag Sign-Flip Equivalence Theorem:
    For any positive treatment pupil fraction f_t > 0:
    (1) delivered treatment-zone defocus is strictly myopic (> 0) iff L_lag < Add_t;
    (2) delivered treatment-zone defocus flips strictly hyperopic (< 0) iff Add_t < L_lag. -/
theorem accommodative_lag_sign_flip_iff (f_t Add_t L_lag : ℝ) (hf : 0 < f_t) :
    (0 < areaWeightedDefocusDose f_t Add_t L_lag ↔ L_lag < Add_t) ∧
    (areaWeightedDefocusDose f_t Add_t L_lag < 0 ↔ Add_t < L_lag) := by
  unfold areaWeightedDefocusDose
  constructor
  · constructor
    · intro h
      have hsub : 0 < Add_t - L_lag := (mul_pos_iff_of_pos_left hf).mp h
      linarith
    · intro h
      exact mul_pos hf (sub_pos.mpr h)
  · constructor
    · intro h
      have hsub : Add_t - L_lag < 0 := by
        by_contra hge
        push_neg at hge
        have : 0 ≤ f_t * (Add_t - L_lag) := mul_nonneg hf.le hge
        linarith
      linarith
    · intro h
      exact mul_neg_of_pos_of_neg hf (sub_neg.mpr h)

/-- Coherent-Optics Strehl Penalty Theorem (Strictly Stronger Than Geometric Area Fraction):
    For any interior treatment fraction 0 < f_t < 1, asymptotic coherent distance Strehl
    (1 - f_t)^2 is strictly less than the naive geometric area fraction (1 - f_t), with exact gap
    (1 - f_t) - (1 - f_t)^2 = f_t * (1 - f_t) > 0. -/
theorem coherent_strehl_strictly_below_geometric (f_t : ℝ) (h0 : 0 < f_t) (h1 : f_t < 1) :
    coherentStrehlAsymp f_t < 1 - f_t ∧
    (1 - f_t) - coherentStrehlAsymp f_t = f_t * (1 - f_t) := by
  unfold coherentStrehlAsymp
  constructor
  · nlinarith only [h0, h1]
  · ring

/-- Exact Two-Sided Complex-Norm Coherent Amplitude Envelope:
    For any treatment pupil fraction f_t ∈ [0, 1] and complex defocused treatment-zone amplitude
    u_t : ℂ with ‖u_t‖ ≤ rho, the total complex on-axis pupil field U_0 = (1 - f_t) + f_t * u_t
    satisfies max(0, (1 - f_t) - f_t * rho) ≤ ‖U_0‖ ≤ (1 - f_t) + f_t * rho. -/
theorem coherent_amplitude_envelope (f_t rho : ℝ) (u_t : ℂ)
    (hf0 : 0 ≤ f_t) (hf1 : f_t ≤ 1) (hu : ‖u_t‖ ≤ rho) :
    max 0 ((1 - f_t) - f_t * rho) ≤ ‖((1 - f_t : ℝ) : ℂ) + (f_t : ℂ) * u_t‖ ∧
    ‖((1 - f_t : ℝ) : ℂ) + (f_t : ℂ) * u_t‖ ≤ (1 - f_t) + f_t * rho := by
  have h1mf : 0 ≤ 1 - f_t := sub_nonneg.mpr hf1
  have hnorm_c : ‖((1 - f_t : ℝ) : ℂ)‖ = 1 - f_t := by
    rw [Complex.norm_real, Real.norm_of_nonneg h1mf]
  have hnorm_fu : ‖(f_t : ℂ) * u_t‖ ≤ f_t * rho := by
    rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg hf0]
    exact mul_le_mul_of_nonneg_left hu hf0
  constructor
  · apply max_le (norm_nonneg _)
    have htri : ‖((1 - f_t : ℝ) : ℂ)‖ ≤
        ‖((1 - f_t : ℝ) : ℂ) + (f_t : ℂ) * u_t‖ + ‖-((f_t : ℂ) * u_t)‖ := by
      simpa using norm_add_le (((1 - f_t : ℝ) : ℂ) + (f_t : ℂ) * u_t) (-((f_t : ℂ) * u_t))
    rw [hnorm_c, norm_neg] at htri
    linarith
  · calc
      ‖((1 - f_t : ℝ) : ℂ) + (f_t : ℂ) * u_t‖
          ≤ ‖((1 - f_t : ℝ) : ℂ)‖ + ‖(f_t : ℂ) * u_t‖ := norm_add_le _ _
      _ ≤ (1 - f_t) + f_t * rho := by linarith

/-- Decentration / Frame-Slip Dose-Loss Theorem:
    When decentration or frame slip lowers effective treatment pupil fraction from f_0 to f_slip < f_0
    under net myopic defocus (L_lag < Add_t), area-weighted myopic dose drops strictly by
    (f_0 - f_slip) * (Add_t - L_lag) > 0. -/
theorem decentration_dose_loss (f_0 f_slip Add_t L_lag : ℝ)
    (hslip : f_slip < f_0) (hmyop : L_lag < Add_t) :
    areaWeightedDefocusDose f_0 Add_t L_lag - areaWeightedDefocusDose f_slip Add_t L_lag =
      (f_0 - f_slip) * (Add_t - L_lag) ∧
    areaWeightedDefocusDose f_slip Add_t L_lag < areaWeightedDefocusDose f_0 Add_t L_lag := by
  unfold areaWeightedDefocusDose
  constructor
  · ring
  · nlinarith only [hslip, hmyop]

/-- Concrete 5.0 mm Pupil Concentric Dual-Focus Witness (r_c = 1.5 mm, R_p = 2.5 mm):
    Exact treatment fraction f_t = 16/25 (0.64), coherent Strehl = 81/625 (0.1296 < 0.13),
    less than half the geometric area fraction 9/25 (0.36). -/
theorem witness_5mm_dual_focus_strehl :
    concentricTreatFrac (3 / 2000) (5 / 2000) = 16 / 25 ∧
    coherentStrehlAsymp (concentricTreatFrac (3 / 2000) (5 / 2000)) = 81 / 625 ∧
    coherentStrehlAsymp (concentricTreatFrac (3 / 2000) (5 / 2000)) < 13 / 100 := by
  unfold concentricTreatFrac coherentStrehlAsymp
  norm_num

end
end OptoFormalWave2
