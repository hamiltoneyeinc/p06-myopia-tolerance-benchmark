#import "opto_paper.typ": opto_paper, R

#let data = json("../evidence/results.json")

#show: opto_paper.with(
  title: "Formal Optical-Tolerance and Treatment-Zone Defocus Bounds for Myopia-Control Lenses",
  header_title: "Myopia-Control Optical Tolerance & Treatment-Zone Defocus Bounds",
  subtitle: "Machine-Checked Pupil-Gating, Accommodative-Lag Sign-Flip, and Coherent Strehl Laws Benchmarked by Discrete 2D Fourier Wave Optics",
  authors: ("Christopher Hamilton, O.D.",),
  affiliations: ("Hamilton Eye, Brandon, Florida, USA", "christopherhamiltonresearch@gmail.com"),
  date: "December 9, 2026",
  keywords: (
    "myopia control optics",
    "dual-focus contact lenses",
    "micro-lenslet spectacles",
    "Fourier optics",
    "modulation transfer function",
    "accommodative lag",
    "FormalGen",
    "Lean 4",
  ),
  abstract: [
    Optical myopia-control designs—such as concentric dual-focus soft contact lenses (DF-CLs) and micro-lenslet spectacle arrays—are intended to provide distance correction alongside relative plus power wherever treatment zones are sampled by the pupil. Under variable pediatric viewing conditions, sampled treatment overlap and retinal image contrast change with pupil diameter, lateral displacement, and near accommodative lag. Strictly framed as a *bench-testable physical optics tolerance benchmark* (making no claims about human axial-growth biology), we combine unmodified upstream FormalGen (Lean 4.12.0 + Mathlib, zero `sorry`, standard Lean axioms only; Marom & Buehler, 2026) with a discrete 2D float64 JAX scalar Fourier wave-optics simulator at $lambda = 555$ nm. FormalGen machine-checks a two-stage static composition (#R(data, "fg_static_theorems") theorems, #R(data, "fg_static_axioms_audited") audited declarations) linking carrier radius $r_c$, pupil radius $R_p in [2.0, 4.0]$ mm, treatment add $"Add"_t$, accommodative lag $L_"lag"$, and residual defocused field bound $rho_"res"$ to annular treatment area fraction $f_t$, a *signed, area-weighted treatment-zone defocus metric* $Phi_"dose" = f_t ("Add"_t - L_"lag")$, and the asymptotic coherent on-axis intensity limit $S_"coh" = (1 - f_t)^2$. Companion Lean modules (#R(data, "total_custom_theorems") theorems, standard axioms only) prove single-ring two-zone pupil-dilation monotonicity ($r > r_c$, with zero centered treatment overlap $f_t = 0$ whenever $R_p lt.eq r_c$), exact treatment-zone lag sign-flip equivalence (for $f_t > 0$, $Phi_"dose" > 0$ *if and only if* $L_"lag" < "Add"_t$, flipping hyperopic when $L_"lag" > "Add"_t$), conditional overlap-loss bounds, and the strict ordering $(1 - f_t)^2 < 1 - f_t$ for all $0 < f_t < 1$. We compare two specific synthetic exit-pupil-plane phase masks at $lambda = 555$ nm: a single-annulus DF-CL (`3.0–5.0 mm` `+2.00 D` ring between two distance zones) and a DIMS-inspired synthetic circular-lenslet mask (`LA-Spec`: `1.0 mm` circular `+3.50 D` lenslets on a `1.4 mm` hexagonal lattice outside a synthetic `3.0 mm` central clear zone—distinct from physical spectacles at ≈12 mm back vertex distance with a ≈9 mm clear zone, and not modeling aspherical HAL lenslets). Across unitary $4 times$ zero-padded FFT runs (Parseval residual #R(data, "parseval_max_err"), `128×128` phase-disable recovery #R(data, "phase_recovery_ratio")×, DF-CL `64 → 128 → 256` distance MTF(15 cpd) convergence $p =$ #R(data, "df_p_obs"), fine Celik GCI #R(data, "df_gci_fine_pct")%), centered $5.0$ mm DF-CL Fourier distance Strehl is #R(data, "df_5mm_strehl_fourier") (tracking the exact continuous coherent limit #R(data, "df_5mm_scoh_exact") and equal to 38.8% of the geometric carrier fraction #R(data, "df_5mm_geom_exact"), or #R(data, "df_5mm_geom_over_fourier")× below it). Between these two configurations (which differ simultaneously in fill fraction `0.640` vs. `0.169`, add `+2.00` vs. `+3.50 D`, and zone geometry), centered LA-Spec yields #R(data, "la_over_df_mtf15_ratio")× the distance MTF(15 cpd) (#R(data, "la_5mm_mtf15") vs. #R(data, "df_5mm_mtf15")), whereas DF-CL produces a sharp secondary through-focus MTF(15 cpd) peak at +#R(data, "df_sec_peak_D") D (#R(data, "df_sec_peak_mtf15") vs. LA-Spec's sampled global MTF(15 cpd) feature of #R(data, "la_sec_peak_mtf15") at +#R(data, "la_sec_peak_D") D). Under $2.5$ D modeled lag, the LA-Spec treatment lenslets remain myopically defocused (+#R(data, "lag_2p5_la_dose") D treatment-zone metric) while the DF-CL treatment ring flips hyperopic (#R(data, "lag_2p5_df_dose") D; both distance carriers remain $-2.50$ D hyperopically defocused). A $2.0$ mm lateral $+x$ pupil-mask translation cuts DF-CL treatment overlap by #R(data, "df_dec_drop_pct")% ($-36.8$ pp: #R(data, "df_dec0_ft") → #R(data, "df_dec2_ft")) while increasing LA-Spec overlap by +#R(data, "la_dec_gain_pct")% ($+13.3$ pp: #R(data, "la_dec0_ft") → #R(data, "la_dec2_ft")).
  ],
  epistemic_note: [
    Lean 4 proves exact algebraic two-zone pupil-gating monotonicity ($r > r_c$), treatment-zone lag sign-flip equivalence ($f_t > 0$), conditional overlap-loss bounds, and coherent-versus-geometric intensity ordering under the declared equations. Discrete 2D scalar Fourier optics simulations benchmark two idealized monochromatic ($555$ nm) synthetic exit-pupil phase masks—including a synthetic `3.0 mm` clear-zone circular-lenslet mask that does not model spectacle vertex distance, gaze obliquity, or aspherical HAL lenslets. Neither establishes clinical myopia-progression efficacy or axial-elongation rates: biological growth signaling is outside scope, and physical optical-bench PSF/MTF measurements in a model eye are required for manufactured lenses.
  ],
)

= Introduction

Randomized clinical trials have established that commercial concentric dual-focus soft contact lenses (e.g., alternating-annulus MiSight; Chamberlain et al., 2019) and micro-lenslet spectacle lenses—including Defocus Incorporated Multiple Segments (DIMS; Lam et al., 2020) and Highly Aspherical Lenslets (HAL; Bao et al., 2022)—slow childhood myopia progression relative to single-vision controls, providing clinical motivation for optical myopia-control design alongside experimental defocus-regulation studies (Wallman & Winawer, 2004). Those trials evaluate clinical endpoints of specific commercial devices rather than isolating a single biological mechanism or equating all optical masks. Comparing competing pupil-plane lens geometries prior to bench prototyping requires an objective, falsifiable *physical optics tolerance benchmark*: how do sampled treatment-zone pupil overlap, treatment-zone defocus sign, and distance retinal image contrast behave across pediatric pupil diameters ($3$–$6$ mm), lateral pupil-to-lens displacements ($0$–$2$ mm), and near accommodative lags ($0$–$2.5$ D)?

Rather than positing unverified biological eye-growth differential equations, we restrict our analysis strictly to verifiable physical optics. Using unmodified upstream FormalGen (Marom & Buehler, 2026) in Lean 4.12.0, we prove exact algebraic laws for two-zone pupil gating, treatment-zone lag sign flip, and asymptotic coherent on-axis Strehl attenuation, and then benchmark a single-annulus DF-CL mask and a DIMS-inspired synthetic circular-lenslet mask using a discrete 2D scalar Fourier wave-optics simulator.

= Machine-Checked Optical Tolerance Theorems (Lean 4.12.0 + FormalGen)

== Unmodified FormalGen Static Composition

We verify a two-stage SI-unit static composition (`m`, `1/m`, `1`) using unmodified upstream FormalGen (Apache-2.0, zero `sorry`, standard Lean axioms `propext`, `Classical.choice`, `Quot.sound` only):

1. *Stage 1 (Pupil Fill & Treatment-Zone Net Defocus):* Maps central carrier radius $r_c in [1.0, 2.0]$ mm, pupil radius $R_p in [2.0, 4.0]$ mm, treatment add $"Add"_t in [1.0, 5.0]$ D, accommodative lag $L_"lag" in [0, 3.0]$ D, and residual defocused field amplitude bound $rho_"res" in [0, 1]$ to annular treatment area fraction $f_t = 1 - (r_c / R_p)^2$ and treatment-zone net defocus $D_"net" = "Add"_t - L_"lag"$ (sign convention: positive = myopic defocus in front of the retina; negative = hyperopic defocus behind the retina).
2. *Stage 2 (Treatment-Zone Defocus Metric & Coherent Limit):* Computes the signed, area-weighted treatment-zone defocus metric $Phi_"dose" = f_t D_"net"$, the asymptotic coherent on-axis distance intensity limit $S_"coh" = (1 - f_t)^2$ (for equal amplitude transmission, flat carrier wavefront, diffraction-limited full-pupil reference, and vanishing treatment-zone on-axis field), and coherent amplitude upper bound $U_"hi" = (1 - f_t) + f_t rho_"res"$. FormalGen machine-checks #R(data, "fg_static_theorems") theorems and #R(data, "fg_static_axioms_audited") audited declarations. Note that $Phi_"dose"$ is strictly a treatment-zone optical bookkeeping metric—not whole-pupil net retinal defocus (since the distance carrier experiences hyperopic lag $-L_"lag"$ during near viewing), not a time-integrated dose, and not a biological growth signal.

== Companion Lean 4 Domain Proofs & Direct Bridges

Companion Lean modules (#R(data, "wave2_myopia_theorems") domain theorems and #R(data, "bridge_p06_theorems") direct bridge theorems; #R(data, "total_custom_theorems") audited custom theorems total under standard axioms only) extend the piecewise pupil model below $R_p = 2.0$ mm (covering the $3.0$ mm centered pupil at $R_p = 1.5$ mm) and lift the core theorems directly onto FormalGen's composed static map (Table 1).

#figure(
  table(
    columns: (33%, 67%),
    inset: 4.8pt,
    stroke: 0.4pt + luma(170),
    fill: (x, y) => if y == 0 { rgb("#e9eff5") } else { none },
    [*Theorem Group*], [*Exact Formal Statement (Zero `sorry`; Standard Axioms Only)*],
    [Zero Centered Overlap & Single-Ring Monotonicity \ #text(size: 7.4pt)[`physical_photopic_blackout_and_bridge`, `concentric_treat_frac_bounds_mono` + FormalGen bridge]], [For a piecewise two-zone concentric pupil (central distance carrier $r lt.eq r_c$, single outer treatment zone $r > r_c$), treatment fraction vanishes identically across $0 < R_p lt.eq r_c$ (zero centered treatment overlap; distance carrier remains unobstructed), equals $1 - (r_c / R_p)^2$ on $R_p > r_c$, increases strictly with $R_p$, and strictly increases $Phi_"dose"$ whenever $L_"lag" < "Add"_t$.],
    [Treatment-Zone Lag Sign-Flip Equivalence \ #text(size: 7.4pt)[`accommodative_lag_sign_flip_iff` + FormalGen bridge]], [Directly on FormalGen's composed map for any illuminated treatment zone ($R_p > r_c$, hence $f_t > 0$): treatment-zone defocus stays strictly myopic ($Phi_"dose" > 0$) *if and only if* $L_"lag" < "Add"_t$, equals zero when $L_"lag" = "Add"_t$ (or when $f_t = 0$), and flips strictly hyperopic ($Phi_"dose" < 0$) *if and only if* $"Add"_t < L_"lag"$.],
    [Coherent On-Axis Limit vs. Carrier Area Fraction \ #text(size: 7.4pt)[`coherent_strehl_strictly_below_geometric` + FormalGen bridge]], [For every interior $0 < f_t < 1$, the asymptotic coherent on-axis intensity limit $(1 - f_t)^2$ lies strictly below the carrier area fraction $1 - f_t$, with exact deficit $f_t (1 - f_t) > 0$.],
    [Complex Amplitude Envelope & 5.0 mm Exact Witness \ #text(size: 7.4pt)[`coherent_amplitude_envelope`, `witness_5mm_dual_focus_strehl`]], [Proves exact two-sided complex-norm bounds $max(0, (1 - f_t) - f_t rho) lt.eq ||(1 - f_t) + f_t u_t|| lt.eq (1 - f_t) + f_t rho$ for complex residual defocused field $u_t in CC$ with $||u_t|| lt.eq rho$, plus exact continuous-geometry $5.0$ / $3.0$ mm values $f_t = 16/25 = 0.64$ and $S_"coh" = 81/625 = 0.1296 < 0.13$.],
    [Conditional Overlap-Loss Identity \ #text(size: 7.4pt)[`decentration_dose_loss`]], [Given any displacement that lowers treatment overlap from $f_0$ to $f_"slip" < f_0$ under positive treatment-zone defocus ($L_"lag" < "Add"_t$), $Phi_"dose"$ drops strictly by $(f_0 - f_"slip")("Add"_t - L_"lag")$.],
  ),
  caption: [Machine-checked Lean 4.12.0 myopia-control optical tolerance theorems bridged directly to FormalGen's static composition.],
)

= Discrete 2D Fourier Wave-Optics Benchmarking

== Synthetic Exit-Pupil Prescriptions, Numerical Methods & Convergence

All wave-optics simulations execute deterministically offline in float64 JAX at monochromatic wavelength $lambda = 555$ nm on a uniform cell-centered exit-pupil grid ($Delta x = D / N$, $4 times$ zero-padded unitary 2D FFT). We evaluate two specific synthetic exit-pupil phase masks $U(x, y) = M(x, y) exp(i (2 pi / lambda) W(x, y))$ (equal unit amplitude transmission across the circular pupil mask $M$):

1. *Single-Annulus Dual-Focus Contact Lens (`DF-CL`):* Central `3.0 mm` clear distance carrier ($r lt.eq 1.5$ mm), single coaxial `+2.00 D` annular treatment ring (`3.0–5.0 mm` diameter; continuous zero-piston quadratic phase $W_"treat" (r) = -0.5 ("Add"_t)(r^2 - r_c^2)$ at $r = r_c$), and outer $> 5.0$ mm distance carrier (note that commercial alternating-annulus designs such as MiSight include multiple concentric treatment rings, whereas this benchmark isolates one treatment annulus between two distance zones).
2. *DIMS-Inspired Synthetic Circular-Lenslet Pupil Mask (`LA-Spec`):* Synthetic `3.0 mm` central clear zone ($r < 1.5$ mm) surrounded by `1.0 mm` diameter circular `+3.50 D` spherical micro-lenslets (local zero-rim-step quadratic sag centered on each lenslet center $(c_x, c_y)$) placed on a `1.4 mm` hexagonal lattice centered at the origin, excluding any lenslet intersecting the `3.0 mm` clear zone. *Geometry boundary:* This mask projects lenslets directly into the exit-pupil plane with a `3.0 mm` clear zone; real DIMS spectacles sit ≈12 mm anterior to the cornea with a ≈9 mm central clear zone where gaze angle, vertex distance, power, and frame fit determine pupil footprint, and HAL spectacles use aspherical lenslets rather than spherical segments.

On-axis distance Strehl is normalized to the zero-phase diffraction-limited peak ($|sum M|^2 / N^2$) of the same circular pupil. The 2D MTF is computed as $|"fft2"("PSF") / sum "PSF"|$ and radially averaged over azimuth at angular spatial frequency $nu_"cpd" = k ((Delta x) / lambda)(pi / 180)$ (where a clear $3.0$ mm pupil has theoretical incoherent cutoff $94.34$ cpd and MTF(15 cpd) $= 0.7984$, matching our simulated #R(data, "df_3mm_mtf15")). Lateral shift translates lens coordinates relative to the centered circular pupil along $+x$ (`0–2.0 mm`) on the fixed lattice registration. Through-focus sweeps scan `[-1.0, +4.5] D` in `0.25 D` steps (`+` = myopic retinal-plane defocus).

Discrete Parseval energy conservation holds to #R(data, "parseval_max_err") across all runs (gated $lt.eq 10^(-12)$). Disabling the `+2.00 D` treatment-zone phase on the `128×128` $5.0$ mm DF-CL grid restores distance Strehl from #R(data, "phase_strehl_on") to `1.000` (a #R(data, "phase_recovery_ratio")× jump; fine `256×256` DF-CL Strehl is #R(data, "df_5mm_strehl_fourier")). For the single DF-CL centered distance MTF(15 cpd) metric, uniform $r = 2.0$ 3-grid refinement (`64×64 → 128×128 → 256×256`, padded FFTs `256 → 512 → 1024`) converges monotonically from #R(data, "df_gci_f3") to #R(data, "df_gci_f2") to #R(data, "df_gci_f1") (Richardson extrapolation #R(data, "df_gci_fext")), giving observed order $p =$ #R(data, "df_p_obs") and fine Celik Grid Convergence Index (GCI) #R(data, "df_gci_fine_pct")% (Celik et al., 2008; this GCI quantifies discretization error for this single DF-CL metric rather than all outputs). For LA-Spec, discrete pixel quantization across `1.0 mm` circular lenslet rims yields a *monotone increasing* sequence (`64 → 128 → 256`: #R(data, "la_mtf15_64") → #R(data, "la_mtf15_128") → #R(data, "la_mtf15_256"), fine-to-medium change #R(data, "la_ea21_pct")%) with *growing successive differences* (`+0.00048` to `+0.00136`, negative apparent order) and no demonstrated asymptotic convergence; Celik GCI and Richardson extrapolation are therefore explicitly withheld for LA-Spec.

== Configuration Contrasts: Coherent Limit, Through-Focus Response, Lateral Shift & Lag

Wave-optics benchmarking compares these two specific configurations (Figures 1–2 on `128×128`; Table 2 centered benchmark and algebraic lag metrics on `256×256` sampled areas):

1. *Coherent On-Axis Limit vs. Carrier Area Fraction:* At a $5.0$ mm pupil (`256×256` sampled fill $f_t = 0.6396$, rounded to #R(data, "df_5mm_ft_num") vs. exact continuous $0.64$), discrete 2D Fourier DF-CL on-axis distance Strehl is #R(data, "df_5mm_strehl_fourier")—tracking the continuous-geometry coherent limit #R(data, "df_5mm_scoh_exact") (with `+0.0101` finite-add residual-field contribution) and equal to 38.8% of the carrier area fraction #R(data, "df_5mm_geom_exact") (#R(data, "df_5mm_geom_over_fourier")× below `0.36`). At $3.0$ mm photopic miosis ($R_p = 1.5$ mm, below FormalGen's $R_p in [2.0, 4.0]$ mm box and governed by the companion piecewise theorem), both centered masks have zero treatment overlap ($f_t = 0$, MTF(15 cpd) = #R(data, "df_3mm_mtf15")). Because Lean's dilation-monotonicity theorem governs a single outer treatment zone ($r > r_c$), dilating the single-annulus DF-CL past `5.0 mm` to `6.0 mm` brings the outer distance carrier into the pupil (sampled $f_t$ drops to #R(data, "df_6mm_ft") vs. exact $0.4444$, and Strehl rises to #R(data, "df_6mm_strehl")\; Figure 1A).
2. *Centered Distance Contrast vs. Through-Focus Features:* Because the two synthetic configurations differ simultaneously in pupil fill (`0.640` vs. `0.169`), add power (`+2.00 D` vs. `+3.50 D`), and segment layout, centered LA-Spec (`256×256` sampled fill `0.1693` → #R(data, "la_5mm_ft_num"), coherent limit #R(data, "la_5mm_scoh_asymp")) achieves #R(data, "la_over_df_mtf15_ratio")× the distance MTF(15 cpd) of DF-CL (#R(data, "la_5mm_mtf15") vs. #R(data, "df_5mm_mtf15")), with lower treatment fill as a primary driver. Through-focus scanning (`128×128`, `0.25 D` step) shows DF-CL's coaxial annulus forms a distinct secondary radial-averaged MTF(15 cpd) peak at +#R(data, "df_sec_peak_D") D (#R(data, "df_sec_peak_mtf15")), whereas LA-Spec's global radial-averaged MTF(15 cpd) exhibits only a low sampled secondary feature of #R(data, "la_sec_peak_mtf15") at +#R(data, "la_sec_peak_D") D (Figure 1B; characterizing individual off-axis lenslet sub-images requires localized PSF or directional MTF analysis).
3. *Opposite $+x$ Lateral-Shift Overlap & Algebraic Treatment-Zone Lag Sign Flip:* Translating the lens mask $2.0$ mm along $+x$ at a $5.0$ mm pupil (`128×128`) reduces DF-CL treatment overlap by #R(data, "df_dec_drop_pct")% ($-36.8$ percentage points: #R(data, "df_dec0_ft") → #R(data, "df_dec2_ft")) as distance MTF(15 cpd) rises to #R(data, "df_dec2_mtf15"), whereas on the fixed hexagonal lattice registration LA-Spec treatment overlap *increases* by +#R(data, "la_dec_gain_pct")% ($+13.3$ percentage points: #R(data, "la_dec0_ft") → #R(data, "la_dec2_ft")) while distance MTF(15 cpd) drops to #R(data, "la_dec2_mtf15") (Figure 2A; real spectacle gaze shifts introduce additional obliquity and field effects not captured by pure mask translation). Applying Lean's algebraic treatment-zone formula $Phi_"dose" = f_t ("Add"_t - L_"lag")$ to the `256×256` sampled areas (not a wave-optics accommodation simulation; Figure 2B), at $2.5$ D lag the DF-CL `+2.00 D` treatment ring flips hyperopic (#R(data, "lag_2p5_df_dose") D), whereas the LA-Spec `+3.50 D` lenslet zones remain myopically defocused (+#R(data, "lag_2p5_la_dose") D; note that the LA-Spec zero crossing at $L_"lag" = 3.50$ D lies outside FormalGen's `[0, 3.0] D` box and follows by algebraic extension, and in both designs the distance carrier already experiences $-2.50$ D hyperopic lag).

#figure(
  image("../evidence/fig1_p06_strehl_and_throughfocus.png", width: 96%),
  caption: [(A) Discrete 2D Fourier simulation of on-axis distance Strehl ratio versus pupil diameter (`128×128` grid) closely follows Lean's asymptotic coherent limit $(1 - f)^2$ rather than the carrier area fraction $(1 - f)$, recovering above $5.0$ mm in the single-annulus DF-CL as the outer distance carrier enters the pupil. (B) Through-focus radial-averaged MTF(15 cpd) at a $5.0$ mm pupil (`128×128` grid, `0.25 D` step, `+` = myopic defocus) contrasting DF-CL's coaxial `+2.00 D` peak against LA-Spec's higher centered distance MTF and low global radial-averaged secondary feature.],
)

#figure(
  image("../evidence/fig2_p06_decentration_and_lag.png", width: 96%),
  caption: [(A) Lateral $0$–$2.0$ mm $+x$ pupil-mask translation at a $5.0$ mm pupil (`128×128` grid): DF-CL loses #R(data, "df_dec_drop_pct")% ($-36.8$ pp) treatment overlap while LA-Spec gains +#R(data, "la_dec_gain_pct")% ($+13.3$ pp) on this lattice registration. (B) Algebraic treatment-zone defocus metric $Phi_"dose" = f_t ("Add"_t - L_"lag")$ evaluated on `256×256` sampled areas (treatment zones only; distance carrier carries $-L_"lag"$); inset shows 3-grid DF-CL MTF(15 cpd) convergence ($p =$ #R(data, "df_p_obs"), fine GCI #R(data, "df_gci_fine_pct")%).],
)

#figure(
  table(
    columns: (33%, 17%, 17%, 19%, 14%),
    inset: 4.5pt,
    stroke: 0.4pt + luma(170),
    fill: (x, y) => if y == 0 { rgb("#e9eff5") } else { none },
    [*5.0 mm Pupil Benchmark Metric*], [*DF-CL (`+2.00 D`)*], [*LA-Spec (`+3.50 D`)*], [*Comparison / Note*], [*Grid / Basis*],
    [Sampled treatment area $f_t$], [#R(data, "df_5mm_ft_num") (0.6396)], [#R(data, "la_5mm_ft_num") (0.1693)], [Unmatched fill & add], [256×256 mask],
    [Distance Strehl (FFT / $(1-f)^2$)], [#R(data, "df_5mm_strehl_fourier") / #R(data, "df_5mm_scoh_exact")\*], [#R(data, "la_5mm_strehl_fourier") / #R(data, "la_5mm_scoh_asymp")], [38.8% of geom. 0.36], [FFT / exact\*],
    [Centered Distance MTF(15 cpd)], [#R(data, "df_5mm_mtf15")], [#R(data, "la_5mm_mtf15")], [LA-Spec #R(data, "la_over_df_mtf15_ratio")× (config)], [GCI #R(data, "df_gci_fine_pct")% (DF)],
    [2.0 mm $+x$ Shift $f_t$ / MTF(15)], [#R(data, "df_dec2_ft") / #R(data, "df_dec2_mtf15")], [#R(data, "la_dec2_ft") / #R(data, "la_dec2_mtf15")], [-#R(data, "df_dec_drop_pct")% vs. +#R(data, "la_dec_gain_pct")%], [128×128 mask],
    [Treat. Metric at 0 / 1.5 / 2.5 D (D)], [#R(data, "lag_0_df_dose") / #R(data, "lag_1p5_df_dose") / #R(data, "lag_2p5_df_dose")], [#R(data, "lag_0_la_dose") / #R(data, "lag_1p5_la_dose") / #R(data, "lag_2p5_la_dose")], [Treat. zone ($f_t > 0$)], [Alg. on 256×256],
  ),
  caption: [Bench-testable discrete 2D Fourier and algebraic treatment-zone summary at a $5.0$ mm pupil ($lambda = 555$ nm). \*DF-CL coherent limit `0.1296` is the exact continuous-geometry value $(1 - 0.64)^2$; algebraic doses use the `256×256` sampled fills (`0.6396` and `0.1693`).],
)

= Verification Scope, Limitations, and Disclosures

#figure(
  table(
    columns: (25%, 75%),
    inset: 4.8pt,
    stroke: 0.4pt + luma(170),
    fill: (x, y) => if y == 0 { rgb("#e9eff5") } else { none },
    [*Epistemic Layer*], [*Scope & Verification Status in This Study*],
    [Mathematically Proved (Lean 4.12.0)], [Zero centered treatment overlap ($R_p lt.eq r_c$), single-ring two-zone pupil-dilation monotonicity ($r > r_c$), exact treatment-zone lag sign-flip equivalence ($f_t > 0$, $L_"lag" < "Add"_t$), strict coherent-limit ordering ($(1 - f_t)^2 < 1 - f_t$), complex amplitude envelope, and conditional overlap-loss identity bridged directly to FormalGen's static proof artifact (zero `sorry`; standard Lean axioms only).],
    [Numerically Simulated (Discrete 2D JAX FFT)], [Monochromatic ($555$ nm) unitary 2D scalar Fourier optics with Parseval residual #R(data, "parseval_max_err"), `128×128` phase-disable sensitivity (#R(data, "phase_recovery_ratio")×), monotone 3-grid convergence for DF-CL distance MTF(15 cpd) ($p =$ #R(data, "df_p_obs"), fine GCI #R(data, "df_gci_fine_pct")%), explicit withholding of LA-Spec GCI under growing successive differences, and configuration contrasts between the single-annulus DF-CL and synthetic circular-lenslet pupil masks.],
    [Optical Model Boundaries & Bench Needs], [Simulations assume monochromatic ($555$ nm) scalar exit-pupil propagation without polychromatic chromatic aberration, ocular higher-order aberrations (spherical aberration, coma), or Stiles–Crawford apodization. The synthetic LA-Spec mask places circular lenslets outside a `3.0 mm` exit-pupil clear zone and does not model real spectacle back vertex distance (≈12 mm), ≈9 mm clear-zone gaze rotation, or aspherical HAL lenslets; likewise, the single-annulus DF-CL differs from commercial multi-ring designs such as MiSight. Physical validation requires optical-bench PSF and MTF measurements in a model eye (optionally supplemented by wavefront sensing), and bench validation tests optical predictions rather than establishing clinical myopia-control efficacy.],
  ),
  caption: [Explicit separation of formally proved two-zone optical mathematics, discrete 2D wave-optics simulation, and physical/clinical boundaries.],
)

== Reproducibility, Licensing, and Disclosures

All Lean 4.12.0 proofs (including the unmodified upstream FormalGen engine under Apache-2.0; Marom & Buehler, 2026), axiom-audit outputs, the 2D scalar Fourier wave-optics simulation script, and raw numerical tables are maintained as a versioned open-research package (Apache-2.0) and are available in full upon request ahead of public archival. *Commercial and financial disclosures:* The author is developing separate proprietary multi-design R&D optical tolerance scoring software; that proprietary software is not included in this open-research preprint. The author has no financial interest in any contact lens or spectacle manufacturer.

= References

#set text(size: 8.7pt)
#set par(leading: 0.45em)

1. Bao, J., Huang, Y., Li, X., Yang, A., Zhou, F., Wu, J., Wang, C., Li, Y., Lim, E. W., Spiegel, D. P., Drobe, B., & Chen, H. (2022). Spectacle lenses with aspherical lenslets for myopia control vs single-vision spectacle lenses: a randomized clinical trial. _JAMA Ophthalmology_, 140(5), 472–478. DOI: `10.1001/jamaophthalmol.2022.0401`, PMID: `35357402`, PMCID: `PMC8972151`.
2. Celik, I. B., Ghia, U., Roache, P. J., Freitas, C. J., Coleman, H., & Raad, P. E. (2008). Procedure for estimation and reporting of uncertainty due to discretization in CFD applications. _Journal of Fluids Engineering_, 130(7), 078001. DOI: `10.1115/1.2960953`.
3. Chamberlain, P., Peixoto-de-Matos, S. C., Logan, N. S., Ngo, C., Jones, D., & Young, G. (2019). A 3-year randomized clinical trial of MiSight lenses for myopia control. _Optometry and Vision Science_, 96(8), 556–567. DOI: `10.1097/OPX.0000000000001410`, PMID: `31343513`.
4. Lam, C. S. Y., Tang, W. C., Tse, D. Y., Lee, R. P. K., Chun, R. K. M., Hasegawa, K., Qi, H., Hatanaka, T., & To, C. H. (2020). Defocus Incorporated Multiple Segments (DIMS) spectacle lenses slow myopia progression: a 2-year randomised clinical trial. _British Journal of Ophthalmology_, 104(3), 363–368. DOI: `10.1136/bjophthalmol-2018-313739`, PMID: `31142465`, PMCID: `PMC7041503`.
5. Marom, L., & Buehler, M. J. (2026). FormalGen: Agentic formalization and verification of physical mechanisms for compositional design. _arXiv:2611.41809_, `https://github.com/lamm-mit/FormalGen` (Apache-2.0).
6. Wallman, J., & Winawer, J. (2004). Homeostasis of eye growth and the question of myopia. _Neuron_, 43(4), 447–468. DOI: `10.1016/j.neuron.2004.08.008`, PMID: `15312645`.
