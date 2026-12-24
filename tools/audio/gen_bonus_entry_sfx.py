#!/usr/bin/env python3
"""Dźwięki wejścia w bonus „Trzynastka” (24.12.2026, BonusStampEntry). Czysta synteza, warsztat jak gen_win_sfx.py.

  python3 tools/audio/gen_bonus_entry_sfx.py [id…] [--list]      # → assets/sfx/v4/<id>.wav

Zgranie z obrazem (s pliku; chwile zagrania: BonusStampEntry.SOUNDS, oś = s od uderzenia):
- bonus_stamp_fall   – gra od −0,87 s: cień rośnie, stempel opada; świst urywa się w 0,87 s (uderzenie).
- bonus_stamp_hit    – 0,00: żelazo i guma w kamienną posadzkę, mokry tusz, szafa automatu się trzęsie.
- bonus_stamp_blast  – +0,05 (koniec hit-stopu): wybuch spod gumy, odłamki, dzwon D.
- bonus_stamp_settle – +0,30: nazwa wbija się pod odcisk (NAME_HIT s pliku), kamyki i druki opadają, żar syczy.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_ui_sfx as ui  # noqa: E402
from dsp import (PLATE, SR, bp, empty, env_ad, lp, midi_hz, modal, n_of, noise, pink, place, reverb,  # noqa: E402
                 strike, sweep_bp, t_of, thump, to_st, write_wav)
from gen_old_sfx import chain  # noqa: E402
from gen_reel_sfx import ROOT, cabinet, ir  # noqa: E402
from gen_sfx import church_bell, coin  # noqa: E402

OUT = os.path.join(ROOT, "assets", "sfx", "v4")
LEAD = 0.87
NAME_HIT = 0.16


def s_fall(rng):
    n = n_of(LEAD)
    k = np.linspace(0, 1, n)
    air = sweep_bp(pink(n, rng), 160, 1500, q=1.5, blocks=48) * k ** 2.6 * 1.6
    edge = sweep_bp(noise(n, rng), 700, 3600, q=5.0, blocks=48) * k ** 4 * 0.5      # krawędź żelaza tnie powietrze
    press = np.sin(2 * np.pi * np.cumsum(34 + 46 * k ** 2) / SR) * k ** 1.8 * 0.55   # słup powietrza pod stemplem
    x = (air + edge + press) * np.clip((t_of(n)[-1] - t_of(n)) / 0.012, 0, 1)
    b = to_st(x)
    b[:, 0] *= 0.75 + 0.25 * k                                                     # nadlatuje z prawej
    return place(b, to_st(chain(rng, 0.6, 9, 700, 1700)) * 0.10, 0.12, pan=0.3)[:n]


def s_hit(rng):
    b = place(empty(1.4), thump(1.1, 108, 30, rng, body=0.42, noise_amt=0.5, nf=380) * 1.35, 0.0)
    b = place(b, ui.s_stamp(rng, f_body=84.0, f_desk=126.0, ink=1.3)[:n_of(0.7)], 0.0, gain=0.8)
    b = place(b, modal(0.9, 128, PLATE[0], [d * 0.7 for d in PLATE[1]], PLATE[2], rng, detune=0.012), 0.0, gain=0.4)
    b = place(b, strike(n_of(0.1), rng, bright=2600, dur=0.006), 0.0, gain=0.9)
    b = place(b, cabinet(rng, 74, 1.0), 0.01, gain=0.7, pan=0.45)
    wet = bp(noise(n_of(0.12), rng), 500, 2300) * env_ad(n_of(0.12), 0.012, 0.05)   # tusz spod gumy
    return reverb(place(b, wet, 0.015, gain=0.35), ir("stone"), 0.22)


def s_blast(rng):
    d = 2.6
    n = n_of(d)
    boom = lp(pink(n, rng), 210) * env_ad(n, 0.006, 0.55) * 3.0
    roar = sweep_bp(noise(n, rng), 1500, 190, q=0.9, blocks=64) * env_ad(n, 0.004, 0.33) * 1.5
    b = place(empty(d), thump(1.4, 72, 25, rng, body=0.65, noise_amt=0.3, nf=240) * 1.2, 0.0)
    b = place(place(b, boom, 0.0), roar, 0.0)
    spit = ui.crackle(n_of(0.9), rng, 230.0, 700, 4200) * env_ad(n_of(0.9), 0.01, 0.3)  # odłamki i krople
    b = place(b, spit, 0.02, gain=0.7, pan=-0.35)
    b = place(b, ui.crackle(n_of(0.8), rng, 170.0, 400, 2600) * env_ad(n_of(0.8), 0.02, 0.28), 0.04, gain=0.7, pan=0.35)
    b = place(b, church_bell(rng, midi_hz(38), 2.4, 0.5, 0.5), 0.0, gain=0.8)
    b = place(b, to_st(chain(rng, 0.8, 14, 600, 1800)) * 0.22, 0.10, pan=0.3)
    return reverb(b, ir("hall"), 0.3)


def s_settle(rng):
    b = place(empty(2.0), thump(0.5, 122, 46, rng, body=0.2, noise_amt=0.6, nf=700) * 0.9, NAME_HIT)
    b = place(b, modal(0.7, 236, PLATE[0], [d * 0.5 for d in PLATE[1]], PLATE[2], rng, detune=0.01), NAME_HIT, gain=0.32)
    b = place(b, strike(n_of(0.08), rng, bright=3000, dur=0.004), NAME_HIT, gain=0.6)
    for i in range(26):  # kamyki i żużel na posadzkę, coraz rzadziej
        at = 0.12 + 1.35 * (i / 26) ** 1.5 + rng.uniform(0, 0.05)
        g = rng.uniform(0.15, 0.5) * (1 - at / 1.9)
        p = thump(0.09, rng.uniform(260, 620), rng.uniform(130, 260), rng, body=0.018, noise_amt=0.9, nf=1900)
        b = place(b, p, at, gain=g, pan=rng.uniform(-0.8, 0.8))
        if i % 9 == 4:
            b = place(b, coin(rng, f0=1900, dur=0.12, amp=0.3, dark=1.0), at + 0.01, gain=g, pan=rng.uniform(-0.6, 0.6))
    for at, pan in ((0.34, -0.5), (0.62, 0.4), (0.9, -0.1)):                       # druki opadają
        m = n_of(0.2)
        b = place(b, bp(pink(m, rng), 500, 2200) * ui.swell(m, 0.05, 0.1, 0.4), at, gain=0.22, pan=pan)
    m = n_of(1.7)
    hiss = bp(noise(m, rng), 1800, 5200) * ui.swell(m, 0.2, 0.9, 0.25) * (0.4 + 0.6 * ui.smooth_rand(m, rng, 14.0))
    b = place(b, hiss, 0.1, gain=0.06)
    return reverb(b, ir("stone"), 0.24)


SOUNDS = {
    "bonus_stamp_fall": (s_fall, "świst opadającego stempla, urywa się w uderzeniu (0,87)"),
    "bonus_stamp_hit": (s_hit, "żelazny stempel w posadzkę: żelazo, guma, tusz, trzęsie się szafa"),
    "bonus_stamp_blast": (s_blast, "wybuch spod stempla, odłamki, dzwon D"),
    "bonus_stamp_settle": (s_settle, "nazwa wbija się (0,16), kamyki i druki opadają, żar syczy"),
}


def main(argv: list[str]) -> None:
    if "--list" in argv:
        for k, (_, d) in SOUNDS.items():
            print(f"{k:20s} {d}")
        return
    ui.SOUNDS.update(SOUNDS)
    for sid in [a for a in argv if not a.startswith("-")] or list(SOUNDS):
        x = ui.render(sid)
        write_wav(os.path.join(OUT, sid + ".wav"), x)
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        print(f"{sid:20s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {ui.LOUD[sid]:6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
