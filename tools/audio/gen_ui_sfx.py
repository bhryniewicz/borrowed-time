#!/usr/bin/env python3
"""Robocze dźwięki nowych ekranów (21.12.2026): stempel, nabicie logo, pędzel (szary + kolor), papirus, teczki Kręgów,
druki zleceń, cięcie postaci, kamień wyboru postaci. Czysta synteza (numpy + scipy), bez sampli.

  python3 tools/audio/gen_ui_sfx.py            # wszystko → assets/sfx/ui/*.wav
  python3 tools/audio/gen_ui_sfx.py --list     # lista id i opisów
  python3 tools/audio/gen_ui_sfx.py stamp_hit_1 char_cut

Deterministyczny (seed z nazwy). WAV 44,1 kHz 16 bit stereo – ten sam format i ta sama normalizacja co
tools/audio/gen_sfx.py (głośność krótkoterminowa TARGET_ST, szczyt ≤ PEAK_MAX dBFS); miks ustawia `volume_db`
w data/audio.json. Warianty to osobne id z sufiksem _1.._N (AudioHub nie losuje plików – wybiera wywołujący).
Uderzenie (stempel, logo, cięcie, kamień) zaczyna się w czasie podanym w HIT_AT [s] – reszta od 0,00.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import (BAR, PLATE, SR, bp, empty, env_ad, fade, hp, lp, modal, n_of, noise, pink, place,  # noqa: E402
                 reverb, rng_for, room_ir, soft_limit, st_loudness, strike, sweep_bp, t_of, thump, to_st, write_wav)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sfx", "ui")
TARGET_ST = -18.0
PEAK_MAX = -1.0
MAX_LIMIT_DB = 3.0

# chwila głównego uderzenia w pliku [s] (do zgrania z animacją; pozostałe dźwięki zaczynają się od razu)
HIT_AT = {"char_cut": 0.16, "stone_press": 0.09, "folder_open": 0.24}

_IR: dict = {}


def ir(kind: str) -> np.ndarray:
    if kind not in _IR:
        r = rng_for("ui_ir_" + kind)
        _IR[kind] = {"desk": lambda: room_ir(0.35, r, damp=3200, size=0.35),
                     "room": lambda: room_ir(0.7, r, damp=2800, size=0.6),
                     "cellar": lambda: room_ir(1.5, r, damp=2300, size=1.3)}[kind]()
    return _IR[kind]


# =========================================================== klocki

def smooth_rand(n: int, rng, rate: float, lo: float = 0.0, hi: float = 1.0) -> np.ndarray:
    """Wolnozmienna losowa krzywa (szum dolnoprzepustowy, przeskalowany do lo..hi)."""
    x = lp(noise(n + n_of(0.05), rng), rate, 2)[n_of(0.05):]
    x = (x - x.min()) / (x.max() - x.min() + 1e-12)
    return lo + (hi - lo) * x


def swell(n: int, att: float, rel: float, peak: float = 0.4) -> np.ndarray:
    """Obwiednia pociągnięcia: miękkie wejście, wybrzuszenie w `peak` (0..1), miękkie zejście."""
    k = np.linspace(0, 1, n)
    up = np.sin(0.5 * np.pi * np.clip(k / peak, 0, 1)) ** 1.5
    down = np.cos(0.5 * np.pi * np.clip((k - peak) / (1 - peak), 0, 1)) ** 2
    e = np.where(k < peak, up, down)
    a, r = n_of(att), n_of(rel)
    e[:a] *= np.linspace(0, 1, a) ** 2
    e[-r:] *= np.linspace(1, 0, r)
    return e


def crackle(n: int, rng, density: np.ndarray | float, lo: float, hi: float, grain: float = 0.004) -> np.ndarray:
    """Trzaski papieru: rzadkie impulsy (Poisson o gęstości [1/s]) przez pasmo, każdy z krótkim zanikiem."""
    p = np.broadcast_to(np.asarray(density, dtype=float), (n,)) / SR
    imp = (rng.random(n) < p) * rng.uniform(0.3, 1.0, n) * rng.choice([-1.0, 1.0], n)
    k = n_of(grain)
    ker = noise(k, rng) * np.exp(-np.linspace(0, 6, k))
    return bp(np.convolve(imp, ker)[:n], lo, hi)


def droplet(rng, f0: float, f1: float, dur: float = 0.02) -> np.ndarray:
    n = n_of(dur)
    k = np.linspace(0, 1, n)
    f = f0 + (f1 - f0) * k ** 0.6
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.hanning(n) ** 1.5


# =========================================================== 1. stempel

def s_stamp(rng, f_body=150.0, f_desk=215.0, ink=1.0):
    """Głuche „thunk” (trzonek + blat) + plaśnięcie papieru + krótki mokry klik tuszu przy odrywaniu."""
    dur = 0.45
    n = n_of(dur)
    x = 1.0 * thump(dur, f_body, f_body * 0.45, rng, body=0.16, noise_amt=0.55, nf=650)
    x += 0.45 * modal(dur, f_desk, [1.0, 1.72, 2.6, 3.9], [0.14, 0.09, 0.06, 0.04], [1.0, 0.5, 0.3, 0.15], rng)
    x += 0.5 * strike(n, rng, bright=2600, dur=0.006)
    slap = bp(noise(n, rng), 700, 3200) * env_ad(n, 0.001, 0.035)
    x += 0.8 * slap
    x += 0.5 * thump(dur, 420, 240, rng, body=0.05, noise_amt=0.6, nf=2400)  # klocek o blat
    buf = place(empty(), x, 0.0)
    # tusz: lepki „cmok” – wąskie pasmo z szybko rosnącą częstotliwością + kropla
    m = n_of(0.05)
    sq = sweep_bp(noise(m, rng), 900, 3800, q=3.0, blocks=12) * swell(m, 0.004, 0.02, 0.3)
    sq *= 0.6 + 0.4 * np.sin(2 * np.pi * 95 * t_of(m) + rng.uniform(0, 6.28))
    buf = place(buf, sq, 0.045, gain=0.55 * ink, pan=0.1)
    buf = place(buf, droplet(rng, 700, 1500, 0.014), 0.075, gain=0.16 * ink, pan=-0.1)
    return reverb(buf, ir("desk"), wet=0.14)


def s_stamp_1(rng):
    return s_stamp(rng)


def s_stamp_2(rng):
    return s_stamp(rng, f_body=128.0, f_desk=188.0, ink=1.25)


# =========================================================== 2. nabicie logo

def s_logo_slam(rng, f0=105.0, f1=36.0, stone=86.0, dust=1.0, body=0.75):
    """Masywny cios w mur: niski cios + kamienna płyta + krótki pogłos piwnicy + sypiący się pył."""
    dur = 1.1
    n = n_of(dur)
    x = 1.0 * thump(dur, f0, f1, rng, body=body, noise_amt=0.5, nf=420)
    hit = np.zeros(n)
    th = thump(0.3, 320, 120, rng, body=0.12, noise_amt=0.8, nf=1800)
    hit[:len(th)] = th
    x += 1.0 * hit
    crack = bp(noise(n, rng), 500, 2800) * env_ad(n, 0.001, 0.12)
    x += 0.55 * crack
    x += 0.4 * modal(dur, stone * 2.6, PLATE[0][:7], [0.25, 0.2, 0.17, 0.15, 0.12, 0.1, 0.08], PLATE[2][:7], rng)
    x += 0.4 * modal(dur, stone, PLATE[0][:7], [0.55, 0.4, 0.33, 0.3, 0.26, 0.2, 0.18], PLATE[2][:7], rng, drift=0.02)
    x += 0.7 * strike(n, rng, bright=3500, dur=0.008)
    x = np.tanh(x * 1.3) / 1.3
    buf = reverb(x, ir("cellar"), wet=0.38)
    # pył: syk wysokiego pasma z ziarnem, zaczyna się tuż po uderzeniu i opada ~0,9 s
    m = n_of(1.0)
    d = hp(pink(m, rng), 2600) * env_ad(m, 0.05, 0.9) * smooth_rand(m, rng, 40, 0.35, 1.0)
    d += 0.6 * crackle(m, rng, 140 * np.exp(-t_of(m) / 0.3), 1800, 7000, grain=0.003)
    buf = place(buf, d, 0.04, gain=0.07 * dust, pan=-0.25)
    d2 = hp(pink(m, rng), 3200) * env_ad(m, 0.08, 0.7) * smooth_rand(m, rng, 30, 0.3, 1.0)
    buf = place(buf, d2, 0.07, gain=0.06 * dust, pan=0.3)
    return buf


def s_logo_slam_1(rng):
    return s_logo_slam(rng)


def s_logo_slam_2(rng):
    return s_logo_slam(rng, f0=88.0, f1=31.0, stone=71.0, dust=1.4, body=0.9)


# =========================================================== 3–4. pędzel

def s_brush(rng, fc=1300.0, dur=0.35, direction=1.0):
    """Suche pociągnięcie szerokiego pędzla: szum pasmowy z wędrującym środkiem + ziarno włosia."""
    n = n_of(dur)
    f_a, f_b = (fc * 0.7, fc * 1.35) if direction > 0 else (fc * 1.35, fc * 0.7)
    x = sweep_bp(noise(n, rng), f_a, f_b, q=1.1, blocks=24)
    x += 0.09 * bp(noise(n, rng), fc * 2.2, fc * 4.5) * smooth_rand(n, rng, 60, 0.2, 1.0)  # włosie
    x += 0.6 * bp(noise(n, rng), fc * 0.22, fc * 0.5)  # tarcie o podłoże
    x = lp(x, fc * 5.0)
    x *= smooth_rand(n, rng, 28, 0.6, 1.0) * swell(n, 0.03, 0.09, 0.35)
    l = x * np.linspace(1.15, 0.85, n) if direction > 0 else x * np.linspace(0.85, 1.15, n)
    r = x * np.linspace(0.85, 1.15, n) if direction > 0 else x * np.linspace(1.15, 0.85, n)
    return reverb(np.stack([l, r], axis=1), ir("desk"), wet=0.08)


def s_brush_stroke_1(rng):
    return s_brush(rng, fc=950.0, dur=0.37)


def s_brush_stroke_2(rng):
    return s_brush(rng, fc=1300.0, dur=0.35, direction=-1.0)


def s_brush_stroke_3(rng):
    return s_brush(rng, fc=1750.0, dur=0.33)


def s_brush_wet(rng, fc=700.0, dur=0.42, direction=1.0):
    """Mokre maźnięcie (kolor): niższe, gęstsze pasmo + mlaskanie farby (rezonans o skaczącym środku) + krople."""
    n = n_of(dur)
    f_a, f_b = (fc * 0.75, fc * 1.5) if direction > 0 else (fc * 1.5, fc * 0.75)
    x = sweep_bp(noise(n, rng), f_a, f_b, q=1.6, blocks=24)
    x += 0.7 * lp(noise(n, rng), fc * 0.55) * smooth_rand(n, rng, 18, 0.4, 1.0)
    # mlaskanie: krótkie ziarna wąskiego pasma o losowej wysokości
    sq = np.zeros(n)
    for _ in range(9):
        g = n_of(rng.uniform(0.018, 0.04))
        s = rng.integers(n_of(0.03), max(n_of(0.04), n - g - n_of(0.08)))
        f = rng.uniform(500, 1700)
        sq[s:s + g] += sweep_bp(noise(g, rng), f, f * rng.uniform(1.4, 2.2), q=4.0, blocks=6) * np.hanning(g)
    x += 1.6 * sq
    x *= smooth_rand(n, rng, 22, 0.55, 1.0) * swell(n, 0.035, 0.12, 0.4)
    buf = place(empty(), np.stack([x * np.linspace(1.1, 0.9, n), x * np.linspace(0.9, 1.1, n)], axis=1), 0.0)
    for _ in range(3):
        buf = place(buf, droplet(rng, rng.uniform(500, 800), rng.uniform(1100, 1700), rng.uniform(0.012, 0.02)),
                    rng.uniform(0.12, dur - 0.06), gain=0.12, pan=rng.uniform(-0.5, 0.5))
    return reverb(buf, ir("desk"), wet=0.1)


def s_brush_color_1(rng):
    return s_brush_wet(rng)


def s_brush_color_2(rng):
    return s_brush_wet(rng, fc=880.0, dur=0.40, direction=-1.0)


# =========================================================== 5. papirus

def s_papyrus_unroll(rng):
    """Rozwijanie zwoju ~0,6 s: szelest narastający + suche trzaski włókien + stuk drążka na końcu."""
    dur = 0.6
    n = n_of(dur)
    k = np.linspace(0, 1, n)
    bed = sweep_bp(noise(n, rng), 1400, 3200, q=0.9, blocks=24) * smooth_rand(n, rng, 35, 0.35, 1.0)
    bed *= swell(n, 0.04, 0.1, 0.65)
    cr = crackle(n, rng, 60 + 260 * k ** 1.5, 1500, 7500) * swell(n, 0.02, 0.06, 0.7)
    low = bp(noise(n, rng), 250, 700) * swell(n, 0.05, 0.15, 0.5) * smooth_rand(n, rng, 12, 0.5, 1.0)
    buf = place(empty(), np.stack([(bed + 1.3 * cr + 0.5 * low) * (1.1 - 0.3 * k),
                                   (bed + 1.3 * cr + 0.5 * low) * (0.8 + 0.3 * k)], axis=1), 0.0)
    rod = thump(0.12, 520, 310, rng, body=0.05, noise_amt=0.4, nf=2200)
    buf = place(buf, rod, 0.55, gain=0.45, pan=0.2)
    return reverb(buf, ir("desk"), wet=0.1)


def s_papyrus_line(rng):
    """Skrobnięcie pióra: dwa krótkie pociągnięcia stalówki po szorstkim papirusie."""
    buf = empty()
    for at, d, f in ((0.0, 0.075, 3400.0), (0.085, 0.11, 2900.0)):
        m = n_of(d)
        x = bp(noise(m, rng), f * 0.7, f * 1.9) * swell(m, 0.006, 0.03, 0.3)
        x *= 0.45 + 0.55 * (smooth_rand(m, rng, 220, 0.0, 1.0) > 0.35)  # ziarno drapania
        x += 0.25 * bp(noise(m, rng), 600, 1200) * swell(m, 0.006, 0.03, 0.3)
        buf = place(buf, x, at, pan=-0.1 + at * 2)
    return reverb(buf, ir("desk"), wet=0.06)


# =========================================================== 6. teczki Kręgów

def s_folder_open(rng):
    """Otwarcie teczki: szelest kartonu (okładka idzie w górę) + trzask grzbietu + miękkie plaśnięcie o blat (0,24 s)."""
    n = n_of(0.26)
    k = np.linspace(0, 1, n)
    w = sweep_bp(noise(n, rng), 350, 1500, q=1.0, blocks=16) * swell(n, 0.03, 0.06, 0.6)
    w += 0.6 * crackle(n, rng, 90 + 120 * k, 1200, 5000) * swell(n, 0.02, 0.05, 0.5)
    buf = place(empty(), w, 0.0, pan=-0.15)
    buf = place(buf, crackle(n_of(0.03), rng, 900, 900, 3500, grain=0.006), 0.02, gain=0.7)  # grzbiet
    flop = thump(0.22, 210, 95, rng, body=0.1, noise_amt=0.9, nf=1400)
    buf = place(buf, flop, HIT_AT["folder_open"], gain=0.85, pan=0.15)
    buf = place(buf, bp(noise(n_of(0.05), rng), 900, 4200) * env_ad(n_of(0.05), 0.001, 0.04), HIT_AT["folder_open"],
                gain=0.4)
    return reverb(buf, ir("desk"), wet=0.12)


def _lock_click(rng, f0, dec=0.07, dur=0.16):
    n = n_of(dur)
    x = strike(n, rng, bright=6500, dur=0.003)
    x += 0.7 * modal(dur, f0, BAR[0][:4], [dec, dec * 0.6, dec * 0.4, dec * 0.3], BAR[2][:4], rng)
    x += 0.3 * modal(dur, f0 * 0.41, [1.0, 2.3], [dec * 1.3, dec * 0.7], [1.0, 0.4], rng)
    return x


def s_folder_locked(rng):
    """Szarpnięcie zaplombowanej teczki: głuchy opór kartonu + kłódka dwa razy stuka o okucie + drgnięcie łańcuszka."""
    buf = place(empty(), thump(0.14, 170, 110, rng, body=0.07, noise_amt=0.7, nf=1200), 0.0, gain=0.8)
    buf = place(buf, _lock_click(rng, 1650), 0.012, gain=0.9, pan=0.1)
    buf = place(buf, _lock_click(rng, 2150, dec=0.05), 0.085, gain=0.6, pan=-0.05)
    buf = place(buf, _lock_click(rng, 1820, dec=0.04, dur=0.12), 0.15, gain=0.35, pan=0.15)
    for i in range(4):  # łańcuszek
        buf = place(buf, _lock_click(rng, rng.uniform(2800, 4200), dec=0.025, dur=0.08), 0.05 + 0.035 * i
                    + rng.uniform(-0.008, 0.008), gain=0.16, pan=rng.uniform(-0.3, 0.3))
    return reverb(buf, ir("desk"), wet=0.12)


# =========================================================== 7. druk zlecenia

def s_order_pick(rng):
    """Podniesienie druku: szelest kartki zsuwanej z pliku + lekkie „fft” przy oderwaniu od blatu."""
    dur = 0.3
    n = n_of(dur)
    k = np.linspace(0, 1, n)
    x = sweep_bp(noise(n, rng), 2200, 4800, q=0.9, blocks=20) * smooth_rand(n, rng, 45, 0.3, 1.0)
    x += 0.8 * crackle(n, rng, 220 - 120 * k, 2500, 9000, grain=0.003)
    x *= swell(n, 0.015, 0.1, 0.3)
    buf = place(empty(), np.stack([x * (0.9 + 0.2 * k), x * (1.1 - 0.2 * k)], axis=1), 0.0)
    m = n_of(0.07)
    fl = sweep_bp(noise(m, rng), 900, 2600, q=1.5, blocks=10) * swell(m, 0.008, 0.03, 0.4)
    buf = place(buf, fl, 0.17, gain=0.5, pan=0.1)
    return reverb(buf, ir("desk"), wet=0.07)


# =========================================================== 8. cięcie postaci

def s_char_cut(rng):
    """Cięcie: krótki świst ostrza (0,00–0,16) + uderzenie (0,16 s): tępy cios, brzęk klingi, ogon pogłosu."""
    m = n_of(0.17)
    sw = sweep_bp(noise(m, rng), 700, 6500, q=2.2, blocks=24) * swell(m, 0.02, 0.012, 0.85)
    sw += 0.4 * sweep_bp(noise(m, rng), 300, 2200, q=1.2, blocks=24) * swell(m, 0.03, 0.012, 0.8)
    k = np.linspace(0, 1, m)
    buf = place(empty(), np.stack([sw * (1.3 - 0.9 * k), sw * (0.4 + 0.9 * k)], axis=1), 0.0, gain=0.6)
    at = HIT_AT["char_cut"]
    hit = thump(0.5, 190, 52, rng, body=0.3, noise_amt=0.6, nf=900)
    hit[:n_of(0.012)] += 0.8 * strike(n_of(0.012), rng, bright=5000, dur=0.005)
    buf = place(buf, np.tanh(hit * 1.4) / 1.4, at, gain=1.0)
    ring = modal(0.6, 1480, BAR[0][:5], [0.45, 0.3, 0.2, 0.12, 0.08], [0.8, 0.6, 0.4, 0.25, 0.15], rng, drift=0.004)
    buf = place(buf, ring, at, gain=0.16, pan=0.2)
    tear = bp(noise(n_of(0.09), rng), 1200, 5000) * env_ad(n_of(0.09), 0.002, 0.08)
    buf = place(buf, tear, at, gain=0.3, pan=-0.15)
    return reverb(buf, ir("room"), wet=0.24)


# =========================================================== 9. kamień wyboru postaci

def s_stone_press(rng):
    """Wciśnięcie kamienia: krótkie tarcie kamień o kamień (0,00–0,09) + głuche osadzenie (0,09 s)."""
    m = n_of(0.1)
    gr = bp(noise(m, rng), 180, 900) * (0.3 + 0.7 * (smooth_rand(m, rng, 260, 0.0, 1.0) > 0.45))
    gr += 0.4 * bp(noise(m, rng), 1500, 3500) * smooth_rand(m, rng, 120, 0.0, 1.0)
    gr *= swell(m, 0.008, 0.015, 0.7)
    buf = place(empty(), gr, 0.0, gain=0.5)
    at = HIT_AT["stone_press"]
    cl = thump(0.3, 150, 72, rng, body=0.17, noise_amt=0.5, nf=700)
    cl += 0.35 * modal(0.3, 330, PLATE[0][:6], [0.1, 0.08, 0.07, 0.06, 0.05, 0.04], PLATE[2][:6], rng)
    cl[:n_of(0.008)] += 0.5 * strike(n_of(0.008), rng, bright=3000, dur=0.004)
    buf = place(buf, cl, at, gain=1.0)
    return reverb(buf, ir("room"), wet=0.16)


SOUNDS = {
    "stamp_hit_1": (s_stamp_1, "stempel w papier na biurku – thunk + mokry klik tuszu (wariant 1)"),
    "stamp_hit_2": (s_stamp_2, "stempel – niższy, więcej tuszu (wariant 2)"),
    "logo_slam_1": (s_logo_slam_1, "nabicie logo w mur – niski cios, pogłos, pył"),
    "logo_slam_2": (s_logo_slam_2, "nabicie logo – cięższe, dłuższy ogon, więcej pyłu"),
    "brush_stroke_1": (s_brush_stroke_1, "pociągnięcie pędzla (szary) – niskie"),
    "brush_stroke_2": (s_brush_stroke_2, "pociągnięcie pędzla (szary) – środek, w drugą stronę"),
    "brush_stroke_3": (s_brush_stroke_3, "pociągnięcie pędzla (szary) – wysokie"),
    "brush_color_1": (s_brush_color_1, "mokre maźnięcie koloru (wariant 1)"),
    "brush_color_2": (s_brush_color_2, "mokre maźnięcie koloru (wariant 2, wyższe, w drugą stronę)"),
    "papyrus_unroll": (s_papyrus_unroll, "rozwijanie papirusu ~0,6 s"),
    "papyrus_line": (s_papyrus_line, "skrobnięcie pióra – dopisanie wiersza"),
    "folder_open": (s_folder_open, "otwarcie teczki Kręgu (plaśnięcie okładki 0,24 s)"),
    "folder_locked": (s_folder_locked, "szarpnięcie zaplombowanej teczki – kłódka"),
    "order_pick": (s_order_pick, "podniesienie druku zlecenia – szelest papieru"),
    "char_cut": (s_char_cut, "cięcie przy wejściu postaci – świst + uderzenie (0,16 s)"),
    "stone_press": (s_stone_press, "wciśnięcie kamienia wyboru postaci (osadzenie 0,09 s)"),
}

LOUD: dict = {}


def trim_tail(x: np.ndarray, floor_db: float = -66.0) -> np.ndarray:
    a = np.abs(x).max(axis=1)
    above = np.nonzero(a > 10 ** (floor_db / 20))[0]
    end = min(len(x), (above[-1] if len(above) else 0) + n_of(0.05))
    return fade(x[:end], 0.0, min(0.05, end / SR / 4))


def render(sid: str) -> np.ndarray:
    x = SOUNDS[sid][0](rng_for(sid))
    x = to_st(x) if x.ndim == 1 else x
    x = trim_tail(hp(x, 28))
    g_loud = 10 ** ((TARGET_ST - st_loudness(x)) / 20)
    g_peak = 10 ** ((PEAK_MAX + MAX_LIMIT_DB) / 20) / (np.abs(x).max() + 1e-12)
    y = x * min(g_loud, g_peak)
    lim = 10 ** (PEAK_MAX / 20)
    if np.abs(y).max() > lim:
        y = soft_limit(y, lim)
    LOUD[sid] = st_loudness(y)
    return y


def main(argv: list[str]) -> None:
    if "--list" in argv:
        for k, (_, d) in SOUNDS.items():
            print(f"{k:18s} {d}")
        return
    ids = [a for a in argv if not a.startswith("-")] or list(SOUNDS)
    for sid in ids:
        x = render(sid)
        write_wav(os.path.join(OUT, sid + ".wav"), x)
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        print(f"{sid:18s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {LOUD[sid]:6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
