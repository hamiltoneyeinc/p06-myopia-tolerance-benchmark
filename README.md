# Formal Optical-Tolerance and Treatment-Zone Defocus Bounds for Myopia-Control Lenses

> **Status: Preprint — not yet peer reviewed.** All formal Lean 4 theorems verify mathematical properties of the stated optical/physical models (`[propext, Classical.choice, Quot.sound]` only); numerical solvers and modeled witnesses are not clinical prescribing directives or regulatory clearances.

**Author:** Christopher Hamilton, O.D. (`christopherhamiltonresearch@gmail.com`)  

## Verified Key Findings (Strictly Physical Optics — Zero Clinical Efficacy Claims)
- **Unmodified FormalGen Static Proof Artifact (`84c9d2a5`):** 27 Lean 4.12.0 theorems and 53 audited declarations (`accepted = True`, zero `sorry`, standard axioms only).
- **Direct Lean Bridges & `OptoFormalWave2.MyopiaTolerance` (11 audited theorems):** Proves concentric pupil-dilation monotonicity and photopic blackout (`f_t = 0` at `R_p <= r_c`), exact accommodative-lag sign-flip equivalence (`Phi_dose > 0` iff `L_lag < Add_t`), decentration dose-loss bounds, and the coherent-optics Strehl penalty (`(1 - f_t)^2 < 1 - f_t`).
- **Independent 2D Scalar Fourier Wave-Optics Benchmark (`lambda = 555 nm`, `bwrap` sandbox):**
  - Parseval energy conservation `2.83e-16`; active phase-disable recovery `7.15x`; uniform `r = 2.0` 3-grid MTF(15 cpd) convergence (`64 -> 128 -> 256`): `p = 1.928`, fine Celik GCI `0.0743%`, `AR = 0.9983`.
  - **Coherent Strehl Falsification of Geometric `(1 - f)`:** At `5.0 mm` pupil (`f_t = 0.640`), DF-CL Fourier Strehl is `0.1397` (tracking Lean's coherent `0.1296` and `2.58x` lower than geometric `0.36`).
  - **DF-CL (`+2.00 D`) vs. Hexagonal LA-Spec (`+3.50 D`):** Centered LA-Spec preserves `2.39x` higher distance MTF(15 cpd) (`0.674` vs `0.282`) and resists hyperopic sign flip at `2.5 D` lag (`+0.169 D` vs `-0.320 D`), whereas coaxial DF-CL generates a sharper coherent secondary peak at `+2.00 D` (`MTF = 0.451`).
  - **Opposite Decentration vs. Frame-Slip Dynamics:** `2.0 mm` lateral shift reduces DF-CL treatment area by `-57.4%` (`0.641 -> 0.273`) while *increasing* LA-Spec treatment area by `+77.2%` (`0.172 -> 0.305`).

---

## Commercial R&D Benchmark Pack & Licensing Inquiries

- **Myopia-Control Optical Tolerance Benchmark Pack:** Versioned synthetic wave-optics tolerance sweep and MTF scoring corpus for internal lens R&D evaluation ($2,000 evaluation / $6,000/yr organization license; optical tolerance metrics only—not a clinical efficacy claim). See `LICENSE-COMMERCIAL.md`.
- **Inquiries:** `christopherhamiltonresearch@gmail.com`.
