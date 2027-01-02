#!/usr/bin/env python3
"""Robocze dźwięki zdarzeń bez dźwięku (01.01.2027, autor: „dodaj do wszystkich rzeczy dźwięki i zobaczymy”).

  python3 tools/audio/gen_event_sfx.py [id…] [--list]    # → assets/sfx/v6/<id>.wav

Sala (fala, stwory, wypadki), bossowie (wejście, trafienie, śmierć, zapowiedź, każda umiejętność), eventy (Paser, Dar,
Zakład, Dział umów, złe eventy, drzwi, umowy na boku), Sklep, Alembik, piętra, koniec czasu, dziennik, samouczek.
Klimat: ciemna fabryka – piekielne biuro: żelazo, łańcuchy, para, papier, stemple, szkło, dzwony. Bez melodyjek.
Klocki, pogłos i normalizacja jak gen_ui_sfx.py (czysta synteza numpy + scipy, deterministyczna, seed z nazwy);
miks ustawia `volume_db` w data/audio.json. Wszystko zaczyna się od 0,00 s (nic nie jest zgrywane z animacją).
"""
import os
import sys

import gen_ui_sfx as ui
import numpy as np
from dsp import (BAR, BELL, HANDBELL, PLATE, SR, TUBE, bp, empty, env_ad, hp, lp, modal, n_of, noise, place, reverb,
                 strike, sweep_bp, t_of, thump)

ui.OUT = os.path.join(ui.ROOT, "assets", "sfx", "v6")
GLASS = ([1.0, 2.32, 4.25, 6.63, 9.38], [0.5, 0.35, 0.22, 0.14, 0.08], [1.0, 0.6, 0.4, 0.25, 0.12])


# =========================================================== klocki

def mod(rng, f, table, dur, k=1.0, bright=4000.0, hit=0.6):
    """Rezonator modalny z tabeli (BELL, PLATE, BAR…) + transjent uderzenia; k skaluje czasy zaniku."""
    x = modal(dur, f, table[0], [d * k for d in table[1]], table[2], rng, detune=0.004)
    return x + hit * strike(len(x), rng, bright, 0.004)


def clank(rng, f=420.0, dur=0.5, k=0.5):
    """Żelazo o żelazo: blacha + sztaba + głuchy spód."""
    x = mod(rng, f, PLATE, dur, k, 5200.0, 0.9) + 0.6 * mod(rng, f * 0.52, BAR, dur, k * 0.8, 3000.0, 0.0)
    return x + 0.5 * thump(dur, f * 0.4, f * 0.2, rng, 0.08, 0.5, 1200.0)[:len(x)]


def chain(rng, dur=0.6, count=9, f=1500.0, fall=0.0):
    """Łańcuch: seria drobnych ogniw (losowe chwile i wysokości); fall > 0 – ogniwa coraz niższe."""
    b = empty(dur)
    for i in range(count):
        at = rng.uniform(0, dur * 0.8)
        fi = f * rng.uniform(0.7, 1.4) * (1.0 - fall * at / dur)
        b = place(b, mod(rng, fi, PLATE, 0.18, 0.25, 7000.0, 0.8), at, rng.uniform(0.3, 0.9), rng.uniform(-0.5, 0.5))
    return b


def steam(rng, dur, f0=1800.0, f1=4200.0, peak=0.3, q=1.2):
    """Syk pary: szum przez przesuwane pasmo, miękkie wejście i zejście."""
    n = n_of(dur)
    return sweep_bp(noise(n, rng), f0, f1, q, 24) * ui.swell(n, 0.03, dur * 0.4, peak) * ui.smooth_rand(n, rng, 30, 0.6, 1)


def rustle(rng, dur, lo=1200.0, hi=6500.0, dens=180.0):
    """Papier: szelest + suche trzaski."""
    n = n_of(dur)
    x = bp(noise(n, rng), lo, hi * 0.6) * ui.smooth_rand(n, rng, 40, 0.2, 1.0) * ui.swell(n, 0.02, dur * 0.3, 0.5)
    return x + 1.2 * ui.crackle(n, rng, dens, lo, hi) * ui.swell(n, 0.01, dur * 0.3, 0.5)


def scratch(rng, dur, f=3100.0):
    """Stalówka po papierze."""
    n = n_of(dur)
    x = bp(noise(n, rng), f * 0.7, f * 1.9) * ui.swell(n, 0.006, dur * 0.3, 0.3)
    return x * (0.45 + 0.55 * (ui.smooth_rand(n, rng, 200, 0.0, 1.0) > 0.35))


def creak(rng, dur, f=520.0, r0=28.0, r1=70.0):
    """Skrzyp zawiasu / koła zaworu: tarcie skokowe (impulsy o zmiennym tempie) przez wąskie rezonanse."""
    n = n_of(dur)
    rate = r0 + (r1 - r0) * ui.smooth_rand(n, rng, 4, 0.0, 1.0)
    saw = (np.cumsum(rate) / SR) % 1.0 - 0.5
    x = bp(saw, f * 0.8, f * 1.3) + 0.6 * bp(saw, f * 2.1, f * 2.9) + 0.3 * bp(saw, f * 4.2, f * 5.5)
    return x * ui.swell(n, 0.03, dur * 0.3, 0.5)


def ratchet(rng, dur, count, f=900.0, accel=0.0):
    """Zapadka / tryby: równe stuki; accel > 0 przyspiesza, < 0 zwalnia."""
    b = empty(dur)
    k = np.linspace(0, 1, count) ** (1.0 - accel)
    for i, at in enumerate(k * dur * 0.9):
        b = place(b, ui._lock_click(rng, f * rng.uniform(0.94, 1.06), 0.04, 0.09), at, 0.6 + 0.4 * (i % 2))
    return b


def bubbles(rng, dur, count, f0=300.0, f1=900.0, rise=1.0):
    b = empty(dur)
    for i in range(count):
        at = rng.uniform(0, dur * 0.85)
        f = f0 + (f1 - f0) * (at / dur if rise > 0 else 1 - at / dur)
        b = place(b, ui.droplet(rng, f, f * 1.8, rng.uniform(0.02, 0.05)), at, rng.uniform(0.3, 1), rng.uniform(-0.4, 0.4))
    return b


def squelch(rng, dur=0.22, f=900.0):
    """Mokre mlaśnięcie (gore): wąskie pasmo z drżeniem + krople."""
    n = n_of(dur)
    x = sweep_bp(noise(n, rng), f * 1.8, f * 0.5, 2.5, 12) * ui.swell(n, 0.005, dur * 0.5, 0.2)
    x *= 0.6 + 0.4 * np.sin(2 * np.pi * 70 * t_of(n) + rng.uniform(0, 6.28))
    return place(place(empty(), x, 0.0), ui.droplet(rng, 500, 1100, 0.02), dur * 0.5, 0.3)


def drone(dur, freqs, att=0.3, rel=0.6):
    """Niski, rozstrojony pomruk (sinusy + drugie harmoniczne) – blacha kotła, buczenie."""
    n = n_of(dur)
    t = t_of(n)
    x = sum(np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2.01 * f * t) for f in freqs)
    return x / len(freqs) * np.clip(t / att, 0, 1) ** 2 * np.clip((dur - t) / rel, 0, 1) ** 2


def boom(rng, f0=90.0, f1=32.0, dur=1.2, body=0.7, debris=0.5):
    n = n_of(dur)
    x = thump(dur, f0, f1, rng, body, 0.6, 500.0)
    return x + debris * ui.crackle(n, rng, 90 * np.exp(-t_of(n) * 3), 400, 5000, 0.01) * env_ad(n, 0.02, dur)


def zap(rng, dur=0.35, f=2600.0, down=True):
    """Wyładowanie: trzaski w paśmie + buczenie 100 Hz, wysokość opada (albo rośnie)."""
    n = n_of(dur)
    a, b = (f, f * 0.35) if down else (f * 0.35, f)
    x = sweep_bp(ui.crackle(n, rng, 900, 500, 9000, 0.002), a, b, 1.5, 16)
    x += 0.3 * np.sign(np.sin(2 * np.pi * 100 * t_of(n))) * lp(noise(n, rng), 2500)
    return x * env_ad(n, 0.004, dur)


def shatter(rng, f=2400.0, count=12, dur=0.7):
    b = place(empty(dur), strike(n_of(0.05), rng, 9000, 0.01), 0.0, 1.2)
    for i in range(count):
        at = abs(rng.normal(0.0, dur * 0.22))
        b = place(b, mod(rng, f * rng.uniform(0.6, 2.2), GLASS, 0.3, 0.5, 9000.0, 0.5), at, rng.uniform(0.2, 0.8),
                  rng.uniform(-0.6, 0.6))
    return b


def mix(*parts, room="room", wet=0.16):
    """parts: (dźwięk, start [s], głośność[, panorama]) → stereo z pogłosem."""
    b = empty()
    for p in parts:
        b = place(b, p[0], p[1], p[2], p[3] if len(p) > 3 else 0.0)
    return reverb(b, ui.ir(room), wet)


# =========================================================== sala

def wave_start(r):
    """Syrena parowa zmiany: dwa niskie tony + syk + łańcuch kraty."""
    return mix((drone(1.1, [110, 164.5, 111.2], 0.08, 0.5), 0.0, 0.9), (steam(r, 1.1, 900, 1500, 0.2, 2.5), 0.0, 0.5),
               (chain(r, 0.5, 7, 1100), 0.25, 0.35, -0.3), (clank(r, 260, 0.5), 0.0, 0.5), room="cellar", wet=0.25)


def wave_clear(r):
    return mix((steam(r, 0.9, 3800, 1200, 0.12), 0.0, 0.6), (mod(r, 146.8, BELL, 2.2, 0.5), 0.12, 0.7),
               (clank(r, 330, 0.4), 0.0, 0.4), room="cellar", wet=0.25)


def wave_pay(r):
    return mix((rustle(r, 0.25), 0.0, 0.5), (mod(r, 1900, GLASS, 0.3, 0.5), 0.16, 0.4, -0.2),
               (mod(r, 2250, GLASS, 0.3, 0.5), 0.24, 0.35, 0.2), (mod(r, 1700, GLASS, 0.35, 0.6), 0.33, 0.4),
               room="desk", wet=0.1)


def horde_ready(r):
    return mix((drone(2.0, [55, 58.3, 82.4], 0.5, 1.0), 0.0, 0.9), (mod(r, 98, BELL, 2.4, 0.5), 0.25, 0.6),
               (mod(r, 103.8, BELL, 2.2, 0.5), 1.05, 0.5), (chain(r, 1.2, 8, 800), 0.3, 0.2), room="cellar", wet=0.3)


def creature_die(r):
    return mix((thump(0.3, 130, 55, r, 0.16, 0.6, 700), 0.0, 0.9), (squelch(r, 0.2, 800), 0.02, 0.6), wet=0.1)


def machine_struck(r):
    return mix((clank(r, 310, 0.4, 0.4), 0.0, 0.9), (thump(0.25, 120, 60, r, 0.12), 0.0, 0.5), wet=0.14)


def time_stolen(r):
    """Kradzież czasu: piasek ucieka (syk w górę) + cofnięta zapadka zegara + niski ton."""
    return mix((steam(r, 0.7, 2500, 7000, 0.7), 0.0, 0.6), (ratchet(r, 0.45, 7, 1400, 0.5), 0.1, 0.4, 0.2),
               (mod(r, 196, TUBE, 1.4, 0.5), 0.5, 0.5), wet=0.2)


def time_bomb_blast(r):
    return mix((boom(r, 95, 34, 1.2, 0.6), 0.0, 1.0), (clank(r, 240, 0.6), 0.02, 0.5), (chain(r, 0.6, 6, 900, 0.4), 0.2,
               0.25), room="cellar", wet=0.25)


def machine_disrupt(r):
    return mix((zap(r, 0.4), 0.0, 0.8), (clank(r, 280, 0.4, 0.3), 0.22, 0.5),
               (drone(0.6, [100, 151], 0.01, 0.5), 0.0, 0.3), wet=0.14)


def cage_lock(r):
    return mix((creak(r, 0.25, 640), 0.0, 0.4), (clank(r, 360, 0.5), 0.22, 0.9), (ui._lock_click(r, 1100), 0.3, 0.6),
               wet=0.2)


def cage_open(r):
    return mix((ui._lock_click(r, 900), 0.0, 0.7), (chain(r, 0.4, 6, 1300, 0.3), 0.06, 0.5), (creak(r, 0.3, 560), 0.1,
               0.35), wet=0.18)


def hall_bomb_place(r):
    return mix((thump(0.35, 110, 50, r, 0.2, 0.5, 600), 0.0, 0.9), (clank(r, 520, 0.3, 0.3), 0.0, 0.35),
               (steam(r, 0.8, 4500, 6500, 0.15, 3.0), 0.1, 0.3), wet=0.15)


def hall_bomb_tick(r):
    return mix((ui._lock_click(r, 1650, 0.05, 0.12), 0.0, 0.8), (mod(r, 980, BAR, 0.15, 0.2), 0.0, 0.3), room="desk",
               wet=0.1)


def hall_bomb_blast(r):
    return mix((boom(r, 80, 28, 1.6, 0.9, 0.8), 0.0, 1.0), (shatter(r, 1800, 8), 0.05, 0.25),
               (clank(r, 190, 0.8, 0.8), 0.03, 0.5), room="cellar", wet=0.3)


def hall_smoke(r):
    return mix((steam(r, 1.4, 700, 2600, 0.25, 0.8), 0.0, 0.9), (clank(r, 300, 0.3, 0.3), 0.0, 0.3),
               (steam(r, 1.0, 3000, 5000, 0.4, 2.0), 0.15, 0.3, 0.3), wet=0.2)


def hall_brawl(r):
    return mix((thump(0.3, 150, 70, r, 0.12, 0.7, 900), 0.0, 0.9, -0.3), (thump(0.3, 170, 80, r, 0.1, 0.7, 1100), 0.17,
               0.8, 0.3), (thump(0.3, 135, 60, r, 0.14, 0.7, 800), 0.36, 0.9), (chain(r, 0.5, 6, 1200), 0.1, 0.3),
               wet=0.16)


def brawl_hit(r):
    return mix((thump(0.25, 160, 70, r, 0.1, 0.8, 1000), 0.0, 0.9), (squelch(r, 0.12, 1100), 0.01, 0.3), wet=0.1)


def shared_blame(r):
    return mix((chain(r, 1.0, 14, 900, 0.3), 0.0, 0.6), (mod(r, 130.8, BELL, 2.0, 0.5), 0.35, 0.6),
               (drone(1.2, [65.4, 69.3], 0.3, 0.7), 0.2, 0.4), room="cellar", wet=0.26)


def bounty_start(r):
    return mix((ui.s_stamp(r, 140, 200, 0.6), 0.0, 0.9), (mod(r, 660, HANDBELL, 1.0, 0.6), 0.12, 0.45), wet=0.1)


def bounty_end(r):
    parts = [(mod(r, 1500 + 260 * i, GLASS, 0.3, 0.5), 0.06 * i, 0.45 - 0.04 * i, 0.3 * (-1) ** i) for i in range(6)]
    return mix(*parts, (ui.s_stamp(r, 150, 215, 0.8), 0.42, 0.9), room="desk", wet=0.12)


def machine_stall(r):
    return mix((ratchet(r, 0.7, 9, 520, -0.6), 0.0, 0.7), (clank(r, 210, 0.5, 0.5), 0.66, 0.8),
               (steam(r, 0.5, 2600, 900, 0.1), 0.7, 0.4), wet=0.16)


# =========================================================== bossowie

def boss_enter(r):
    """Wejście bossa: ciężkie tąpnięcie, rozstrojony pomruk kotła, dzwon pod spodem, łańcuchy."""
    return mix((boom(r, 70, 26, 1.8, 1.1, 0.3), 0.0, 1.0), (drone(2.6, [41.2, 43.6, 61.7, 82.9], 0.5, 1.4), 0.1, 0.8),
               (mod(r, 73.4, BELL, 3.0, 0.6), 0.3, 0.5), (chain(r, 1.2, 12, 700, 0.3), 0.4, 0.25), room="cellar",
               wet=0.32)


def boss_hit(r):
    return mix((clank(r, 170, 0.5, 0.5), 0.0, 1.0), (thump(0.35, 95, 40, r, 0.2, 0.5, 500), 0.0, 0.8), wet=0.16)


def boss_die(r):
    parts = [(clank(r, 300 - 38 * i, 0.6, 0.6), 0.25 + 0.21 * i + r.uniform(0, 0.05), 0.7 - 0.06 * i, 0.4 * (-1) ** i)
             for i in range(5)]
    return mix((boom(r, 75, 24, 2.2, 1.3, 0.7), 0.0, 1.0), *parts, (chain(r, 1.4, 16, 900, 0.5), 0.5, 0.35),
               (mod(r, 65.4, BELL, 3.5, 0.7), 1.3, 0.6), (steam(r, 1.6, 3000, 600, 0.1), 1.2, 0.4), room="cellar",
               wet=0.32)


def boss_warn(r):
    return mix((steam(r, 0.28, 1500, 1900, 0.3, 4.0), 0.0, 0.7), (steam(r, 0.4, 1500, 1900, 0.3, 4.0), 0.34, 0.8),
               (drone(0.28, [392, 466], 0.03, 0.1), 0.0, 0.3), (drone(0.4, [392, 466], 0.03, 0.15), 0.34, 0.35),
               (mod(r, 233, BELL, 1.2, 0.35), 0.34, 0.4), room="cellar", wet=0.22)


def boss_ability(r):
    return mix((thump(0.5, 100, 40, r, 0.3, 0.5, 600), 0.0, 0.9), (steam(r, 0.6, 2200, 800, 0.1), 0.02, 0.5),
               (mod(r, 110, BELL, 1.5, 0.4), 0.0, 0.5), room="cellar", wet=0.25)


def boss_heal(r):
    return mix((bubbles(r, 0.9, 14, 250, 900), 0.0, 0.7), (drone(1.3, [98, 147, 196.5], 0.4, 0.6), 0.0, 0.6),
               (mod(r, 392, TUBE, 1.4, 0.5), 0.55, 0.3), room="cellar", wet=0.25)


def boss_teleport(r):
    return mix((steam(r, 0.5, 400, 5000, 0.85, 1.5), 0.0, 0.7), (thump(0.5, 85, 35, r, 0.3, 0.4, 500), 0.46, 0.9),
               (steam(r, 0.5, 5000, 700, 0.08, 1.5), 0.48, 0.4), room="cellar", wet=0.24)


def boss_shield_on(r):
    return mix((creak(r, 0.3, 300, 40, 90), 0.0, 0.4), (clank(r, 200, 0.7, 0.7), 0.28, 1.0),
               (drone(1.0, [82.4, 123.8], 0.3, 0.5), 0.3, 0.5), room="cellar", wet=0.25)


def boss_shield_off(r):
    return mix((shatter(r, 900, 9, 0.6), 0.0, 0.7), (clank(r, 240, 0.6, 0.5), 0.02, 0.8),
               (steam(r, 0.7, 2600, 700, 0.1), 0.05, 0.4), room="cellar", wet=0.22)


def nest_block(r):
    return mix((chain(r, 0.45, 9, 1000, 0.4), 0.0, 0.6), (clank(r, 250, 0.6, 0.5), 0.4, 1.0),
               (ui._lock_click(r, 800), 0.5, 0.5), wet=0.2)


def chamber_drain(r):
    return mix((bubbles(r, 0.9, 16, 250, 900, -1.0), 0.0, 0.7), (steam(r, 0.9, 3000, 500, 0.15), 0.1, 0.6),
               (thump(0.4, 90, 45, r, 0.25), 0.85, 0.5), wet=0.18)


def boss_bell_ring(r):
    return mix((mod(r, 110, BELL, 3.2, 0.8, 2500, 0.8), 0.0, 1.0), (mod(r, 110.9, BELL, 3.0, 0.7, 2500, 0.0), 0.0, 0.5),
               room="cellar", wet=0.3)


def boss_bell_mute(r):
    return mix((mod(r, 110, BELL, 0.5, 0.08, 2500, 0.8), 0.0, 1.0), (thump(0.3, 140, 70, r, 0.1, 0.8, 900), 0.03, 0.7),
               (rustle(r, 0.2, 400, 2500, 60), 0.03, 0.4), wet=0.14)


def boss_lamp_on(r):
    return mix((steam(r, 0.35, 300, 1800, 0.6, 1.0), 0.0, 0.8), (mod(r, 1320, GLASS, 0.6, 0.8), 0.25, 0.35),
               (drone(0.8, [196, 294.5], 0.2, 0.5), 0.2, 0.25), wet=0.18)


def boss_lamp_out(r):
    return mix((steam(r, 0.45, 2400, 400, 0.1, 1.0), 0.0, 0.8), (ui._lock_click(r, 700), 0.0, 0.4),
               (drone(0.6, [147, 155.5], 0.02, 0.5), 0.0, 0.3), wet=0.18)


def boss_valve(r):
    return mix((creak(r, 0.7, 780, 22, 60), 0.0, 0.7), (clank(r, 300, 0.4, 0.4), 0.68, 0.9), wet=0.2)


def boss_valve_stop(r):
    return mix((clank(r, 340, 0.4, 0.4), 0.0, 0.9), (steam(r, 0.8, 5000, 1500, 0.06, 1.5), 0.03, 0.7), wet=0.2)


def boss_choke(r):
    return mix((bubbles(r, 0.7, 12, 200, 500), 0.0, 0.7), (steam(r, 0.8, 900, 2200, 0.6, 2.0), 0.05, 0.6),
               (thump(0.3, 100, 50, r, 0.2), 0.7, 0.5), wet=0.18)


def boss_flask_break(r):
    return mix((shatter(r, 2600, 14, 0.7), 0.0, 0.9), (bubbles(r, 0.5, 8, 400, 900, -1.0), 0.1, 0.4),
               (steam(r, 0.6, 4000, 1800, 0.1), 0.1, 0.35), wet=0.2)


def boss_sip(r):
    return mix((ui.droplet(r, 260, 520, 0.09), 0.0, 0.9), (ui.droplet(r, 230, 480, 0.1), 0.22, 0.8),
               (mod(r, 1500, GLASS, 0.3, 0.4), 0.36, 0.25), wet=0.14)


def boss_grate_open(r):
    n = n_of(1.3)
    fire = lp(noise(n, r), 700) * ui.smooth_rand(n, r, 14, 0.4, 1.0) * ui.swell(n, 0.25, 0.6, 0.45)
    return mix((creak(r, 0.5, 260, 35, 80), 0.0, 0.6), (clank(r, 180, 0.6, 0.6), 0.45, 0.8), (fire, 0.35, 1.2),
               (ui.crackle(n, r, 70, 800, 6000), 0.35, 0.5), room="cellar", wet=0.25)


def boss_grate_close(r):
    return mix((creak(r, 0.25, 280, 60, 110), 0.0, 0.5), (clank(r, 160, 0.8, 0.8), 0.22, 1.0),
               (thump(0.5, 80, 36, r, 0.3), 0.22, 0.7), room="cellar", wet=0.26)


def boss_hot(r):
    n = n_of(0.8)
    return mix((hp(noise(n, r), 3500) * ui.smooth_rand(n, r, 60, 0.3, 1.0) * env_ad(n, 0.02, 0.8), 0.0, 0.7),
               (ui.crackle(n, r, 160, 1500, 9000), 0.0, 0.6), (mod(r, 240, PLATE, 0.6, 0.5), 0.0, 0.3), wet=0.14)


def boss_face_tear(r):
    return mix((rustle(r, 0.45, 500, 3500, 260), 0.0, 0.8), (squelch(r, 0.3, 700), 0.15, 0.9),
               (thump(0.3, 120, 50, r, 0.18, 0.6, 700), 0.4, 0.6), wet=0.16)


def boss_face_die(r):
    return mix((squelch(r, 0.3, 600), 0.0, 0.9), (thump(0.4, 110, 45, r, 0.22, 0.6, 600), 0.03, 0.9),
               (bubbles(r, 0.4, 6, 250, 500, -1.0), 0.2, 0.4), wet=0.16)


def boss_face_return(r):
    return mix((steam(r, 0.3, 500, 2500, 0.8, 1.5), 0.0, 0.5), (squelch(r, 0.2, 900), 0.26, 0.9),
               (thump(0.3, 140, 60, r, 0.14, 0.7, 800), 0.28, 0.8), wet=0.16)


def boss_sludge(r):
    n = n_of(1.1)
    pour = lp(noise(n, r), 500) * ui.smooth_rand(n, r, 9, 0.3, 1.0) * ui.swell(n, 0.15, 0.5, 0.4)
    return mix((pour, 0.0, 1.2), (bubbles(r, 1.1, 18, 140, 420), 0.0, 0.8), (squelch(r, 0.3, 500), 0.7, 0.5),
               wet=0.18)


def boss_slot_spin(r):
    return mix((ratchet(r, 1.0, 22, 1300, 0.25), 0.0, 0.7), (drone(1.0, [123.5, 185.6], 0.1, 0.4), 0.0, 0.35),
               (clank(r, 380, 0.4, 0.4), 0.95, 0.8), wet=0.16)


def boss_slot_raise(r):
    parts = [(mod(r, 1700 + 210 * i, GLASS, 0.3, 0.5), 0.05 * i, 0.4, 0.3 * (-1) ** i) for i in range(5)]
    return mix(*parts, (creak(r, 0.2, 700, 50, 90), 0.28, 0.35), (clank(r, 330, 0.4, 0.4), 0.46, 0.9), wet=0.16)


def boss_spike_drive(r):
    return mix((clank(r, 620, 0.35, 0.35), 0.0, 0.8), (clank(r, 580, 0.35, 0.35), 0.19, 0.9),
               (clank(r, 480, 0.6, 0.6), 0.38, 1.0), (thump(0.4, 100, 45, r, 0.25), 0.38, 0.8), room="cellar", wet=0.22)


def boss_spike_rip(r):
    return mix((creak(r, 0.4, 900, 45, 120), 0.0, 0.7), (squelch(r, 0.25, 800), 0.3, 0.7),
               (mod(r, 700, BAR, 0.8, 0.8), 0.38, 0.6), (chain(r, 0.3, 4, 1400), 0.45, 0.3), wet=0.18)


# =========================================================== chóry demonów (02.01.2027) – trzej nowi bossowie

def demon_voice(rng, dur, f0, vowel="u", glide=-0.04, growl=0.35, att=0.25, rel=0.6, throat=0.82):
    """Nieludzki głos bez słów: harmoniczne ważone formantami zsuniętymi w dół (wielka gardziel), wysokość osuwa
    się o `glide`, pod spodem podoktawa i chropowate warczenie. Czysta synteza – żadnych nagrań."""
    form = {"a": [(700, 110, 1.0), (1150, 130, 0.5), (2500, 180, 0.3)],
            "o": [(450, 90, 1.0), (800, 110, 0.5), (2600, 180, 0.2)],
            "u": [(325, 70, 1.0), (700, 90, 0.3), (2530, 170, 0.12)]}[vowel]
    n = n_of(dur)
    t = t_of(n)
    k_t = np.linspace(0, 1, n)
    fm = f0 * (1 + glide * k_t ** 1.5) * (1 + 0.005 * np.sin(2 * np.pi * rng.uniform(3.8, 5.0) * t + rng.uniform(0, 6))
                                          + 0.006 * (ui.smooth_rand(n, rng, 3, -1.0, 1.0)))
    ph = 2 * np.pi * np.cumsum(fm) / SR
    out = np.zeros(n)
    for k in range(1, int(3600 / f0) + 1):
        g = sum(a / (1 + ((k * f0 - fc * throat) / bw) ** 2) for fc, bw, a in form) * k ** -0.5
        out += g * np.sin(k * ph + rng.uniform(0, 0.3))
    out /= np.abs(out).max() + 1e-9
    if f0 >= 90:  # podoktawa tylko tam, gdzie ją jeszcze słychać (poniżej 45 Hz zjada tylko zapas głośności)
        out += 0.4 * np.sin(0.5 * ph)
    out *= 1 - growl + growl * ui.smooth_rand(n, rng, 38, 0.0, 1.0) * (0.5 + 0.5 * np.tanh(3 * np.sin(0.5 * ph)))
    out += 0.05 * bp(noise(n, rng), 300, 1800)
    e = np.ones(n)
    na, nr = n_of(att), n_of(rel)
    e[:na] = np.sin(np.linspace(0, np.pi / 2, na)) ** 2
    e[-nr:] *= np.cos(np.linspace(0, np.pi / 2, nr)) ** 2
    return out * e


def demon_choir(rng, dur, notes, vowel="u", glide=-0.04, growl=0.35, att=0.3, rel=0.7, spread=0.5, stagger=0.0):
    """Chór demonów: po trzy rozstrojone głosy na nutę [Hz], rozłożone w panoramie; stagger – wejścia po kolei."""
    b = empty(dur)
    for i, f in enumerate(notes):
        for j, d in enumerate((-0.011, 0.0, 0.013)):
            at = stagger * i + rng.uniform(0, 0.04)
            v = demon_voice(rng, dur - at, f * (1 + d + rng.uniform(-0.003, 0.003)), vowel,
                            glide * rng.uniform(0.7, 1.3), growl, att * rng.uniform(0.8, 1.3), rel)
            b = place(b, hp(lp(v, 3000), 45), at, 1.0 / (3 * len(notes)) ** 0.5, spread * (j - 1) * (1 if i % 2 else -1))
    return b


def hum(rng, dur, f=100.0, att=0.05, rel=0.3, rise=0.0):
    """Buczenie transformatora: nieparzyste harmoniczne sieci + drżenie; rise > 0 – wysokość rośnie (ładowanie)."""
    n = n_of(dur)
    t = t_of(n)
    ph = 2 * np.pi * np.cumsum(f * (1 + rise * np.linspace(0, 1, n) ** 2)) / SR
    x = sum(np.sin(k * ph + rng.uniform(0, 6)) / k ** 0.8 for k in (1, 2, 3, 5, 7, 9))
    x *= 0.75 + 0.25 * ui.smooth_rand(n, rng, 25, 0.0, 1.0)
    return lp(x, 1600) * np.clip(t / att, 0, 1) * np.clip((dur - t) / rel, 0, 1) ** 2


def boss_choir_storm_wraith(r):
    """Wejście Inkasenta: tryton D–As, głosy wchodzą po kolei, pod spodem bucząca sieć i pojedyncze iskry."""
    return mix((demon_choir(r, 3.4, [73.4, 103.8, 146.8], "o", -0.05, 0.4, 0.5, 1.3, 0.6, 0.22), 0.0, 1.0),
               (hum(r, 3.0, 50.0, 0.8, 1.2), 0.1, 0.22), (boom(r, 72, 34, 1.2, 0.8, 0.1), 0.0, 0.4),
               (zap(r, 0.25, 3000), 0.9, 0.14, -0.5), (zap(r, 0.2, 3600), 1.7, 0.12, 0.5),
               (zap(r, 0.3, 2400), 2.3, 0.1, 0.1), room="cellar", wet=0.4)


def boss_choir_chain_brute(r):
    """Wejście Naczelnika: najniższy unison z oktawą i małą sekundą, ciężki krok, wleczony łańcuch."""
    return mix((demon_choir(r, 3.4, [55.0, 110.0, 116.5], "u", -0.07, 0.5, 0.35, 1.3, 0.5), 0.0, 1.0),
               (boom(r, 80, 34, 1.3, 0.9, 0.3), 0.0, 0.55), (boom(r, 72, 32, 1.2, 0.8, 0.3), 1.25, 0.45),
               (chain(r, 1.6, 14, 520, 0.4), 0.3, 0.2, -0.3), (clank(r, 140, 0.7, 0.7), 1.25, 0.3), room="cellar",
               wet=0.4)


def boss_choir_censer_priest(r):
    """Wejście Kapelana: pusta kwinta z małą sekundą jak ponury psalm – dwie „sylaby” bez słów, dzwonek, dym."""
    return mix((demon_choir(r, 1.9, [65.4, 98.0, 130.8], "o", -0.01, 0.25, 0.45, 0.7, 0.6), 0.0, 0.9),
               (demon_choir(r, 2.4, [61.7, 98.0, 103.8], "u", -0.06, 0.35, 0.4, 1.3, 0.6), 1.45, 1.0),
               (mod(r, 196.0, HANDBELL, 2.2, 0.9, 2600, 0.5), 0.02, 0.22, 0.3),
               (chain(r, 0.5, 6, 1700), 1.3, 0.1, 0.3), (steam(r, 2.4, 700, 1500, 0.5, 0.9), 1.2, 0.14),
               room="cellar", wet=0.45)


def boss_choir_call_storm_wraith(r):
    """Zapowiedź wyładowania: krótki okrzyk chóru w górę, sieć buczy coraz wyżej."""
    return mix((demon_choir(r, 1.3, [73.4, 103.8], "o", 0.09, 0.4, 0.12, 0.5, 0.5), 0.0, 1.0),
               (hum(r, 1.3, 50.0, 0.3, 0.3, 0.8), 0.0, 0.3), (zap(r, 0.18, 2200, False), 0.75, 0.16),
               room="cellar", wet=0.3)


def boss_choir_call_chain_brute(r):
    """Zapowiedź ciosu: chrapliwe stęknięcie chóru, łańcuch idzie w górę z pięścią."""
    return mix((demon_choir(r, 1.2, [55.0, 82.4], "a", -0.1, 0.6, 0.08, 0.5, 0.4), 0.0, 1.0),
               (chain(r, 0.8, 9, 600, -0.5), 0.1, 0.25), (creak(r, 0.6, 210, 20, 48), 0.25, 0.2), room="cellar",
               wet=0.3)


def boss_choir_call_censer_priest(r):
    """Zapowiedź wybicia kadzielnicy: ciche „amen” bez słów (dwa tony w dół), brzęk łańcuszka."""
    return mix((demon_choir(r, 0.75, [98.0, 130.8], "o", -0.01, 0.2, 0.12, 0.3, 0.5), 0.0, 0.8),
               (demon_choir(r, 1.1, [92.5, 123.5], "u", -0.04, 0.3, 0.12, 0.7, 0.5), 0.6, 1.0),
               (chain(r, 0.5, 5, 1800), 0.05, 0.12, 0.3), room="cellar", wet=0.4)


def boss_discharge(r):
    """Wyładowanie: suchy trzask i huk, trzy skoki iskry po Maszynach (lewo–środek–prawo), gasnące buczenie."""
    return mix((strike(n_of(0.06), r, 9000, 0.012), 0.0, 1.2), (zap(r, 0.55, 4200), 0.0, 1.0),
               (thump(0.9, 120, 36, r, 0.5, 0.7, 700), 0.01, 0.9), (zap(r, 0.28, 3200), 0.2, 0.7, -0.6),
               (zap(r, 0.26, 2700), 0.36, 0.6, 0.1), (zap(r, 0.3, 2200), 0.52, 0.55, 0.6),
               (hum(r, 1.5, 100.0, 0.02, 1.2, -0.35), 0.1, 0.35), (clank(r, 260, 0.5, 0.5), 0.55, 0.3, 0.5),
               (ui.crackle(n_of(1.2), r, 60 * np.exp(-t_of(n_of(1.2)) * 3), 2500, 9000, 0.003), 0.6, 0.5),
               room="cellar", wet=0.28)


def boss_floor_slam(r):
    """Pięść w posadzkę: tąpnięcie, pękający kamień, fala sunąca po podłodze, grzechot żelaza, osypujący się gruz."""
    n = n_of(1.3)
    wave = sweep_bp(lp(noise(n, r), 900), 70, 420, 0.8, 32) * ui.swell(n, 0.01, 0.8, 0.25)
    return mix((boom(r, 95, 24, 2.0, 1.3, 0.8), 0.0, 1.0), (thump(0.4, 170, 50, r, 0.18, 0.9, 1400), 0.0, 0.8),
               (ui.crackle(n_of(0.5), r, 260, 300, 3500, 0.012) * env_ad(n_of(0.5), 0.005, 0.5), 0.02, 0.8),
               (wave, 0.06, 1.1, -0.4), (np.roll(wave, 2000), 0.09, 1.1, 0.4),
               (chain(r, 0.7, 10, 800, 0.3), 0.15, 0.22), (clank(r, 190, 0.5, 0.5), 0.22, 0.3, -0.4),
               (clank(r, 230, 0.5, 0.5), 0.34, 0.25, 0.5), room="cellar", wet=0.3)


def boss_censer_swing(r):
    """Kadzielnica: łańcuszek w zamachu, głuchy brzęk mosiężnej puszki, długi syk dymu, pod spodem westchnienie chóru."""
    return mix((chain(r, 0.45, 8, 1900, 0.2), 0.0, 0.35, -0.3), (mod(r, 310, HANDBELL, 1.6, 0.6, 2200, 0.7), 0.4, 0.7),
               (mod(r, 463, TUBE, 1.2, 0.4, 2200, 0.0), 0.4, 0.3), (chain(r, 0.3, 4, 2100), 0.5, 0.2, 0.3),
               (steam(r, 1.9, 2600, 600, 0.12, 0.8), 0.42, 0.75), (steam(r, 1.5, 900, 350, 0.3, 0.7), 0.6, 0.5),
               (demon_choir(r, 1.7, [65.4, 98.0], "u", -0.03, 0.2, 0.5, 0.9, 0.5), 0.35, 0.3), room="cellar",
               wet=0.34)


# =========================================================== eventy, drzwi, umowy

def enc_open(r):
    return mix((creak(r, 0.5, 430, 20, 55), 0.0, 0.6), (thump(0.3, 120, 60, r, 0.15), 0.5, 0.6),
               (rustle(r, 0.3), 0.55, 0.35), wet=0.2)


def enc_fence(r):
    """Paser: sukno rozwijane na ladzie i kryształy stukające o siebie."""
    parts = [(mod(r, f, GLASS, 0.5, 0.8), at, 0.45, p) for f, at, p in ((2100, 0.3, -0.3), (2650, 0.42, 0.2),
                                                                         (1850, 0.55, 0.0))]
    return mix((rustle(r, 0.4, 300, 2200, 40), 0.0, 0.7), *parts, (thump(0.2, 180, 90, r, 0.08), 0.3, 0.4), wet=0.16)


def enc_gift(r):
    return mix((rustle(r, 0.5, 1500, 7000, 200), 0.0, 0.6), (mod(r, 587.3, HANDBELL, 1.4, 0.7), 0.35, 0.5),
               (mod(r, 698.5, HANDBELL, 1.2, 0.6), 0.5, 0.35), wet=0.2)


def enc_wager(r):
    n = n_of(0.8)
    spin = np.sin(2 * np.pi * 2100 * t_of(n)) * (0.5 + 0.5 * np.cos(2 * np.pi * np.cumsum(np.linspace(9, 34, n)) / SR))
    return mix((spin * env_ad(n, 0.01, 1.2), 0.0, 0.35), (mod(r, 1750, GLASS, 0.5, 0.7), 0.8, 0.6),
               (thump(0.25, 150, 70, r, 0.12), 0.8, 0.6), (drone(1.0, [73.4, 77.8], 0.3, 0.5), 0.0, 0.35),
               room="desk", wet=0.14)


def enc_contracts(r):
    return mix((thump(0.3, 140, 70, r, 0.12, 0.7, 1200), 0.0, 0.8), (rustle(r, 0.35), 0.02, 0.5),
               (scratch(r, 0.12), 0.45, 0.5, -0.2), (scratch(r, 0.16, 2700), 0.6, 0.5, 0.1), room="desk", wet=0.1)


def _bad(r, extra):
    """Zły event: dwa dzwony w sekundzie małej, pomruk, syk – plus znak rozpoznawczy eventu."""
    return mix((mod(r, 138.6, BELL, 2.2, 0.55), 0.0, 0.7), (mod(r, 146.8, BELL, 2.0, 0.5), 0.0, 0.5),
               (drone(1.4, [46.2, 49.0], 0.3, 0.8), 0.0, 0.6), (steam(r, 0.7, 2800, 900, 0.1), 0.05, 0.3), *extra,
               room="cellar", wet=0.28)


def enc_saboteur(r):
    return _bad(r, [(clank(r, 700, 0.3, 0.3), 0.35, 0.6, 0.3), (clank(r, 560, 0.3, 0.3), 0.52, 0.5, -0.3),
                    (ratchet(r, 0.3, 5, 1100), 0.7, 0.4)])


def enc_capsule(r):
    return _bad(r, [(shatter(r, 2200, 7, 0.5), 0.35, 0.45), (steam(r, 0.8, 1500, 6000, 0.6, 2.0), 0.45, 0.5)])


def enc_drum(r):
    return _bad(r, [(ratchet(r, 0.6, 10, 800, -0.5), 0.3, 0.6), (clank(r, 260, 0.5, 0.5), 0.9, 0.7)])


def enc_clockmaker(r):
    ticks = [(ui._lock_click(r, 1900, 0.04, 0.1), at, 0.55, 0.3 * (-1) ** i)
             for i, at in enumerate((0.3, 0.52, 0.66, 0.95, 1.05, 1.32))]
    return _bad(r, ticks)


def enc_bad_resolve(r):
    return mix((thump(0.6, 90, 38, r, 0.4, 0.5, 500), 0.0, 1.0), (mod(r, 103.8, BELL, 2.0, 0.5), 0.02, 0.6),
               (chain(r, 0.5, 6, 800, 0.4), 0.1, 0.3), room="cellar", wet=0.26)


def enc_leave(r):
    return mix((rustle(r, 0.25), 0.0, 0.5), (thump(0.3, 110, 55, r, 0.16, 0.5, 700), 0.22, 0.7),
               (ui._lock_click(r, 700), 0.26, 0.35), wet=0.18)


def crystal_trade(r):
    return mix((mod(r, 2300, GLASS, 0.6, 0.9), 0.0, 0.6, -0.3), (mod(r, 1720, GLASS, 0.7, 1.0), 0.16, 0.7, 0.3),
               (rustle(r, 0.25, 300, 2200, 30), 0.0, 0.4), (mod(r, 3440, GLASS, 0.5, 0.8), 0.3, 0.25), wet=0.18)


def gift_take(r):
    return mix((rustle(r, 0.35, 1800, 8000, 320), 0.0, 0.8), (mod(r, 784, HANDBELL, 1.2, 0.6), 0.28, 0.5),
               (mod(r, 587.3, HANDBELL, 1.3, 0.6), 0.28, 0.35), wet=0.18)


def contract_sign(r):
    return mix((scratch(r, 0.16), 0.0, 0.6, -0.3), (scratch(r, 0.1, 3500), 0.19, 0.55, -0.1),
               (scratch(r, 0.24, 2600), 0.32, 0.6, 0.2), (ui.s_stamp(r, 150, 215, 1.0), 0.7, 1.0), room="desk",
               wet=0.08)


def doors_offer(r):
    return mix((creak(r, 0.5, 400, 18, 50), 0.0, 0.7, -0.6), (creak(r, 0.5, 470, 22, 60), 0.35, 0.7, 0.6),
               (thump(0.3, 100, 50, r, 0.18), 0.5, 0.5, -0.6), (thump(0.3, 112, 56, r, 0.18), 0.85, 0.5, 0.6),
               room="cellar", wet=0.25)


def deal_decline(r):
    return mix((rustle(r, 0.45, 900, 6000, 420), 0.0, 0.9), (thump(0.2, 200, 110, r, 0.06, 0.6, 1500), 0.42, 0.4),
               room="desk", wet=0.08)


def deal_void(r):
    return mix((rustle(r, 0.3, 1400, 8000, 500), 0.0, 0.9), (sweep_bp(noise(n_of(0.3), r), 1200, 4000, 1.0, 12)
               * ui.swell(n_of(0.3), 0.01, 0.1, 0.5), 0.0, 0.5), (thump(0.5, 95, 42, r, 0.3), 0.3, 0.8),
               (mod(r, 123.5, BELL, 1.5, 0.4), 0.3, 0.4), wet=0.18)


def suspicion(r):
    return mix((mod(r, 311, TUBE, 0.9, 0.35), 0.0, 0.6), (mod(r, 329.6, TUBE, 0.8, 0.3), 0.0, 0.35),
               (scratch(r, 0.08, 2400), 0.0, 0.3), wet=0.2)


def choice_offer(r):
    parts = [(rustle(r, 0.16, 1500, 6000, 120), 0.14 * i, 0.7, -0.5 + 0.5 * i) for i in range(3)]
    return mix(*parts, (thump(0.15, 260, 150, r, 0.05, 0.5, 1800), 0.42, 0.35), room="desk", wet=0.08)


def mystery_reveal(r):
    return mix((rustle(r, 0.4, 250, 1800, 30), 0.0, 0.8), (steam(r, 0.4, 600, 2400, 0.6, 1.0), 0.0, 0.3),
               (mod(r, 466.2, TUBE, 1.6, 0.6), 0.32, 0.5), (mod(r, 493.9, TUBE, 1.4, 0.5), 0.32, 0.25), wet=0.22)


# =========================================================== Sklep, Alembik, piętra, nagrody

def shop_restock(r):
    parts = [(thump(0.2, 210 + 30 * i, 110, r, 0.07, 0.6, 1600), 0.11 * i, 0.6, -0.5 + 0.33 * i) for i in range(4)]
    return mix(*parts, (mod(r, 2000, GLASS, 0.4, 0.6), 0.2, 0.3, 0.3), (mod(r, 2500, GLASS, 0.4, 0.6), 0.38, 0.3, -0.2),
               (chain(r, 0.3, 4, 1600), 0.1, 0.2), wet=0.14)


def alembic_start(r):
    n = n_of(0.5)
    flame = lp(noise(n, r), 900) * ui.swell(n, 0.1, 0.25, 0.3)
    return mix((thump(0.15, 420, 240, r, 0.04, 0.5, 2500), 0.0, 0.6), (bubbles(r, 0.5, 10, 350, 900), 0.1, 0.6),
               (flame, 0.45, 0.9), (mod(r, 1650, GLASS, 0.4, 0.6), 0.1, 0.25), wet=0.16)


def alembic_escape(r):
    return mix((steam(r, 0.6, 1200, 6500, 0.7, 1.5), 0.0, 0.7), (mod(r, 2800, GLASS, 0.4, 0.6), 0.5, 0.4, 0.3),
               (mod(r, 2100, GLASS, 0.4, 0.6), 0.64, 0.3, -0.2), wet=0.2)


def descend_offer(r):
    return mix((mod(r, 523.3, HANDBELL, 1.6, 0.8), 0.0, 0.5), (chain(r, 0.8, 9, 700, 0.3), 0.15, 0.4),
               (drone(1.2, [65.4, 98.2], 0.3, 0.6), 0.1, 0.5), room="cellar", wet=0.3)


def depth_unlock(r):
    return mix((ratchet(r, 0.5, 6, 600), 0.0, 0.6), (clank(r, 220, 0.7, 0.7), 0.52, 1.0),
               (creak(r, 0.5, 300, 18, 45), 0.6, 0.4), (mod(r, 98, BELL, 2.6, 0.6), 0.6, 0.6), room="cellar", wet=0.3)


def reward_offer(r):
    return mix((creak(r, 0.4, 520, 25, 60), 0.0, 0.5), (thump(0.3, 130, 65, r, 0.15), 0.38, 0.6),
               (mod(r, 293.7, TUBE, 1.8, 0.6), 0.4, 0.45), (mod(r, 440, TUBE, 1.6, 0.6), 0.52, 0.3), wet=0.24)


def perk_pick(r):
    return mix((ui.s_stamp(r, 130, 190, 1.0), 0.0, 1.0), (mod(r, 146.8, BELL, 2.2, 0.55), 0.03, 0.5),
               (mod(r, 220, BELL, 1.8, 0.5), 0.03, 0.3), wet=0.22)


def perk_level(r):
    return mix((ratchet(r, 0.3, 3, 1000), 0.0, 0.7), (mod(r, 880, HANDBELL, 1.0, 0.6), 0.32, 0.45),
               (clank(r, 500, 0.3, 0.3), 0.32, 0.4), wet=0.16)


def route_cart(r):
    """Wózek na pasku trasy: toczenie po szynie i dwa stuki o łączenia, na końcu hamulec."""
    n = n_of(0.7)
    roll = lp(noise(n, r), 380) * ui.smooth_rand(n, r, 18, 0.5, 1.0) * ui.swell(n, 0.1, 0.25, 0.4)
    return mix((roll, 0.0, 1.0), (clank(r, 640, 0.2, 0.2), 0.2, 0.4, -0.3), (clank(r, 610, 0.2, 0.2), 0.42, 0.4, 0.2),
               (ui._lock_click(r, 820), 0.66, 0.5, 0.4), wet=0.14)


def wanted_post(r):
    return mix((rustle(r, 0.2), 0.0, 0.6), (thump(0.2, 240, 130, r, 0.06, 0.7, 2000), 0.18, 0.6),
               (clank(r, 900, 0.2, 0.2), 0.36, 0.6), (clank(r, 860, 0.25, 0.25), 0.56, 0.75), wet=0.16)


def wanted_arrive(r):
    return mix((mod(r, 116.5, BELL, 2.4, 0.6), 0.0, 0.7), (mod(r, 164.8, BELL, 2.0, 0.5), 0.0, 0.35),
               (chain(r, 0.8, 10, 900, 0.3), 0.1, 0.4), (thump(0.4, 90, 42, r, 0.25), 0.0, 0.6), room="cellar", wet=0.28)


# =========================================================== życie, dziennik, samouczek, menu

def sand_out(r):
    """Koniec czasu: ostatnie ziarna, mechanizm staje, jeden niski dzwon."""
    return mix((steam(r, 0.8, 6000, 3000, 0.1, 1.0), 0.0, 0.4), (ratchet(r, 0.7, 6, 700, -0.8), 0.1, 0.6),
               (clank(r, 200, 0.6, 0.6), 0.85, 0.9), (mod(r, 73.4, BELL, 4.0, 0.8), 0.9, 0.9),
               (mod(r, 77.8, BELL, 3.5, 0.7), 0.9, 0.35), (drone(2.0, [36.7, 38.9], 0.4, 1.2), 0.9, 0.6), room="cellar",
               wet=0.32)


def life_start(r):
    return mix((ratchet(r, 0.55, 8, 1200, 0.3), 0.0, 0.6), (clank(r, 300, 0.5, 0.5), 0.6, 0.8),
               (creak(r, 0.4, 380, 18, 50), 0.66, 0.4), room="cellar", wet=0.24)


def scar_found(r):
    n = n_of(0.3)
    blade = sweep_bp(noise(n, r), 2500, 7000, 3.0, 12) * ui.swell(n, 0.01, 0.1, 0.6)
    return mix((blade, 0.0, 0.7), (mod(r, 1244, BAR, 1.0, 0.9), 0.26, 0.45), (mod(r, 155.6, BELL, 1.6, 0.4), 0.26, 0.5),
               wet=0.2)


def journal_new(r):
    return mix((rustle(r, 0.2, 1500, 6000, 100), 0.0, 0.6), (scratch(r, 0.1), 0.2, 0.6, -0.2),
               (scratch(r, 0.14, 2700), 0.32, 0.6, 0.1), room="desk", wet=0.08)


def tutorial_step(r):
    return mix((rustle(r, 0.12, 1800, 6000, 80), 0.0, 0.6), (thump(0.12, 300, 170, r, 0.04, 0.5, 2200), 0.09, 0.5),
               room="desk", wet=0.06)


def tutorial_done(r):
    return mix((ui.s_stamp(r, 150, 215, 1.0), 0.0, 1.0), (mod(r, 587.3, HANDBELL, 1.2, 0.6), 0.1, 0.4),
               (mod(r, 880, HANDBELL, 1.0, 0.5), 0.22, 0.3), wet=0.16)


def character_unlock(r):
    return mix((ui._lock_click(r, 850), 0.0, 0.7), (chain(r, 0.4, 6, 1300, 0.4), 0.08, 0.4),
               (mod(r, 196, BELL, 2.0, 0.5), 0.35, 0.55), (mod(r, 293.7, BELL, 1.8, 0.5), 0.5, 0.35), wet=0.24)


def family_unlock(r):
    return mix((ratchet(r, 0.4, 5, 700, 0.3), 0.0, 0.7), (clank(r, 280, 0.5, 0.5), 0.42, 0.8),
               (steam(r, 0.6, 3500, 1500, 0.1), 0.45, 0.5), wet=0.2)


def decree_expire(r):
    n = n_of(0.7)
    burn = ui.crackle(n, r, 320 * np.exp(-t_of(n) * 2.5), 1200, 8000) + 0.4 * lp(noise(n, r), 900) * env_ad(n, 0.05, 0.7)
    return mix((burn, 0.0, 0.9), (rustle(r, 0.3, 900, 5000, 200), 0.0, 0.4), room="desk", wet=0.1)


def crystal_gain(r):
    return mix((mod(r, 1975, GLASS, 0.7, 1.0), 0.0, 0.6), (mod(r, 2960, GLASS, 0.6, 0.9), 0.1, 0.4), wet=0.2)


def crystal_break(r):
    return mix((shatter(r, 3000, 9, 0.45), 0.0, 0.9), (thump(0.15, 260, 140, r, 0.05), 0.0, 0.4), wet=0.16)


def borrowed_minute(r):
    return mix((ratchet(r, 0.5, 12, 1500, 0.5), 0.0, 0.6), (mod(r, 261.6, TUBE, 1.8, 0.6), 0.5, 0.55),
               (steam(r, 0.5, 3000, 6000, 0.6, 1.5), 0.05, 0.3), wet=0.22)


def menu_open(r):
    return mix((rustle(r, 0.22, 700, 4000, 60), 0.0, 0.7), (thump(0.25, 150, 80, r, 0.1, 0.6, 1200), 0.2, 0.7),
               room="desk", wet=0.1)


def paper_out(r):
    """Druk wyjeżdża: zwijanie – szelest opadający i stuk drążka na początku."""
    n = n_of(0.45)
    bed = sweep_bp(noise(n, r), 3000, 1300, 0.9, 20) * ui.smooth_rand(n, r, 35, 0.35, 1.0) * ui.swell(n, 0.02, 0.2, 0.3)
    return mix((thump(0.12, 500, 300, r, 0.05, 0.4, 2200), 0.0, 0.4), (bed, 0.02, 0.9),
               (ui.crackle(n, r, 200, 1500, 7500), 0.02, 0.8), room="desk", wet=0.08)


ui.SOUNDS = {
    "wave_start": (wave_start, "start fali: syrena parowa, krata"),
    "wave_clear": (wave_clear, "koniec fali: spust pary, niski dzwon"),
    "wave_pay": (wave_pay, "zapłata za falę: kwit i trzy monety"),
    "horde_ready": (horde_ready, "horda czeka: pomruk, dwa dzwony"),
    "creature_die": (creature_die, "śmierć stwora: głuche uderzenie, mokro"),
    "machine_struck": (machine_struck, "stwór bije Maszynę: żelazo"),
    "time_stolen": (time_stolen, "stwór uciekł z czasem: piasek, cofnięta zapadka"),
    "time_bomb_blast": (time_bomb_blast, "wybuch bomby czasowej"),
    "machine_disrupt": (machine_disrupt, "zakłócenie Maszyny: iskry, stuk"),
    "cage_lock": (cage_lock, "stwór zamknięty: krata, zamek"),
    "cage_open": (cage_open, "stwór wypuszczony: zamek, łańcuch"),
    "hall_bomb_place": (hall_bomb_place, "bomba w sali: postawienie, lont"),
    "hall_bomb_tick": (hall_bomb_tick, "bomba w sali: tyknięcie"),
    "hall_bomb_blast": (hall_bomb_blast, "bomba w sali: wybuch"),
    "hall_smoke": (hall_smoke, "dym w sali: długi syk"),
    "hall_brawl": (hall_brawl, "bójka w sali: trzy ciosy"),
    "brawl_hit": (brawl_hit, "bójka: pojedynczy cios"),
    "shared_blame": (shared_blame, "wspólna wina: łańcuch, dzwon"),
    "bounty_start": (bounty_start, "premia za zabicia: stempel, dzwonek"),
    "bounty_end": (bounty_end, "premia wypłacona: monety, stempel"),
    "machine_stall": (machine_stall, "Maszyna staje: tryby zwalniają"),
    "boss_enter": (boss_enter, "wejście bossa"),
    "boss_hit": (boss_hit, "trafienie bossa"),
    "boss_die": (boss_die, "śmierć bossa: zawalenie, łańcuchy, dzwon"),
    "boss_warn": (boss_warn, "zapowiedź umiejętności bossa: gwizdek parowy"),
    "boss_ability": (boss_ability, "umiejętność bossa – ogólna"),
    "boss_heal": (boss_heal, "boss się leczy"),
    "boss_teleport": (boss_teleport, "boss zmienia miejsce"),
    "boss_shield_on": (boss_shield_on, "tarcza bossa staje"),
    "boss_shield_off": (boss_shield_off, "tarcza bossa pęka"),
    "nest_block": (nest_block, "boss blokuje gniazdo Maszyny"),
    "chamber_drain": (chamber_drain, "boss opróżnia komorę zaklęcia"),
    "boss_bell_ring": (boss_bell_ring, "Komornik: dzwon"),
    "boss_bell_mute": (boss_bell_mute, "Komornik: dzwony uciszone"),
    "boss_lamp_on": (boss_lamp_on, "Strażnik kotła: latarnia zapalona"),
    "boss_lamp_out": (boss_lamp_out, "Strażnik kotła: latarnia gaśnie"),
    "boss_valve": (boss_valve, "Strażnik kotła: zakręcony zawór"),
    "boss_valve_stop": (boss_valve_stop, "Strażnik kotła: zakręcanie przerwane"),
    "boss_choke": (boss_choke, "Destylator: zadławienie"),
    "boss_flask_break": (boss_flask_break, "Destylator: rozbita kolba"),
    "boss_sip": (boss_sip, "Destylator: łyk"),
    "boss_grate_open": (boss_grate_open, "Palacz: ruszt otwarty, ogień"),
    "boss_grate_close": (boss_grate_close, "Palacz: ruszt zatrzaśnięty"),
    "boss_hot": (boss_hot, "Palacz: rozgrzanie"),
    "boss_face_tear": (boss_face_tear, "Zator: oderwana twarz"),
    "boss_face_die": (boss_face_die, "Zator: twarz zabita"),
    "boss_face_return": (boss_face_return, "Zator: twarz wraca"),
    "boss_sludge": (boss_sludge, "Zator: szlam"),
    "boss_slot_spin": (boss_slot_spin, "Trzy siódemki: losowanie"),
    "boss_slot_raise": (boss_slot_raise, "Trzy siódemki: podbicie stawki"),
    "boss_spike_drive": (boss_spike_drive, "Odwrócony: wbity kolec"),
    "boss_spike_rip": (boss_spike_rip, "Odwrócony: wyrwany kolec"),
    "boss_choir_storm_wraith": (boss_choir_storm_wraith, "chór demonów: wejście Inkasenta prądu"),
    "boss_choir_chain_brute": (boss_choir_chain_brute, "chór demonów: wejście Naczelnika pieczęci"),
    "boss_choir_censer_priest": (boss_choir_censer_priest, "chór demonów: wejście Kapelana zakładowego"),
    "boss_choir_call_storm_wraith": (boss_choir_call_storm_wraith, "chór – akcent: zapowiedź wyładowania"),
    "boss_choir_call_chain_brute": (boss_choir_call_chain_brute, "chór – akcent: zapowiedź ciosu w posadzkę"),
    "boss_choir_call_censer_priest": (boss_choir_call_censer_priest, "chór – akcent: zapowiedź kadzielnicy"),
    "boss_discharge": (boss_discharge, "Inkasent: wyładowanie, iskra skacze po Maszynach"),
    "boss_floor_slam": (boss_floor_slam, "Naczelnik: pięść w posadzkę, fala"),
    "boss_censer_swing": (boss_censer_swing, "Kapelan: kadzielnica, łańcuszek, syk dymu"),
    "enc_open": (enc_open, "event – ogólne wejście"),
    "enc_fence": (enc_fence, "Paser: sukno i kryształy"),
    "enc_gift": (enc_gift, "Dar: papier, dzwonek"),
    "enc_wager": (enc_wager, "Zakład: moneta kręci się na blacie"),
    "enc_contracts": (enc_contracts, "Dział umów: plik papierów, pióro"),
    "enc_saboteur": (enc_saboteur, "zły event: Sabotażysta"),
    "enc_capsule": (enc_capsule, "zły event: ucieczka z kapsuły"),
    "enc_drum": (enc_drum, "zły event: zepsuty bęben"),
    "enc_clockmaker": (enc_clockmaker, "zły event: Zegarmistrz"),
    "enc_bad_resolve": (enc_bad_resolve, "zły event: skutek"),
    "enc_leave": (enc_leave, "wyjście z eventu"),
    "crystal_trade": (crystal_trade, "Paser: wymiana kryształu"),
    "gift_take": (gift_take, "Dar: odbiór"),
    "contract_sign": (contract_sign, "Dział umów: podpis i stempel"),
    "doors_offer": (doors_offer, "wybór drzwi: dwa skrzypnięcia"),
    "deal_decline": (deal_decline, "umowa na boku odrzucona: zmięty papier"),
    "deal_void": (deal_void, "umowa na boku zerwana: darcie, tąpnięcie"),
    "suspicion": (suspicion, "podejrzenie rośnie"),
    "choice_offer": (choice_offer, "wybór sali: trzy druki"),
    "mystery_reveal": (mystery_reveal, "odkryty pokój „?”"),
    "shop_restock": (shop_restock, "Sklep: odnowienie półek"),
    "alembic_start": (alembic_start, "Alembik: start warzenia"),
    "alembic_escape": (alembic_escape, "Alembik: ucieczka"),
    "descend_offer": (descend_offer, "oferta zejścia niżej"),
    "depth_unlock": (depth_unlock, "odblokowane piętro"),
    "reward_offer": (reward_offer, "nagroda do wyboru"),
    "perk_pick": (perk_pick, "wybrany perk (jackpot)"),
    "perk_level": (perk_level, "perk o poziom wyżej"),
    "route_cart": (route_cart, "wózek na pasku trasy"),
    "wanted_post": (wanted_post, "list gończy przybity"),
    "wanted_arrive": (wanted_arrive, "poszukiwany wchodzi"),
    "sand_out": (sand_out, "koniec czasu"),
    "life_start": (life_start, "start zmiany"),
    "scar_found": (scar_found, "znaleziona Blizna"),
    "journal_new": (journal_new, "nowy wpis w dzienniku"),
    "tutorial_step": (tutorial_step, "samouczek: kolejny krok"),
    "tutorial_done": (tutorial_done, "samouczek: koniec"),
    "character_unlock": (character_unlock, "odblokowana postać"),
    "family_unlock": (family_unlock, "odblokowana rodzina Maszyn"),
    "decree_expire": (decree_expire, "dekret wygasa: spalony papier"),
    "crystal_gain": (crystal_gain, "zdobyty kryształ"),
    "crystal_break": (crystal_break, "kryształ zniszczony"),
    "borrowed_minute": (borrowed_minute, "pożyczona minuta"),
    "menu_open": (menu_open, "otwarcie menu"),
    "paper_out": (paper_out, "druk wyjeżdża"),
}

if __name__ == "__main__":
    ui.main(sys.argv[1:])
