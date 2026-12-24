#!/usr/bin/env python3
"""Tła ekranów-zakładek (24.12.2026, decyzja autora: na ekranie gra TYLKO jedno tło, muzyka gry znika):
MASZYNY – warsztat (`forge_bed_loop`), SKLEP – rzadkie szepty (`whisper_bed_loop`); Alembik ma już bulgot
(`alembic_bubble_loop`, gen_old_sfx.py). Czysta synteza (numpy + scipy), deterministyczna, bez sampli i bez melodii.

  python3 tools/audio/gen_bed_sfx.py [id…]     # → assets/sfx/bed/<id>.wav
  python3 tools/audio/gen_bed_sfx.py --list
  python3 tools/audio/gen_bed_sfx.py forge_bed_loop --forge=A --out=<katalog>   # drugi wariant warsztatu do podglądu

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
from dsp import (PLATE, SR, bp, hp, lp, modal, n_of, noise, rng_for, soft_limit, st_loudness, strike, t_of, thump,  # noqa: E402
                 to_st, write_wav)
from gen_old_sfx import creak, hammer, smooth_rand, swell  # noqa: E402
from gen_reel_sfx import MAX_LIMIT_DB, PEAK_MAX, ROOT, TARGET_ST, ir  # noqa: E402

OUT = os.path.join(ROOT, "assets", "sfx", "bed")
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


# =========================================================== warsztat (zakładka MASZYNY)

# Uwaga autora 24.12.2026: „dźwięk zakładki Maszyn ma być zmieniony – żeby było słychać, co tam się buduje”.
# Zamiast równego kucia co 2,5 s (stara pętla 10 s): cichy podkład (żar, miech, daleki pomruk) + RZADKIE zdarzenia
# budowy w nieregularnych odstępach. Dwa warianty – A spokojny, B „pracujący warsztat”; w grze gra FORGE_VARIANT,
# drugi do podglądu: `--forge=A|B --out=<katalog>`. Nic ostrego: wszystko przez dolnoprzepustowy FORGE_LP,
# dzwonienie kowadła mocno skrócone. Szew pętli wypada w samym podkładzie.
FORGE_VARIANT = "B"
FORGE_LP = 3400.0
# (start [s], rodzaj, parametry) – hammer: siły kolejnych ciosów; crank: (długość, zapadki); chain: (długość, ogniwa);
# hiss: długość; rivet: siła
FORGE_PLANS = {
    "A": (56.0, ((3.0, "hammer", (1.0, 0.6)), (9.0, "crank", (3.0, 7)), (15.6, "chain", (1.6, 6)), (18.8, "rivet", 0.8),
                 (22.6, "hammer", (0.9, 0.65)), (30.5, "hiss", 3.4), (39.0, "chain", (3.2, 12)),
                 (47.6, "hammer", (0.8,)), (49.0, "rivet", 0.5))),
    "B": (50.0, ((2.2, "hammer", (1.0, 0.7, 0.9, 0.3)), (7.4, "crank", (3.2, 10)), (13.6, "rivet", 0.8),
                 (16.2, "chain", (3.4, 16)), (22.4, "hammer", (0.85, 1.0)), (25.2, "hiss", 3.4),
                 (31.6, "hammer", (0.6, 1.0, 0.75)), (36.2, "crank", (1.8, 6)), (38.8, "rivet", 0.6),
                 (39.5, "rivet", 0.4), (42.8, "chain", (2.0, 10)))),
}
FORGE_HAMMER_GAP = (0.62, 0.78)  # odstęp ciosów w serii [s]


def anvil_hit(rng, w: float) -> np.ndarray:
    """Cios młota w gorący metal na kowadle: tępy, krótkie przytłumione dzwonienie (bez długiego ogona)."""
    x = hammer(rng, rng.uniform(820, 980), 0.7 * w + 0.4, 0.28)
    k = t_of(len(x))
    return lp(x, 2400 + 800 * w) * np.exp(-6.9 * k / 0.6) * (0.35 + 0.65 * w)


def rivet_tap(rng, w: float) -> np.ndarray:
    """Jedno suche stuknięcie nitu: krótki cios w blachę + głuchy odzew stołu."""
    n = n_of(0.3)
    x = modal(0.3, rng.uniform(640, 720), PLATE[0][:6], [0.07, 0.06, 0.05, 0.045, 0.04, 0.035],
              PLATE[2][:6], rng) * 0.5
    x += strike(n, rng, bright=3500, dur=0.003) * 0.8
    x += thump(0.3, 240, 120, rng, body=0.08, noise_amt=0.4, nf=1200) * 0.7
    return x * w


def crank_turn(rng, dur: float, clicks: int) -> np.ndarray:
    """Obrót korby z zapadką: niski zgrzyt żelaza + kolejne zapadki zębatki, coraz wolniej."""
    n = n_of(dur + 0.3)
    out = np.zeros(n)
    g = creak(rng, dur, rng.uniform(260, 320), rng.uniform(380, 470), rough=38.0)
    out[:len(g)] += g * 0.4
    for i in range(clicks):
        at = dur * 0.92 * ((i + 0.3) / clicks) ** 0.8 + rng.uniform(-0.02, 0.02)
        c = modal(0.12, rng.uniform(1250, 1500), [1.0, 1.63, 2.4], [0.035, 0.028, 0.02], [1.0, 0.5, 0.25], rng)
        c += 0.9 * thump(0.12, 300, 150, rng, body=0.05, noise_amt=0.5, nf=1400)
        s = n_of(max(0.0, at))
        e = min(n, s + len(c))
        out[s:e] += c[:e - s] * rng.uniform(0.55, 1.0)
    return out


def chain_pull(rng, dur: float, links: int) -> np.ndarray:
    """Łańcuch ciągnięty przez bloczek: ogniwa w mniej więcej równym rytmie (ciemne), pod spodem toczenie krążka."""
    n = n_of(dur + 0.3)
    out = np.zeros(n)
    for i in range(links):
        at = dur * (i + rng.uniform(0.1, 0.9)) / links
        f = rng.uniform(520, 1250)
        d = rng.uniform(0.05, 0.11)
        lk = modal(0.2, f, [1.0, 1.47, 2.09, 2.56], [d, d * 0.8, d * 0.6, d * 0.5], [1.0, 0.6, 0.4, 0.25], rng,
                   detune=0.006)
        lk += 0.35 * strike(n_of(0.2), rng, bright=3200, dur=0.002)
        s = n_of(at)
        e = min(n, s + len(lk))
        out[s:e] += lk[:e - s] * rng.uniform(0.45, 1.0)
    m = n_of(dur)
    roll = bp(noise(m, rng), 140, 520) * swell(m, dur * 0.15, dur * 0.3, 0.5)
    roll *= 0.6 + 0.4 * (smooth_rand(m, rng, 14.0, 0.0, 1.0) > 0.45)
    out[:m] += roll * 0.5
    return out


def quench(rng, dur: float) -> np.ndarray:
    """Hartowanie: gorące żelazo w wodzie – ciemny syk z szybkim wejściem i długim zanikiem, pod nim bulgot pary."""
    n = n_of(dur)
    k = np.linspace(0, 1, n)
    x = bp(noise(n, rng), 500, 2600) * np.clip(k / 0.02, 0, 1) * np.exp(-2.6 * k)
    x *= 0.75 + 0.25 * smooth_rand(n, rng, 24.0, 0.0, 1.0)
    x += 0.8 * bp(noise(n, rng), 180, 620) * smooth_rand(n, rng, 11.0, 0.0, 1.0) * np.sin(np.pi * k) ** 0.7 * np.exp(-2.5 * k)
    return x * np.clip((1 - k) / 0.2, 0, 1)


def forge_workshop(rng, variant: str):
    """Warsztat, w którym coś się buduje: rzadkie zdarzenia z FORGE_PLANS na cichym podkładzie żaru i miecha."""
    dur, plan = FORGE_PLANS[variant]
    n = n_of(dur)
    t = np.arange(n) / SR
    ev = np.zeros((n, 2))
    for at, kind, arg in plan:
        pan = rng.uniform(-0.45, 0.45)
        if kind == "hammer":
            dt = 0.0
            for w in arg:
                wrap_place(ev, anvil_hit(rng, w), at + dt, 0.55, pan=pan + rng.uniform(-0.05, 0.05))
                dt += rng.uniform(*FORGE_HAMMER_GAP) if w > 0.5 else 0.2
        elif kind == "rivet":
            wrap_place(ev, rivet_tap(rng, arg), at, 0.5, pan=pan)
        elif kind == "crank":
            wrap_place(ev, crank_turn(rng, *arg), at, 0.3, pan=pan)
        elif kind == "chain":
            wrap_place(ev, chain_pull(rng, *arg), at, 0.3, pan=pan)
        elif kind == "hiss":
            wrap_place(ev, quench(rng, arg), at, 0.2, pan=pan)
    ev = per_reverb(ev, "stone", 0.42)
    # podkład: żar (niskie buczenie), wolny miech, daleki pomruk lochu – oddechy na pełnych okresach pętli
    hum = per_noise(n, rng, lambda v: bp(v, 42, 110)) * 1.5 + per_noise(n, rng, lambda v: bp(v, 110, 260)) * 0.5
    hum *= 0.8 + 0.2 * np.sin(2 * np.pi * 3 * t / dur + 1.1)
    bell = np.sin(np.pi * ((t * 8 / dur) % 1.0)) ** 6  # miech: osiem wolnych dmuchnięć na pętlę
    blow = per_noise(n, rng, lambda v: bp(v, 220, 700)) * bell * 0.4
    far = per_noise(n, rng, lambda v: bp(v, 30, 70)) * per_curve(n, rng, 0.15, 0.2, 1.0)
    ember = per_noise(n, rng, lambda v: bp(v, 700, 2400)) * per_curve(n, rng, 2.0, 0.01, 0.05)
    bed = to_st(hum * 0.5 + blow * 0.35 + far * 0.6) + to_st(ember, 0.3)
    x = ev * 0.55 + bed * FORGE_BED_GAIN
    return mid(lp(tile3(x), FORGE_LP, 4), n)  # okresowo – szew zostaje czysty


FORGE_BED_GAIN = 0.16


def s_forge_bed_loop(rng):
    return forge_workshop(rng, FORGE_VARIANT)


# =========================================================== szepty

# Uwaga autora 24.12.2026: „szepty nie non-stop, tylko leciutko; za wysokie, denerwują ucho” → pomruk zza ściany:
# niskie formanty (trzeci ledwie zaznaczony), bez syczących spółgłosek i suchych zwarć, całość przez dolnoprzepustowy WHISPER_LP,
# krótkie frazy (2–4 s) rozdzielone 6–14 s samego cichego szmeru. Długa pętla zamiast timera w kodzie.
VOWELS = ((620, 1050, 2100), (450, 800, 2200), (325, 700, 2150), (500, 1300, 2100), (300, 900, 2300),
          (560, 1200, 2050), (400, 1000, 2000))
WHISPER_LP = 2400.0
WHISPER_AIR = 0.076  # szmer tła między frazami; autor 24.12: „cichy szmer trochę podnieść” (0,04 → +5,6 dB)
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
    x = buf + to_st(air) * WHISPER_AIR
    return mid(lp(tile3(x), WHISPER_LP, 4), n)  # okresowo – szew zostaje czysty


SOUNDS = {
    "forge_bed_loop": (s_forge_bed_loop, "pętla 48–52 s: warsztat – rzadkie zdarzenia budowy (młot, korba, łańcuch, "
                                         "hartowanie, nit) na cichym podkładzie żaru"),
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
    global FORGE_VARIANT
    out = OUT
    for a in argv:
        if a.startswith("--forge="):
            FORGE_VARIANT = a.split("=", 1)[1].upper()
        elif a.startswith("--out="):
            out = a.split("=", 1)[1]
    for sid in [a for a in argv if not a.startswith("-")] or list(SOUNDS):
        x = render(sid)
        write_wav(os.path.join(out, sid + ".wav"), x)
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        rms = 10 * np.log10((x ** 2).mean() + 1e-12)
        print(f"{sid:18s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {LOUD[sid]:6.1f}  RMS {rms:6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
