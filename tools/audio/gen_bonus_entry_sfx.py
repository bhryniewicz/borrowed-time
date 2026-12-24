#!/usr/bin/env python3
"""Dźwięki wejścia w bonus (24.12.2026, BonusStampEntry). Czysta synteza, warsztat jak gen_win_sfx.py.

  python3 tools/audio/gen_bonus_entry_sfx.py [id…] [--list]      # → assets/sfx/v4/<id>.wav

Zgranie z obrazem (s pliku; chwile zagrania: BonusStampEntry.SOUNDS, oś = s od uderzenia):
- bonus_stamp_fall   – gra od −0,87 s: cień rośnie, stempel opada; świst urywa się w 0,87 s (uderzenie).
- bonus_stamp_hit    – 0,00: żelazo i guma w kamienną posadzkę, mokry tusz, szafa automatu się trzęsie.
- bonus_stamp_blast  – +0,05 (koniec hit-stopu): wybuch spod gumy, odłamki, dzwon D.
- bonus_stamp_settle – +0,30: nazwa wbija się pod odcisk (NAME_HIT s pliku), kamyki i druki opadają, żar syczy.
Zestaw B („nowe przejście”, d-moll jak muzyka gry; kończy się w D-dur jak pętla czekania reel_bonus_wait_loop):
- bonus_entry_rise   – gra od −0,87 s: podciąg przez cień stempla, ucichnięcie na 30 ms przed uderzeniem.
- bonus_entry_slam   – 0,00: niskie uderzenie z krótkim pogłosem, bez szumu wybuchu.
- bonus_entry_win    – 0,00: przedtakt 0,12/0,23/0,34, akord d-moll 0,44 (napis wbity), B 0,72, C 0,96, D-dur 1,20
  (start pętli czekania), deszcz monet, wybrzmienie pod pętlą.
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
from gen_sfx import church_bell, coin, handbell, tubebell  # noqa: E402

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


# =========================================================== zestaw B

def horn(rng, f, dur, amp=1.0):
    """Róg/trąbka: harmoniczne, które jaśnieją z atakiem, lekkie vibrato, dwa rozstrojone głosy."""
    n = n_of(dur)
    t = t_of(n)
    env = np.clip(t / 0.022, 0, 1) * np.exp(-t * 1.5 / dur) * np.clip((dur - t) / (0.35 * dur), 0, 1)
    x = np.zeros(n)
    for det in (0.9985, 1.0015):
        ph = 2 * np.pi * np.cumsum(f * det * (1 + 0.003 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.3, 0, 1))) / SR
        for h in range(1, 11):
            if h * f < 7000:
                x += np.sin(h * ph + rng.uniform(0, 6.28)) / h ** 0.9 * env ** (1 + 0.28 * (h - 1))
    return lp(x, 4200) * amp * 0.22


def s_rise(rng):
    n = n_of(LEAD)
    k = np.linspace(0, 1, n)
    air = sweep_bp(pink(n, rng), 180, 2300, q=2.2, blocks=64) * k ** 2.0 * 1.3
    x = air
    for m, g in ((38, 0.5), (45, 0.35), (50, 0.3), (57, 0.2)):                      # D–A wjeżdża o oktawę w górę
        ph = 2 * np.pi * np.cumsum(midi_hz(m) * 2 ** (k ** 2.2)) / SR
        x = x + (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)) * g * k ** 1.7 * 0.6
    x = x * np.clip((LEAD - 0.03 - t_of(n)) / 0.02, 0, 1)
    b = to_st(x)
    for i in range(9):                                                             # dzwonki coraz gęściej w górę
        at = 0.80 * (1 - (1 - i / 9) ** 1.7)
        note = (62, 65, 69, 74, 77, 81, 86, 89, 93)[i]
        b = place(b, handbell(rng, midi_hz(note), 0.3, 0.05 + 0.022 * i, 0.3), at, pan=-0.4 + 0.1 * i)
    return b[:n] * np.clip((LEAD - 0.005 - t_of(n)) / 0.03, 0, 1)[:, None]


def s_slam(rng):
    b = place(empty(1.3), thump(1.0, 96, 36.7, rng, body=0.42, noise_amt=0.18, nf=260) * 1.5, 0.0)   # osiada na D1
    b = place(b, modal(0.8, 128, PLATE[0], [d * 0.5 for d in PLATE[1]], PLATE[2], rng, detune=0.01), 0.0, gain=0.3)
    b = place(b, strike(n_of(0.08), rng, bright=1900, dur=0.005), 0.0, gain=0.6)
    b = place(b, church_bell(rng, midi_hz(38), 1.2, 0.35, 0.3), 0.0)
    return reverb(b, ir("stone"), 0.2)


def s_win(rng):
    b = empty(3.8)
    for i, (at, m) in enumerate(((0.12, 69), (0.23, 74), (0.34, 77))):             # przedtakt A–D–F
        b = place(b, handbell(rng, midi_hz(m + 12), 0.7, 0.62 + 0.06 * i, 0.5), at, pan=-0.25 + 0.2 * i)
        b = place(b, horn(rng, midi_hz(m), 0.15, 1.7), at)
        b = place(b, thump(0.2, midi_hz(50), midi_hz(38), rng, body=0.08, noise_amt=0.2, nf=500), at, gain=0.35)
    for at, bass, notes, dur, g in ((0.44, 38, (62, 69, 74, 81), 0.27, 1.0), (0.72, 34, (62, 65, 70, 77), 0.23, 0.9),
                                    (0.96, 36, (64, 67, 72, 79), 0.23, 0.95),
                                    (1.20, 38, (62, 66, 69, 74, 86), 1.9, 1.15)):
        hit = thump(0.45, midi_hz(bass) * 1.7, midi_hz(bass), rng, body=0.22, noise_amt=0.2, nf=500)
        b = place(b, hit, at, gain=0.7 * g)
        b = place(b, horn(rng, midi_hz(bass + 12), dur * 1.2, 1.1 * g), at)
        for j, m in enumerate(notes):
            pan = -0.45 + 0.9 * j / (len(notes) - 1)
            b = place(b, horn(rng, midi_hz(m), dur, 0.62 * g), at, pan=pan * 0.6)
            b = place(b, tubebell(rng, midi_hz(m), 0.6 + dur, 0.15 * g, 0.5), at, pan=pan)
        top = notes[-1] + (0 if notes[-1] > 84 else 12)
        b = place(b, handbell(rng, midi_hz(top), 1.2, 0.34 * g, 0.6), at, pan=0.15)
    for i, m in enumerate((74, 78, 81, 86, 90, 93)):                               # dzwonki w górę po akordzie D-dur
        b = place(b, handbell(rng, midi_hz(m), 1.1, 0.20 - 0.015 * i, 0.5), 1.42 + 0.115 * i, pan=-0.4 + 0.16 * i)
    for i in range(34):                                                            # deszcz monet, rzednie
        at = 1.22 + 1.7 * (i / 34) ** 1.35 + rng.uniform(0, 0.03)
        c = coin(rng, dur=0.25, amp=0.30 * (1 - 0.7 * i / 34), dark=0.85)
        b = place(b, c, at, pan=rng.uniform(-0.8, 0.8))
    return reverb(b, ir("hall"), 0.2)


SOUNDS = {
    "bonus_stamp_fall": (s_fall, "świst opadającego stempla, urywa się w uderzeniu (0,87)"),
    "bonus_stamp_hit": (s_hit, "żelazny stempel w posadzkę: żelazo, guma, tusz, trzęsie się szafa"),
    "bonus_stamp_blast": (s_blast, "wybuch spod stempla, odłamki, dzwon D"),
    "bonus_stamp_settle": (s_settle, "nazwa wbija się (0,16), kamyki i druki opadają, żar syczy"),
    "bonus_entry_rise": (s_rise, "B: podciąg D–A przez cień stempla, urywa się tuż przed uderzeniem"),
    "bonus_entry_slam": (s_slam, "B: niskie uderzenie z krótkim pogłosem"),
    "bonus_entry_win": (s_win, "B: fraza wygranej d–B–C–D-dur (0,44/0,72/0,96/1,20), dzwonki, monety"),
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
