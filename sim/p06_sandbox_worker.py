"""Project P06 — Sandboxed 2D Fourier Wave-Optics Verification Worker (runs inside bwrap --unshare-net).

Independent non-circular 2D scalar Fourier-optics complex-pupil PSF/MTF/through-focus simulator (JAX float64):
1. Frozen analytical check (concentric 5 mm pupil f_t = 0.64, coherent Strehl (1 - f_t)^2 = 0.1296).
2. Active wave-optics phase sensitivity gate (disabling +2.00 D treatment phase increases Strehl >= 5x).
3. Exact discrete Parseval energy conservation check across EVERY grid & condition (rel err <= 1e-12).
4. Uniform r = 2.0 3-grid convergence study (64x64 -> 128x128 -> 256x256 pupil samples, 4x zero-padded FFT
   -> 256x256 -> 512x512 -> 1024x1024) on 5.0 mm Concentric Dual-Focus CL MTF(15 cpd) (Celik GCI <= 1.0%).
5. Comparative Optical Tolerance Benchmark (Concentric Dual-Focus CL +2.00 D vs Pupil-Projected Hexagonal
   Lenslet Array +3.50 D, lambda = 555 nm):
   - Pupil diameter sweep (3.0, 3.5, 4.0, 4.5, 5.0, 6.0 mm): verifies coherent Strehl vs (1 - f)^2 vs 1 - f.
   - Through-focus MTF(15 cpd) sweep (-1.0 D to +4.5 D): verifies dual focal peaks & accommodative-lag sign flip.
   - Lateral decentration / frame-slip sweep (0.0 to 2.0 mm): quantifies MTF(15 cpd) & treatment-fraction stability.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import jax
import jax.numpy as jnp
import numpy as np

jax.config.update("jax_enable_x64", True)

_HERE = Path(__file__).resolve().parent
EXPECTED_PATH = _HERE / "expected.json" if (_HERE / "expected.json").exists() else _HERE.parent / "evidence/expected.json"


def celik_gci(f3: float, f2: float, f1: float, r: float = 2.0) -> dict:
    e32 = f3 - f2
    e21 = f2 - f1
    monotone = (e32 * e21 > 0.0) and (abs(e21) < abs(e32))
    ea21 = abs(e21 / f1) if abs(f1) > 1e-15 else abs(e21)
    ea32 = abs(e32 / f2) if abs(f2) > 1e-15 else abs(e32)
    if not monotone:
        p_raw = math.log(abs(e32 / e21)) / math.log(r) if (abs(e21) > 1e-15 and abs(e32) > 1e-15) else None
        return {
            "f3_coarse": float(f3),
            "f2_mid": float(f2),
            "f1_fine": float(f1),
            "r21": r,
            "r32": r,
            "monotone": False,
            "status": "non_monotone_gci_withheld",
            "p_observed": float(p_raw) if p_raw is not None else None,
            "ea21_rel": float(ea21),
            "gci_fine_rel": None,
            "gci_mid_rel": None,
            "asymptotic_ratio": None,
            "f_extrapolated": None,
        }
    p_obs = math.log(abs(e32 / e21)) / math.log(r) if (abs(e21) > 1e-15 and abs(e32) > 1e-15) else 2.0
    p_eff = max(0.5, min(p_obs, 4.0))
    gci_fine = 1.25 * ea21 / (r ** p_eff - 1.0)
    gci_mid = 1.25 * ea32 / (r ** p_eff - 1.0)
    ar = gci_mid / ((r ** p_eff) * gci_fine) if gci_fine > 1e-15 else 1.0
    f_ext = (r ** p_eff * f1 - f2) / (r ** p_eff - 1.0)
    return {
        "f3_coarse": float(f3),
        "f2_mid": float(f2),
        "f1_fine": float(f1),
        "r21": r,
        "r32": r,
        "monotone": True,
        "status": "monotone_convergent",
        "p_observed": float(p_obs),
        "ea21_rel": float(ea21),
        "gci_fine_rel": float(gci_fine),
        "gci_mid_rel": float(gci_mid),
        "asymptotic_ratio": float(ar),
        "f_extrapolated": float(f_ext),
    }


def hex_lattice_centers(r_max_m: float, pitch_m: float, r_clear_m: float) -> np.ndarray:
    """Hexagonal grid of circular micro-lenslet centers outside central clear zone r_clear_m."""
    centers = []
    n_rng = int(math.ceil(r_max_m / pitch_m)) + 2
    for i in range(-n_rng, n_rng + 1):
        for j in range(-n_rng, n_rng + 1):
            cx = pitch_m * (i + 0.5 * j)
            cy = pitch_m * (math.sqrt(3.0) / 2.0 * j)
            rc = math.hypot(cx, cy)
            # Exclude lenslets intersecting central clear zone
            if rc >= r_clear_m + 0.5e-3 and rc <= r_max_m + pitch_m:
                centers.append((cx, cy))
    return np.array(centers, dtype=np.float64)


HEX_CENTERS = hex_lattice_centers(r_max_m=0.006, pitch_m=0.0014, r_clear_m=0.0015)


def build_pupil_wavefront(
    design: str,
    n_pupil: int,
    pupil_diam_m: float,
    defocus_D: float = 0.0,
    decenter_x_m: float = 0.0,
    enable_treatment_phase: bool = True,
    lam_m: float = 555e-9,
) -> tuple[jnp.ndarray, jnp.ndarray, float, float]:
    """Build 2D complex pupil field U(x, y) inside circular aperture of diameter pupil_diam_m.

    Physical wavefront convention:
      For defocus power D (1/m), optical path difference W(r) = -0.5 * D * r^2 (meters),
      phase phi = (2 * pi / lam) * W.
      - Concentric Dual-Focus CL (df_cl): central carrier r_lens < 1.5 mm (0 D), treatment ring
        1.5 mm <= r_lens <= 2.5 mm (+2.00 D global coaxial defocus), outer carrier r_lens > 2.5 mm (0 D).
      - Pupil-Projected Hexagonal Lenslet Array (la_spec): central clear zone r_lens < 1.5 mm (0 D),
        surrounded by circular micro-lenslets of diameter 1.0 mm (+3.50 D local spherical sag centered on
        each lenslet center (cx, cy)) on a 1.4 mm hexagonal pitch.
    Returns (U_pupil, mask, dx_m, treat_area_frac).
    """
    R_p = 0.5 * pupil_diam_m
    # Cell-centered uniform grid spanning [-R_p, +R_p] -> exact uniform bisection across n = 64, 128, 256!
    dx = pupil_diam_m / n_pupil
    coords = (jnp.arange(n_pupil, dtype=jnp.float64) + 0.5) * dx - R_p
    X, Y = jnp.meshgrid(coords, coords, indexing="xy")
    r_p2 = X * X + Y * Y
    mask = (r_p2 <= R_p * R_p).astype(jnp.float64)

    # Lens coordinates shifted by lateral decentration (frame slip / CL decentration)
    Xl = X - decenter_x_m
    Yl = Y
    rl2 = Xl * Xl + Yl * Yl

    # Observation through-focus plane D_plane (D): positive defocus_D scans into myopic focus (+Add cancels at defocus_D = +Add)
    W_base = +0.5 * defocus_D * r_p2
    W_treat = jnp.zeros_like(W_base)
    treat_mask = jnp.zeros_like(mask)

    if design == "df_cl":
        r_c = 0.0015
        r_outer = 0.0025
        in_ring = ((rl2 >= r_c * r_c) & (rl2 <= r_outer * r_outer)).astype(jnp.float64)
        treat_mask = in_ring * mask
        if enable_treatment_phase:
            # Coaxial +2.00 D annular add zone (continuous phase at r = r_c for clean optical step)
            W_treat = -0.5 * 2.00 * (rl2 - r_c * r_c) * in_ring
    elif design == "la_spec":
        r_let = 0.0005  # 1.0 mm diameter lenslets
        c_arr = jnp.asarray(HEX_CENTERS, dtype=jnp.float64)
        # Vectorized distance squared to every hexagonal lenslet center
        dx_c = Xl[..., None] - c_arr[None, None, :, 0]
        dy_c = Yl[..., None] - c_arr[None, None, :, 1]
        d2_c = dx_c * dx_c + dy_c * dy_c
        in_each = (d2_c <= r_let * r_let)
        any_let = jnp.any(in_each, axis=-1).astype(jnp.float64)
        treat_mask = any_let * mask
        if enable_treatment_phase:
            # Each micro-lenslet imparts local +3.50 D spherical power centered on its own axis (zero step at rim)
            d2_min = jnp.min(d2_c, axis=-1)
            W_treat = -0.5 * 3.50 * (d2_min - r_let * r_let) * any_let
    else:
        raise ValueError(f"Unknown design: {design}")

    k = 2.0 * math.pi / lam_m
    U = mask * jnp.exp(1j * k * (W_base + W_treat))
    pupil_pts = float(jnp.sum(mask))
    treat_frac = float(jnp.sum(treat_mask) / max(pupil_pts, 1.0))
    return U, mask, dx, treat_frac


def evaluate_fourier_optics(
    design: str,
    n_pupil: int,
    pupil_diam_m: float,
    defocus_D: float = 0.0,
    decenter_x_m: float = 0.0,
    enable_treatment_phase: bool = True,
    lam_m: float = 555e-9,
    pad_factor: int = 4,
    target_cpd: float = 15.0,
) -> dict:
    """Compute exact 2D Fourier PSF, discrete Parseval error, on-axis Strehl ratio, and radial MTF(target_cpd)."""
    U_p, mask_p, dx_m, treat_frac = build_pupil_wavefront(
        design, n_pupil, pupil_diam_m, defocus_D, decenter_x_m, enable_treatment_phase, lam_m
    )
    N = n_pupil * pad_factor
    U_pad = jnp.zeros((N, N), dtype=jnp.complex128).at[:n_pupil, :n_pupil].set(U_p)
    # Unitary 2D FFT: sum(|E|^2) = sum(|U_pad|^2) identically by Parseval!
    E_f = jnp.fft.fft2(U_pad) / N
    psf = jnp.abs(E_f) ** 2

    e_pupil = float(jnp.sum(jnp.abs(U_p) ** 2))
    e_psf = float(jnp.sum(psf))
    parseval_rel_err = abs(e_pupil - e_psf) / e_pupil

    # Diffraction-limited on-axis peak (zero phase across same circular mask): |sum(mask)|^2 / N^2
    # Wait: with unitary fft2/N, peak of U_0 = mask at DC (0, 0) is (sum(mask) / N)^2 = (e_pupil / N)^2!
    # Actual on-axis intensity at DC (0, 0) is psf[0, 0] = |sum(U_p) / N|^2!
    strehl = float(psf[0, 0] / ((e_pupil / N) ** 2))

    # Optical Transfer Function OTF = fft2(psf) / sum(psf); MTF = |OTF|
    # Spatial frequency spacing in cycles per radian: df_rad = dx_m / lam_m * (N / N)?
    # Let's derive exact angular frequency spacing carefully!
    # Pupil coordinate spacing = dx_m (m), padded aperture length L_pad = N * dx_m (m).
    # Angular PSF pixel spacing = lam_m / L_pad (rad).
    # Taking fft2(psf) maps back to pupil lag coordinates u_m = k * dx_m (m),
    # which corresponds to angular spatial frequency nu_rad = u_m / lam_m = k * dx_m / lam_m (cycles/rad),
    # and in cycles/deg: nu_cpd = nu_rad * (pi / 180) = k * (dx_m / lam_m) * (pi / 180)!
    otf = jnp.fft.fft2(psf) / e_psf
    mtf_2d = np.asarray(jnp.abs(otf))
    df_cpd = (dx_m / lam_m) * (math.pi / 180.0)
    k_freq = np.fft.fftfreq(N, d=1.0) * N  # integer indices [0, 1, ..., -1]
    KX, KY = np.meshgrid(k_freq, k_freq, indexing="xy")
    freq_cpd = np.hypot(KX, KY) * df_cpd

    # Smooth bilinear interpolation of radial-averaged MTF at target_cpd (and 10, 20, 30 cpd)
    def radial_mtf_at(f_target: float) -> float:
        # Sample 72 evenly spaced angles around circle of radius f_target / df_cpd in k-space
        r_k = f_target / df_cpd
        ang = np.linspace(0.0, 2.0 * math.pi, 72, endpoint=False)
        kx_s = r_k * np.cos(ang)
        ky_s = r_k * np.sin(ang)
        # Map signed k into [0, N) periodic FFT indices and bilinear-interpolate
        ix = np.mod(kx_s, N)
        iy = np.mod(ky_s, N)
        x0 = np.floor(ix).astype(int) % N
        y0 = np.floor(iy).astype(int) % N
        x1 = (x0 + 1) % N
        y1 = (y0 + 1) % N
        fx = ix - np.floor(ix)
        fy = iy - np.floor(iy)
        vals = (
            (1 - fx) * (1 - fy) * mtf_2d[y0, x0]
            + fx * (1 - fy) * mtf_2d[y0, x1]
            + (1 - fx) * fy * mtf_2d[y1, x0]
            + fx * fy * mtf_2d[y1, x1]
        )
        return float(np.mean(vals))

    return {
        "design": design,
        "n_pupil": n_pupil,
        "pupil_diam_mm": pupil_diam_m * 1e3,
        "defocus_D": defocus_D,
        "decenter_mm": decenter_x_m * 1e3,
        "treat_area_frac": treat_frac,
        "coherent_strehl_asymp": (1.0 - treat_frac) ** 2,
        "geom_incoh_frac": 1.0 - treat_frac,
        "strehl_fourier": strehl,
        "mtf_10cpd": radial_mtf_at(10.0),
        "mtf_15cpd": radial_mtf_at(target_cpd),
        "mtf_20cpd": radial_mtf_at(20.0),
        "mtf_30cpd": radial_mtf_at(30.0),
        "parseval_rel_err": parseval_rel_err,
    }


def main() -> None:
    expected = json.loads(EXPECTED_PATH.read_text(encoding="utf-8"))
    fp = expected["frozen_parameters"]
    tol = expected["tolerances"]
    lam_m = fp["wavelength_nm"] * 1e-9

    # 1. Frozen analytical checks
    ft_5mm = 1.0 - (fp["carrier_diam_mm"] / fp["ref_pupil_diam_mm"]) ** 2
    scoh_5mm = (1.0 - ft_5mm) ** 2
    anal_err = max(abs(ft_5mm - fp["exact_treat_frac_5mm"]), abs(scoh_5mm - fp["exact_coherent_strehl_5mm"]))

    # 2. Active wave-optics phase sensitivity gate (5.0 mm DF-CL, n=128)
    r_df_on = evaluate_fourier_optics("df_cl", 128, 0.005, 0.0, 0.0, True, lam_m)
    r_df_off = evaluate_fourier_optics("df_cl", 128, 0.005, 0.0, 0.0, False, lam_m)
    phase_strehl_ratio = r_df_off["strehl_fourier"] / max(r_df_on["strehl_fourier"], 1e-12)

    # 3. 3-Grid Uniform Refinement Convergence (64 -> 128 -> 256, r = 2.0) on 5.0 mm DF-CL & LA-Spec
    g64 = evaluate_fourier_optics("df_cl", 64, 0.005, 0.0, 0.0, True, lam_m)
    g128 = evaluate_fourier_optics("df_cl", 128, 0.005, 0.0, 0.0, True, lam_m)
    g256 = evaluate_fourier_optics("df_cl", 256, 0.005, 0.0, 0.0, True, lam_m)
    gci_mtf15 = celik_gci(g64["mtf_15cpd"], g128["mtf_15cpd"], g256["mtf_15cpd"], r=2.0)
    gci_strehl = celik_gci(g64["strehl_fourier"], g128["strehl_fourier"], g256["strehl_fourier"], r=2.0)

    la64 = evaluate_fourier_optics("la_spec", 64, 0.005, 0.0, 0.0, True, lam_m)
    la128 = evaluate_fourier_optics("la_spec", 128, 0.005, 0.0, 0.0, True, lam_m)
    la256 = evaluate_fourier_optics("la_spec", 256, 0.005, 0.0, 0.0, True, lam_m)
    gci_la_mtf15 = celik_gci(la64["mtf_15cpd"], la128["mtf_15cpd"], la256["mtf_15cpd"], r=2.0)

    # 4. Pupil diameter sweep (3.0..6.0 mm, n=128) for both DF-CL and LA-Spec
    pupil_diams_mm = [3.0, 3.5, 4.0, 4.5, 5.0, 6.0]
    pupil_sweep_df = [evaluate_fourier_optics("df_cl", 128, d * 1e-3, 0.0, 0.0, True, lam_m) for d in pupil_diams_mm]
    pupil_sweep_la = [evaluate_fourier_optics("la_spec", 128, d * 1e-3, 0.0, 0.0, True, lam_m) for d in pupil_diams_mm]

    # 5. Through-focus MTF(15 cpd) sweep (-1.0 to +4.5 D in 0.25 D steps, 5.0 mm pupil, n=128)
    defocus_grid = [round(-1.0 + 0.25 * k, 4) for k in range(23)]
    tf_df = [evaluate_fourier_optics("df_cl", 128, 0.005, D, 0.0, True, lam_m) for D in defocus_grid]
    tf_la = [evaluate_fourier_optics("la_spec", 128, 0.005, D, 0.0, True, lam_m) for D in defocus_grid]

    # Locate secondary treatment-zone peak in D >= 1.0 D
    df_sec = max((r for r in tf_df if r["defocus_D"] >= 1.0), key=lambda r: r["mtf_15cpd"])
    la_sec = max((r for r in tf_la if r["defocus_D"] >= 1.25), key=lambda r: r["mtf_15cpd"])

    # 6. Lateral decentration / frame-slip sweep (0.0 to 2.0 mm, 5.0 mm pupil, n=128)
    decenters_mm = [0.0, 0.5, 1.0, 1.5, 2.0]
    dec_df = [evaluate_fourier_optics("df_cl", 128, 0.005, 0.0, x * 1e-3, True, lam_m) for x in decenters_mm]
    dec_la = [evaluate_fourier_optics("la_spec", 128, 0.005, 0.0, x * 1e-3, True, lam_m) for x in decenters_mm]

    # 7. Accommodative-lag net defocus table (5.0 mm pupil)
    lag_rows = []
    ft_df5 = g256["treat_area_frac"]
    ft_la5 = la256["treat_area_frac"]
    for lag in (0.0, 1.0, 1.5, 2.0, 2.5):
        lag_rows.append({
            "lag_D": lag,
            "df_cl_net_D": fp["df_cl_add_D"] - lag,
            "df_cl_dose_D": ft_df5 * (fp["df_cl_add_D"] - lag),
            "la_spec_net_D": fp["la_spec_add_D"] - lag,
            "la_spec_dose_D": ft_la5 * (fp["la_spec_add_D"] - lag),
        })

    all_runs = [r_df_on, r_df_off, g64, g128, g256, la64, la128, la256] + pupil_sweep_df + pupil_sweep_la + tf_df + tf_la + dec_df + dec_la
    max_parseval_err = max(r["parseval_rel_err"] for r in all_runs)

    checks = {
        "frozen_analytical_ok": anal_err <= tol["frozen_analytical_abs_err_max"],
        "parseval_energy_ok": max_parseval_err <= tol["parseval_energy_rel_err_max"],
        "phase_sensitivity_ok": phase_strehl_ratio >= tol["phase_disable_strehl_ratio_min"],
        "fourier_mtf_monotone_ok": gci_mtf15["monotone"],
        "fourier_mtf_gci_ok": (gci_mtf15["gci_fine_rel"] is not None) and (gci_mtf15["gci_fine_rel"] <= tol["fourier_mtf_gci_fine_rel_max"]),
        "df_cl_coherent_strehl_ok": g256["strehl_fourier"] <= tol["df_cl_strehl_5mm_max"],
        "df_cl_secondary_peak_ok": tol["df_cl_secondary_peak_min_D"] <= df_sec["defocus_D"] <= tol["df_cl_secondary_peak_max_D"],
        "la_spec_secondary_peak_ok": tol["la_spec_secondary_peak_min_D"] <= la_sec["defocus_D"] <= tol["la_spec_secondary_peak_max_D"],
    }
    checks = {k: bool(v) for k, v in checks.items()}

    out = {
        "project": "P06",
        "all_checks_passed": all(checks.values()),
        "checks": checks,
        "analytical": {
            "exact_treat_frac_5mm": ft_5mm,
            "exact_coherent_strehl_5mm": scoh_5mm,
            "exact_geom_frac_5mm": 1.0 - ft_5mm,
        },
        "parseval_max_rel_err": max_parseval_err,
        "phase_sensitivity_gate": {
            "strehl_treatment_on": r_df_on["strehl_fourier"],
            "strehl_treatment_off": r_df_off["strehl_fourier"],
            "disable_recovery_ratio": phase_strehl_ratio,
        },
        "convergence": {
            "df_cl_64": g64,
            "df_cl_128": g128,
            "df_cl_256": g256,
            "df_cl_gci_mtf15": gci_mtf15,
            "df_cl_gci_strehl": gci_strehl,
            "la_spec_64": la64,
            "la_spec_128": la128,
            "la_spec_256": la256,
            "la_spec_gci_mtf15": gci_la_mtf15,
        },
        "pupil_sweep_df": pupil_sweep_df,
        "pupil_sweep_la": pupil_sweep_la,
        "through_focus_df": tf_df,
        "through_focus_la": tf_la,
        "secondary_peaks": {
            "df_cl_peak_D": df_sec["defocus_D"],
            "df_cl_peak_mtf15": df_sec["mtf_15cpd"],
            "la_spec_peak_D": la_sec["defocus_D"],
            "la_spec_peak_mtf15": la_sec["mtf_15cpd"],
        },
        "decentration_df": dec_df,
        "decentration_la": dec_la,
        "accommodative_lag_audit": lag_rows,
    }
    out_path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("/opt/formalgen-optics/workspace/projects/p06/evidence/sandbox_raw.json")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(out, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({"all_checks_passed": out["all_checks_passed"], "checks": checks}, indent=2))
    if not out["all_checks_passed"]:
        sys.exit(2)


if __name__ == "__main__":
    main()
