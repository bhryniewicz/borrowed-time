#!/usr/bin/env python3
"""Tła ekranów-zakładek (24.12.2026, decyzja autora: na ekranie gra TYLKO jedno tło, muzyka gry znika):
MASZYNY – kuźnia (`forge_bed_loop`), SKLEP – szepty (`whisper_bed_loop`); Alembik ma już bulgot
(`alembic_bubble_loop`, gen_old_sfx.py). Czysta synteza (numpy + scipy), deterministyczna, bez sampli i bez melodii.

  python3 tools/audio/gen_bed_sfx.py [id…]     # → assets/sfx/bed/<id>.wav
  python3 tools/audio/gen_bed_sfx.py --list

Pętle BEZ SZWU z konstrukcji, nie z przenikania: każda warstwa powstaje jako sygnał OKRESOWY o długości pętli
(szum – okres powielony przed filtrem, zdarzenia – wstawiane z zawinięciem przez koniec, pogłos – splot na trzech
okresach), a plik to okres środkowy. Koniec pliku przechodzi w początek tak samo jak każde inne miejsce.
Import: `edit/loop_mode=2` (jak alembic_bubble_loop.wav.import). Poziom jak bulgot: ta sama głośność
krótkoterminowa TARGET_ST, miks w data/audio.json → volume_db.

Szepty to NIE są słowa: szum (bez głosu) przez trzy rezonanse-formanty losowych samogłosek, sylaby o losowej
długości, przed częścią z nich losowy szum spółgłoski (s / sz / h / zwarcie). Nic nie jest wzięte z żadnego języka.
"""
from __future__ import annotations

import os
import sys

import numpy as np
from scipy.signal import fftconvolve

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import SR, bp, hp, lp, n_of, noise, rng_for, soft_limit, st_loudness, to_st, write_wav  # noqa: E402
from gen_old_sfx import chain, hammer  # noqa: E402
from gen_reel_sfx import MAX_LIMIT_DB, PEAK_MAX, ROOT, TARGET_ST, ir  # noqa: E402

OUT = os.path.join(ROOT, "assets", "sfx", "bed")
FORGE_S = 10.0
WHISPER_S = 12.0


# =========================================================== klocki okresowe

def tile3(x: np.ndarray) -> np.ndarray:
    return np.concatenate([x, x, x])


def mid(x: np.ndarray, n: int) -> np.ndarray:
    return x[n:2 * n]


def per_noise(n: int, rng, f) -> np.ndarray:
    """Szum okresowy (okres n) po filtrze `f` – filtr liczony na trzech okresach, brany środkowy."""
    return mid(f(tile3(noise(n, rng))), n)


def per_curve(n: int, rng, rate: float, lo: float, hi: float) -> np.ndarray:
    """Wolna losowa krzywa okresowa lo..hi (szum dolnoprzepustowy)."""
    x = per_noise(n, rng, lambda v: lp(v, rate, 2))
    x = (x - x.min()) / (x.max() - x.min() + 1e-12)
    return lo + (hi - lo) * x


def wrap_place(buf: np.ndarray, x: np.ndarray, at: float, gain: float = 1.0, pan: float = 0.0) -> None:
    """Dodaje x od chwili `at`, zawijając przez koniec bufora (pętla)."""
    x = to_st(x, pan) * gain
    n = len(buf)
    idx = (int(round(at * SR)) + np.arange(len(x))) % n
    np.add.at(buf, idx, x)


def per_reverb(x: np.ndarray, kind: str, wet: float) -> np.ndarray:
    """Pogłos okresowy: splot trzech okresów, środkowy ma ogon poprzedniego."""
    n = len(x)
    h = ir(kind)
    out = x * (1 - wet * 0.5)
    for c in range(2):
        out[:, c] += wet * fftconvolve(tile3(x[:, c]), h[:, c])[n:2 * n]
    return out


# =========================================================== kuźnia

def s_forge_bed_loop(rng):
    """Kuźnia w oddali: cztery takty po 2,5 s – trzy ciosy młota w kowadło i dwa lekkie odbicia (w trzecim takcie
    kowal odpoczywa, szczęka łańcuch), niskie buczenie paleniska, miech co 5 s, rzadki trzask żaru."""
    n = n_of(FORGE_S)
    t = np.arange(n) / SR
    far = np.zeros((n, 2))
    for bar in range(4):
        t0 = bar * 2.5 + 0.4  # szew pętli wypada w ciszy między taktami
        if bar == 2:  # przerwa kowala: łańcuch i jedno lekkie stuknięcie
            wrap_place(far, lp(chain(rng, 1.1, 11, 600, 1700), 3200), t0 + 0.25, 0.5, pan=0.45)
            wrap_place(far, hammer(rng, 1420, 0.3, 0.5), t0 + 1.82, 0.22, pan=-0.2)
            continue
        for k, (dt, w) in enumerate(((0.0, 1.0), (0.62, 0.85), (1.25, 0.95), (1.71, 0.3), (1.87, 0.22))):
            f = (1160 if w > 0.5 else 1420) * rng.uniform(0.985, 1.015)
            hit = hammer(rng, f, 0.9 * w + 0.2, 0.9)
            wrap_place(far, lp(hit, 3600), t0 + dt + rng.uniform(-0.012, 0.012), 0.55 * w + 0.12,
                       pan=-0.25 + 0.04 * k)
    wrap_place(far, lp(chain(rng, 0.8, 7, 700, 1900), 3000), 8.6, 0.3, pan=-0.5)
    far = per_reverb(far, "hall", 0.5)
    # palenisko: niskie buczenie (dwa pasma szumu + oddychanie co 5 s i 10 s – pełne okresy w pętli)
    hum = per_noise(n, rng, lambda v: bp(v, 42, 110)) * 1.5 + per_noise(n, rng, lambda v: bp(v, 110, 260)) * 0.5
    hum *= 0.8 + 0.2 * np.sin(2 * np.pi * t / 5.0 + 1.1) * np.sin(2 * np.pi * t / 10.0)
    bell = np.sin(np.pi * ((t / 5.0) % 1.0)) ** 6  # miech: dwa wolne dmuchnięcia
    blow = per_noise(n, rng, lambda v: bp(v, 260, 900)) * bell * 0.5
    fire = per_noise(n, rng, lambda v: bp(v, 900, 3200)) * per_curve(n, rng, 3.0, 0.02, 0.10) * (0.6 + 0.8 * bell)
    imp = (rng.random(n) < 2.2 / SR) * rng.uniform(0.3, 1.0, n)  # trzask węgli, ~2 na sekundę
    ker = noise(n_of(0.004), rng) * np.exp(-np.linspace(0, 6, n_of(0.004)))
    spark = mid(bp(tile3(np.convolve(tile3(imp), ker)[n:2 * n]), 1800, 6500), n) * 0.6
    bed = to_st(hum * 0.5 + blow * 0.35) + to_st(fire, 0.3) + to_st(spark, -0.3) * 0.35
    return far * 0.55 + bed * 0.75


# =========================================================== szepty

VOWELS = ((700, 1150, 2500), (450, 800, 2600), (325, 700, 2530), (500, 1800, 2500), (300, 2200, 2900),
          (600, 1500, 2450), (400, 1100, 2400))
CONS = ((4500, 8500, 0.07), (2200, 5200, 0.08), (900, 3200, 0.06), (0, 0, 0.0))  # s, sz, h, bez


def syllable(rng, src: np.ndarray, dur: float, tract: float) -> np.ndarray:
    """Jedna szeptana sylaba: wycinek szumu przez trzy formanty losowej samogłoski, przed nią czasem spółgłoska."""
    n = n_of(dur)
    s0 = int(rng.integers(0, len(src) - n - 1))
    seg = src[s0:s0 + n]
    v = VOWELS[int(rng.integers(0, len(VOWELS)))]
    out = np.zeros(n)
    for f, a in zip(v, (1.0, 0.7, 0.3)):
        f = f * tract * rng.uniform(0.94, 1.06)
        out += a * bp(seg, f * 0.88, f * 1.13) * 3.0
    k = np.linspace(0, 1, n)
    env = np.sin(np.pi * k ** rng.uniform(0.55, 0.9)) ** 1.5
    out *= env
    lo, hi, cd = CONS[int(rng.integers(0, len(CONS)))]
    if cd > 0.0:
        m = min(n, n_of(cd * rng.uniform(0.7, 1.3)))
        out[:m] += bp(seg[:m], lo, hi) * np.hanning(m) * rng.uniform(0.5, 1.1)
    elif rng.random() < 0.5:  # zwarcie: krótki suchy impuls
        m = min(n, n_of(0.008))
        out[:m] += hp(seg[:m], 2500) * np.exp(-np.linspace(0, 7, m)) * 1.2
    return out


def phrase(rng, src: np.ndarray, tract: float) -> np.ndarray:
    """Szeptane „zdanie” bez słów: 3–8 sylab, tempo i siła losowe, końcówka cichnie."""
    count = int(rng.integers(3, 9))
    parts, at, total = [], 0.0, 0.0
    for i in range(count):
        d = rng.uniform(0.09, 0.24)
        parts.append((at, syllable(rng, src, d, tract) * rng.uniform(0.5, 1.0) * (1.0 - 0.4 * i / count)))
        at += d * rng.uniform(0.62, 0.95) + (rng.uniform(0.08, 0.3) if rng.random() < 0.15 else 0.0)
        total = max(total, parts[-1][0] + d)
    out = np.zeros(n_of(total) + 2)
    for a, s in parts:
        out[n_of(a):n_of(a) + len(s)] += s
    return out


def s_whisper_bed_loop(rng):
    """Szepty zza ściany: siedem głosów (każdy inna „długość gardła”, inne miejsce w stereo) szepcze bez słów,
    jeden na drugim; trzy wolne oddechy; cichy szmer pomieszczenia. Krótki kamienny pogłos."""
    n = n_of(WHISPER_S)
    t = np.arange(n) / SR
    src = noise(n_of(4.0), rng)
    buf = np.zeros((n, 2))
    for v in range(7):
        tract = 0.86 + 0.07 * v * rng.uniform(0.8, 1.2)
        pan = -0.75 + 0.25 * v
        near = rng.uniform(0.35, 1.0)
        at = rng.uniform(0.0, 2.0)
        while at < WHISPER_S:
            ph = phrase(rng, src, tract)
            if at + len(ph) / SR < WHISPER_S + 0.6:
                wrap_place(buf, lp(ph, 3800 + 3500 * near), at, 0.5 * near, pan=pan)
            at += len(ph) / SR + rng.uniform(0.4, 1.8)
    for at, pan in ((1.4, -0.4), (5.6, 0.5), (9.3, 0.0)):  # oddechy: wdech w górę pasma, wydech w dół
        m = n_of(1.5)
        k = np.linspace(0, 1, m)
        br = bp(noise(m, rng), 420, 1500) * np.sin(np.pi * k) ** 2 * (0.6 + 0.4 * np.sin(np.pi * k * 2))
        wrap_place(buf, br, at, 0.22, pan=pan)
    buf = per_reverb(buf, "stone", 0.32)
    air = per_noise(n, rng, lambda x: bp(x, 180, 1400)) * (0.75 + 0.25 * np.sin(2 * np.pi * t / 6.0))
    return buf + to_st(air) * 0.035


SOUNDS = {
    "forge_bed_loop": (s_forge_bed_loop, "pętla 10 s: kuźnia w oddali – młot w kowadło, łańcuch, buczenie"),
    "whisper_bed_loop": (s_whisper_bed_loop, "pętla 12 s: nakładające się szepty bez słów i oddechy"),
}
LOUD: dict = {}


def render(sid: str) -> np.ndarray:
    x = SOUNDS[sid][0](rng_for("bed_" + sid))
    x = mid(hp(tile3(x), 28), len(x))  # filtr też okresowo – szew zostaje czysty
    g_loud = 10 ** ((TARGET_ST - st_loudness(x)) / 20)
    g_peak = 10 ** ((PEAK_MAX + MAX_LIMIT_DB) / 20) / (np.abs(x).max() + 1e-12)
    y = x * min(g_loud, g_peak)
    lim = 10 ** (PEAK_MAX / 20)
    if np.abs(y).max() > lim:
        y = soft_limit(y, lim)  # bezpamięciowe – okresowość zostaje
    LOUD[sid] = st_loudness(y)
    return y


def main(argv: list[str]) -> None:
    if "--list" in argv:
        for k, (_, d) in SOUNDS.items():
            print(f"{k:18s} {d}")
        return
    for sid in [a for a in argv if not a.startswith("-")] or list(SOUNDS):
        x = render(sid)
        write_wav(os.path.join(OUT, sid + ".wav"), x)
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        rms = 10 * np.log10((x ** 2).mean() + 1e-12)
        print(f"{sid:18s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {LOUD[sid]:6.1f}  RMS {rms:6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
