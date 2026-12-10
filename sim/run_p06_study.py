"""Project P06 Study Driver: runs sandboxed 2D Fourier wave-optics myopia-tolerance benchmark,
generates publication figures, and builds Typst results.json."""
from __future__ import annotations

import json
import subprocess
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

P06_DIR = Path("/opt/formalgen-optics/workspace/projects/p06")
EV_DIR = P06_DIR / "evidence"
PAPER_DIR = P06_DIR / "paper"
SANDBOX_SH = Path("/opt/formalgen-optics/bin/sandbox-sim.sh")


def fmt(val: float, nd: int = 3) -> str:
    return f"{val:.{nd}f}"


def fmt_sci(val: float, nd: int = 2) -> str:
    return f"{val:.{nd}e}"


def run_sandbox() -> dict:
    EV_DIR.mkdir(parents=True, exist_ok=True)
    cmd = [
        str(SANDBOX_SH),
        "p06-study",
        str(P06_DIR),
        str(EV_DIR),
        "--",
        "/opt/formalgen-optics/.venv/bin/python",
        "/in/p06_sandbox_worker.py",
        "/out/sandbox_raw.json",
    ]
    subprocess.run(cmd, check=True)
    return json.loads((EV_DIR / "sandbox_raw.json").read_text(encoding="utf-8"))


def make_figures(raw: dict) -> None:
    PAPER_DIR.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update({
        "font.family": "DejaVu Sans",
        "font.size": 9,
        "axes.titlesize": 10,
        "axes.labelsize": 9,
        "legend.fontsize": 7.5,
        "figure.dpi": 220,
    })

    # Figure 1: Pupil-Size Coherent Strehl Penalty vs Geometric (1-f) & Through-Focus MTF(15 cpd)
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(10.2, 4.1))
    pdf = raw["pupil_sweep_df"]
    pla = raw["pupil_sweep_la"]
    dp = [r["pupil_diam_mm"] for r in pdf]

    ax1.plot(dp, [r["strehl_fourier"] for r in pdf], "o-", color="#2b5c8f", linewidth=1.9, markersize=5, label="DF-CL 2D Fourier Strehl")
    ax1.plot(dp, [r["coherent_strehl_asymp"] for r in pdf], "--", color="#1b9e77", linewidth=1.4, label="DF-CL Lean Coherent (1 − f)²")
    ax1.plot(dp, [r["geom_incoh_frac"] for r in pdf], ":", color="#b2182b", linewidth=1.4, label="DF-CL Naive Geometric (1 − f)")
    ax1.plot(dp, [r["strehl_fourier"] for r in pla], "s-", color="#d95f02", linewidth=1.7, markersize=4.5, label="LA-Spec 2D Fourier Strehl")
    ax1.set_xlabel("Pupil Diameter (mm)")
    ax1.set_ylabel("On-Axis Distance Strehl Ratio")
    ax1.set_title("(A) Coherent Strehl vs. Pupil Dilation (128×128 Grid)")
    ax1.set_ylim(0.0, 1.08)
    ax1.grid(alpha=0.3)
    ax1.legend(loc="lower left", frameon=True)

    # Panel B: Through-focus MTF(15 cpd) at 5.0 mm pupil
    tdf = raw["through_focus_df"]
    tla = raw["through_focus_la"]
    ds = [r["defocus_D"] for r in tdf]
    ax2.plot(ds, [r["mtf_15cpd"] for r in tdf], "o-", color="#2b5c8f", linewidth=1.8, markersize=4, label="Concentric DF-CL (+2.00 D ring)")
    ax2.plot(ds, [r["mtf_15cpd"] for r in tla], "s-", color="#d95f02", linewidth=1.8, markersize=4, label="Hexagonal LA-Spec (+3.50 D lenslets)")
    ax2.axvline(0.0, color="#333333", linestyle=":", linewidth=1.0, label="Distance focus (0 D)")
    ax2.axvline(2.0, color="#2b5c8f", linestyle="--", linewidth=1.0, alpha=0.65)
    ax2.axvline(3.5, color="#d95f02", linestyle="--", linewidth=1.0, alpha=0.65)
    ax2.set_xlabel("Through-Focus Retinal Plane Defocus (D, + = Myopic)")
    ax2.set_ylabel("Radial-Averaged MTF at 15 cpd")
    ax2.set_title("(B) Through-Focus MTF(15 cpd), 5 mm (128×128, 0.25 D Step)")
    ax2.grid(alpha=0.3)
    ax2.legend(loc="upper right", frameon=True)

    fig.tight_layout()
    fig.savefig(PAPER_DIR / "fig1_p06_strehl_and_throughfocus.png", bbox_inches="tight")
    plt.close(fig)

    # Figure 2: Opposite Decentration/Frame-Slip Response & Accommodative-Lag Sign Flip + 3-Grid GCI Inset
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(10.2, 4.1))
    ddf = raw["decentration_df"]
    dla = raw["decentration_la"]
    xs = [r["decenter_mm"] for r in ddf]

    ax1.plot(xs, [r["treat_area_frac"] for r in ddf], "o-", color="#2b5c8f", linewidth=1.8, label="DF-CL Treatment Fraction f_t")
    ax1.plot(xs, [r["mtf_15cpd"] for r in ddf], "o--", color="#6baed6", linewidth=1.5, label="DF-CL Distance MTF(15 cpd)")
    ax1.plot(xs, [r["treat_area_frac"] for r in dla], "s-", color="#d95f02", linewidth=1.8, label="LA-Spec Treatment Fraction f_t")
    ax1.plot(xs, [r["mtf_15cpd"] for r in dla], "s--", color="#fdbe85", linewidth=1.5, label="LA-Spec Distance MTF(15 cpd)")
    ax1.set_xlabel("Lateral Decentration / Frame Slip (mm)")
    ax1.set_ylabel("Treatment Fraction f_t  /  MTF(15 cpd)")
    ax1.set_title("(A) CL Decentration vs. Frame Slip (5 mm, 128×128 Grid)")
    ax1.set_ylim(0.0, 0.85)
    ax1.grid(alpha=0.3)
    ax1.legend(loc="upper right", frameon=True)

    # Panel B: Accommodative-Lag Sign-Flip Curve + 3-Grid GCI Inset
    lag_r = raw["accommodative_lag_audit"]
    lags = [r["lag_D"] for r in lag_r]
    ft_df_lbl = raw["convergence"]["df_cl_256"]["treat_area_frac"]
    ft_la_lbl = raw["convergence"]["la_spec_256"]["treat_area_frac"]
    ax2.plot(lags, [r["df_cl_dose_D"] for r in lag_r], "o-", color="#2b5c8f", linewidth=1.8, label=f"DF-CL (+2.00 D, f_t = {ft_df_lbl:.3f})")
    ax2.plot(lags, [r["la_spec_dose_D"] for r in lag_r], "s-", color="#d95f02", linewidth=1.8, label=f"LA-Spec (+3.50 D, f_t = {ft_la_lbl:.3f})")
    ax2.axhline(0.0, color="#b2182b", linestyle="--", linewidth=1.2, label="Myopic / Hyperopic Sign-Flip Line (0 D)")
    ax2.set_xlabel("Near Accommodative Lag L_lag (D)")
    ax2.set_ylabel("Area-Weighted Defocus Dose Φ (D)")
    ax2.set_title("(B) Accommodative-Lag Sign-Flip & 3-Grid Convergence")
    ax2.grid(alpha=0.3)
    ax2.legend(loc="lower left", frameon=True)

    gci = raw["convergence"]["df_cl_gci_mtf15"]
    inset = ax2.inset_axes([0.52, 0.56, 0.44, 0.38])
    hs = np.array([1.0 / 64.0, 1.0 / 128.0, 1.0 / 256.0, 0.0])
    ms = np.array([gci["f3_coarse"], gci["f2_mid"], gci["f1_fine"], gci["f_extrapolated"]])
    inset.plot((hs[:3] * 64.0) ** 2, ms[:3], "o-", color="#2b5c8f", markersize=4, linewidth=1.2)
    inset.plot([0.0], [ms[3]], "*", color="#b2182b", markersize=7)
    inset.set_title(f"GCI={gci['gci_fine_rel']*100:.3f}%, p={gci['p_observed']:.2f}", fontsize=7)
    inset.set_xlabel("(Δx / Δx_64)²", fontsize=6.5)
    inset.set_ylabel("MTF(15)", fontsize=6.5)
    inset.tick_params(labelsize=6)
    inset.grid(alpha=0.3)

    fig.tight_layout()
    fig.savefig(PAPER_DIR / "fig2_p06_decentration_and_lag.png", bbox_inches="tight")
    plt.close(fig)


def build_results_json(raw: dict) -> dict:
    fg_s = json.loads((P06_DIR / "formalgen_static/driver_summary.json").read_text(encoding="utf-8"))
    la = json.loads((EV_DIR / "lean_audit.json").read_text(encoding="utf-8"))

    conv = raw["convergence"]
    gci = conv["df_cl_gci_mtf15"]
    g256 = conv["df_cl_256"]
    la256 = conv["la_spec_256"]
    pks = raw["secondary_peaks"]
    pdf = raw["pupil_sweep_df"]
    pla = raw["pupil_sweep_la"]
    ddf = raw["decentration_df"]
    dla = raw["decentration_la"]
    lags = raw["accommodative_lag_audit"]

    df_dec_drop_pct = 100.0 * (ddf[0]["treat_area_frac"] - ddf[-1]["treat_area_frac"]) / ddf[0]["treat_area_frac"]
    la_dec_gain_pct = 100.0 * (dla[-1]["treat_area_frac"] - dla[0]["treat_area_frac"]) / dla[0]["treat_area_frac"]

    results = {
        "project": "P06",
        "vendor_commit_short": fg_s["vendor_commit"][:8],
        "fg_static_theorems": str(fg_s["num_theorems"]),
        "fg_static_axioms_audited": str(fg_s["num_axioms_audited"]),
        "fg_static_sha_short": fg_s["certificate_sha256"][:12],
        "wave2_myopia_theorems": str(la["wave2_myopia_count"]),
        "bridge_p06_theorems": str(la["p06_bridge_count"]),
        "total_custom_theorems": str(la["total_audited_count"]),
        # Conservation, Phase Gate & GCI
        "parseval_max_err": fmt_sci(raw["parseval_max_rel_err"], 2),
        "phase_strehl_on": fmt(raw["phase_sensitivity_gate"]["strehl_treatment_on"], 4),
        "phase_recovery_ratio": fmt(raw["phase_sensitivity_gate"]["disable_recovery_ratio"], 2),
        "df_gci_f3": fmt(gci["f3_coarse"], 5),
        "df_gci_f2": fmt(gci["f2_mid"], 5),
        "df_gci_f1": fmt(gci["f1_fine"], 5),
        "df_gci_fext": fmt(gci["f_extrapolated"], 5),
        "df_p_obs": fmt(gci["p_observed"], 3),
        "df_gci_fine_pct": fmt(gci["gci_fine_rel"] * 100.0, 4),
        "df_asym_ratio": fmt(gci["asymptotic_ratio"], 4),
        "la_mtf15_64": fmt(conv["la_spec_64"]["mtf_15cpd"], 5),
        "la_mtf15_128": fmt(conv["la_spec_128"]["mtf_15cpd"], 5),
        "la_mtf15_256": fmt(conv["la_spec_256"]["mtf_15cpd"], 5),
        "la_ea21_pct": fmt(conv["la_spec_gci_mtf15"]["ea21_rel"] * 100.0, 2),
        "la_conv_status": str(conv["la_spec_gci_mtf15"]["status"]),
        # 5.0 mm Pupil Coherent Strehl vs Geometric
        "df_5mm_ft_exact": fmt(raw["analytical"]["exact_treat_frac_5mm"], 2),
        "df_5mm_ft_num": fmt(g256["treat_area_frac"], 3),
        "df_5mm_scoh_exact": fmt(raw["analytical"]["exact_coherent_strehl_5mm"], 4),
        "df_5mm_geom_exact": fmt(raw["analytical"]["exact_geom_frac_5mm"], 2),
        "df_5mm_strehl_fourier": fmt(g256["strehl_fourier"], 4),
        "df_5mm_mtf15": fmt(g256["mtf_15cpd"], 3),
        "df_5mm_geom_over_fourier": fmt(raw["analytical"]["exact_geom_frac_5mm"] / g256["strehl_fourier"], 2),
        "la_5mm_ft_num": fmt(la256["treat_area_frac"], 3),
        "la_5mm_strehl_fourier": fmt(la256["strehl_fourier"], 4),
        "la_5mm_scoh_asymp": fmt(la256["coherent_strehl_asymp"], 4),
        "la_5mm_mtf15": fmt(la256["mtf_15cpd"], 3),
        "la_over_df_mtf15_ratio": fmt(la256["mtf_15cpd"] / g256["mtf_15cpd"], 2),
        # Pupil sweep highlights (3.0, 4.0, 6.0 mm)
        "df_3mm_mtf15": fmt(pdf[0]["mtf_15cpd"], 3),
        "df_4mm_ft": fmt(pdf[2]["treat_area_frac"], 3),
        "df_4mm_strehl": fmt(pdf[2]["strehl_fourier"], 4),
        "df_6mm_ft": fmt(pdf[5]["treat_area_frac"], 3),
        "df_6mm_strehl": fmt(pdf[5]["strehl_fourier"], 4),
        "la_6mm_ft": fmt(pla[5]["treat_area_frac"], 3),
        "la_6mm_mtf15": fmt(pla[5]["mtf_15cpd"], 3),
        # Through-focus secondary peaks
        "df_sec_peak_D": fmt(pks["df_cl_peak_D"], 2),
        "df_sec_peak_mtf15": fmt(pks["df_cl_peak_mtf15"], 3),
        "la_sec_peak_D": fmt(pks["la_spec_peak_D"], 2),
        "la_sec_peak_mtf15": fmt(pks["la_spec_peak_mtf15"], 3),
        # Decentration / Frame slip (0 -> 2.0 mm)
        "df_dec0_ft": fmt(ddf[0]["treat_area_frac"], 3),
        "df_dec2_ft": fmt(ddf[-1]["treat_area_frac"], 3),
        "df_dec2_mtf15": fmt(ddf[-1]["mtf_15cpd"], 3),
        "df_dec_drop_pct": fmt(df_dec_drop_pct, 1),
        "la_dec0_ft": fmt(dla[0]["treat_area_frac"], 3),
        "la_dec2_ft": fmt(dla[-1]["treat_area_frac"], 3),
        "la_dec2_mtf15": fmt(dla[-1]["mtf_15cpd"], 3),
        "la_dec_gain_pct": fmt(la_dec_gain_pct, 1),
        # Accommodative lag audit
        "lag_0_df_dose": fmt(lags[0]["df_cl_dose_D"], 3),
        "lag_0_la_dose": fmt(lags[0]["la_spec_dose_D"], 3),
        "lag_1p5_df_dose": fmt(lags[2]["df_cl_dose_D"], 3),
        "lag_1p5_la_dose": fmt(lags[2]["la_spec_dose_D"], 3),
        "lag_2p5_df_dose": fmt(lags[4]["df_cl_dose_D"], 3),
        "lag_2p5_la_dose": fmt(lags[4]["la_spec_dose_D"], 3),
    }
    (EV_DIR / "results.json").write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    return results


def main() -> None:
    raw = run_sandbox()
    assert raw["all_checks_passed"] is True, raw["checks"]
    make_figures(raw)
    res = build_results_json(raw)
    print(json.dumps({"status": "P06_STUDY_COMPLETE", "gci_pct": res["df_gci_fine_pct"], "strehl_5mm": res["df_5mm_strehl_fourier"]}, indent=2))


if __name__ == "__main__":
    main()
