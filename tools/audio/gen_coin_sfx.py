#!/usr/bin/env python3
"""Robocze dźwięki rzutu monetą (28.12.2026, CoinTossView): podrzut z wirowaniem, upadek z brzękiem, wygrana, przegrana.

  python3 tools/audio/gen_coin_sfx.py [id…]    # → assets/sfx/ui/<id>.wav

Klocki i normalizacja jak gen_ui_sfx.py (czysta synteza, deterministyczna). Zgranie z animacją: `coin_toss_up` trwa tyle
co lot (FLY_S = 1,0 s), `coin_toss_land` zaczyna się w chwili uderzenia, drugie uderzenie po odbiciu (HOP_S = 0,34 s).
"""
import sys

import gen_ui_sfx as ui
import numpy as np
from dsp import HANDBELL, empty, env_ad, bp, modal, n_of, noise, place, reverb, strike, t_of, thump

FLY_S = 1.0
HOP_S = 0.34
COIN = ([1.0, 1.52, 2.41, 3.37, 4.6], [0.55, 0.42, 0.3, 0.2, 0.12], [1.0, 0.7, 0.5, 0.3, 0.16])  # mody krążka


def ping(rng, f: float, dur: float = 0.7, k: float = 1.0) -> np.ndarray:
    x = modal(dur, f, COIN[0], [d * k for d in COIN[1]], COIN[2], rng, detune=0.004)
    return x + 1.6 * strike(len(x), rng, 7000.0, 0.003)


def up(rng) -> np.ndarray:
    """Pstryknięcie kciuka, dźwięk krążka i furkot obrotów: 4 obroty × 2 strony, coraz bliżej słuchacza."""
    b = empty(FLY_S)
    b = place(b, ping(rng, 2350.0, 0.9, 1.7), 0.0, 0.8)
    b = place(b, thump(0.12, 210.0, 120.0, rng, 0.08), 0.0, 0.35)
    n = n_of(FLY_S - 0.03)
    t = t_of(n)
    flutter = (0.5 + 0.5 * np.cos(2 * np.pi * 9.0 * t)) ** 3
    air = bp(noise(n, rng), 1400.0, 4200.0) * flutter * (0.35 + 0.65 * t / t[-1])
    shine = np.sin(2 * np.pi * 2350.0 * t) * flutter * np.exp(-2.2 * t) * 0.35
    b = place(b, (0.55 * air + shine) * env_ad(n, 0.05, 1.6), 0.02)
    return reverb(b, ui.ir("desk"), 0.12)


def land(rng) -> np.ndarray:
    """Ciężki krążek o blat, drugie lżejsze uderzenie po odbiciu, szybkie dogasające dzwonienie rantu."""
    b = empty(1.5)
    for at, f, g in ((0.0, 1720.0, 1.0), (HOP_S, 1810.0, 0.6)):
        b = place(b, ping(rng, f, 0.9), at, g)
        b = place(b, thump(0.25, 150.0, 70.0, rng, 0.14), at, 0.8 * g)
    at, gap = HOP_S + 0.10, 0.062
    for i in range(7):
        b = place(b, ping(rng, 1880.0 + 25.0 * i, 0.3, 0.5), at, 0.30 * 0.8 ** i, pan=0.2 * (-1) ** i)
        at += gap
        gap *= 0.82
    return reverb(b, ui.ir("room"), 0.14)


def chord(rng, notes, dur: float, k: float) -> np.ndarray:
    b = empty(dur)
    for at, f, g in notes:
        b = place(b, modal(dur, f, HANDBELL[0], [d * k for d in HANDBELL[1]], HANDBELL[2], rng), at, g)
    return b


def win(rng) -> np.ndarray:
    """Trzy ręczne dzwonki w górę (d-moll → D), krótko."""
    return reverb(chord(rng, ((0.0, 587.3, 0.7), (0.09, 880.0, 0.7), (0.18, 1174.7, 0.9), (0.18, 1480.0, 0.35)), 1.5, 0.6),
                  ui.ir("room"), 0.2)


def lose(rng) -> np.ndarray:
    """Dwa niskie, fałszujące dzwony w dół i głuche tąpnięcie."""
    b = chord(rng, ((0.0, 220.0, 0.8), (0.0, 233.1, 0.4), (0.17, 155.6, 1.0), (0.17, 164.8, 0.4)), 1.7, 0.7)
    b = place(b, thump(0.7, 95.0, 42.0, rng, 0.45), 0.17, 1.3)
    return reverb(b, ui.ir("cellar"), 0.24)


ui.SOUNDS = {
    "coin_toss_up": (up, "podrzut i wirowanie, 1 s"),
    "coin_toss_land": (land, "upadek, odbicie, brzęk"),
    "coin_toss_win": (win, "akcent wygranej"),
    "coin_toss_lose": (lose, "akcent przegranej"),
}

if __name__ == "__main__":
    ui.main(sys.argv[1:])
