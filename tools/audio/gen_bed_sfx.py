#!/usr/bin/env python3
"""Tła ekranów-zakładek (24.12.2026, decyzja autora: na ekranie gra TYLKO jedno tło, muzyka gry znika):
MASZYNY – kuźnia (`forge_bed_loop`), SKLEP – rzadkie szepty (`whisper_bed_loop`); Alembik ma już bulgot
(`alembic_bubble_loop`, gen_old_sfx.py). Czysta synteza (numpy + scipy), deterministyczna, bez sampli i bez melodii.

  python3 tools/audio/gen_bed_sfx.py [id…]     # → assets/sfx/bed/<id>.wav
  python3 tools/audio/gen_bed_sfx.py --list

Pętle BEZ SZWU z konstrukcji, nie z przenikania: każda warstwa powstaje jako sygnał OKRESOWY o długości pętli
(szum – okres powielony przed filtrem, zdarzenia – wstawiane z zawinięciem przez koniec, pogłos – splot na trzech
okresach), a plik to okres środkowy. Koniec pliku przechodzi w początek tak samo jak każde inne miejsce.
Import: `edit/loop_mode=2` (jak alembic_bubble_loop.wav.import). Poziom jak bulgot: ta sama głośność
krótkoterminowa TARGET_ST, miks w data/audio.json → volume_db.

Szepty to NIE są słowa: szum (bez głosu) przez niskie rezonanse-formanty losowych samogłosek, sylaby o losowej
długości, przed częścią z nich ciche „h”. Nic nie jest wzięte z żadnego języka.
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
WHISPER_S = 50.0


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

# Uwaga autora 24.12.2026: „szepty nie non-stop, tylko leciutko; za wysokie, denerwują ucho” → pomruk zza ściany:
# niskie formanty (trzeci ledwie zaznaczony), bez syczących spółgłosek i suchych zwarć, całość przez dolnoprzepustowy WHISPER_LP,
# krótkie frazy (2–4 s) rozdzielone 6–14 s samego cichego szmeru. Długa pętla zamiast timera w kodzie.
VOWELS = ((620, 1050, 2100), (450, 800, 2200), (325, 700, 2150), (500, 1300, 2100), (300, 900, 2300),
          (560, 1200, 2050), (400, 1000, 2000))
WHISPER_LP = 2400.0
# (start [s], długość [s]) fraz w pętli; przerwy 6,6–13,2 s (ostatnia przez szew – szew wypada w ciszy)
EPISODES = ((4.0, 3.2), (15.5, 2.4), (24.5, 3.8), (38.0, 2.8))


def syllable(rng, src: np.ndarray, dur: float, tract: float) -> np.ndarray:
    """Jedna szeptana sylaba: wycinek szumu przez niskie formanty losowej samogłoski (trzeci ledwie zaznaczony), miękki atak; przed częścią
    sylab ciche „h” (bez „s”/„sz” i bez zwarć – to one świszczały)."""
    n = n_of(dur)
    s0 = int(rng.integers(0, len(src) - n - 1))
    seg = src[s0:s0 + n]
    v = VOWELS[int(rng.integers(0, len(VOWELS)))]
    out = np.zeros(n)
    for f, a in zip(v, (1.0, 0.5, 0.12)):
        f = f * tract * rng.uniform(0.94, 1.06)
        out += a * bp(seg, f * 0.86, f * 1.15) * 3.0
    k = np.linspace(0, 1, n)
    out *= np.sin(np.pi * k ** rng.uniform(0.7, 1.0)) ** 2  # wolniejszy atak niż dawniej (bez „stuknięć”)
    if rng.random() < 0.35:
        m = min(n, n_of(0.09 * rng.uniform(0.7, 1.3)))
        out[:m] += bp(seg[:m], 500, 1500) * np.hanning(m) * rng.uniform(0.25, 0.5)
    return out


def phrase(rng, src: np.ndarray, tract: float, dur: float) -> np.ndarray:
    """Szeptane „zdanie” bez słów o długości ~dur: sylaby jedna za drugą, siła losowa, końcówka cichnie."""
    parts, at = [], 0.0
    while at < dur - 0.3:
        d = rng.uniform(0.14, 0.32)
        parts.append((at, syllable(rng, src, d, tract) * rng.uniform(0.5, 1.0)))
        at += d * rng.uniform(0.7, 1.0) + (rng.uniform(0.1, 0.3) if rng.random() < 0.15 else 0.0)
    out = np.zeros(n_of(at + 0.4))
    for a, s in parts:
        out[n_of(a):n_of(a) + len(s)] += s
    out = out[:n_of(dur)]
    k = np.linspace(0, 1, len(out))
    return out * np.clip(k / 0.25, 0, 1) ** 2 * np.clip((1 - k) / 0.35, 0, 1) ** 2  # łagodne wejście i wyjście frazy


def s_whisper_bed_loop(rng):
    """Pomruk zza ściany: cztery krótkie frazy na 50 s (jeden głos, czasem cichszy drugi), między nimi sam cichy,
    niski szmer pomieszczenia. Krótki kamienny pogłos, całość ściemniona filtrem dolnoprzepustowym."""
    n = n_of(WHISPER_S)
    t = np.arange(n) / SR
    src = noise(n_of(4.0), rng)
    buf = np.zeros((n, 2))
    for i, (at, dur) in enumerate(EPISODES):
        tract = rng.uniform(0.74, 0.92)
        wrap_place(buf, phrase(rng, src, tract, dur), at, 0.5, pan=rng.uniform(-0.45, 0.45))
        if i % 2 == 0:  # drugi, dalszy głos – wchodzi później, cichszy
            d2 = dur * rng.uniform(0.5, 0.7)
            wrap_place(buf, phrase(rng, src, tract * rng.uniform(0.86, 0.95), d2), at + rng.uniform(0.4, 0.8), 0.22,
                       pan=rng.uniform(-0.6, 0.6))
    buf = per_reverb(buf, "stone", 0.32)
    air = per_noise(n, rng, lambda x: bp(x, 110, 520)) * (0.75 + 0.25 * np.sin(2 * np.pi * t / 10.0))
    x = buf + to_st(air) * 0.04
    return mid(lp(tile3(x), WHISPER_LP, 4), n)  # okresowo – szew zostaje czysty


SOUNDS = {
    "forge_bed_loop": (s_forge_bed_loop, "pętla 10 s: kuźnia w oddali – młot w kowadło, łańcuch, buczenie"),
    "whisper_bed_loop": (s_whisper_bed_loop, "pętla 50 s: cztery krótkie, niskie frazy szeptu bez słów, między nimi cisza"),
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
