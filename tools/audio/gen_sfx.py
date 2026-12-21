#!/usr/bin/env python3
"""Generator dźwięków „kasynowych” w mrocznej tonacji (21.12.2026) – zastępuje pikselowe/chiptune'owe SFX.

  python3 tools/audio/gen_sfx.py            # wszystko → assets/sfx/v2/*.wav
  python3 tools/audio/gen_sfx.py --list     # lista id, długości, opis
  python3 tools/audio/gen_sfx.py ui_click   # wybrane id
  python3 tools/audio/gen_sfx.py --review DIR  # + przegląd: DIR/sfx_przeglad.mp3 i DIR/sfx_lista.txt

Deterministyczny (seed z nazwy). WAV 44,1 kHz 16 bit stereo. Każdy plik normalizowany do tej samej głośności
krótkoterminowej (TARGET_ST, szczyt ≤ PEAK_MAX dBFS) – miks w grze ustawia `volume_db` w data/audio.json.
Klocki brzmienia: tools/audio/dsp.py (szum filtrowany, rezonanse modalne, struny KS, formanty, pogłos ze splotu).

Pliki zgrane z osią animacji (czasy w sekundach pliku; kod gra je od zadanego miejsca – ReelSfx.play(id, from)):
- reel_spin: klik wajchy 0,20, dobicie 0,40 (zdarzenie reels_spun), stopy bębnów 1,20 / 1,50 / 1,80 (ReelPlay.STOPS_S
  + 0,40), powrót wajchy 0,60–1,05.
- reel_bonus_spin: dobicie 0,20, stopy 1,20 / 1,70 / 2,40 (ReelBonusTime: stuk 2,4 s = stop trzeciego bębna).
- reel_win_*: 0,20 s ciszy (ReelPlay.SND_PREROLL_S), potem dźwięk.
- reel_bonus_trigger: narastanie 0,00–0,47 + tyknięcia 0,00 / 0,23 / 0,47 (trzecie = WYBUCH 1, pęknięcie zalążka
  w osi Wielkiego Strzału 0,97 s; ReelBigShot ucina plik w 0,50) i dzwon + uderzenie 0,62 (wejście bez pokazu).
- reel_big_shot: WYBUCH 2 w 0,00 (huk, dzwon, niski akord chóru, ogon).
- reel_bonus_card_hit / schematic: kulminacja 0,30 (ReelBonusTime.BANNER_HIT_SND_AT, ReelBonusPrize.SND_PEAK_S).
"""
from __future__ import annotations

import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import (BAR, BELL, HANDBELL, PLATE, SR, TUBE, bp, empty, env_ad, fade, formant_voice, hp, lp, midi_hz,  # noqa: E402
                 modal, n_of, noise, pink, place, reverb, rng_for, room_ir, soft_limit, st_loudness, strike, sweep_bp,
                 t_of, thump, to_st, write_wav)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sfx", "v2")
TARGET_ST = -18.0
PEAK_MAX = -1.0

_IR: dict = {}


def ir(kind: str) -> np.ndarray:
    if kind not in _IR:
        r = rng_for("ir_" + kind)
        _IR[kind] = {"room": lambda: room_ir(0.7, r, damp=2800, size=0.6),
                     "cellar": lambda: room_ir(1.4, r, damp=2400, size=1.2),
                     "hall": lambda: room_ir(3.2, r, damp=2000, size=2.0, pre=0.025)}[kind]()
    return _IR[kind]


# =========================================================== klocki (pojedyncze zdarzenia, mono)

def click_metal(rng, f0=2200.0, dec=0.05, amp=1.0, wood=0.6, dur=0.12):
    """Klik zapadki: transjent + mały rezonans metalu + drewniane pudło."""
    n = n_of(dur)
    x = strike(n, rng, bright=7000, dur=0.0025) * 0.9
    x += 0.5 * modal(dur, f0, BAR[0][:4], [dec, dec * 0.6, dec * 0.4, dec * 0.3], BAR[2][:4], rng)
    x += wood * thump(dur, 900, 520, rng, body=0.03, noise_amt=0.3, nf=2500)
    return x * amp


def clunk(rng, f=110.0, metal=240.0, body=0.18, dur=0.6, amp=1.0, metal_amt=0.45):
    """Dobicie / zatrzymanie: głuchy korpus + blacha + trzask."""
    x = thump(dur, f * 1.8, f, rng, body=body, noise_amt=0.6, nf=1400)
    x += metal_amt * modal(dur, metal, PLATE[0], [d * 0.35 for d in PLATE[1]], PLATE[2], rng, detune=0.01)
    x += 0.7 * strike(n_of(dur), rng, bright=5000, dur=0.004)
    return x * amp


def coin(rng, f0=None, dur=0.35, amp=1.0, dark=1.0):
    """Ciemna moneta / żeton: wysokie mody blachy, krótki zanik."""
    f0 = f0 if f0 is not None else rng.uniform(2300, 4200) * dark
    d = rng.uniform(0.08, 0.22)
    x = modal(dur, f0, [1.0, 1.47, 2.09, 2.56, 3.3], [d, d * 0.8, d * 0.6, d * 0.5, d * 0.35],
              [1.0, 0.6, 0.5, 0.3, 0.2], rng, detune=0.004)
    x += 0.6 * strike(n_of(dur), rng, bright=9000, dur=0.0015)
    return x * amp


def bone(rng, dur=0.12, amp=1.0):
    """Kostka / kość: suchy drewniany stuk."""
    f = rng.uniform(900, 1700)
    x = modal(dur, f, [1.0, 2.3, 3.9], [0.035, 0.02, 0.012], [1.0, 0.4, 0.2], rng)
    x += 0.5 * bp(strike(n_of(dur), rng, bright=8000, dur=0.003), 800, 5000)
    return x * amp


def handbell(rng, f, dur=2.5, amp=1.0, dec=1.0):
    return modal(dur, f, HANDBELL[0], [d * dec for d in HANDBELL[1]], HANDBELL[2], rng, detune=0.0015,
                 drift=0.002) * amp


def tubebell(rng, f, dur=4.0, amp=1.0, dec=1.0):
    x = modal(dur, f, TUBE[0], [d * dec for d in TUBE[1]], TUBE[2], rng, detune=0.001)
    x += 0.3 * strike(n_of(dur), rng, bright=4000, dur=0.003)
    return x * amp


def church_bell(rng, f_hum, dur=6.0, amp=1.0, dec=1.0):
    x = modal(dur, f_hum * 2, BELL[0], [d * dec for d in BELL[1]], BELL[2], rng, detune=0.002, drift=0.001)
    x += 0.4 * lp(strike(n_of(dur), rng, bright=3000, dur=0.006), 2500)
    return x * amp


def chain_rattle(rng, dur=0.6, links=9, amp=1.0, spread=0.35, f_lo=1500, f_hi=3200):
    """Ogniwa łańcucha: seria nieregularnych brzęków, gęstnieją i cichną."""
    out = np.zeros(n_of(dur))
    ts = np.sort(rng.uniform(0, spread, links) ** 1.4 / spread ** 0.4)
    for i, t0 in enumerate(ts):
        c = coin(rng, f0=rng.uniform(f_lo, f_hi), dur=0.2, amp=rng.uniform(0.4, 1.0) * (1 - 0.5 * i / links))
        s = n_of(t0)
        e = min(len(out), s + len(c))
        out[s:e] += c[:e - s]
    return out * amp


def riser(rng, dur, f0=300.0, f1=4500.0, amp=1.0, tone=None):
    """Narastanie: szum z przesuwanym pasmem + opcjonalny klaster tonów (szerokie, „oddychające”)."""
    n = n_of(dur)
    t = t_of(n)
    x = sweep_bp(pink(n, rng), f0, f1, q=2.5) * (t / dur) ** 2
    if tone is not None:
        ph = np.zeros(n)
        for k, m in enumerate(tone):
            f = midi_hz(m) * (1 + 0.06 * (t / dur) ** 2) * (1 + rng.uniform(-0.003, 0.003))
            ph = 2 * np.pi * np.cumsum(f) / SR
            x += 0.18 * np.sin(ph + k) * (t / dur) ** 2.5
    return x * amp


def grind(rng, dur, f0=180.0, f1=120.0, amp=1.0):
    """Tarcie kamienia (płyta zjeżdża): szum dolnoprzepustowy, chropowaty (granulacja), lekko opadający."""
    n = n_of(dur)
    t = t_of(n)
    g = np.abs(lp(noise(n, rng), 35)) * 6
    rough = np.clip(g, 0, 2)
    base = sweep_bp(noise(n, rng), f0 * 2.5, f1 * 2.5, q=1.2) * 1.2 + lp(noise(n, rng), 600) * 0.5
    e = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 0.6
    return base * rough * e * amp


def whoomp(rng, dur=1.0, amp=1.0):
    """Buchnięcie (płomień / para): szybki szum niski z narastającym pasmem i zanikiem."""
    n = n_of(dur)
    t = t_of(n)
    e = (1 - np.exp(-t / 0.02)) * np.exp(-t / 0.28)
    x = sweep_bp(noise(n, rng), 200, 1400, q=0.9) * e
    x += 0.8 * thump(dur, 90, 45, rng, body=0.5, noise_amt=0.3, nf=300)
    return x * amp


def spin_texture(rng, dur, rate=13.5, f_click=1700.0, hum=260.0, amp=1.0):
    """Terkot jednego bębna: miękkie zapadki co symbol + szum łożyska (okresowy)."""
    n = n_of(dur)
    t = t_of(n)
    out = np.zeros(n)
    k = 0
    while True:
        t0 = k / rate + rng.uniform(-0.002, 0.002)
        if t0 >= dur:
            break
        if t0 >= 0:
            c = click_metal(rng, f0=f_click * rng.uniform(0.96, 1.04), dec=0.035, amp=rng.uniform(0.5, 0.75),
                            wood=0.8, dur=0.06)
            s = n_of(t0)
            e = min(n, s + len(c))
            out[s:e] += c[:e - s]
        k += 1
    rumble = bp(noise(n, rng), hum * 0.6, hum * 2.2) * (0.6 + 0.4 * np.sin(2 * np.pi * rate * t)) * 0.35
    whir = bp(noise(n, rng), 1800, 5000) * 0.05
    return (out + rumble + whir) * amp


# =========================================================== dźwięki gotowe (stereo)

def s_lever_pull(rng):
    b = empty(0.6)
    for i, tt in enumerate([0.0, 0.06, 0.11, 0.15, 0.18]):  # zapadka przyspiesza w ruchu w dół
        b = place(b, click_metal(rng, f0=2100 + 80 * i, amp=0.35 + 0.1 * i, wood=0.5), tt)
    b = place(b, clunk(rng, f=95, metal=210, body=0.22, amp=1.2), 0.20)
    return reverb(b, ir("room"), 0.18)


def s_lever_return(rng):
    b = empty(0.8)
    n = n_of(0.45)
    sw = bp(noise(n, rng), 2500, 6500) * np.sin(np.linspace(0, np.pi, n)) ** 2 * 0.18  # sprężyna
    b = place(b, sw, 0.0)
    for i, tt in enumerate([0.08, 0.16, 0.25, 0.33]):
        b = place(b, click_metal(rng, f0=2300 - 60 * i, amp=0.3, wood=0.4), tt)
    b = place(b, clunk(rng, f=140, metal=320, body=0.08, amp=0.45, metal_amt=0.3), 0.45)
    return reverb(b, ir("room"), 0.18)


def s_lever(rng):
    b = place(empty(1.6), s_lever_pull(rng), 0.0)
    return place(b, s_lever_return(rng), 0.40)


def _loop_seamless(fn, L, rng):
    """Pętla bez szwu: renderuje 3L i bierze środek z przenikaniem końców (wygładza szum filtrów)."""
    x = fn(rng, 3 * L)
    a = x[n_of(L):n_of(2 * L)].copy()
    xf = n_of(0.04)
    head = x[n_of(2 * L):n_of(2 * L) + xf]
    w = np.linspace(0, 1, xf)
    if a.ndim == 2:
        w = w[:, None]
    a[:xf] = a[:xf] * w + head * (1 - w)
    return a


def s_spin_loop(rng):
    rate = 13.5
    L = 20 / rate  # całkowita liczba zapadek – rytm pętli bez szwu

    def f(r, d):
        m = (spin_texture(r, d, rate, 1650, 240) + spin_texture(r, d, rate * 1.02, 1820, 270) * 0.8
             + spin_texture(r, d, rate * 0.985, 1550, 220) * 0.8)
        return to_st(m)
    return _loop_seamless(f, L, rng)


def s_stop(rng, k):
    f = [118, 104, 92][k]
    m = [930, 860, 790][k]
    b = place(empty(0.7), clunk(rng, f=f, metal=m, body=0.14, amp=1.0, metal_amt=0.35), 0.0)
    b = place(b, click_metal(rng, f0=2600 - 150 * k, amp=0.45), 0.004)
    b = place(b, click_metal(rng, f0=2400, amp=0.12, wood=0.3), 0.035 + 0.01 * k)  # dzwonienie zapadki
    return reverb(b, ir("room"), 0.2)


def s_reel_spin(rng):
    """Złożony plik zgrany z osią pociągnięcia (patrz docstring modułu)."""
    b = empty(3.0)
    b = place(b, s_lever_pull(rng), 0.20)
    b = place(b, s_lever_return(rng) * 0.6, 0.62)
    stops = [1.20, 1.50, 1.80]
    for i, st in enumerate(stops):
        d = st - 0.40
        tex = spin_texture(rng, d + 0.05, 13.5 * (1 + 0.015 * i), 1650 + 120 * i, 240 + 25 * i, amp=0.55)
        n = len(tex)
        e = np.clip(t_of(n) / 0.12, 0, 1) * np.clip((d + 0.02 - t_of(n)) / 0.03, 0, 1)
        b = place(b, reverb(tex * e, ir("room"), 0.12, tail=False), 0.40, pan=(i - 1) * 0.35)
        b = place(b, s_stop(rng, i), st, gain=0.9, pan=(i - 1) * 0.35)
    return b[:n_of(3.0)]


def s_reel_bonus_spin(rng):
    b = empty(3.2)
    pull = place(empty(0.6), clunk(rng, f=70, metal=150, body=0.35, amp=1.3, metal_amt=0.6), 0.0)
    pull = place(pull, chain_rattle(rng, 0.6, 8, 0.35, 0.3, 1100, 2400), 0.02)
    b = place(b, reverb(pull, ir("cellar"), 0.25), 0.20)
    stops = [1.20, 1.70, 2.40]
    for i, st in enumerate(stops):
        d = st - 0.20
        tex = spin_texture(rng, d + 0.05, 5.5 * (1 + 0.02 * i), 1100 + 90 * i, 150 + 20 * i, amp=0.7)
        n = len(tex)
        e = np.clip(t_of(n) / 0.25, 0, 1) * np.clip((d + 0.02 - t_of(n)) / 0.03, 0, 1)
        b = place(b, reverb(tex * e, ir("cellar"), 0.15, tail=False), 0.20, pan=(i - 1) * 0.35)
        st_x = place(empty(1.0), clunk(rng, f=78 - 6 * i, metal=520 - 40 * i, body=0.3, amp=1.2, metal_amt=0.5), 0)
        if i == 2:
            st_x = place(st_x, tubebell(rng, midi_hz(50), 2.0, 0.25, 0.5), 0.0)  # D3 – ciężkie domknięcie
        b = place(b, reverb(st_x, ir("cellar"), 0.25), st, pan=(i - 1) * 0.35)
    return b[:n_of(3.2)]


# --- wygrane (D-moll: D F A; ciemne dzwonki, bez wesołych dur-jingli) ---

PRE = 0.20


def s_win_small(rng):
    b = empty(PRE + 1.6)
    b = place(b, handbell(rng, midi_hz(74), 1.6, 0.8, 0.6), PRE)  # D5
    b = place(b, handbell(rng, midi_hz(77), 1.5, 0.6, 0.6), PRE + 0.09)  # F5
    b = place(b, coin(rng, amp=0.35), PRE + 0.02)
    b = place(b, coin(rng, amp=0.25), PRE + 0.13)
    return reverb(b, ir("cellar"), 0.3)[:n_of(PRE + 1.9)]


def s_win_medium(rng):
    b = empty(PRE + 2.0)
    for i, m in enumerate([62, 69, 74, 77]):  # D4 A4 D5 F5 – arpeggio w górę
        b = place(b, handbell(rng, midi_hz(m), 1.8, 0.7 - 0.05 * i, 0.8), PRE + 0.07 * i, pan=-0.3 + 0.2 * i)
    b = place(b, tubebell(rng, midi_hz(50), 2.2, 0.35, 0.6), PRE)
    b = place(b, chain_rattle(rng, 0.5, 6, 0.3, 0.25, 2600, 4200), PRE + 0.04)
    return reverb(b, ir("cellar"), 0.32)[:n_of(PRE + 2.3)]


def s_win_big(rng):
    b = empty(PRE + 2.6)
    hit = PRE + 0.30
    b = place(b, riser(rng, 0.30, 400, 5000, 0.5), PRE)
    for i, m in enumerate([50, 57, 62, 65, 69, 74]):  # Dm szeroko
        b = place(b, tubebell(rng, midi_hz(m + 12 if m < 60 else m), 2.6, 0.45, 0.9), hit + 0.025 * i,
                  pan=-0.5 + 0.2 * i)
    b = place(b, church_bell(rng, midi_hz(38), 2.6, 0.5, 0.5), hit)
    b = place(b, thump(1.0, 120, 50, rng, body=0.5, noise_amt=0.3, nf=400) * 0.8, hit)
    for k in range(18):  # deszcz żetonów
        b = place(b, coin(rng, amp=0.35 * (1 - k / 22)), hit + 0.03 + k * 0.045 + rng.uniform(0, 0.02),
                  pan=rng.uniform(-0.6, 0.6))
    return reverb(b, ir("cellar"), 0.35)[:n_of(PRE + 2.9)]


def _payout_hail(rng, dur, density=34.0):
    out = np.zeros(n_of(dur))
    t = 0.0
    while t < dur:
        x = coin(rng, amp=rng.uniform(0.25, 0.6), dark=0.85) if rng.random() < 0.7 else bone(rng, amp=0.5)
        s = n_of(t)
        e = min(len(out), s + len(x))
        out[s:e] += x[:e - s]
        t += rng.exponential(1 / density)
    return out


def s_payout_loop(rng):
    def f(r, d):
        return np.stack([_payout_hail(r, d), _payout_hail(r, d)], axis=1)
    return _loop_seamless(f, 0.6, rng)


def s_payout_end(rng):
    b = empty(1.2)
    b = place(b, _payout_hail(rng, 0.25, 26), 0.0)
    b = place(b, coin(rng, f0=1900, amp=0.9, dur=0.6), 0.22)
    b = place(b, thump(0.4, 260, 140, rng, body=0.08, noise_amt=0.7, nf=1500) * 0.5, 0.22)  # sakiewka
    b = place(b, handbell(rng, midi_hz(81), 1.0, 0.18, 0.4), 0.24)
    return reverb(b, ir("cellar"), 0.25)


def s_reel_payout(rng):
    loop = s_payout_loop(rng)
    n = n_of(0.75)
    body = np.concatenate([loop, loop])[:n] * np.clip(np.linspace(0, 6, n), 0, 1)[:, None]
    body = body * np.linspace(1, 0.6, n)[:, None]
    b = place(empty(2.0), reverb(body, ir("cellar"), 0.2, tail=False), 0.0)
    return place(b, s_payout_end(rng), 0.70)


def s_wild(rng):
    b = empty(1.2)
    n = n_of(0.12)
    sw = bp(noise(n, rng), 3000, 9000) * np.linspace(0, 1, n) ** 3 * 0.4  # wciągnięcie powietrza
    b = place(b, sw, 0.0)
    b = place(b, handbell(rng, midi_hz(81), 1.0, 0.8, 0.5), 0.11)  # A5
    b = place(b, handbell(rng, midi_hz(80) * 1.003, 0.9, 0.35, 0.4), 0.115, pan=0.3)  # tarcie półtonu – „oko”
    b = place(b, clunk(rng, f=180, metal=1200, body=0.06, amp=0.4, metal_amt=0.5), 0.11)
    return reverb(b, ir("cellar"), 0.35)


# --- OSTATECZNA PRÓBA ---

def s_bonus_trigger(rng):
    b = empty(2.5)
    # narastanie 0,00–0,47 (suche – ReelBigShot ucina plik w 0,50)
    b = place(b, riser(rng, 0.47, 250, 3800, 0.55, tone=[50, 53, 57]), 0.0)
    for i, (tt, a) in enumerate([(0.0, 0.45), (0.23, 0.7), (0.47, 1.0)]):
        tick = click_metal(rng, f0=1300 - 150 * i, dec=0.08, amp=a, wood=0.4, dur=0.15)
        tick += thump(0.15, 140 - 20 * i, 70, rng, body=0.06, noise_amt=0.3) * a * 0.8
        b = place(b, tick, tt)
    # WYBUCH 1 (0,47): pęknięcie – energia w pierwszych 30 ms
    n = n_of(0.05)
    crack = hp(noise(n, rng), 800) * np.exp(-t_of(n) / 0.008) * 1.4
    b = place(b, crack + thump(0.05, 200, 90, rng, body=0.03, noise_amt=0.5), 0.47)
    # wejście bez pokazu: dzwon + uderzenie w 0,62
    tail = empty(2.0)
    tail = place(tail, church_bell(rng, midi_hz(38), 2.0, 0.9, 0.5), 0.0)
    tail = place(tail, clunk(rng, f=60, metal=140, body=0.4, amp=0.9, metal_amt=0.5), 0.0)
    b = place(b, reverb(tail, ir("hall"), 0.4)[:n_of(1.9)], 0.62)
    return b[:n_of(2.5)]


def s_big_shot(rng):
    """WYBUCH 2 – wejście w Ostateczną Próbę: huk, dzwon, niski akord chóru (D-moll), ogon w sali."""
    b = empty(6.0)
    b = place(b, thump(2.2, 85, 32, rng, body=1.6, noise_amt=0.5, nf=250) * 1.3, 0.0)  # sub
    n = n_of(0.4)
    blast = lp(noise(n, rng), 3500) * np.exp(-t_of(n) / 0.06)
    b = place(b, blast, 0.0)
    b = place(b, modal(2.0, 75, PLATE[0], [d * 1.4 for d in PLATE[1]], PLATE[2], rng, detune=0.01) * 0.5, 0.0)
    b = place(b, church_bell(rng, midi_hz(38), 6.0, 1.0, 1.0), 0.01)  # D2 hum
    b = place(b, church_bell(rng, midi_hz(45), 5.0, 0.45, 0.8), 0.03, pan=0.3)
    choir = np.zeros(n_of(5.0))
    for m, v in [(50, "o"), (53, "o"), (57, "a"), (62, "a"), (38, "u")]:  # D3 F3 A3 D4 + D2
        for k in range(2):  # dwa głosy na nutę
            choir += formant_voice(5.0, midi_hz(m) * (1 + rng.uniform(-0.004, 0.004)), rng, v, att=0.25, rel=2.2)
    choir = choir / np.abs(choir).max()
    b = place(b, lp(choir, 3500) * 0.45, 0.05)
    out = reverb(b, ir("hall"), 0.45)
    return fade(out[:n_of(6.0)], 0.0005, 1.2)


def s_bonus_card_hit(rng):
    b = empty(1.8)
    n = n_of(0.30)
    b = place(b, bp(noise(n, rng), 300, 2500) * np.linspace(0, 1, n) ** 2.5 * 0.4, 0.0)  # świst lotu
    b = place(b, clunk(rng, f=70, metal=180, body=0.35, amp=1.2, metal_amt=0.4), 0.30)
    b = place(b, chain_rattle(rng, 0.7, 10, 0.5, 0.35, 1200, 2600), 0.31)
    return reverb(b, ir("hall"), 0.3)[:n_of(2.2)]


def s_schematic(rng):
    """Zdobycie schematu: migotanie do 0,30, w 0,30 jasny „biały” akord dzwonków (D: D A E F# – otwarte kwinty)."""
    b = empty(2.6)
    for k in range(7):  # migotanie
        b = place(b, handbell(rng, midi_hz(rng.choice([86, 88, 93, 90])), 0.6, 0.12 + 0.03 * k, 0.25),
                  k * 0.042, pan=rng.uniform(-0.7, 0.7))
    n = n_of(0.3)
    b = place(b, bp(noise(n, rng), 5000, 12000) * np.linspace(0, 1, n) ** 2 * 0.15, 0.0)
    for i, m in enumerate([74, 81, 88, 90, 93]):  # D5 A5 E6 F#6 A6
        b = place(b, handbell(rng, midi_hz(m), 2.3, 0.55 - 0.06 * i, 1.0), 0.30 + 0.012 * i, pan=-0.4 + 0.2 * i)
    b = place(b, tubebell(rng, midi_hz(62), 2.3, 0.3, 0.8), 0.30)
    return reverb(b, ir("hall"), 0.4)[:n_of(2.6)]


# --- UI ---

def s_ui_click(rng):
    b = place(empty(0.2), click_metal(rng, f0=1500, dec=0.03, amp=0.8, wood=0.9, dur=0.09), 0.0)
    b = place(b, thump(0.08, 240, 170, rng, body=0.03, noise_amt=0.2) * 0.5, 0.0)
    return reverb(b, ir("room"), 0.1)[:n_of(0.3)]


def s_ui_back(rng):
    b = place(empty(0.2), click_metal(rng, f0=1050, dec=0.035, amp=0.8, wood=1.0, dur=0.1), 0.0)
    b = place(b, thump(0.1, 180, 120, rng, body=0.04, noise_amt=0.2) * 0.6, 0.0)
    return reverb(b, ir("room"), 0.1)[:n_of(0.3)]


def s_ui_hover(rng):
    n = n_of(0.05)
    x = bp(noise(n, rng), 2500, 7000) * np.exp(-t_of(n) / 0.006) * 0.6
    x += modal(0.05, 2600, [1.0, 2.7], [0.02, 0.01], [0.4, 0.15], rng)
    return reverb(fade(to_st(x), 0.0015, 0.01), ir("room"), 0.08)[:n_of(0.12)]


def s_ui_lock(rng):
    b = place(empty(0.4), click_metal(rng, f0=1300, dec=0.05, amp=0.7, wood=0.7), 0.0)
    b = place(b, clunk(rng, f=150, metal=700, body=0.06, amp=0.7, metal_amt=0.4), 0.065)  # rygiel
    return reverb(b, ir("room"), 0.15)[:n_of(0.45)]


def s_ui_confirm(rng):
    b = place(empty(1.2), s_ui_click(rng)[:n_of(0.2)], 0.0)
    b = place(b, handbell(rng, midi_hz(69), 1.1, 0.35, 0.45), 0.01)  # A4
    b = place(b, handbell(rng, midi_hz(62), 1.1, 0.25, 0.45), 0.02)  # D4
    return reverb(b, ir("cellar"), 0.25)[:n_of(1.3)]


def s_ui_error(rng):
    b = empty(0.6)
    for tt, f in [(0.0, 150), (0.11, 120)]:
        b = place(b, thump(0.15, f * 1.3, f, rng, body=0.07, noise_amt=0.5, nf=900), tt)
    dis = modal(0.4, 233, [1.0, 1.414, 2.1], [0.12, 0.1, 0.06], [0.4, 0.35, 0.1], rng)  # tryton, stłumiony
    b = place(b, lp(dis, 1500) * 0.5, 0.0)
    return reverb(b, ir("room"), 0.12)[:n_of(0.6)]


def s_tick(rng):
    x = click_metal(rng, f0=3100, dec=0.025, amp=0.8, wood=0.6, dur=0.06)
    return reverb(fade(to_st(x), 0.0005, 0.01), ir("room"), 0.08)[:n_of(0.12)]


def s_shop_buy(rng):
    b = empty(1.0)
    for k in range(6):
        b = place(b, coin(rng, amp=0.55 - 0.05 * k, dark=0.9), k * 0.028 + rng.uniform(0, 0.01),
                  pan=rng.uniform(-0.3, 0.3))
    b = place(b, thump(0.25, 220, 120, rng, body=0.06, noise_amt=0.8, nf=1600) * 0.6, 0.16)  # sakiewka na ladzie
    b = place(b, handbell(rng, midi_hz(76), 0.9, 0.22, 0.4), 0.17)  # E5 – dzwonek lady
    return reverb(b, ir("cellar"), 0.22)[:n_of(1.1)]


# --- Alembik, łańcuchy, demon ---

def s_chain_clank(rng):
    b = place(empty(0.8), chain_rattle(rng, 0.7, 12, 0.8, 0.4, 1000, 2600), 0.0)
    b = place(b, clunk(rng, f=130, metal=420, body=0.06, amp=0.5, metal_amt=0.5), 0.0)
    return reverb(b, ir("cellar"), 0.22)


def s_alembic_unlock(rng):
    """Łańcuch pęka (0,00) → płyta zjeżdża (0,25–1,15) → buchnięcie (1,20)."""
    b = empty(2.6)
    n = n_of(0.06)
    snap = hp(noise(n, rng), 1200) * np.exp(-t_of(n) / 0.01) * 1.2
    b = place(b, snap, 0.0)
    b = place(b, modal(1.0, 620, PLATE[0], [d * 0.5 for d in PLATE[1]], PLATE[2], rng) * 0.5, 0.0)
    b = place(b, chain_rattle(rng, 0.8, 14, 0.9, 0.55, 1000, 2800), 0.03)
    b = place(b, clunk(rng, f=90, metal=300, body=0.15, amp=0.6), 0.52)  # koniec łańcucha uderza o kamień
    b = place(b, grind(rng, 0.9, 170, 110, 0.7), 0.25)
    b = place(b, thump(0.4, 110, 55, rng, body=0.25, noise_amt=0.6, nf=500) * 0.9, 1.12)  # płyta dobija
    b = place(b, whoomp(rng, 1.2, 1.0), 1.20)
    return reverb(b, ir("cellar"), 0.3)[:n_of(2.8)]


def s_doom_hit(rng):
    """Ciężkie uderzenie demona (Scena Demona, śmierć, przyzwanie Maszyny): huk + niski dzwon + dudnienie."""
    b = empty(4.0)
    b = place(b, thump(2.5, 70, 30, rng, body=1.8, noise_amt=0.4, nf=200) * 1.2, 0.0)
    b = place(b, church_bell(rng, midi_hz(36), 4.0, 0.8, 0.8), 0.01)  # C2 hum – ciemniej niż Próba
    n = n_of(3.0)
    rumble = lp(pink(n, rng), 120) * np.exp(-t_of(n) / 1.2) * 0.5
    b = place(b, rumble, 0.0)
    return fade(reverb(b, ir("hall"), 0.35)[:n_of(4.0)], 0.0005, 0.8)


# =========================================================== rejestr

SOUNDS = {
    # id: (funkcja, opis)
    "lever": (s_lever, "wajcha: ciągnięcie (zapadka + dobicie) i powrót"),
    "spin_loop": (s_spin_loop, "bębny kręcą się – pętla bez szwu (20 zapadek)"),
    "reel_stop_1": (lambda r: s_stop(r, 0), "stop bębna 1"),
    "reel_stop_2": (lambda r: s_stop(r, 1), "stop bębna 2"),
    "reel_stop_3": (lambda r: s_stop(r, 2), "stop bębna 3"),
    "reel_spin": (s_reel_spin, "GRA: pociągnięcie – wajcha 0,2 / dobicie 0,4 / stopy 1,2 1,5 1,8"),
    "reel_bonus_spin": (s_reel_bonus_spin, "GRA: spin Ostatecznej Próby – cięższy, stopy 1,2 1,7 2,4"),
    "win_small": (s_win_small, "mała wygrana (symbole klasy 1)"),
    "win_medium": (s_win_medium, "średnia wygrana (klasa 2)"),
    "win_big": (s_win_big, "duża wygrana, narastająca (klasa 3)"),
    "payout_loop": (s_payout_loop, "wypłata – pętla żetonów/kości"),
    "payout_end": (s_payout_end, "wypłata – koniec"),
    "reel_payout": (s_reel_payout, "GRA: wypłata w fazie sumy (pętla 0,75 s + koniec)"),
    "wild": (s_wild, "wild na linii – akcent"),
    "bonus_trigger": (s_bonus_trigger, "OSTATECZNA PRÓBA: narastanie + 3 tyknięcia (3. = wybuch 1) + dzwon 0,62"),
    "big_shot": (s_big_shot, "OSTATECZNA PRÓBA: wybuch 2 – huk, dzwon, niski chór"),
    "bonus_card_hit": (s_bonus_card_hit, "wbicie Karty Wyroku (kulminacja 0,30)"),
    "schematic": (s_schematic, "zdobycie schematu – jasny akord dzwonków (kulminacja 0,30)"),
    "ui_click": (s_ui_click, "klik UI"),
    "ui_back": (s_ui_back, "klik UI – wstecz (niższy)"),
    "ui_hover": (s_ui_hover, "najechanie UI (bardzo ciche)"),
    "ui_lock": (s_ui_lock, "zamek tabliczki (zapadka + rygiel)"),
    "ui_confirm": (s_ui_confirm, "potwierdzenie wyboru (klik + niski dzwonek)"),
    "ui_error": (s_ui_error, "błąd / nie stać"),
    "tick": (s_tick, "tyknięcie zegara / licznik"),
    "shop_buy": (s_shop_buy, "kupno w sklepie – monety, sakiewka, dzwonek lady"),
    "chain_clank": (s_chain_clank, "łańcuch (Kajdany)"),
    "alembic_unlock": (s_alembic_unlock, "odblokowanie slotu Alembiku – łańcuch pęka, płyta, buchnięcie"),
    "doom_hit": (s_doom_hit, "ciężkie uderzenie demona (scena, śmierć, przyzwanie)"),
}

# pliki zgrane z osią – bez przesuwania początku przy normalizacji (tylko wzmocnienie)


LOOPS = ("spin_loop", "payout_loop")
MAX_LIMIT_DB = 3.0  # najwyżej tyle miękkiego ograniczenia szczytów (transjenty) – reszta to niższa głośność pliku
LOUD: dict = {}  # id -> głośność krótkoterminowa po normalizacji (dBFS) – do strojenia volume_db


def trim_tail(x: np.ndarray, floor_db: float = -66.0) -> np.ndarray:
    a = np.abs(x).max(axis=1)
    above = np.nonzero(a > 10 ** (floor_db / 20))[0]
    end = min(len(x), (above[-1] if len(above) else 0) + n_of(0.05))
    return fade(x[:end], 0.0, min(0.05, end / SR / 4))


def render(sid: str) -> np.ndarray:
    fn = SOUNDS[sid][0]
    x = fn(rng_for(sid))
    x = to_st(x) if x.ndim == 1 else x
    if sid not in LOOPS:
        x = trim_tail(hp(x, 28))  # bez składowej stałej i infradźwięku; bez cichego ogona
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
    review = None
    if "--review" in argv:
        review = argv[argv.index("--review") + 1]
        argv = [a for a in argv if a not in ("--review", review)]
    ids = [a for a in argv if not a.startswith("-")] or list(SOUNDS)
    done = {}
    for sid in ids:
        x = render(sid)
        write_wav(os.path.join(OUT, sid + ".wav"), x)
        done[sid] = x
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        print(f"{sid:18s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {LOUD[sid]:6.1f}")
    if review:
        make_review(done, review)


def make_review(done: dict, out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    gap = np.zeros((n_of(0.6), 2))
    parts, lines, t = [], [], 0.0
    for sid, x in done.items():
        if sid in ("spin_loop", "payout_loop"):  # pętle – 3 obiegi, żeby było słychać szew
            x = np.concatenate([x, x, x])
        lines.append(f"{t:7.2f} s  {sid:18s} {len(x) / SR:5.2f} s  {SOUNDS[sid][1]}")
        parts += [x, gap]
        t += len(x) / SR + 0.6
    full = np.concatenate(parts) * 10 ** (-3 / 20)
    tmp = os.path.join(out_dir, "_sfx.wav")
    write_wav(tmp, full)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libmp3lame", "-q:a", "2",
                    os.path.join(out_dir, "sfx_przeglad.mp3")], check=True)
    os.remove(tmp)
    with open(os.path.join(out_dir, "sfx_lista.txt"), "w", encoding="utf-8") as f:
        f.write("Przegląd nowych SFX (kolejność, start w pliku sfx_przeglad.mp3, długość, opis).\n"
                "Wszystkie znormalizowane do tej samej głośności; w grze miks ustawia data/audio.json → volume_db.\n\n")
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main(sys.argv[1:])
