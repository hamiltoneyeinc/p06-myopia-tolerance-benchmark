// Compile from the repository root: typst compile --root . --creation-timestamp 1797465600 paper/paper.typ paper/paper.pdf
#import "opto_paper.typ": opto_paper, R, doi_link, toprule, midrule, bottomrule

#let data = json("../evidence/results.json")
#let expected = json("../evidence/expected.json")
#let receipt = json("../evidence/receipt.json")
#let audit = json("../evidence/lean_audit.json")
#let limits = expected.tolerances
#let frozen = expected.frozen_parameters

#let num(key) = float(R(data, key))
#let signed(value) = value.replace("-", "−")
#let pow10(x) = $10^(#int(calc.round(calc.log(x))))$
#let sci(value) = {
  let (mantissa, exponent) = value.split("e")
  $#mantissa times 10^(#int(exponent))$
}

// Print the magnitude of a float with a fixed number of decimals.
#let fixed(x, digits) = {
  let unit = calc.pow(10, digits)
  let scaled = int(calc.round(calc.abs(x) * unit))
  let fraction = str(calc.rem(scaled, unit))
  str(calc.quo(scaled, unit)) + "." + "0" * (digits - fraction.len()) + fraction
}

// Theorem and audit counts come from the Lean sources and must match the receipts.
#let count_lines(path, prefix) = read(path).matches(regex("(?m)^" + prefix)).len()
#let static_path = "../lean/FormalGenP06StaticCertificate.lean"
#let n_static = count_lines(static_path, "theorem ")
#let n_declared = count_lines(static_path, "#print axioms ")
#let n_upstream = count_lines(static_path, "#print axioms FormalGen\\.")
#let n_library = count_lines("../lean/OptoFormalWave2/MyopiaTolerance.lean", "theorem ")
#let n_bridge = count_lines("../lean/Projects/P06.lean", "theorem ")
#let n_audited = count_lines("../lean/Projects/P06Audit.lean", "#print axioms ")
#assert.eq(str(n_static), data.fg_static_theorems)
#assert.eq(str(n_declared), data.fg_static_axioms_audited)
#assert.eq(str(n_library), data.wave2_myopia_theorems)
#assert.eq(str(n_bridge), data.bridge_p06_theorems)
#assert.eq(str(n_library + n_bridge), data.total_custom_theorems)
#assert.eq((n_static, n_declared, n_upstream), (27, 53, 8))
#assert.eq((n_library, n_bridge, n_audited), (7, 4, 11))
#assert.eq((n_library, n_bridge, n_audited), (audit.wave2_myopia_count, audit.p06_bridge_count, audit.total_audited_count))
// The namespace wrapper repeats the emitted theorems and contains no audit commands.
#assert.eq(count_lines("../lean/Projects/P06StaticCert.lean", "theorem "), n_static)
#assert.eq(count_lines("../lean/Projects/P06StaticCert.lean", "#print axioms "), 0)
#assert(audit.passed and audit.static_wrapper.deterministic_transform_verified)
#assert.eq(audit.static_wrapper.certificate_sha256.slice(0, 12), data.fg_static_sha_short)
#assert.eq(receipt.outputs.formalgen_static_cert, audit.static_wrapper.certificate_sha256)
#assert.eq(receipt.vendor.vendor_commit.slice(0, 8), data.vendor_commit_short)

// Every gate must pass, and the reported values must lie inside the declared tolerances.
#assert.eq(receipt.checks.len(), 10)
#assert(receipt.all_passed and receipt.checks.all(c => c.passed))
#for (key, value) in receipt.metrics { assert.eq(value, R(data, key)) }
#assert(num("parseval_max_err") <= limits.parseval_energy_rel_err_max)
#assert(num("phase_recovery_ratio") >= limits.phase_disable_strehl_ratio_min)
#assert(num("df_gci_fine_pct") <= 100 * limits.fourier_mtf_gci_fine_rel_max)
#assert(num("df_5mm_strehl_fourier") <= limits.df_cl_strehl_5mm_max)
#assert(num("df_sec_peak_D") >= limits.df_cl_secondary_peak_min_D and num("df_sec_peak_D") <= limits.df_cl_secondary_peak_max_D)
#assert(num("la_sec_peak_D") >= limits.la_spec_secondary_peak_min_D and num("la_sec_peak_D") <= limits.la_spec_secondary_peak_max_D)

// Study inputs that the text states as plain numbers.
#assert.eq((frozen.wavelength_nm, frozen.carrier_diam_mm, frozen.ref_pupil_diam_mm), (555.0, 3.0, 5.0))
#assert.eq((frozen.df_cl_add_D, frozen.la_spec_add_D, frozen.ref_spatial_freq_cpd), (2.0, 3.5, 15.0))
#assert.eq((frozen.la_spec_lenslet_diam_mm, frozen.la_spec_pitch_mm), (1.0, 1.4))

// Values derived from the receipts.
#let fill_exact = 1 - calc.pow(frozen.carrier_diam_mm / frozen.ref_pupil_diam_mm, 2)
#assert(calc.abs(fill_exact - frozen.exact_treat_frac_5mm) <= limits.frozen_analytical_abs_err_max)
#assert(calc.abs(calc.pow(1 - fill_exact, 2) - frozen.exact_coherent_strehl_5mm) <= limits.frozen_analytical_abs_err_max)
#let share_pct = fixed(100 * num("df_5mm_strehl_fourier") / num("df_5mm_geom_exact"), 1)
#let excess = fixed(num("df_5mm_strehl_fourier") - num("df_5mm_scoh_exact"), 4)
#let df_loss_pp = fixed(100 * (num("df_dec0_ft") - num("df_dec2_ft")), 1)
#let la_gain_pp = fixed(100 * (num("la_dec2_ft") - num("la_dec0_ft")), 1)
#let df_step1 = fixed(num("df_gci_f3") - num("df_gci_f2"), 5)
#let df_step2 = fixed(num("df_gci_f2") - num("df_gci_f1"), 5)
#let la_step1 = fixed(num("la_mtf15_128") - num("la_mtf15_64"), 5)
#let la_step2 = fixed(num("la_mtf15_256") - num("la_mtf15_128"), 5)
#let la_order = calc.log(float(la_step1) / float(la_step2), base: 2)
#assert(la_order < 0)
#assert(num("la_5mm_strehl_fourier") < num("la_5mm_scoh_asymp"))
#assert(num("df_sec_peak_mtf15") > num("df_5mm_mtf15"))

// Four-decimal sampled fills from the raw run, which is not public. They must agree with the stored values.
#let fill_df = 0.6397
#let fill_la = 0.1693
#assert.eq((fixed(fill_df, 3), fixed(fill_la, 3)), (R(data, "df_5mm_ft_num"), R(data, "la_5mm_ft_num")))
#assert.eq(fixed(2 * fill_df, 3), R(data, "lag_0_df_dose"))
#assert.eq(fixed(calc.pow(1 - fill_la, 2), 4), R(data, "la_5mm_scoh_asymp"))

// Closed forms that do not use the simulator: the on-axis field of the annulus and the MTF of a clear 3.0 mm pupil.
#let wavelength = frozen.wavelength_nm * 1e-9
#let half_phase = calc.pi * frozen.df_cl_add_D / 2 * (2.5 * 2.5 - 1.5 * 1.5) * 1e-6 / wavelength
#let residual = calc.sin(half_phase) / half_phase
#let annulus_strehl = {
  let re = (1 - fill_exact) + fill_exact * residual * calc.cos(half_phase)
  let im = fill_exact * residual * calc.sin(half_phase)
  re * re + im * im
}
#assert.eq(fixed(annulus_strehl, 4), R(data, "df_5mm_strehl_fourier"))
#let cutoff_cpd = 0.003 / wavelength * calc.pi / 180
#let clear_mtf = {
  let s = frozen.ref_spatial_freq_cpd / cutoff_cpd
  2 / calc.pi * (calc.acos(s).rad() - s * calc.sqrt(1 - s * s))
}
#assert.eq((fixed(cutoff_cpd, 2), fixed(clear_mtf, 4)), ("94.34", "0.7984"))
#assert(calc.abs(clear_mtf - num("df_3mm_mtf15")) < 0.001)
#let inner_center = calc.sqrt(3) * frozen.la_spec_pitch_mm
#let inner_edge = inner_center - frozen.la_spec_lenslet_diam_mm / 2

#let repo = "https://github.com/hamiltoneyeinc/p06-myopia-tolerance-benchmark"

#show: opto_paper.with(
  title: "Formal Optical-Tolerance and Treatment-Zone Defocus Bounds for Myopia-Control Lenses",
  running_title: "Myopia-Control Optical Tolerance and Defocus Bounds",
  subtitle: [Machine-Checked Pupil-Gating, Accommodative-Lag Sign-Flip, and Coherent Strehl Laws Benchmarked by Discrete 2D Fourier Wave Optics],
  authors: ("Christopher Hamilton, O.D.",),
  affiliations: ("Hamilton Eye, Brandon, Florida, USA",),
  orcid: "0009-0007-5367-8615",
  email: "christopherhamiltonresearch@gmail.com",
  date: "December 17, 2026 (v1.1.0; first released December 9, 2026)",
  doi: "10.5281/zenodo.25332921",
  concept_doi: "10.5281/zenodo.25052809",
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
    Myopia-control lenses add treatment zones of relative plus power to a distance correction. How much treatment the pupil samples, and how much distance contrast remains, depends on pupil size, lens position, and accommodative lag. We provide a bench-testable optical benchmark and make no claim about eye growth. Lean 4 proofs linked to FormalGen show that a centered two-zone lens delivers no treatment until the pupil outgrows the central carrier, and that when treatment fill is positive, treatment-zone defocus stays myopic if and only if lag is below the add. They also show that the asymptotic coherent on-axis intensity $(1 - f_t)^2$ lies strictly below the carrier area fraction $1 - f_t$ at any partial treatment fill $f_t$. A Fourier simulation at 555 nm compares two synthetic pupil masks: a single-annulus dual-focus contact lens (DF-CL, +2.00 D) and a circular-lenslet array (LA-Spec, +3.50 D). At a 5.0 mm pupil, the DF-CL Strehl ratio is #R(data, "df_5mm_strehl_fourier"), near the coherent limit of #R(data, "df_5mm_scoh_exact") and far below the area fraction of #R(data, "df_5mm_geom_exact"). LA-Spec keeps #R(data, "la_over_df_mtf15_ratio") times the contrast at 15 cycles per degree, but its fill is much smaller (#R(data, "la_5mm_ft_num") against #R(data, "df_5mm_ft_num")). A 2.0 mm shift cuts DF-CL fill by #R(data, "df_dec_drop_pct")% and raises LA-Spec fill by #R(data, "la_dec_gain_pct")%. At 2.5 D of lag, the DF-CL ring turns hyperopic while the lenslets stay myopic. Neither mask models a commercial product or shows clinical efficacy. Manufactured lenses require optical-bench measurements in a model eye.
  ],
)

= Introduction

Randomized trials show that several commercial lenses slow childhood myopia progression relative to single-vision controls. They include the MiSight dual-focus soft contact lens, which alternates distance and treatment annuli @chamberlain2019, spectacles with Defocus Incorporated Multiple Segments (DIMS) @lam2020, and spectacles with Highly Aspherical Lenslets (HAL) @bao2022. Experiments on how defocus regulates eye growth provide further motivation @wallman2004. The trials measure clinical endpoints of specific devices. They do not isolate one biological mechanism, and they do not show that all such optical designs are equivalent.

Before a prototype exists, designers need another kind of evidence: an objective, falsifiable comparison of pupil-plane geometries. We ask how three optical quantities behave. They are the share of the pupil covered by treatment, the sign of defocus in the treatment zones, and the contrast of the distance image. We vary pupil diameter (3 to 6 mm), lateral displacement between pupil and lens (0 to 2 mm), and near accommodative lag (0 to 2.5 D), which are relevant to pediatric viewing.

The study is restricted to physical optics and assumes no equation for eye growth. Using unmodified upstream FormalGen @marom2026 in Lean 4.12.0, we prove exact laws for pupil gating, the sign of treatment-zone defocus under lag, and on-axis coherent attenuation. A two-dimensional scalar Fourier simulation then benchmarks the two synthetic masks in @fig:masks.

#figure(
  image("figures/fig1_pupil_masks.pdf", width: 100%),
  caption: [The two synthetic masks inside a 5.0 mm pupil (black circle). Colored regions carry treatment power, gray regions carry the distance correction, and the cross marks the lens center. (a, b) The DF-CL has one +2.00 D ring between radii of 1.5 and 2.5 mm. A 2.0 mm shift moves much of it out of the pupil. (c, d) LA-Spec has +3.50 D lenslets of 1.0 mm diameter on a 1.4 mm hexagonal lattice. The same shift brings more of them in. The fill $f_t$ is the treated share of the pupil on a 128×128 grid.],
) <fig:masks>

= Formal Model

== FormalGen Composition

The static model describes a concentric lens with a central distance carrier of radius $r_c$ and one surrounding treatment zone, seen through a pupil of radius $R_p$. Its first stage maps the treatment add $"Add"_t$ and the accommodative lag $L_"lag"$ to a treatment area fraction and a net defocus:

$ f_t = 1 - (r_c / R_p)^2, quad D_"net" = "Add"_t - L_"lag". $

Positive values mean myopic defocus, with the focus in front of the retina. Negative values mean hyperopic defocus, with the focus behind it. The second stage computes three outputs:

$ Phi_"dose" = f_t D_"net", quad S_"coh" = (1 - f_t)^2, quad U_"hi" = (1 - f_t) + f_t rho_"res". $

- $Phi_"dose"$ is the signed, area-weighted defocus of the treatment zones. It is an optical bookkeeping quantity. It is not the net defocus of the whole pupil, because the distance carrier itself has a hyperopic error of $-L_"lag"$ during near viewing. Despite its subscript, it is not a time-integrated dose or a biological growth signal.
- $S_"coh"$ is the asymptotic on-axis distance intensity relative to a diffraction-limited full pupil. It assumes equal amplitude transmission, a flat carrier wavefront, and a treatment-zone field that vanishes on axis.
- $U_"hi"$ bounds the on-axis amplitude when the treatment zones leave a residual field of relative amplitude at most $rho_"res"$.

The FormalGen domain is $r_c in [1.0, 2.0]$ mm, $R_p in [2.0, 4.0]$ mm, $"Add"_t in [1.0, 5.0]$ D, $L_"lag" in [0, 3.0]$ D, and $rho_"res" in [0, 1]$. All quantities use SI units (m, 1/m, and 1). A reference wavelength between 400 and 700 nm is declared but enters no formula.

Unmodified upstream FormalGen (commit #raw(R(data, "vendor_commit_short")), Apache-2.0) accepts this composition under Lean 4.12.0 with Mathlib. The artifact contains #R(data, "fg_static_theorems") theorems and audits the axioms of #R(data, "fg_static_axioms_audited") declarations, #n_upstream of them from FormalGen's own library. It contains no `sorry` and uses only the standard axioms `propext`, `Classical.choice`, and `Quot.sound`. The theorems cover definedness, domain preservation, nonempty domains, unit consistency, and equality with a frozen reference formula. One of them (`defined_map_1`) states only `True`, because the second stage contains no division.

== Companion Theorems

The library module `OptoFormalWave2.MyopiaTolerance` proves #R(data, "wave2_myopia_theorems") theorems about the optical formulas. The module `Projects.P06` adds #R(data, "bridge_p06_theorems") bridges, which state results directly on FormalGen's emitted `Candidate` map. It imports the artifact through a namespace wrapper whose text transformation is checked by SHA-256. The file `Projects/P06Audit.lean` audits the axioms of all #R(data, "total_custom_theorems") theorems, which @tbl:theorems states.

#figure(
  table(
    columns: (2.7in, 1fr),
    align: left + top,
    toprule,
    table.header([*Lean theorem*], [*Proved statement*]),
    midrule,
    [`bridge_p06_candidate_matches_wave2`],
    [FormalGen's three emitted outputs equal the library formulas for $Phi_"dose"$, $S_"coh"$, and $U_"hi"$ with $f_t = 1 - (r_c \/ R_p)^2$.],
    [`physical_photopic_blackout_and_bridge`],
    [The piecewise treatment fraction is 0 for every $R_p <= r_c$ and equals $1 - (r_c \/ R_p)^2$ for every $R_p > r_c$.],
    [`concentric_treat_frac_bounds_mono`],
    [For $0 < r_c <= R_1 < R_2$, $0 <= f_t (R_1) < f_t (R_2) < 1$. At $R_p = r_c$ the fraction is 0.],
    [`bridge_p06_pupil_dilation_increases_dose`],
    [If $0 < r_c <= R_1 < R_2$ and $L_"lag" < "Add"_t$, dilating the pupil from $R_1$ to $R_2$ strictly increases the emitted $Phi_"dose"$.],
    [`accommodative_lag_sign_flip_iff` \ `bridge_p06_lag_sign_flip_iff`],
    [For $f_t > 0$, $Phi_"dose" > 0$ if and only if $L_"lag" < "Add"_t$, and $Phi_"dose" < 0$ if and only if $"Add"_t < L_"lag"$. The bridge requires the FormalGen domain and $r_c < R_p$.],
    [`coherent_strehl_strictly_below_geometric` \ `bridge_p06_coherent_strehl_below_geometric`],
    [For $0 < f_t < 1$, $(1 - f_t)^2 < 1 - f_t$, with a gap of exactly $f_t (1 - f_t)$. The bridge states the strict inequality on the FormalGen domain with $r_c < R_p$.],
    [`coherent_amplitude_envelope`],
    [For $f_t in [0, 1]$ and any complex residual field $u_t$ with $norm(u_t) <= rho$, \ $max(0, (1 - f_t) - f_t rho) <= norm((1 - f_t) + f_t u_t) <= (1 - f_t) + f_t rho$.],
    [`decentration_dose_loss`],
    [If a displacement lowers the fill from $f_0$ to $f_"slip" < f_0$ and $L_"lag" < "Add"_t$, $Phi_"dose"$ falls by exactly $(f_0 - f_"slip")("Add"_t - L_"lag")$, which is positive.],
    [`witness_5mm_dual_focus_strehl`],
    [For $r_c = 1.5$ mm and $R_p = 2.5$ mm, $f_t = 16\/25 = 0.64$ and $S_"coh" = 81\/625 = 0.1296 < 0.13$.],
    bottomrule,
  ),
  caption: [Machine-checked optical tolerance theorems (Lean 4.12.0). Names that begin with `bridge` belong to `Projects.P06`, and all others belong to `OptoFormalWave2`. Every proof uses standard axioms only and contains no `sorry`.],
) <tbl:theorems>

The bridges cover the output formulas, pupil dilation, the lag sign, and the coherent ordering. The zero-overlap theorem, the amplitude envelope, and the overlap-loss identity are library results without a bridge. When $L_"lag" = "Add"_t$ or $f_t = 0$, $Phi_"dose"$ is zero by definition, and Lean has no separate theorem for that case.

Two limits matter below. First, the FormalGen domain starts at $R_p = 2.0$ mm, so a 3.0 mm pupil ($R_p = 1.5$ mm) lies outside the FormalGen domain and is covered by the library theorems (`physical_photopic_blackout_and_bridge`, and at equality $R_p = r_c$ also `concentric_treat_frac_bounds_mono`). At that size, a centered lens with $r_c = 1.5$ mm has zero treatment overlap and an unobstructed distance carrier. Second, the dilation theorem assumes that everything beyond $r_c$ is treatment. It therefore applies to the DF-CL mask only up to a 5.0 mm pupil, where the outer distance carrier begins. The overlap-loss identity is also conditional. It does not say that a displacement lowers the fill.

= Wave-Optics Method

== Pupil Masks

Both masks are pure phase masks in the exit pupil at a single wavelength, $lambda = 555$ nm. Inside the circular pupil $M$, amplitude transmission is uniform:

$ U = M exp(i (2 pi) / lambda W), quad W = W_"treat" + 1 / 2 D_"obs" r^2, $

where $r$ is the distance from the pupil center and $D_"obs"$ the defocus of the observation plane (positive values are myopic). A zone of power $"Add"_t$ comes into focus at $D_"obs" = "Add"_t$.

*DF-CL.* A distance carrier fills the central 3.0 mm. A coaxial +2.00 D ring covers diameters of 3.0 to 5.0 mm, with $W_"treat" = -1/2 "Add"_t (r^2 - r_c^2)$ measured from the lens center. A second distance carrier lies beyond 5.0 mm. The phase is continuous at the inner edge of the ring. At the outer edge it steps by about #fixed(half_phase / calc.pi, 1) waves, which matters only when the pupil reaches past that edge. Commercial alternating-annulus lenses such as MiSight have several treatment rings. This mask isolates one ring between two distance zones.

*LA-Spec.* This DIMS-inspired mask has circular +3.50 D lenslets of 1.0 mm diameter on a 1.4 mm hexagonal lattice centered on the lens. Each lenslet has $W_"treat" = -1/2 "Add"_t (d^2 - (0.5 "mm")^2)$, where $d$ is the distance from its own center, so the phase is continuous at its rim. Lenslets that would overlap a central 3.0 mm clear zone are removed. On this lattice, the innermost remaining centers lie $sqrt(3) times 1.4 approx$ #fixed(inner_center, 2)~mm from the lens center. The lenslets therefore begin at #fixed(inner_edge, 2)~mm, and a centered pupil samples none of them until its diameter exceeds about #fixed(2 * inner_edge, 2)~mm.

LA-Spec is not a model of a spectacle lens. It places the lenslets in the exit pupil itself. Real DIMS spectacles sit about 12 mm in front of the cornea and have a clear zone of about 9 mm, and gaze angle, vertex distance, lens power, and frame fit determine which part the pupil uses. HAL spectacles use aspherical lenslets, not spherical segments.

== Strehl and MTF

The pupil is sampled on a uniform, cell-centered grid of $N times N$ points across its diameter, so the spacing is $Delta x = 2 R_p \/ N$. A unitary two-dimensional fast Fourier transform (FFT) with fourfold zero padding gives the point-spread function (PSF). The on-axis distance Strehl ratio divides the axial intensity by that of the same pupil with zero phase, which for an $N_"pad" times N_"pad"$ transform is $abs(sum M)^2 \/ N_"pad"^2$.

The modulation transfer function (MTF) is

$ "MTF" = abs("FFT"("PSF")) / (sum "PSF"), quad nu_"cpd" = k (Delta x) / lambda pi / 180, $

where $k$ is the frequency index and $nu_"cpd"$ the frequency in cycles per degree (cpd). We report MTF(15 cpd), the mean of 72 evenly spaced directions. Pupil, through-focus, and shift sweeps use $N = 128$. Centered comparisons and the lag metric use $N = 256$. Shifts translate the lens along $+x$ over a fixed pupil, with one fixed lattice orientation. Through-focus sweeps cover $-1.0$ to $+4.5$ D in 0.25 D steps. All runs use JAX in double precision and execute offline and deterministically.

== Numerical Checks

*Energy.* The largest relative Parseval residual over all runs is approximately #sci(R(data, "parseval_max_err")) (under #pow10(limits.parseval_energy_rel_err_max)).

*Phase sensitivity.* Removing the +2.00 D phase from the 128×128 DF-CL mask raises the Strehl ratio from #R(data, "phase_strehl_on") to 1.000, a factor of #R(data, "phase_recovery_ratio"). Without that phase the mask is a clear pupil, so the value 1.000 follows from the normalization. The test shows that the treatment phase is active. It does not show that the value is correct.

*Closed forms.* Two formulas test the values themselves. A clear 3.0 mm pupil has an incoherent cutoff of #fixed(cutoff_cpd, 2) cpd and a theoretical MTF(15 cpd) of #fixed(clear_mtf, 4). The simulation gives #R(data, "df_3mm_mtf15"). For the DF-CL mask at 5.0 mm, the on-axis field of the ring integrates exactly, with a relative amplitude of about #fixed(residual, 3). Adding it to the carrier gives a Strehl ratio of #fixed(annulus_strehl, 4), equal to the simulated value at the stored precision.

*Grid refinement.* @tbl:grid reports three uniformly refined grids for the centered distance MTF(15 cpd), following #cite(<celik2008>, form: "prose"). The DF-CL values converge monotonically with an observed order of $p =$ #R(data, "df_p_obs") and a fine-grid convergence index (GCI) of approximately #R(data, "df_gci_fine_pct")% (gate #fixed(100 * limits.fourier_mtf_gci_fine_rel_max, 1)%). This index describes the discretization error of that one quantity and not of every output. The asymptotic ratio, #R(data, "df_asym_ratio"), uses the observed order. It therefore equals the fine-grid value divided by the middle-grid value and adds no independent evidence.

The LA-Spec values increase monotonically, but the second change is larger than the first, so the apparent order is negative. The 1.0 mm lenslet rims fall differently on each pixel grid. Asymptotic convergence is not demonstrated, so we withhold the GCI and the Richardson extrapolate for LA-Spec. The last change is #R(data, "la_ea21_pct")% of the fine-grid value.

#figure(
  table(
    columns: (1.7fr, 1fr, 1fr),
    align: (left, center, center),
    toprule,
    table.header([*Distance MTF(15 cpd), 5.0 mm pupil*], [*DF-CL*], [*LA-Spec*]),
    midrule,
    [64×64 pupil samples (256×256 FFT)], R(data, "df_gci_f3"), R(data, "la_mtf15_64"),
    [128×128 pupil samples (512×512 FFT)], R(data, "df_gci_f2"), R(data, "la_mtf15_128"),
    [256×256 pupil samples (1024×1024 FFT)], R(data, "df_gci_f1"), R(data, "la_mtf15_256"),
    [Successive changes], [−#df_step1, −#df_step2], [+#la_step1, +#la_step2],
    midrule,
    [Richardson extrapolate], R(data, "df_gci_fext"), [withheld],
    [Observed order $p$], R(data, "df_p_obs"), [negative (about −#fixed(la_order, 1))],
    [Fine-grid GCI (%)], R(data, "df_gci_fine_pct"), [withheld],
    bottomrule,
  ),
  caption: [Three-grid study with a refinement ratio of 2. Changes shrink for DF-CL and grow for LA-Spec, so only DF-CL has a convergence index.],
) <tbl:grid>

= Results

@tbl:benchmark summarizes the 5.0 mm pupil. The two masks differ at once in fill, add power, and zone layout, so each contrast compares two configurations and does not isolate one design variable.

#figure(
  table(
    columns: (1.75fr, 1fr, 1fr, 1.45fr),
    inset: (x: 4pt, y: 2.8pt),
    align: (left, center, center, left),
    toprule,
    table.header([*Quantity*], [*DF-CL \ (+2.00 D)*], [*LA-Spec \ (+3.50 D)*], [*Basis*]),
    midrule,
    [Treatment fill $f_t$], [#R(data, "df_5mm_ft_num") (#fixed(fill_df, 4))], [#R(data, "la_5mm_ft_num") (#fixed(fill_la, 4))], [256×256 mask],
    [Distance Strehl ratio], R(data, "df_5mm_strehl_fourier"), R(data, "la_5mm_strehl_fourier"), [256×256 mask, 1024×1024 FFT],
    [Coherent limit $(1 - f_t)^2$], R(data, "df_5mm_scoh_exact"), R(data, "la_5mm_scoh_asymp"), [exact geometry (DF-CL), sampled fill (LA-Spec)],
    [Carrier area fraction $1 - f_t$], R(data, "df_5mm_geom_exact"), fixed(1 - fill_la, 2), [as above],
    [Distance MTF(15 cpd)], R(data, "df_5mm_mtf15"), R(data, "la_5mm_mtf15"), [256×256 mask, 1024×1024 FFT],
    midrule,
    [Through-focus maximum, MTF(15 cpd)], [#R(data, "df_sec_peak_mtf15") at \ +#R(data, "df_sec_peak_D") D], [#R(data, "la_sec_peak_mtf15") at \ +#R(data, "la_sec_peak_D") D], [128×128 mask, 512×512 FFT, 0.25 D steps, limited search range],
    midrule,
    [Fill, centered and at 2.0 mm shift], [#R(data, "df_dec0_ft"), #R(data, "df_dec2_ft")], [#R(data, "la_dec0_ft"), #R(data, "la_dec2_ft")], [128×128 mask],
    [Relative change in fill], [−#R(data, "df_dec_drop_pct")%], [+#R(data, "la_dec_gain_pct")%], [unrounded fills],
    [Distance MTF(15 cpd) at 2.0 mm shift], R(data, "df_dec2_mtf15"), R(data, "la_dec2_mtf15"), [128×128 mask, 512×512 FFT],
    midrule,
    [$Phi_"dose"$ at 0 D lag (D)], [+#R(data, "lag_0_df_dose")], [+#R(data, "lag_0_la_dose")], [formula on 256×256 fill],
    [$Phi_"dose"$ at 1.5 D lag (D)], [+#R(data, "lag_1p5_df_dose")], [+#R(data, "lag_1p5_la_dose")], [formula on 256×256 fill],
    [$Phi_"dose"$ at 2.5 D lag (D)], signed(R(data, "lag_2p5_df_dose")), [+#R(data, "lag_2p5_la_dose")], [formula on 256×256 fill],
    bottomrule,
  ),
  caption: [Benchmark at a 5.0 mm pupil and 555 nm. The exact DF-CL fill is 0.64, and the sampled fill is #fixed(fill_df, 4). Centered fills differ slightly between the two grids. $Phi_"dose"$ covers the treatment zones only.],
) <tbl:benchmark>

== Coherent Limit

At a 5.0 mm pupil, the simulated DF-CL Strehl ratio is #R(data, "df_5mm_strehl_fourier"). It tracks the coherent limit of #R(data, "df_5mm_scoh_exact") and not the carrier area fraction of #R(data, "df_5mm_geom_exact") (@fig:strehl(a)). It equals #share_pct% of that fraction, a factor of #R(data, "df_5mm_geom_over_fourier") lower. The excess of #excess in normalized intensity over the coherent limit arises from the residual field of a ring with finite add, as the closed form above confirms.

The limit is asymptotic and is not a bound. LA-Spec has a Strehl ratio of #R(data, "la_5mm_strehl_fourier"), which lies _below_ its coherent limit of #R(data, "la_5mm_scoh_asymp"). A residual treatment-zone field can add to the carrier field or subtract from it, and the amplitude envelope in @tbl:theorems allows both.

#figure(
  image("figures/fig2_strehl_focus.pdf", width: 100%),
  caption: [Wave-optics results on the 128×128 grid. (a) On-axis distance Strehl ratio against pupil diameter. The DF-CL follows the coherent limit $(1 - f_t)^2$ and not the carrier area fraction $1 - f_t$. It recovers above 5.0 mm, where the outer distance carrier enters the pupil. (b) Direction-averaged MTF(15 cpd) through focus at a 5.0 mm pupil. Positive defocus is myopic, and dashed vertical lines mark the two add powers. The DF-CL has a sharp maximum at its add. LA-Spec has higher distance contrast but only a weak feature near its add.],
) <fig:strehl>

Pupil size changes the result in both directions. At 3.0 mm, both centered masks have zero treatment overlap and the same MTF(15 cpd), #R(data, "df_3mm_mtf15"). At 4.0 mm, the DF-CL fill is #R(data, "df_4mm_ft") and its Strehl ratio #R(data, "df_4mm_strehl"). At 6.0 mm, the outer distance carrier has entered the pupil. The sampled fill drops to #R(data, "df_6mm_ft") (exactly $4\/9 approx 0.4444$), and the Strehl ratio rises to #R(data, "df_6mm_strehl"). The dilation theorem does not apply there, because its treatment zone has no outer edge. LA-Spec keeps adding lenslets. Its fill reaches #R(data, "la_6mm_ft") at 6.0 mm, and its distance MTF(15 cpd) falls to #R(data, "la_6mm_mtf15").

== Through-Focus Response

Centered LA-Spec has a distance MTF(15 cpd) of #R(data, "la_5mm_mtf15"), which is #R(data, "la_over_df_mtf15_ratio") times the DF-CL value of #R(data, "df_5mm_mtf15"). Its fill is also much lower (#R(data, "la_5mm_ft_num") against #R(data, "df_5mm_ft_num")), and add power and zone layout differ at the same time. This unmatched configuration contrast cannot rank those factors or show that lenslets preserve more contrast than rings at equal fill.

Through focus, the order reverses (@fig:strehl(b)). The coaxial DF-CL ring forms a distinct maximum of #R(data, "df_sec_peak_mtf15") at +#R(data, "df_sec_peak_D") D, which is higher than the distance value of the same lens. LA-Spec shows only a low sampled feature of #R(data, "la_sec_peak_mtf15") at +#R(data, "la_sec_peak_D") D.

That feature is weak evidence of a treatment focus. The study searches for it from +1.25 D upward, while the DF-CL search starts at +1.00 D. At +1.00 D, on the shoulder of the distance peak, the LA-Spec value is 0.023, slightly higher than the reported feature. At the nominal add of +3.50 D it is 0.016. An MTF averaged over the whole image is a poor probe of lenslets whose images form off axis. Characterizing them requires a localized PSF or a directional MTF analysis.

== Lateral Shift

A 2.0 mm shift along $+x$ has opposite effects on the two masks (@fig:shift(a)). DF-CL fill falls from #R(data, "df_dec0_ft") to #R(data, "df_dec2_ft"), a loss of #df_loss_pp percentage points or #R(data, "df_dec_drop_pct")%. Distance MTF(15 cpd) rises to #R(data, "df_dec2_mtf15") as more of the pupil returns to distance power. LA-Spec fill _rises_ from #R(data, "la_dec0_ft") to #R(data, "la_dec2_ft"), a gain of #la_gain_pp percentage points or #R(data, "la_dec_gain_pct")%, and its distance MTF(15 cpd) falls to #R(data, "la_dec2_mtf15").

The rise occurs because the shift moves the clear zone toward the pupil edge. It holds for this lattice orientation and this direction. Real gaze shifts behind a spectacle lens also add obliquity and field effects that a translated mask does not capture.

#figure(
  image("figures/fig3_shift_lag_grid.pdf", width: 100%),
  caption: [Shift, lag, and grid refinement at a 5.0 mm pupil. (a) Treatment fill (solid) and distance MTF(15 cpd) (dashed) on the 128×128 grid. Over 2.0 mm, the DF-CL loses #R(data, "df_dec_drop_pct")% of its fill and LA-Spec gains #R(data, "la_dec_gain_pct")%. (b) Treatment-zone metric $Phi_"dose" = f_t ("Add"_t - L_"lag")$ on the 256×256 sampled fills. It excludes the distance carrier, whose defocus is $-L_"lag"$. (c) Change in distance MTF(15 cpd) from the 64×64 grid. The DF-CL settles toward its extrapolate (observed order #R(data, "df_p_obs"), fine-grid GCI #R(data, "df_gci_fine_pct")%). The LA-Spec changes grow.],
) <fig:shift>

@fig:shift(c) plots the three-grid MTF convergence summarized in @tbl:grid.

== Accommodative Lag

@fig:shift(b) applies the formula for $Phi_"dose"$ to the sampled fills. It is algebra and not a wave-optics simulation of accommodation. At zero lag, the DF-CL metric is +#R(data, "lag_0_df_dose") D and the LA-Spec metric +#R(data, "lag_0_la_dose") D. At 1.5 D they are nearly equal. At 2.5 D, local treatment-zone defocus $D_"net"$ is −0.50 D in the DF-CL ring (area-weighted $Phi_"dose" =$ #signed(R(data, "lag_2p5_df_dose")) D) and +1.00 D in the LA-Spec lenslets (area-weighted $Phi_"dose" = +$#R(data, "lag_2p5_la_dose") D). In both designs, the distance carrier then has a hyperopic defocus of −2.50 D.

When treatment fill is positive, the sign of $Phi_"dose"$ at a given lag depends on the add and not on the layout. LA-Spec is not an annulus, so its sign change rests on the library theorem, which holds for any positive fill and any lag, and not on the FormalGen bridge. Its zero crossing at 3.50 D also lies outside the FormalGen lag domain of 0 to 3.0 D.

= Scope and Limits

@tbl:scope separates what is proved, what is simulated, and what still needs bench measurement.

#figure(
  table(
    columns: (1.35in, 1fr),
    align: left + top,
    toprule,
    table.header([*Evidence layer*], [*Scope and status in this study*]),
    midrule,
    [Mathematically proved \ (Lean 4.12.0)],
    [On FormalGen's emitted map: the output formulas, the increase of $Phi_"dose"$ with dilation for one outer treatment zone ($r > r_c$), the lag sign equivalence for $f_t > 0$, and the strict ordering $(1 - f_t)^2 < 1 - f_t$. In the library only: zero centered overlap for $R_p <= r_c$, the complex amplitude envelope, and the conditional overlap-loss identity.],
    [Numerically simulated \ (2D JAX FFT)],
    [Monochromatic scalar optics at 555 nm with a Parseval residual of approximately #sci(R(data, "parseval_max_err")), phase sensitivity (a factor of #R(data, "phase_recovery_ratio")), three-grid convergence of the DF-CL distance MTF(15 cpd) ($p =$ #R(data, "df_p_obs"), fine-grid GCI #R(data, "df_gci_fine_pct")%), no demonstrated convergence for LA-Spec, and contrasts between two unmatched configurations.],
    [Requires bench measurement],
    [PSF and MTF of manufactured lenses in a model eye, optionally with wavefront sensing. Such tests check optical predictions and do not establish clinical efficacy.],
    bottomrule,
  ),
  caption: [Separation of proved mathematics, wave-optics simulation, and physical questions that this study does not answer.],
) <tbl:scope>

*No clinical claim.* The study establishes neither efficacy against myopia progression nor any rate of axial elongation. Biological growth signaling is outside its scope.

*Optical model.* The simulations are monochromatic and scalar. They omit chromatic aberration, ocular higher-order aberrations such as spherical aberration and coma, and Stiles-Crawford apodization. LA-Spec has a 3.0 mm clear zone in the exit pupil. It does not model a vertex distance of about 12 mm, gaze rotation behind a clear zone of about 9 mm, gaze obliquity, or aspherical HAL lenslets. The single-annulus DF-CL differs from multi-ring products such as MiSight.

*Verified code.* The Lean theorems concern real-valued formulas. The Python simulator and the demonstration script are tested but not formally verified. The demonstration script uses the two-zone formula without an outer carrier. With a 3.0 mm carrier it therefore returns a fill of 0.75 for a 6.0 mm pupil, where the simulated DF-CL has $4\/9$.

*Gate history.* All #receipt.checks.len() recorded checks pass. They comprise eight numerical gates, the acceptance of the FormalGen artifact, and the audit of axioms and wrapper. The tolerances are stored in `evidence/expected.json`, but the public record does not show that they preceded the first run. An internal adversarial review first blocked the work on three issues. We then added the piecewise theorem for small pupils, replaced a real-valued interval lemma with the complex amplitude envelope, and withheld the GCI for LA-Spec. The study was replayed afterward, and the review record gives a final verdict of approved.

= Conclusion and Discussion

When the residual treatment-zone field is negligible on axis, the treated light no longer adds in phase with the carrier and the peak distance intensity approaches the square of the remaining carrier area, $(1 - f_t)^2$. In that regime, a designer who budgets contrast by area fraction overestimates the distance Strehl ratio, by a factor of #R(data, "df_5mm_geom_over_fourier") at the 5.0 mm pupil for the ring studied here.

The proofs also separate two questions that are easily merged. Geometry decides how much of the pupil receives treatment. The add alone decides at what lag the treatment changes sign. More fill cannot restore myopic defocus in a zone whose add is smaller than the lag, and a high add contributes little to $Phi_"dose"$ when the pupil samples little of the zone.

Position is the third variable, and its effect depends on the layout and pupil size. At the 5.0 mm pupil studied here, shifting the centered ring lowers fill while shifting the lattice raises it; at a 3.0 mm pupil, shifting the same ring moves treatment into the pupil instead. A tolerance stated only as a decentration in millimeters is therefore incomplete without the pupil diameter, zone map, and shift direction.

The benchmark makes its own failure testable. We propose that PSF and MTF be measured in a model eye at several pupil diameters, with controlled lateral shifts and known wavelength. For the +2.00 D ring at 555 nm and a 5.0 mm pupil, where the residual treatment field is small, a measured on-axis Strehl ratio tracking the carrier area fraction (#R(data, "df_5mm_geom_exact")) rather than the finite-ring coherent prediction (#R(data, "df_5mm_strehl_fourier")) would contradict the coherent scalar model; narrower annuli near the 3.0 mm carrier edge can retain a larger relative residual field and must be compared against the finite-ring integral rather than the asymptotic square law. A matched comparison of rings and lenslets at equal fill and equal add would answer the design question that this study leaves open.

= Disclosures and Availability

*Financial disclosures.* The author has no financial interest in any contact lens or spectacle manufacturer.

*Commercial disclosures.* The author is developing separate proprietary software that scores the optical tolerance of multiple designs for research and development. That software is not part of this release. The repository also offers a paid benchmark pack, described in `README.md` and `LICENSE-COMMERCIAL.md`.

*Availability.* Proofs, axiom audits, simulation code, a demonstration script, and receipts are distributed under Apache-2.0 at #link(repo) (Zenodo DOI #doi_link("10.5281/zenodo.25332921")\; concept DOI #doi_link("10.5281/zenodo.25052809")). FormalGen is at #link("https://github.com/lamm-mit/FormalGen").

*Missing build inputs.* The public tree does not contain everything needed to rebuild the proofs or replay the full study. Rebuilding the proofs also requires a Lean project with Mathlib and FormalGen's `Static` module. The full replay also requires the replay script (`verify_p06.sh`), the FormalGen model file (`formalgen_p06.py`) and its driver summary, and the sandbox runner. The study driver contains fixed workstation paths. The simulation worker, `sim/p06_sandbox_worker.py`, runs on its own with JAX when it is given an output path. The raw solver output (`sandbox_raw.json`) is not included, so only its digest and the rounded values in `evidence/results.json` are public. The four-decimal fills in @tbl:benchmark and the LA-Spec values at +1.00 and +3.50 D come from that output.

*Reproduction.* The figures (Python 3 with `numpy`, `matplotlib`, and the Liberation Sans font) and this document (Typst 0.15.1) can be regenerated from the repository root:

```bash
python3 paper/make_figures.py
typst compile --root . --creation-timestamp 1797465600 paper/paper.typ paper/paper.pdf
```

The figure script reruns the sweeps with a NumPy port of the worker, because the receipts do not store the curves. It stops if any simulated value in `evidence/results.json` disagrees at the stored precision. The Parseval residual depends on the FFT library and is checked only against its gate.

#set list(tight: true, spacing: 0.30em)
*Version history.* Version 1.1.0 revises the text and figures and leaves the proofs, study code, and receipts of v1.0.0 (#doi_link("10.5281/zenodo.25052810")) unchanged. It corrects or clarifies the following points in the v1.0.0 text:

- *Sampled fill.* The DF-CL fill on the 256×256 grid is #fixed(fill_df, 4). Version 1.0.0 printed 0.6396, which is a truncated value. No result changes.
- *Bridges.* The theorem and scope tables of v1.0.0 described all companion theorems as bridged to FormalGen. Only four results are, and the amplitude envelope, the overlap-loss identity, and the zero-overlap theorem are not. @tbl:theorems now names all #R(data, "total_custom_theorems") theorems. Version 1.0.0 omitted the names of the bridges.
- *LA-Spec feature.* Version 1.0.0 did not state that the two peak searches start at different defocus values or that the LA-Spec value at +1.00 D is higher than the reported feature.
- *LA-Spec geometry.* Lenslets begin at a radius of #fixed(inner_edge, 2)~mm and not at the 1.5 mm edge of the nominal clear zone.
- *Coherent limit.* Version 1.0.0 listed the LA-Spec Strehl ratio and its coherent limit without noting that the first lies below the second.
- *Convergence label.* The receipts and the review record call the LA-Spec sequence non-monotone. It is monotone, but its changes grow. The receipt key is preserved.
- *Checks.* The Strehl ratio of 1.000 without treatment phase follows from the normalization. The closed-form Strehl ratio of the ring is new in this version. The clear-pupil MTF is close to theory (#R(data, "df_3mm_mtf15") against #fixed(clear_mtf, 4)), which v1.0.0 called matching.
- *Lag crossing.* Version 1.0.0 described the LA-Spec sign change beyond the 3.0 D FormalGen lag cap as algebraic extension. In `OptoFormalWave2.MyopiaTolerance`, `accommodative_lag_sign_flip_iff` proves the strict sign equivalences for all positive fills and lags, while zero $Phi_"dose"$ at $L_"lag" = "Add"_t$ follows directly from the definition.
- *Formulas.* The Strehl normalization and the MTF definition were typeset incorrectly in the v1.0.0 PDF.
- *Availability.* Version 1.0.0 said that the materials were available upon request. They are public.
- *Figures.* @fig:masks is new. Panel (c) of @fig:shift replaces an inset that showed the DF-CL grids only.

The preserved `evidence/receipt.json` lists a PDF digest (`44a50588...`) that differs from the digest of the released v1.0.0 PDF in `SHA256SUMS` (`b319e31b...`). The PubMed identifiers of v1.0.0 are retained in `paper/refs.yml`.

#show bibliography: set par(spacing: 0.40em)
#bibliography("refs.yml", style: "harvard-cite-them-right", title: [References])
