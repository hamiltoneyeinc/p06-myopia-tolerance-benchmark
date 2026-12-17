#!/usr/bin/env python3
"""Generate the three figures of paper/paper.typ as pure vector PDFs (pass --png for 300-DPI PNG copies).

Run from the repository root: python3 paper/make_figures.py

The public receipts store headline values only, not the sweep curves. This script therefore reruns the
wave-optics study with a NumPy port of sim/p06_sandbox_worker.py. check_receipts() compares every simulated
value in evidence/results.json with the port at the stored precision and stops the run on any disagreement.
The Parseval residual depends on the FFT library, so it is checked only against its gate. The port shares the
formulas of the worker, so agreement shows reproducibility. Two closed forms give a separate check. Figures are
drawn at their placed width, so font sizes print at true size.
"""
import argparse
import json
import math
from functools import lru_cache
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from matplotlib import font_manager
from matplotlib.lines import Line2D
from matplotlib.patches import Circle

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "paper" / "figures"


def load(name):
    return json.loads((ROOT / "evidence" / name).read_text(encoding="utf-8"))


results = load("results.json")
expected = load("expected.json")
receipt = load("receipt.json")
frozen = expected["frozen_parameters"]
limits = expected["tolerances"]

WIDTH = 6.80  # placed width in inches (letter page, 0.85 in side margins)

# Study inputs, as set in sim/p06_sandbox_worker.py (meters and diopters)
WAVELENGTH = frozen["wavelength_nm"] * 1e-9
R_CARRIER = 0.0015
R_RING = 0.0025  # outer radius of the DF-CL treatment ring
R_LENSLET = 0.0005
PITCH = 0.0014
LATTICE_RADIUS = 0.006
ADD = {"df": 2.00, "la": 3.50}
PAD = 4
TARGET_CPD = 15.0
PUPILS_MM = (3.0, 3.5, 4.0, 4.5, 5.0, 6.0)
DEFOCUS_D = tuple(-1.0 + 0.25 * k for k in range(23))
SHIFTS_MM = (0.0, 0.5, 1.0, 1.5, 2.0)
LAGS_D = (0.0, 1.0, 1.5, 2.0, 2.5)
PEAK_FLOOR_D = {"df": 1.0, "la": 1.25}  # lowest defocus searched for a treatment peak

BLACK = "#000000"
GRID = "#5a6772"
CARRIER = "#f2f2f2"
# Okabe-Ito colors
BLUE = "#0072B2"
GREEN = "#009E73"
VERMILLION = "#D55E00"

NAMES = {"df": "DF-CL", "la": "LA-Spec"}
STYLE = {"df": dict(color=BLUE, marker="o"), "la": dict(color=VERMILLION, marker="s")}
MARK = dict(markersize=4.0, markeredgecolor=BLACK, markeredgewidth=0.4)
MASK = dict(facecolor="white", edgecolor="none", pad=1.0)
LEGEND = dict(frameon=True, facecolor="white", edgecolor="none", framealpha=1.0, fancybox=False, handlelength=1.8,
              handletextpad=0.5, labelspacing=0.3, columnspacing=1.0, borderpad=0.2, borderaxespad=0.2)

# Stop if Liberation Sans is missing instead of silently substituting another font.
font_manager.findfont("Liberation Sans", fallback_to_default=False)
plt.rcParams.update({
    "font.family": "sans-serif",
    "font.sans-serif": ["Liberation Sans", "DejaVu Sans"],
    "mathtext.fontset": "custom",
    "mathtext.rm": "Liberation Sans",
    "mathtext.sf": "Liberation Sans",
    "mathtext.tt": "Liberation Sans",
    "mathtext.cal": "Liberation Sans",
    "mathtext.it": "Liberation Sans:italic",
    "mathtext.bf": "Liberation Sans:bold",
    "mathtext.fallback": None,
    "font.size": 8.5,
    "axes.titlesize": 9,
    "axes.titlepad": 6,
    "axes.labelsize": 8.5,
    "xtick.labelsize": 8.5,
    "ytick.labelsize": 8.5,
    "legend.fontsize": 8.5,
    "text.color": BLACK,
    "axes.edgecolor": BLACK,
    "axes.labelcolor": BLACK,
    "xtick.color": BLACK,
    "ytick.color": BLACK,
    "axes.linewidth": 0.6,
    "xtick.major.width": 0.6,
    "ytick.major.width": 0.6,
    "xtick.major.size": 3,
    "ytick.major.size": 3,
    "axes.spines.top": False,
    "axes.spines.right": False,
    "axes.axisbelow": True,
    "pdf.fonttype": 42,
    "ps.fonttype": 42,
})


def require(condition, message):
    if not condition:
        raise ValueError(f"Receipt check failed: {message}")


def stored(key):
    """Numeric value of a receipt, which is stored as a rounded string."""
    return float(results[key])


def lenslet_centers():
    """Centers of the hexagonal lattice whose lenslets do not overlap the 3.0 mm clear zone."""
    reach = math.ceil(LATTICE_RADIUS / PITCH) + 2
    centers = []
    for i in range(-reach, reach + 1):
        for j in range(-reach, reach + 1):
            x, y = PITCH * (i + 0.5 * j), PITCH * (math.sqrt(3.0) / 2.0 * j)
            if R_CARRIER + R_LENSLET <= math.hypot(x, y) <= LATTICE_RADIUS + PITCH:
                centers.append((x, y))
    return centers


LENSLETS = lenslet_centers()


@lru_cache(maxsize=None)
def pupil_mask(design, samples, pupil_mm, shift_mm):
    """Aperture, treated samples, treatment wavefront (m), squared pupil radius (m^2), and sample spacing (m)."""
    diameter = pupil_mm * 1e-3
    radius = 0.5 * diameter
    dx = diameter / samples
    axis = (np.arange(samples) + 0.5) * dx - radius
    x, y = np.meshgrid(axis, axis)
    r2 = x * x + y * y
    aperture = r2 <= radius * radius
    lens_x = x - shift_mm * 1e-3
    if design == "df":
        lens_r2 = lens_x * lens_x + y * y
        treated = aperture & (lens_r2 >= R_CARRIER * R_CARRIER) & (lens_r2 <= R_RING * R_RING)
        sag = lens_r2 - R_CARRIER * R_CARRIER
    else:
        nearest = np.full(r2.shape, np.inf)
        for cx, cy in LENSLETS:
            nearest = np.minimum(nearest, (lens_x - cx) ** 2 + (y - cy) ** 2)
        treated = aperture & (nearest <= R_LENSLET * R_LENSLET)
        sag = nearest - R_LENSLET * R_LENSLET
    wave = np.where(treated, -0.5 * ADD[design] * sag, 0.0)
    return aperture, treated, wave, r2, dx


def radial_mtf(mtf, dx):
    """Mean of 72 bilinear samples on the 15 cpd circle."""
    size = mtf.shape[0]
    radius = TARGET_CPD / ((dx / WAVELENGTH) * (math.pi / 180.0))
    angles = np.linspace(0.0, 2.0 * math.pi, 72, endpoint=False)
    kx, ky = np.mod(radius * np.cos(angles), size), np.mod(radius * np.sin(angles), size)
    fx, fy = kx - np.floor(kx), ky - np.floor(ky)
    x0, y0 = np.floor(kx).astype(int) % size, np.floor(ky).astype(int) % size
    x1, y1 = (x0 + 1) % size, (y0 + 1) % size
    return float(np.mean((1 - fx) * (1 - fy) * mtf[y0, x0] + fx * (1 - fy) * mtf[y0, x1]
                         + (1 - fx) * fy * mtf[y1, x0] + fx * fy * mtf[y1, x1]))


@lru_cache(maxsize=None)
def simulate(design, samples=128, pupil_mm=5.0, defocus=0.0, shift_mm=0.0, treat=True):
    aperture, treated, wave, r2, dx = pupil_mask(design, samples, pupil_mm, shift_mm)
    phase = (2.0 * math.pi / WAVELENGTH) * (0.5 * defocus * r2 + (wave if treat else 0.0))
    field = aperture * np.exp(1j * phase)
    size = PAD * samples
    psf = np.abs(np.fft.fft2(field, s=(size, size)) / size) ** 2
    energy_in, energy_out = float(np.sum(np.abs(field) ** 2)), float(np.sum(psf))
    mtf = np.abs(np.fft.fft2(psf) / energy_out)
    return {
        "fill": float(treated.sum() / aperture.sum()),
        "strehl": float(psf[0, 0] / (energy_in / size) ** 2),
        "mtf": radial_mtf(mtf, dx),
        "parseval": abs(energy_in - energy_out) / energy_in,
    }


def pupil_sweep(design):
    return [simulate(design, pupil_mm=pupil) for pupil in PUPILS_MM]


def focus_sweep(design):
    return [simulate(design, defocus=defocus) for defocus in DEFOCUS_D]


def shift_sweep(design):
    return [simulate(design, shift_mm=shift) for shift in SHIFTS_MM]


def treatment_metric(design, lag):
    """Area-weighted treatment-zone defocus (D) on the 256 x 256 sampled fill."""
    return simulate(design, 256)["fill"] * (ADD[design] - lag)


def treatment_peak(design):
    rows = [(row["mtf"], defocus) for row, defocus in zip(focus_sweep(design), DEFOCUS_D)
            if defocus >= PEAK_FLOOR_D[design]]
    return max(rows)


def check_geometry():
    """Closed forms that do not use the simulator."""
    require((frozen["carrier_diam_mm"], frozen["ref_pupil_diam_mm"], frozen["df_cl_add_D"], frozen["la_spec_add_D"],
             frozen["la_spec_lenslet_diam_mm"], frozen["la_spec_pitch_mm"], frozen["ref_spatial_freq_cpd"])
            == (3.0, 5.0, ADD["df"], ADD["la"], 1.0, 1.4, TARGET_CPD), "mask constants equal the frozen parameters")
    fill = 1.0 - (frozen["carrier_diam_mm"] / frozen["ref_pupil_diam_mm"]) ** 2
    tolerance = limits["frozen_analytical_abs_err_max"]
    require(abs(fill - frozen["exact_treat_frac_5mm"]) <= tolerance, "exact treatment fill")
    require(abs((1.0 - fill) ** 2 - frozen["exact_coherent_strehl_5mm"]) <= tolerance, "exact coherent limit")

    # The on-axis field of a quadratic-phase annulus integrates to a sinc in r^2.
    half_phase = math.pi * 0.5 * ADD["df"] * (R_RING**2 - R_CARRIER**2) / WAVELENGTH
    residual = np.exp(-1j * half_phase) * math.sin(half_phase) / half_phase
    strehl = abs((1.0 - fill) + fill * residual) ** 2
    require(f"{strehl:.4f}" == results["df_5mm_strehl_fourier"], f"closed-form annulus Strehl {strehl:.6f}")

    # Diffraction-limited MTF of a clear 3.0 mm pupil
    cutoff = 0.003 / WAVELENGTH * math.pi / 180.0
    s = TARGET_CPD / cutoff
    clear = 2.0 / math.pi * (math.acos(s) - s * math.sqrt(1.0 - s * s))
    require(abs(clear - stored("df_3mm_mtf15")) <= 1e-3, f"closed-form clear-pupil MTF {clear:.4f}")
    return {
        "df_5mm_ft_exact": f"{fill:.2f}",
        "df_5mm_scoh_exact": f"{(1.0 - fill) ** 2:.4f}",
        "df_5mm_geom_exact": f"{1.0 - fill:.2f}",
    }


def check_convergence():
    df = [simulate("df", samples)["mtf"] for samples in (64, 128, 256)]
    la = [simulate("la", samples)["mtf"] for samples in (64, 128, 256)]
    first, second = df[0] - df[1], df[1] - df[2]
    require(first > second > 0, "DF-CL changes shrink under refinement")
    order = math.log2(first / second)
    change = second / df[2]
    factor = 2.0**order
    fine, middle = 1.25 * change / (factor - 1.0), 1.25 * first / df[1] / (factor - 1.0)
    require(0 < la[1] - la[0] < la[2] - la[1], "LA-Spec changes grow under refinement")
    require(results["la_conv_status"] == "non_monotone_gci_withheld", "LA-Spec convergence index withheld")
    return {
        "df_gci_f3": f"{df[0]:.5f}",
        "df_gci_f2": f"{df[1]:.5f}",
        "df_gci_f1": f"{df[2]:.5f}",
        "df_gci_fext": f"{(factor * df[2] - df[1]) / (factor - 1.0):.5f}",
        "df_p_obs": f"{order:.3f}",
        "df_gci_fine_pct": f"{100.0 * fine:.4f}",
        "df_asym_ratio": f"{middle / (factor * fine):.4f}",
        "la_mtf15_64": f"{la[0]:.5f}",
        "la_mtf15_128": f"{la[1]:.5f}",
        "la_mtf15_256": f"{la[2]:.5f}",
        "la_ea21_pct": f"{100.0 * abs(la[2] - la[1]) / la[2]:.2f}",
    }


def check_centered():
    df, la = simulate("df", 256), simulate("la", 256)
    active, disabled = simulate("df")["strehl"], simulate("df", treat=False)["strehl"]
    # Four-decimal fills quoted in the text. They come from the raw run, which is not public.
    require((f"{df['fill']:.4f}", f"{la['fill']:.4f}") == ("0.6397", "0.1693"), "four-decimal sampled fills")
    require(la["strehl"] < (1.0 - la["fill"]) ** 2, "LA-Spec Strehl lies below its coherent limit")
    return {
        "phase_strehl_on": f"{active:.4f}",
        "phase_recovery_ratio": f"{disabled / active:.2f}",
        "df_5mm_ft_num": f"{df['fill']:.3f}",
        "df_5mm_strehl_fourier": f"{df['strehl']:.4f}",
        "df_5mm_mtf15": f"{df['mtf']:.3f}",
        "df_5mm_geom_over_fourier": f"{0.36 / df['strehl']:.2f}",
        "la_5mm_ft_num": f"{la['fill']:.3f}",
        "la_5mm_strehl_fourier": f"{la['strehl']:.4f}",
        "la_5mm_scoh_asymp": f"{(1.0 - la['fill']) ** 2:.4f}",
        "la_5mm_mtf15": f"{la['mtf']:.3f}",
        "la_over_df_mtf15_ratio": f"{la['mtf'] / df['mtf']:.2f}",
    }


def check_sweeps():
    pupil = {design: dict(zip(PUPILS_MM, pupil_sweep(design))) for design in NAMES}
    shift = {design: shift_sweep(design) for design in NAMES}
    texts = {
        "df_3mm_mtf15": f"{pupil['df'][3.0]['mtf']:.3f}",
        "df_4mm_ft": f"{pupil['df'][4.0]['fill']:.3f}",
        "df_4mm_strehl": f"{pupil['df'][4.0]['strehl']:.4f}",
        "df_6mm_ft": f"{pupil['df'][6.0]['fill']:.3f}",
        "df_6mm_strehl": f"{pupil['df'][6.0]['strehl']:.4f}",
        "la_6mm_ft": f"{pupil['la'][6.0]['fill']:.3f}",
        "la_6mm_mtf15": f"{pupil['la'][6.0]['mtf']:.3f}",
        "df_dec_drop_pct": f"{100.0 * (1.0 - shift['df'][-1]['fill'] / shift['df'][0]['fill']):.1f}",
        "la_dec_gain_pct": f"{100.0 * (shift['la'][-1]['fill'] / shift['la'][0]['fill'] - 1.0):.1f}",
    }
    for design in NAMES:
        peak, defocus = treatment_peak(design)
        texts[f"{design}_sec_peak_D"] = f"{defocus:.2f}"
        texts[f"{design}_sec_peak_mtf15"] = f"{peak:.3f}"
        texts[f"{design}_dec0_ft"] = f"{shift[design][0]['fill']:.3f}"
        texts[f"{design}_dec2_ft"] = f"{shift[design][-1]['fill']:.3f}"
        texts[f"{design}_dec2_mtf15"] = f"{shift[design][-1]['mtf']:.3f}"
        for tag, lag in (("0", 0.0), ("1p5", 1.5), ("2p5", 2.5)):
            texts[f"lag_{tag}_{design}_dose"] = f"{treatment_metric(design, lag):.3f}"

    # Statements in the text that no stored receipt covers
    focus = dict(zip(DEFOCUS_D, focus_sweep("la")))
    require(f"{focus[1.0]['mtf']:.3f}" == "0.023", "LA-Spec MTF of 0.023 at +1.00 D")
    require(f"{focus[3.5]['mtf']:.3f}" == "0.016", "LA-Spec MTF of 0.016 at +3.50 D")
    require(pupil["la"][3.5]["fill"] == 0.0 < pupil["la"][4.0]["fill"], "no lenslet inside a 3.5 mm pupil")
    require(f"{min(math.hypot(*center) for center in LENSLETS) * 1e3:.2f}" == "2.42", "innermost lenslet centers")
    return texts


def check_gates():
    require(receipt["all_passed"] and all(check["passed"] for check in receipt["checks"]), "all stored gates passed")
    require(len(receipt["checks"]) == 10, "ten stored gates")
    require(results == receipt["metrics"], "results.json equals the metrics of the replay receipt")
    worst = max(
        [run["parseval"] for design in NAMES
         for run in pupil_sweep(design) + focus_sweep(design) + shift_sweep(design)
         + [simulate(design, samples) for samples in (64, 128, 256)]]
        + [simulate("df", 128, treat=False)["parseval"]]
    )
    limit = limits["parseval_energy_rel_err_max"]
    require(max(worst, stored("parseval_max_err")) <= limit, "Parseval residuals within the gate")
    require(stored("phase_recovery_ratio") >= limits["phase_disable_strehl_ratio_min"], "phase gate")
    require(stored("df_gci_fine_pct") <= 100.0 * limits["fourier_mtf_gci_fine_rel_max"], "convergence gate")
    require(stored("df_5mm_strehl_fourier") <= limits["df_cl_strehl_5mm_max"], "DF-CL Strehl gate")
    for design, name in (("df", "df_cl"), ("la", "la_spec")):
        low, high = (limits[f"{name}_secondary_peak_{end}_D"] for end in ("min", "max"))
        require(low <= stored(f"{design}_sec_peak_D") <= high, f"{NAMES[design]} peak window")


def check_receipts():
    """Stop unless the port and the closed forms reproduce every simulated value in the receipts."""
    texts = {**check_geometry(), **check_convergence(), **check_centered(), **check_sweeps()}
    for key, text in texts.items():
        require(text == results[key], f"{key}: computed {text}, stored {results[key]}")
    check_gates()
    print(f"Receipts agree: {len(texts)} values recomputed")


def add_axes_inches(fig, left, bottom, width, height):
    """Add axes at a position given in inches."""
    fig_w, fig_h = fig.get_size_inches()
    return fig.add_axes([left / fig_w, bottom / fig_h, width / fig_w, height / fig_h])


def add_grid(ax):
    ax.grid(linestyle="--", linewidth=0.5, color=GRID, alpha=0.3)


def save(fig, name, write_png):
    """Write the vector PDF embedded in the paper and, on request, a 300-DPI PNG."""
    OUT.mkdir(parents=True, exist_ok=True)
    pdf_path = OUT / f"{name}.pdf"
    fig.savefig(pdf_path, metadata={"CreationDate": None})
    print(f"Generated {pdf_path.relative_to(ROOT)}")
    if write_png:
        png_path = OUT / f"{name}.png"
        fig.savefig(png_path, dpi=300)
        print(f"Generated {png_path.relative_to(ROOT)}")
    plt.close(fig)


def fig1_pupil_masks(write_png):
    """Exact geometry of both masks inside a 5.0 mm pupil, centered and shifted by 2.0 mm."""
    fig = plt.figure(figsize=(WIDTH, 2.15))
    panels = (("df", 0.0, "df_dec0_ft"), ("df", 2.0, "df_dec2_ft"), ("la", 0.0, "la_dec0_ft"), ("la", 2.0, "la_dec2_ft"))
    for k, (design, shift, key) in enumerate(panels):
        ax = add_axes_inches(fig, 0.10 + 1.70 * k, 0.28, 1.50, 1.50)
        ax.set_xlim(-2.6, 2.6)
        ax.set_ylim(-2.6, 2.6)
        ax.set_aspect("equal")
        ax.axis("off")
        pupil = ax.add_patch(Circle((0, 0), 2.5, facecolor=CARRIER, edgecolor="none", zorder=1))
        zone = dict(facecolor=STYLE[design]["color"], edgecolor=BLACK, linewidth=0.4)
        if design == "df":
            patches = [Circle((shift, 0), 1e3 * R_RING, zorder=2, **zone),
                       Circle((shift, 0), 1e3 * R_CARRIER, facecolor=CARRIER, edgecolor=BLACK, linewidth=0.4, zorder=3)]
        else:
            patches = [Circle((1e3 * x + shift, 1e3 * y), 1e3 * R_LENSLET, zorder=2, **zone) for x, y in LENSLETS]
        for patch in patches:
            ax.add_patch(patch)
            patch.set_clip_path(pupil)
        ax.add_patch(Circle((0, 0), 2.5, facecolor="none", edgecolor=BLACK, linewidth=1.0, zorder=4))
        ax.plot([shift], [0], marker="+", markersize=6, markeredgewidth=0.9, color=BLACK, zorder=5)
        position = "centered" if shift == 0 else f"{shift:.1f} mm shift"
        ax.set_title(f"({'abcd'[k]}) {NAMES[design]}, {position}", fontsize=8.5)
        fig.text((0.85 + 1.70 * k) / WIDTH, 0.12 / 2.15, rf"Fill $f_t$ = {results[key]}", ha="center", va="center")
    save(fig, "fig1_pupil_masks", write_png)


def fig2_strehl_focus(write_png):
    fig = plt.figure(figsize=(WIDTH, 2.95))

    # (a) On-axis distance Strehl against pupil diameter
    ax = add_axes_inches(fig, 0.52, 0.48, 2.72, 2.15)
    df, la = pupil_sweep("df"), pupil_sweep("la")
    carrier = np.array([1.0 - row["fill"] for row in df])
    ax.plot(PUPILS_MM, [row["strehl"] for row in df], linewidth=1.5, zorder=4, label="DF-CL, FFT", **STYLE["df"], **MARK)
    ax.plot(PUPILS_MM, [row["strehl"] for row in la], linewidth=1.5, zorder=4, label="LA-Spec, FFT", **STYLE["la"],
            **MARK)
    ax.plot(PUPILS_MM, carrier**2, linestyle="--", linewidth=1.2, color=GREEN, zorder=5, label=r"DF-CL, $(1 - f_t)^2$")
    ax.plot(PUPILS_MM, carrier, linestyle=":", linewidth=1.4, color=BLACK, zorder=3, label=r"DF-CL, $1 - f_t$")
    ax.set_xlim(2.85, 6.15)
    ax.set_xticks([3, 4, 5, 6])
    ax.set_ylim(0, 1.38)
    ax.set_yticks([0, 0.25, 0.5, 0.75, 1.0], ["0", "0.25", "0.50", "0.75", "1.00"])
    ax.set_xlabel("Pupil diameter (mm)")
    ax.set_ylabel("On-axis distance Strehl ratio")
    ax.set_title("(a) Coherent limit")
    add_grid(ax)
    ax.legend(loc="upper right", ncol=2, **LEGEND)

    # (b) Through-focus contrast at a 5.0 mm pupil
    ax = add_axes_inches(fig, 3.88, 0.48, 2.82, 2.15)
    for design, label in (("df", "DF-CL (+2.00 D ring)"), ("la", "LA-Spec (+3.50 D lenslets)")):
        ax.axvline(ADD[design], linestyle="--", linewidth=0.9, color=STYLE[design]["color"], zorder=2)
        ax.plot(DEFOCUS_D, [row["mtf"] for row in focus_sweep(design)], linewidth=1.5, zorder=4, label=label,
                **STYLE[design], **MARK)
    for design, x, y in (("df", 2.15, 0.44), ("la", 2.45, 0.17)):
        ax.text(x, y, f"{NAMES[design]}\n{results[f'{design}_sec_peak_mtf15']} at +{results[f'{design}_sec_peak_D']} D",
                ha="left", va="center", bbox=MASK, zorder=3)
    ax.set_xlim(-1.15, 4.65)
    ax.set_xticks([-1, 0, 1, 2, 3, 4])
    ax.set_ylim(0, 0.9)
    ax.set_yticks([0, 0.2, 0.4, 0.6, 0.8])
    ax.set_xlabel("Through-focus defocus (D, + = myopic)")
    ax.set_ylabel("MTF at 15 cpd")
    ax.set_title("(b) Through-focus response, 5.0 mm pupil")
    add_grid(ax)
    ax.legend(loc="upper right", **LEGEND)
    save(fig, "fig2_strehl_focus", write_png)


def fig3_shift_lag_grid(write_png):
    fig = plt.figure(figsize=(WIDTH, 2.85))
    bottom, height = 0.48, 2.05

    # (a) Lateral shift: fill (solid) and distance contrast (dashed)
    ax = add_axes_inches(fig, 0.50, bottom, 1.80, height)
    for design in NAMES:
        rows = shift_sweep(design)
        ax.plot(SHIFTS_MM, [row["fill"] for row in rows], linewidth=1.5, zorder=4, **STYLE[design], **MARK)
        ax.plot(SHIFTS_MM, [row["mtf"] for row in rows], linewidth=1.2, linestyle="--", zorder=3, **STYLE[design], **MARK)
    handles = [Line2D([], [], linewidth=1.5, label=NAMES[design], **STYLE[design], **MARK) for design in NAMES]
    handles += [Line2D([], [], color=BLACK, linewidth=1.5, label=r"Fill $f_t$"),
                Line2D([], [], color=BLACK, linewidth=1.2, linestyle="--", label="MTF")]
    ax.set_xlim(-0.12, 2.12)
    ax.set_xticks([0, 1, 2])
    ax.set_ylim(0, 1.0)
    ax.set_yticks([0, 0.2, 0.4, 0.6, 0.8])
    ax.set_xlabel("Lateral shift (mm)")
    ax.set_ylabel("Fill or MTF at 15 cpd")
    ax.set_title("(a) Lateral shift")
    add_grid(ax)
    ax.legend(handles=handles, loc="upper center", ncol=2, **LEGEND)

    # (b) Algebraic treatment-zone metric against lag
    ax = add_axes_inches(fig, 2.88, bottom, 1.58, height)
    for design in NAMES:
        ax.plot(LAGS_D, [treatment_metric(design, lag) for lag in LAGS_D], linewidth=1.5, zorder=4, label=NAMES[design],
                **STYLE[design], **MARK)
    ax.axhline(0.0, linestyle="--", linewidth=0.9, color=BLACK, zorder=2)
    ax.text(0.0, 0.14, "Myopic", ha="left", va="center", bbox=MASK, zorder=2.5)
    ax.text(0.0, -0.16, "Hyperopic", ha="left", va="center", bbox=MASK, zorder=2.5)
    ax.set_xlim(-0.15, 2.65)
    ax.set_xticks([0, 1, 2])
    ax.set_ylim(-0.6, 1.6)
    ax.set_yticks([-0.5, 0, 0.5, 1.0, 1.5])
    ax.set_xlabel("Accommodative lag (D)")
    ax.set_ylabel(r"Metric $\Phi_\mathrm{dose}$ (D)", labelpad=1)
    ax.set_title("(b) Lag sign flip")
    add_grid(ax)
    ax.legend(loc="upper right", **LEGEND)

    # (c) Change of the distance MTF from the coarsest grid
    ax = add_axes_inches(fig, 5.10, bottom, 1.58, height)
    for design, keys in (("df", ("df_gci_f3", "df_gci_f2", "df_gci_f1")),
                         ("la", ("la_mtf15_64", "la_mtf15_128", "la_mtf15_256"))):
        values = [stored(key) for key in keys]
        ax.plot(range(3), [1e3 * (value - values[0]) for value in values], linewidth=1.5, zorder=4, label=NAMES[design],
                **STYLE[design], **MARK)
    ax.axhline(1e3 * (stored("df_gci_fext") - stored("df_gci_f3")), linestyle="--", linewidth=0.9, color=BLUE, zorder=2)
    ax.text(-0.15, -3.0, "DF-CL extrapolate", ha="left", va="center", bbox=MASK, zorder=2.5)
    ax.set_xlim(-0.25, 2.25)
    ax.set_xticks(range(3), ["64", "128", "256"])
    ax.set_ylim(-3.5, 3.9)
    ax.set_yticks([-2, 0, 2])
    ax.set_xlabel("Samples across pupil")
    ax.set_ylabel("Change in MTF × 1000", labelpad=1)
    ax.set_title("(c) Grid refinement")
    add_grid(ax)
    ax.legend(loc="upper left", **LEGEND)
    save(fig, "fig3_shift_lag_grid", write_png)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Check the receipts and draw the paper figures.")
    parser.add_argument("--png", action="store_true", help="also write 300-DPI PNG copies")
    png = parser.parse_args().png
    check_receipts()
    fig1_pupil_masks(png)
    fig2_strehl_focus(png)
    fig3_shift_lag_grid(png)
