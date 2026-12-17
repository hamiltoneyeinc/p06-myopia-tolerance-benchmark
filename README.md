# Formal Optical-Tolerance and Treatment-Zone Defocus Bounds for Myopia-Control Lenses

> **Status: Preprint — not yet peer reviewed.** All formal Lean 4 theorems verify mathematical properties of the stated optical/physical models (`[propext, Classical.choice, Quot.sound]` only); numerical solvers and modeled witnesses are not clinical prescribing directives or regulatory clearances.

**Author:** Christopher Hamilton, O.D. (ORCID [0009-0007-5367-8615](https://orcid.org/0009-0007-5367-8615); `christopherhamiltonresearch@gmail.com`)

[Paper (PDF)](paper/paper.pdf) · [Typst source](paper/paper.typ) · [Figure script](paper/make_figures.py) · [Results](evidence/results.json) · [Expected gates](evidence/expected.json) · [Historical receipt](evidence/receipt.json) · [Lean audit](evidence/lean_audit.json) · [Demo](demo/myopia_benchmark_demo.py) · [Lean proofs](lean/) · [License](LICENSE)

- **Preprint PDF (9 pages, v1.1.0):** [`paper/paper.pdf`](paper/paper.pdf) (SHA-256 `68e987d5697c98158f95fa5431d69db413f3ad8fdfb0f500325a809ac8d2799a`)
- **Zenodo DOI (`v1.1.0`):** [`10.5281/zenodo.25332921`](https://doi.org/10.5281/zenodo.25332921) (evergreen concept DOI: [`10.5281/zenodo.25052809`](https://doi.org/10.5281/zenodo.25052809); historical `v1.0.0`: [`10.5281/zenodo.25052810`](https://doi.org/10.5281/zenodo.25052810))

## Abstract
Myopia-control lenses add treatment zones of relative plus power to a distance correction. How much treatment the pupil samples, and how much distance contrast remains, depends on pupil size, lens position, and accommodative lag. We provide a bench-testable optical benchmark and make no claim about eye growth. Lean 4 proofs linked to FormalGen show that a centered two-zone lens delivers no treatment until the pupil outgrows the central carrier, and that when treatment fill is positive, treatment-zone defocus stays myopic if and only if lag is below the add. They also show that the asymptotic coherent on-axis intensity `(1 - f_t)^2` lies strictly below the carrier area fraction `1 - f_t` at any partial treatment fill `f_t`. A Fourier simulation at `555 nm` compares two synthetic pupil masks: a single-annulus dual-focus contact lens (`DF-CL`, `+2.00 D`) and a circular-lenslet array (`LA-Spec`, `+3.50 D`). At a `5.0 mm` pupil, the DF-CL Strehl ratio is `0.1397`, near the coherent limit of `0.1296` and far below the area fraction of `0.36`. LA-Spec keeps `2.39` times the contrast at `15 cpd`, but its fill is much smaller (`0.169` against `0.640`). A `2.0 mm` shift cuts DF-CL fill by `57.4%` and raises LA-Spec fill by `77.2%`. At `2.5 D` of lag, the DF-CL ring turns hyperopic while the lenslets stay myopic. Neither mask models a commercial product or shows clinical efficacy; manufactured lenses require optical-bench measurements in a model eye.

## Verified Key Findings (Strictly Physical Optics — Zero Clinical Efficacy Claims)
- **Unmodified FormalGen Static Proof Artifact (`84c9d2a5`):** 27 Lean 4.12.0 theorems and 53 audited declarations (including 8 imported FormalGen declarations; `accepted = True`, zero `sorry`, standard axioms only).
- **Library (`OptoFormalWave2.MyopiaTolerance`, 7 theorems) & Bridges (`Projects.P06`, 4 bridges; all 11 audited in `lean/Projects/P06Audit.lean`):** Four bridges carry FormalGen's emitted `Candidate` outputs, pupil-dilation monotonicity (`r_c < R_p`), accommodative-lag sign-flip equivalence for positive fill `f_t > 0` (`Phi_dose > 0` iff `L_lag < Add_t` and `Phi_dose < 0` iff `Add_t < L_lag`), and strict coherent ordering `(1 - f_t)^2 < 1 - f_t`; the piecewise zero-overlap theorem (`R_p <= r_c`), complex amplitude envelope, and conditional overlap-loss identity reside in `OptoFormalWave2.MyopiaTolerance` without FormalGen bridges.
- **Independent 2D Scalar Fourier Wave-Optics Benchmark (`lambda = 555 nm`, `bwrap` sandbox):**
  - Parseval energy residual approximately `2.83e-16` (gate `1e-12`); active phase-disable recovery `7.15x` to `1.000` (which follows from normalization and confirms the phase mask is active); uniform `r = 2.0` 3-grid DF-CL MTF(15 cpd) convergence (`64 -> 128 -> 256`): `p = 1.928`, fine Celik GCI approximately `0.0743%` (gate `1.0%`), `AR = 0.9983`. LA-Spec grid MTF values rise monotonically with growing successive changes (`+0.00048`, `+0.00136`), so its GCI and extrapolate are withheld.
  - **Coherent Strehl vs. Geometric `(1 - f_t)`:** At `5.0 mm` pupil (`256×256` sampled fill `0.6397`, exact `0.64`), DF-CL Fourier Strehl is `0.1397` (matching closed-form ring integration, near coherent limit `0.1296` and `2.58x` below geometric `0.36`). Because `(1 - f_t)^2` is an asymptotic limit rather than a lower bound, LA-Spec's Strehl (`0.6530`) lies below its coherent limit (`0.6901`).
  - **DF-CL (`+2.00 D`) vs. Hexagonal LA-Spec (`+3.50 D`):** Centered LA-Spec (lenslets starting at radius `1.92 mm`) preserves `2.39x` higher distance MTF(15 cpd) (`0.674` vs `0.282`, an unmatched configuration contrast whose fill `0.1693` vs `0.6397`, add power, and zone layout all differ) and resists hyperopic sign flip at `2.5 D` lag (local treatment-zone defocus `+1.00 D` and area-weighted `Phi_dose` `+0.169 D` vs `-0.50 D` local and `Phi_dose` `-0.320 D` for DF-CL), whereas coaxial DF-CL forms a sharp `+2.00 D` through-focus peak (`MTF = 0.451`; LA-Spec shows a weak `0.020` feature at `+3.00 D` when searching from `+1.25 D` upward, while `+1.00 D` is `0.023` and `+3.50 D` is `0.016`).
  - **Opposite Decentration vs. Frame-Slip Dynamics (5.0 mm pupil):** `2.0 mm` lateral shift along `+x` at a `5.0 mm` pupil reduces DF-CL fill by `-57.4%` (`0.641 -> 0.273`, raising distance MTF to `0.555`) while increasing LA-Spec fill by `+77.2%` (`0.172 -> 0.305`, lowering distance MTF to `0.400`).

## Verify Released Artifacts & Reproduce Figures, Paper & Demo (Offline)
To verify the integrity of the downloaded release files without rebuilding:

```bash
sha256sum -c SHA256SUMS
```

To regenerate the three vector figures (which rerun the wave-optics sweeps in NumPy and verify 50 stored receipt values) and manuscript PDF from source (requires Python 3.12+ with `numpy`, `matplotlib` — release PDFs were rendered with `matplotlib 3.11.2` and embed its producer string — the `Liberation Sans` system font, and `typst 0.15.1`):

```bash
python3 paper/make_figures.py
typst compile --root . --creation-timestamp 1797465600 paper/paper.typ paper/paper.pdf
```

To run the standalone two-zone analytical demonstration script:

```bash
python3 demo/myopia_benchmark_demo.py
```

To run the standalone JAX wave-optics worker directly (requires JAX in float64):

```bash
python3 sim/p06_sandbox_worker.py /tmp/p06_raw.json
```

*(Note on `demo/myopia_benchmark_demo.py`: the demo evaluates the two-zone formula without DF-CL's outer distance carrier beyond `5.0 mm`, so at `6.0 mm` pupil it returns `0.75` fill whereas the simulated DF-CL mask has `4/9 ≈ 0.4444`.)*

*(Note on byte-for-byte regeneration and full proof/study replay: Using a different `matplotlib` version updates the PDF producer metadata inside `paper/figures/*.pdf` and changes the SHA-256 digests of regenerated PDFs relative to `SHA256SUMS`, even when plotted geometry matches. Rebuilding the Lean 4.12.0 proofs via `lake build OptoFormalWave2.MyopiaTolerance Projects.P06 Projects.P06Audit` requires an external Lean project bundling Mathlib and FormalGen's `Static` module; full study replay via `python3 sim/run_p06_study.py` also requires the unbundled `verify_p06.sh`, `formalgen_p06.py` and its driver summary, and the `bwrap` sandbox runner. The preserved historical `evidence/receipt.json` records PDF digest `44a50588...`, which differs from the locked v1.0.0 PDF `b319e31b...` and the v1.1.0 PDF above.)*

## Release History
- **v1.1.0 (2026-12-17):** Rewrites the manuscript to Rule 18 house style with clickable DOI and arXiv links across all 6 references (`paper/refs.yml`, preserving PubMed IDs and exact Celik `p. 078001`), replaces the obsolete duplicate raster copies `paper/fig1_p06_strehl_and_throughfocus.png` and `paper/fig2_p06_decentration_and_lag.png` (preserved verbatim in `evidence/`) with three pure `Liberation Sans` vector PDFs (`paper/make_figures.py`, verifying 50 values against `evidence/results.json`), adds Figure 1 pupil masks and Figure 3(c) grid comparison, and fixes v1.0.0 inaccuracies on DF-CL four-decimal fill (`0.6397` vs truncated `0.6396`), exact bridge vs. library scope, LA-Spec peak-search threshold and `1.92 mm` inner lenslet radius, LA-Spec coherent-limit ordering, monotone-growing grid convergence wording, phase-check interpretation, typeset formulas, and missing rebuild inputs. All v1.0.0 Lean files, study scripts, demo, and evidence receipts are preserved unchanged.
- **v1.0.0 (2026-12-09):** First public release (`10.5281/zenodo.25052810`).

## Citation
```bibtex
@misc{hamilton2026p06myopia,
  author    = {Hamilton, Christopher},
  title     = {Formal Optical-Tolerance and Treatment-Zone Defocus Bounds for Myopia-Control Lenses},
  year      = {2026},
  month     = dec,
  publisher = {Zenodo},
  version   = {1.1.0},
  doi       = {10.5281/zenodo.25332921},
  url       = {https://doi.org/10.5281/zenodo.25332921}
}
```

---

## Commercial R&D Benchmark Pack & Licensing Inquiries

- **Myopia-Control Optical Tolerance Benchmark Pack:** Versioned synthetic wave-optics tolerance sweep and MTF scoring corpus for internal lens R&D evaluation ($2,000 evaluation / $6,000/yr organization license; optical tolerance metrics only—not a clinical efficacy claim). See `LICENSE-COMMERCIAL.md`.
- **Inquiries:** `christopherhamiltonresearch@gmail.com`.
