#!/usr/bin/env python3
"""Public Open Demo — P06 Single-Design Myopia-Control Optical Tolerance & Lag Sign-Flip Checker.

Evaluates concentric pupil-size gating, accommodative-lag sign-flip margin, and asymptotic coherent
Strehl ceiling for one optical myopia-control design. Multi-design R&D Fourier tolerance scoring
pipelines reside in the commercial dual-licensed suite outside this public repository.
"""
from __future__ import annotations

import argparse
import json
import math


def evaluate_concentric_tolerance(
    carrier_diam_mm: float,
    pupil_diam_mm: float,
    add_D: float,
    lag_D: float,
) -> dict:
    for v in (carrier_diam_mm, pupil_diam_mm, add_D, lag_D):
        if not math.isfinite(v):
            raise ValueError(f"Non-finite input: {v}")
    if carrier_diam_mm < 0.5 or pupil_diam_mm < 1.0 or pupil_diam_mm > 10.0 or add_D <= 0.0 or lag_D < 0.0:
        raise ValueError("Invalid physical pupil or add parameters")

    if pupil_diam_mm <= carrier_diam_mm:
        f_t = 0.0
    else:
        f_t = 1.0 - (carrier_diam_mm / pupil_diam_mm) ** 2
    net_defocus = add_D - lag_D
    dose = f_t * net_defocus
    s_coh = (1.0 - f_t) ** 2
    geom_frac = 1.0 - f_t
    regime = "photopic_blackout" if f_t == 0.0 else ("myopic_defocus" if dose > 0.0 else ("zero_neutral" if dose == 0.0 else "hyperopic_sign_flip"))
    return {
        "carrier_diam_mm": carrier_diam_mm,
        "pupil_diam_mm": pupil_diam_mm,
        "treatment_area_fraction": f_t,
        "net_treatment_defocus_D": net_defocus,
        "area_weighted_defocus_dose_D": dose,
        "asymptotic_coherent_strehl": s_coh,
        "geometric_carrier_fraction": geom_frac,
        "optical_regime": regime,
    }


def main() -> None:
    p = argparse.ArgumentParser(description="P06 Open Myopia-Control Optical Tolerance Demo")
    p.add_argument("--carrier", type=float, default=3.0, help="Central carrier diameter (mm)")
    p.add_argument("--pupil", type=float, default=5.0, help="Pupil diameter (mm)")
    p.add_argument("--add", type=float, default=2.0, help="Treatment add power (D)")
    p.add_argument("--lag", type=float, default=1.5, help="Accommodative lag (D)")
    args = p.parse_args()
    try:
        res = evaluate_concentric_tolerance(args.carrier, args.pupil, args.add, args.lag)
    except ValueError as exc:
        p.error(str(exc))
    print(json.dumps(res, indent=2, allow_nan=False))


if __name__ == "__main__":
    main()
