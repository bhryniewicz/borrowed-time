#!/usr/bin/env python3
"""Generator roboczych dzwiekow „Borrowed Time” (M12, Animator, Q-216/Q-223).

Czysty Python 3.9 (biblioteka standardowa, bez numpy). Deterministyczny: seed = crc32(id).
  python3 art/audio/gen_sfx.py               # wszystko (SFX + muzyka)
  python3 art/audio/gen_sfx.py tick card_r7  # wybrane id
  python3 art/audio/gen_sfx.py --sfx | --music | --list
SFX: assets/sfx/<id>.wav (mono, 16 bit, 44,1 kHz). Muzyka: assets/music/<id>.ogg (ffmpeg, Vorbis; brak ffmpeg = WAV).
Szczyt kazdego pliku: PEAK_DB (−12 dBFS), bez clippingu. Glosnosc w grze stroi data/audio.json → volume_db.
Lista dzwiekow, triggery i zasady: docs/grafika/dzwiek.md. Wszystko ROBOCZE.
Z18 (D211, 14.11.2026): dzwieki „czyste” – bez bitcrusha i redukcji probkowania (crush() = bez zmian sygnalu),
fale prostokatna i piloksztaltna pasmowo ograniczone (suma kilku harmonicznych zamiast ostrych skokow – bez
„8-bitowego” brzeczenia), trzaski wygladzone (okno + dolnoprzepustowy), dluzsze wejscie/wyjscie obwiedni;
nowy `ui_lock` (zamek tabliczki), krotsze i lzejsze dzwieki konca rozgrywki, czysty `tick` (zegar w ostatnich 30 s).
"""
import math
import os
import random
import shutil
import struct
import subprocess
import sys
import tempfile
import wave
import zlib

SR = 44100
PEAK_DB = -12.0
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SFX_DIR = os.path.join(ROOT, "assets", "sfx")
MUSIC_DIR = os.path.join(ROOT, "assets", "music")
TAU = 2.0 * math.pi


# ---------------------------------------------------------------- prymitywy

def n_of(d):
    return max(1, int(round(d * SR)))


def silence(d):
    return [0.0] * n_of(d)


def _lerp_curve(a, b, k, curve):
    if curve == "exp" and a > 0 and b > 0:
        return a * (b / a) ** k
    return a + (b - a) * k


def osc(d, f0, f1=None, wave_="sine", curve="exp", vib=0.0, vib_hz=0.0, duty=0.5, phase=0.0):
    """Oscylator z przemiataniem f0→f1 (exp/lin) i vibrato (ulamek czestotliwosci)."""
    n = n_of(d)
    f1 = f0 if f1 is None else f1
    out = [0.0] * n
    ph = phase
    for i in range(n):
        k = i / n
        f = _lerp_curve(f0, f1, k, curve)
        if vib:
            f *= 1.0 + vib * math.sin(TAU * vib_hz * i / SR)
        ph += f / SR
        p = ph - math.floor(ph)
        if wave_ == "sine":
            v = math.sin(TAU * p)
        elif wave_ == "square":
            # Z18: prostokat pasmowo ograniczony (harmoniczne nieparzyste do 9.) – bez ostrych skokow
            v = 0.0
            for h in (1, 3, 5, 7, 9):
                if f * h < SR * 0.4:
                    v += math.sin(TAU * p * h) / h
            v *= 1.15
        elif wave_ == "saw":
            # Z18: pila pasmowo ograniczona (6 harmonicznych, lagodnie wygaszane)
            v = 0.0
            for h in range(1, 7):
                if f * h < SR * 0.4:
                    v += math.sin(TAU * p * h) / h * (1.0 - h / 8.0)
            v *= 0.75
        else:  # triangle
            v = 4.0 * abs(p - 0.5) - 1.0
        out[i] = v
    return out


def noise(d, rng):
    return [rng.uniform(-1.0, 1.0) for _ in range(n_of(d))]


def crackle(d, rng, rate, length=0.002):
    """Ziarna (ogien, prad, piasek). Z18: miekkie – okno Hanna (min. 4 ms) i dolnoprzepustowy 2,5 kHz, bez trzaskow."""
    out = silence(d)
    n = len(out)
    m = max(n_of(length), n_of(0.004))
    i = 0
    while i < n:
        i += int(rng.expovariate(rate) * SR) + 1
        a = rng.uniform(0.3, 1.0)
        for j in range(m):
            if i + j < n:
                out[i + j] += a * rng.uniform(-1, 1) * (0.5 - 0.5 * math.cos(TAU * j / m))
    return lp(out, 2500)


def env(sig, a=0.002, d=0.0, s=1.0, r=0.05):
    """ADSR liniowe na dlugosci sygnalu (r = koncowka)."""
    n = len(sig)
    na, nd, nr = n_of(a), n_of(d), n_of(r)
    out = [0.0] * n
    for i in range(n):
        if i < na:
            g = i / na
        elif i < na + nd:
            g = 1.0 - (1.0 - s) * (i - na) / nd
        else:
            g = s
        if i > n - nr:
            g *= max(0.0, (n - i) / nr)
        out[i] = sig[i] * g
    return out


def decay(sig, tau, a=0.002):
    na = n_of(a)
    return [v * (min(1.0, i / na) * math.exp(-i / (tau * SR))) for i, v in enumerate(sig)]


def gain(sig, g):
    return [v * g for v in sig]


def lp(sig, fc, passes=1):
    for _ in range(passes):
        a = 1.0 - math.exp(-TAU * fc / SR)
        y = 0.0
        out = [0.0] * len(sig)
        for i, v in enumerate(sig):
            y += a * (v - y)
            out[i] = y
        sig = out
    return sig


def hp(sig, fc):
    low = lp(sig, fc)
    return [v - l for v, l in zip(sig, low)]


def bp(sig, fc, q=4.0, fc1=None, block=64):
    """Biquad pasmowy (RBJ, staly szczyt 0 dB), opcjonalne przemiatanie fc→fc1 blokami."""
    n = len(sig)
    out = [0.0] * n
    x1 = x2 = y1 = y2 = 0.0
    b0 = b2 = a1 = a2 = 0.0
    for i in range(n):
        if i % block == 0:
            f = fc if fc1 is None else _lerp_curve(fc, fc1, i / n, "exp")
            f = min(f, SR * 0.45)
            w = TAU * f / SR
            al = math.sin(w) / (2 * q)
            a0 = 1 + al
            b0, b2 = al / a0, -al / a0
            a1, a2 = -2 * math.cos(w) / a0, (1 - al) / a0
        x = sig[i]
        y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, x
        y2, y1 = y1, y
        out[i] = y
    return out


def formant(sig, vowel, q=6.0):
    """Samogloska z trzech pasm (krzyk, chor, demon)."""
    fs = {"a": (800, 1150, 2900), "o": (450, 800, 2830), "u": (325, 700, 2530),
          "e": (400, 1700, 2600), "i": (270, 2140, 2950)}[vowel]
    gs = (1.0, 0.6, 0.25)
    return mix(*[(gain(bp(sig, f, q), g), 0.0) for f, g in zip(fs, gs)])


def echo(sig, delay, fb, taps=4, tail=True):
    nd = n_of(delay)
    n = len(sig) + (nd * taps if tail else 0)
    out = sig + [0.0] * (n - len(sig))
    g = fb
    for t in range(1, taps + 1):
        off = nd * t
        for i, v in enumerate(sig):
            if i + off < n:
                out[i + off] += v * g
        g *= fb
    return out


def crush(sig, hold=2, bits=8):
    """Z18 (D211): bez bitcrusha – dawny „pikselowy” efekt usuniety; zostaje tylko lagodny dolnoprzepustowy."""
    return lp(sig, 6000)


def mix(*parts):
    """parts: (sygnal, przesuniecie_s) albo (sygnal, przesuniecie_s, wzmocnienie)."""
    n = 0
    for p in parts:
        n = max(n, n_of(p[1]) + len(p[0]) if p[1] > 0 else len(p[0]))
    out = [0.0] * n
    for p in parts:
        sig, off = p[0], (n_of(p[1]) if p[1] > 0 else 0)
        g = p[2] if len(p) > 2 else 1.0
        for i, v in enumerate(sig):
            out[off + i] += v * g
    return out


def finish(sig, peak_db=PEAK_DB, fade_in=0.004, fade_out=0.025):
    # bez DC, krotkie wejscie/wyjscie (bez trzaskow), szczyt = peak_db
    mean = sum(sig) / len(sig)
    sig = [v - mean for v in sig]
    ni, no = n_of(fade_in), n_of(fade_out)
    n = len(sig)
    for i in range(min(ni, n)):
        sig[i] *= i / ni
    for i in range(min(no, n)):
        sig[n - 1 - i] *= i / no
    peak = max(abs(v) for v in sig) or 1.0
    g = 10 ** (peak_db / 20.0) / peak
    return [v * g for v in sig]


def write_wav(path, sig, channels=1):
    with wave.open(path, "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", max(-32767, min(32767, int(round(v * 32767))))) for v in sig))


# ---------------------------------------------------------------- klocki

def thud(d=0.25, f0=110, f1=40, rng=None, dirt=0.3):
    body = decay(osc(d, f0, f1), d * 0.35)
    if rng is not None and dirt:
        body = mix((body, 0), (decay(lp(noise(0.05, rng), 1200), 0.012), 0, dirt))
    return body


def click(rng, d=0.012, fc=3000, q=2.0):
    return decay(bp(noise(d, rng), fc, q), d * 0.3)


def metal(d, base, rng, partials=(1.0, 2.76, 5.4, 8.93), tau=0.25):
    """Nieharmoniczny brzek (lancuch, hak, zamek)."""
    parts = []
    for k, r in enumerate(partials):
        parts.append((decay(osc(d, base * r * rng.uniform(0.99, 1.01)), tau / (1 + k * 0.7)), 0.0, 1.0 / (1 + k)))
    return mix(*parts, (decay(hp(noise(0.01, rng), 2000), 0.003), 0.0, 0.5))


def bell(d, f, tau=None, bright=1.0):
    tau = tau or d * 0.4
    return mix((decay(osc(d, f), tau), 0), (decay(osc(d, f * 2.0), tau * 0.6), 0, 0.5 * bright),
               (decay(osc(d, f * 3.01), tau * 0.4), 0, 0.3 * bright), (decay(osc(d, f * 4.2), tau * 0.25), 0, 0.2 * bright))


def creak(d, rng, f=90, f1=70):
    # skrzypienie: pila z drganiem tarcia, pasmo
    s = osc(d, f, f1, "saw", vib=0.08, vib_hz=rng.uniform(17, 23))
    return env(bp(s, 900, 3.0), a=0.05, r=d * 0.3)


def paper(d, rng, fc=3500):
    s = [v * (0.4 + 0.6 * abs(math.sin(i / SR * rng.uniform(30, 60)))) for i, v in enumerate(noise(d, rng))]
    return env(bp(s, fc, 1.2), a=0.005, r=d * 0.4)


def whoosh(d, rng, f0=400, f1=2000):
    return env(bp(noise(d, rng), f0, 1.5, fc1=f1), a=d * 0.5, r=d * 0.5)


def fire(d, rng):
    roar = env(lp(noise(d, rng), 500), a=0.08, r=d * 0.5)
    return mix((roar, 0), (env(crackle(d, rng, 35), a=0.05, r=d * 0.3), 0, 0.6))


def scream(d, rng, f0=520, peak=880, f1=330, vowel="a"):
    """Krzyk filtrowany: pila z glissando gora–dol i drzeniem, formanty, oddech, potem dolnoprzepustowy (stlumiony)."""
    half = d * 0.25
    up = osc(half, f0, peak, "saw", vib=0.03, vib_hz=7)
    down = osc(d - half, peak, f1, "saw", vib=0.045, vib_hz=9, phase=0.3)
    s = up + down
    breath = gain(bp(noise(d, rng), 1500, 0.8), 0.35)
    s = formant(mix((s, 0), (breath[:len(s)], 0)), vowel)
    s = lp(s, 2600, passes=2)
    return env(s, a=0.03, r=d * 0.45)


def notes(seq, wave_="triangle", tau=0.3, step=0.12, octave=1.0):
    """Arpeggio: lista czestotliwosci po sobie."""
    return mix(*[(decay(osc(tau * 2.5, f * octave, wave_=wave_), tau), i * step, 1.0) for i, f in enumerate(seq)])


def hz(semi, base=220.0):
    return base * 2 ** (semi / 12.0)


# ---------------------------------------------------------------- SFX

def sfx_tick(r):
    # Z18: czysty „tik” zegara – krotki drewniany stuk (filtrowany szum) + cichy ton 1,6 kHz, bez trzasku
    knock = decay(bp(noise(0.03, r), 1800, 2.5), 0.006, a=0.0015)
    tone = decay(osc(0.06, 1600), 0.012, a=0.002)
    return lp(mix((knock, 0), (tone, 0, 0.35)), 5000)


def sfx_alarm_enter(r):
    # Z18: dwa miekkie dzwony zamiast prostokata
    a = bell(0.5, hz(7, 440), bright=0.5)
    b = bell(0.7, hz(1, 440), bright=0.4)
    return mix((a, 0), (b, 0.18, 0.8), (thud(0.3, 90, 45, r, 0.1), 0.18, 0.4))


def sfx_alarm_loop(r):
    # 1,0 s: dwa impulsy, calkowita liczba okresow (szew bez trzasku)
    d = 1.0
    base = osc(d, 110, wave_="triangle")  # Z18: lagodny puls zamiast prostokata
    pul = [v * math.sin(TAU * 2 * i / (d * SR)) ** 2 for i, v in enumerate(base)]
    return _lp_circ(pul, 1200)


def sfx_sand_out(r):
    # Z18: krocej i mniej warstw (koniec zycia) – opadajacy ton i jedno gluche uderzenie, bez echa
    tone = env(osc(0.9, hz(0, 220), hz(-12, 220), "triangle", curve="exp"), a=0.03, r=0.5)
    return mix((tone, 0), (thud(0.5, 70, 30, r, 0.1), 0.7, 0.9))


def sfx_machine_acid_vat_work(r):
    parts = [(lp(noise(1.4, r), 1800), 0, 0.12)]
    for _ in range(14):
        f = r.uniform(250, 600)
        parts.append((decay(osc(0.06, f, f * 2.2), 0.02), r.uniform(0, 1.3), r.uniform(0.4, 0.9)))
    return env(mix(*parts), a=0.05, r=0.3)


def sfx_machine_blood_jar_work(r):
    parts = []
    for k in range(4):
        f = r.uniform(120, 180)
        parts.append((decay(osc(0.18, f, f * 0.5), 0.07), k * 0.28 + r.uniform(0, 0.05), 1.0))
    parts.append((decay(osc(0.12, 900, 500), 0.03), 1.15, 0.5))  # kropla
    return lp(mix(*parts), 2000)


def sfx_machine_breath_chamber_work(r):
    hiss = env(bp(noise(1.5, r), 2500, 1.0, fc1=4500), a=0.3, r=0.6)
    hum = env(osc(1.5, 60, wave_="triangle"), a=0.2, r=0.5)
    return mix((hiss, 0), (hum, 0, 0.5))


def sfx_machine_cage_of_shame_work(r):
    parts = [(creak(1.0, r, 110, 80), 0, 0.5)]
    for _ in range(9):
        parts.append((metal(0.2, r.uniform(900, 1500), r, tau=0.06), r.uniform(0, 0.9), r.uniform(0.3, 0.7)))
    return mix(*parts)


def sfx_machine_clock_collar_work(r):
    parts = []
    for k in range(8):
        f = 2400 if k % 2 == 0 else 1900
        parts.append((click(r, 0.02, f, 4.0), k * 0.125, 1.0))
    parts.append((env(osc(0.5, 300, 700, "triangle"), a=0.02, r=0.3), 0.95, 0.25))  # sprezyna
    return mix(*parts)


def sfx_machine_coil_of_fate_work(r):
    buzz = osc(1.2, 100, wave_="square", duty=0.4, vib=0.02, vib_hz=13)
    buzz = env(lp(buzz, 1200), a=0.04, r=0.3)
    return mix((buzz, 0, 0.5), (bp(crackle(1.2, r, 25, 0.004), 1800, 1.5), 0, 0.5))


def sfx_machine_glass_walk_work(r):
    parts = []
    for k in range(4):
        t = k * 0.3
        parts.append((decay(lp(bp(noise(0.1, r), 3500, 1.2), 6500), 0.03, a=0.003), t, 0.8))
        for _ in range(3):
            parts.append((decay(osc(0.15, r.uniform(3000, 6000)), 0.03), t + r.uniform(0, 0.08), 0.3))
    return mix(*parts)


def sfx_machine_great_wheel_work(r):
    parts = [(creak(1.6, r, 70, 60), 0, 0.6)]
    t = 0.0
    gap = 0.07
    while t < 1.4:
        parts.append((click(r, 0.015, 1600, 3.0), t, 0.9))
        t += gap
        gap *= 1.12
    return mix(*parts)


def sfx_machine_iron_maiden_work(r):
    cr = creak(0.7, r, 85, 60)
    slam = mix((thud(0.5, 80, 35, r, 0.6), 0), (metal(0.6, 220, r, tau=0.3), 0, 0.5))
    return echo(mix((cr, 0, 0.6), (slam, 0.65)), 0.11, 0.3, 3)


def sfx_machine_key_chest_work(r):
    parts = [(click(r, 0.015, 3200, 5.0), 0.0), (click(r, 0.015, 2700, 5.0), 0.12),
             (metal(0.2, 1800, r, tau=0.05), 0.3, 0.6), (creak(0.6, r, 130, 95), 0.45, 0.6)]
    return mix(*parts)


def sfx_machine_needle_chair_work(r):
    whirr = env(osc(1.2, 180, 220, "saw"), a=0.05, r=0.3)
    parts = [(lp(whirr, 900), 0, 0.3)]
    for k in range(6):
        parts.append((decay(osc(0.05, 2200, 1600, "sine"), 0.01, a=0.002), 0.1 + k * 0.17, 0.4))
    return mix(*parts)


def sfx_machine_sand_cage_work(r):
    grains = crackle(1.5, r, 300, 0.004)
    return mix((env(bp(grains, 3000, 0.8), a=0.2, r=0.5), 0), (env(lp(noise(1.5, r), 600), a=0.3, r=0.5), 0, 0.4))


def sfx_machine_hit_kill(r):
    # krzyk filtrowany + mokre uderzenie; bez _reduced (krew to obraz – ROBOCZE M12)
    hit = mix((thud(0.3, 120, 40, r, 0.8), 0), (decay(lp(noise(0.15, r), 700), 0.05), 0.01, 0.7))
    return mix((hit, 0), (scream(0.75, r), 0.03, 0.7))


def sfx_machine_hit_spare(r):
    return echo(mix((notes([hz(0, 330), hz(7, 330), hz(12, 330)], "sine", 0.25, 0.09), 0),
                    (thud(0.2, 90, 60, r, 0.1), 0, 0.3)), 0.15, 0.3)


def sfx_backfire(r):
    crack = decay(hp(noise(0.08, r), 1500), 0.015)
    boom = thud(0.7, 70, 25, r, 0.8)
    return echo(mix((crack, 0), (boom, 0.01), (metal(0.4, 160, r, tau=0.2), 0.02, 0.4)), 0.13, 0.35)


def sfx_victim_fall(r):
    return mix((whoosh(0.35, r, 1800, 500), 0, 0.6), (thud(0.3, 100, 40, r, 0.6), 0.33))


def sfx_victim_rare_fall(r):
    return mix((sfx_victim_fall(r), 0), (echo(bell(1.0, hz(3, 660), bright=0.6), 0.12, 0.3), 0.33, 0.45))


def sfx_victim_marked(r):
    return mix((sfx_victim_fall(r), 0), (bell(1.4, hz(1, 110), bright=0.4), 0.33, 0.9))


def sfx_loot_blood(r):
    return mix((decay(osc(0.15, 700, 280), 0.04), 0), (decay(osc(0.1, 1200, 600), 0.02), 0.05, 0.4))


def sfx_loot_souls(r):
    return echo(notes([hz(7, 660), hz(12, 660)], "sine", 0.12, 0.06), 0.09, 0.3)


def sfx_streak_up(r):
    return notes([hz(0, 440), hz(5, 440)], "sine", 0.08, 0.07)


def sfx_build(r):
    parts = [(mix((thud(0.15, 200, 90, r, 0.5), 0), (metal(0.25, 700, r, tau=0.08), 0, 0.5)), k * 0.18) for k in range(3)]
    return mix(*parts)


def sfx_dismantle(r):
    parts = [(metal(0.35, 600 * (0.8 ** k), r, tau=0.12), k * 0.13, 1.0 - k * 0.15) for k in range(4)]
    return mix(*parts, (thud(0.3, 90, 40, r, 0.5), 0.5))


def sfx_schematic_buy(r):
    scratch = env(bp(noise(0.35, r), 5000, 2.0), a=0.02, r=0.1)
    return mix((paper(0.3, r), 0), (scratch, 0.25, 0.5), (click(r, 0.02, 1500), 0.62, 0.6))


def sfx_offer_show(r):
    ch = [osc(1.4, hz(s, 55), wave_="saw", vib=0.004, vib_hz=5 + k) for k, s in enumerate((0, 1, 7))]
    return env(lp(mix(*[(c, 0) for c in ch]), 700), a=0.6, r=0.6)


def sfx_envelope_buy(r):
    return mix((thud(0.15, 300, 150, r, 0.3), 0), (paper(0.25, r, 2500), 0.05, 0.6))


def sfx_envelope_tear(r):
    t = env(bp(noise(0.4, r), 2000, 1.0, fc1=5000), a=0.01, r=0.15)
    # Z18: szarpniecia papieru co ok. 12 ms z gladkim przejsciem (dawniej losowe bramkowanie probek = trzask)
    seg = n_of(0.012)
    lv = [0.3 + 0.7 * (r.random() > 0.3) for _ in range(len(t) // seg + 2)]
    g = [lv[i // seg] + (lv[i // seg + 1] - lv[i // seg]) * (i % seg) / seg for i in range(len(t))]
    return lp([v * k for v, k in zip(t, g)], 6000)


def sfx_card_flip(r):
    return mix((decay(bp(noise(0.08, r), 3000, 1.5), 0.02), 0), (click(r, 0.01, 1200), 0.03, 0.5))


def _rarity(r, n, base):
    seq = [hz(s, base) for s in (0, 3, 7, 10, 12, 15, 19)[:n]]
    s = notes(seq, "triangle", 0.25, 0.08)
    return echo(mix((sfx_card_flip(r), 0, 0.5), (s, 0.05)), 0.14, 0.35)


def sfx_card_r4(r):
    return _rarity(r, 2, 440)


def sfx_card_r5(r):
    return _rarity(r, 3, 440)


def sfx_card_r6(r):
    return mix((_rarity(r, 5, 440), 0), (bell(1.2, hz(-12, 440), bright=0.5), 0.05, 0.4))


def sfx_card_r7(r):
    shimmer = env(bp(crackle(1.6, r, 60, 0.006), 2400, 1.2), a=0.3, r=0.8)
    return mix((_rarity(r, 7, 440), 0), (bell(2.0, hz(-12, 440)), 0.05, 0.6), (shimmer, 0.2, 0.5),
               (thud(0.4, 80, 40, r, 0.1), 0.05, 0.5))


def sfx_card_bad(r):
    s = mix(*[(env(osc(0.8, hz(s, 110), wave_="saw"), a=0.01, r=0.5), 0) for s in (0, 1, 6)])
    return mix((sfx_card_flip(r), 0, 0.5), (lp(s, 900), 0.04))


def sfx_card_burn(r):
    return mix((whoosh(0.3, r, 300, 1500), 0, 0.6), (fire(0.9, r), 0.1))


def sfx_hand_play(r):
    return mix((decay(lp(noise(0.06, r), 4000), 0.012), 0), (thud(0.12, 220, 120, r, 0.2), 0, 0.6))


def sfx_counter_buy(r):
    return mix((metal(0.3, 1900, r, tau=0.1), 0, 0.6), (metal(0.3, 2300, r, tau=0.1), 0.07, 0.5), (bell(0.6, 880, bright=0.4), 0.12, 0.5))


def sfx_crystal_insert(r):
    hum = env(osc(0.7, 220, wave_="triangle", vib=0.01, vib_hz=6), a=0.1, r=0.4)
    return mix((decay(osc(0.4, 2600), 0.1), 0, 0.6), (decay(osc(0.4, 3900), 0.07), 0, 0.3), (hum, 0.05, 0.5))


def sfx_trophy_drop(r):
    return mix((thud(0.2, 160, 70, r, 0.4), 0), (click(r, 0.03, 900, 2.0), 0.02, 0.6), (thud(0.15, 140, 70, r, 0.3), 0.14, 0.4))


def sfx_trophy_burn(r):
    return mix((fire(1.2, r), 0), (whoosh(0.5, r, 200, 800), 0, 0.6))


def sfx_hook_hang(r):
    return mix((metal(0.5, 700, r, tau=0.2), 0), (creak(0.5, r, 140, 120), 0.1, 0.4))


def sfx_choir_income(r):
    voices = [osc(1.0, hz(s, 220), wave_="saw", vib=0.006, vib_hz=5.0 + k * 0.3) for k, s in enumerate((0, 3, 7))]
    return env(formant(mix(*[(v, 0) for v in voices]), "o"), a=0.25, r=0.5)


def sfx_alembic_ready(r):
    parts = [(decay(osc(0.06, f, f * 2), 0.02), r.uniform(0, 0.4), 0.6) for f in [r.uniform(300, 600) for _ in range(6)]]
    return mix(*parts, (bell(0.8, 1320, bright=0.4), 0.45, 0.6))


def sfx_helper_recruit(r):
    return echo(mix((bell(1.4, 98, bright=0.7), 0), (notes([hz(0, 330), hz(7, 330)], "sine", 0.3, 0.15), 0.15, 0.4)), 0.2, 0.3)


def sfx_years_up(r):
    return echo(bell(1.8, 73.4, bright=0.8), 0.25, 0.35, 3)


def sfx_unrest(r):
    rum = env(lp(noise(1.2, r), 250), a=0.2, r=0.5)
    growl = env(formant(osc(1.2, 80, 70, "saw", vib=0.05, vib_hz=11), "u"), a=0.2, r=0.5)
    return mix((rum, 0), (growl, 0, 0.7))


def sfx_shackle_pick(r):
    parts = [(metal(0.4, r.uniform(400, 600), r, tau=0.12), k * 0.07, 1.0) for k in range(4)]
    return mix(*parts, (thud(0.4, 70, 35, r, 0.5), 0.3))


def sfx_demon_scene(r):
    # Z18: krocej (1,6 s) i bez dronu akordu – niski pomruk i jeden dzwon
    rum = env(lp(noise(1.6, r), 120), a=0.4, r=0.8)
    return mix((rum, 0, 0.8), (bell(1.4, 55, bright=0.4), 0.3, 0.7))


def sfx_game_won(r):
    # Z18: dwa dzwony zamiast czterech z echem
    return mix((bell(1.6, hz(0, 220), bright=0.5), 0), (bell(1.6, hz(7, 220), bright=0.5), 0.14, 0.8))


def sfx_scar_carve(r):
    sc = env(bp(noise(0.5, r), 3500, 3.0, fc1=2000), a=0.01, r=0.15)
    return mix((click(r, 0.02, 1500), 0, 0.6), (sc, 0.02))


def sfx_tree_reset(r):
    w = whoosh(0.9, r, 300, 3000)
    return mix((w, 0), (thud(0.4, 100, 40, r, 0.3), 0.85, 0.8))


def sfx_ui_click(r):
    # Z18: czysty klik – krotki ton z miekkim atakiem + odrobina filtrowanego szumu
    return mix((decay(osc(0.05, 1100, 900), 0.012, a=0.002), 0), (decay(bp(noise(0.02, r), 2500, 2.0), 0.004), 0, 0.3))


def sfx_ui_hover(r):
    return decay(osc(0.04, 1500, wave_="sine"), 0.01, a=0.003)


def sfx_ui_back(r):
    return mix((decay(osc(0.06, 900, 700), 0.014, a=0.002), 0), (decay(osc(0.05, 650, 520), 0.012, a=0.002), 0.045))


def sfx_ui_lock(r):
    # Z15/Z18: zamek tabliczki – metaliczny zatrzask (dwa krotkie stuki) i niski „klak” zasuwy
    latch = mix((decay(bp(noise(0.03, r), 3200, 3.0), 0.005, a=0.001), 0),
                (decay(bp(noise(0.03, r), 2200, 3.0), 0.006, a=0.001), 0.035, 0.8))
    body = metal(0.18, 620, r, tau=0.05)
    return lp(mix((latch, 0), (body, 0.03, 0.35), (thud(0.12, 140, 70, r, 0.0), 0.03, 0.5)), 7000)


def _blip(r, f):
    # Z18: glos demona – lagodna samogloska (trojkat przez formant), bez prostokata i bitcrusha
    s = osc(0.08, f, f * 0.94, "triangle")
    return env(formant(s, r.choice("aou"), q=3.0), a=0.008, r=0.04)


def sfx_demon_blip_low(r):
    return _blip(r, 98)


def sfx_demon_blip_mid(r):
    return _blip(r, 131)


def sfx_demon_blip_high(r):
    return _blip(r, 175)


# ---------------------------------------------------------------- muzyka (petle)
# Petla „kolowa”: zdarzenia za koncem zawijaja sie na poczatek, czestotliwosci dronow = k/L (calkowita liczba
# okresow), filtry puszczane dwa razy po buforze kolowym (stan na szwie = stan na poczatku). Tempo wolne, ciemno.

def _q(f, L):
    return max(1, round(f * L)) / L


def _place(buf, sig, t, g=1.0):
    n = len(buf)
    off = n_of(t)
    for i, v in enumerate(sig):
        buf[(off + i) % n] += v * g


def _lp_circ(sig, fc):
    a = 1.0 - math.exp(-TAU * fc / SR)
    y = 0.0
    for _ in range(2):
        out = [0.0] * len(sig)
        for i, v in enumerate(sig):
            y += a * (v - y)
            out[i] = y
    return out


def _drone(L, freqs, fc, wave_="saw", lfo=0.0):
    n = n_of(L)
    buf = [0.0] * n
    for k, f in enumerate(freqs):
        fq = _q(f, L)
        s = osc(L, fq, wave_=wave_, phase=k * 0.17)
        if lfo:
            lf = _q(lfo * (1 + 0.3 * k), L)
            s = [v * (0.6 + 0.4 * math.sin(TAU * lf * i / SR + k)) for i, v in enumerate(s)]
        _place(buf, s, 0.0, 1.0 / len(freqs))
    return _lp_circ(buf, fc)


def _music(L, layers):
    buf = [0.0] * n_of(L)
    for sig, g in layers:
        for i in range(len(buf)):
            buf[i] += sig[i] * g
    peak = max(abs(v) for v in buf) or 1.0
    g = 10 ** (PEAK_DB / 20.0) / peak
    return [v * g for v in buf]


def music_menu_loop(r):
    L = 16.0  # 66 BPM ~ 4 takty po 4 cwiercnuty: 60/66*16 = 14,5 s → zaokraglone do 16 s (spokojnie)
    drone = _drone(L, [55, 82.4, 110], 380, lfo=0.125)
    arp = [0.0] * n_of(L)
    seq = (0, 3, 7, 10, 7, 3, 0, -2)
    for k in range(16):
        _place(arp, decay(osc(2.0, hz(seq[k % 8], 220), wave_="triangle"), 0.5), k * 1.0, 0.5)
    arp = _lp_circ(arp, 2500)
    return _music(L, [(drone, 1.0), (arp, 0.7)])


def music_cellar_loop(r):
    L = 12.0  # 100 BPM: 20 cwiercnut
    beat = 0.6
    drone = _drone(L, [41.2, 61.7], 300, lfo=0.25)
    perc = [0.0] * n_of(L)
    for k in range(20):
        _place(perc, thud(0.3, 70, 40, r, 0.3), k * beat, 1.0 if k % 2 == 0 else 0.55)  # serce/maszyna
        if k % 4 == 3:
            _place(perc, click(r, 0.02, 2200, 3.0), k * beat + beat / 2, 0.4)
    drips = [0.0] * n_of(L)
    for t in (2.1, 5.7, 9.3):
        _place(drips, decay(osc(0.2, 1400, 700), 0.04), t, 0.4)
    bassline = [0.0] * n_of(L)
    for k, s in enumerate((0, 0, 1, 0, 0, 0, -2, 0)):
        _place(bassline, env(osc(1.4, hz(s, 82.4), wave_="triangle"), a=0.02, r=0.4), k * 1.5, 0.6)
    return _music(L, [(drone, 0.8), (perc, 0.9), (drips, 0.5), (_lp_circ(bassline, 600), 0.8)])


def music_backroom_loop(r):
    L = 14.0
    drone = _drone(L, [36.7, 55, 73.4], 260, lfo=0.07)
    creaks = [0.0] * n_of(L)
    for t in (1.0, 6.3, 10.1):
        _place(creaks, creak(1.0, r, r.uniform(80, 110), r.uniform(60, 80)), t, 0.35)
    bells = [0.0] * n_of(L)
    for t, s in ((0.0, 0), (3.5, 1), (7.0, -2), (10.5, 1)):
        _place(bells, bell(3.0, hz(s, 146.8), bright=0.4), t, 0.4)
    hum = [v * 0.1 for v in _lp_circ([r.uniform(-1, 1) for _ in range(n_of(L))], 200)]
    return _music(L, [(drone, 1.0), (creaks, 1.0), (bells, 1.0), (hum, 1.0)])


def music_summary_loop(r):
    L = 16.0
    chords = ((0, 3, 7), (-4, 0, 3), (-7, -3, 0), (-5, -1, 2))
    pad = [0.0] * n_of(L)
    for k, ch in enumerate(chords):
        for s in ch:
            f = _q(hz(s, 220), L)
            _place(pad, env(osc(4.6, f, wave_="saw", vib=0.003, vib_hz=4.5), a=0.8, r=1.6), k * 4.0, 0.25)
    pad = _lp_circ(pad, 900)
    low = _drone(L, [55], 200)
    toll = [0.0] * n_of(L)
    _place(toll, bell(4.0, 110, bright=0.5), 0.0, 0.5)
    _place(toll, bell(4.0, 110, bright=0.5), 8.0, 0.35)
    return _music(L, [(pad, 1.0), (low, 0.6), (toll, 0.8)])


# ---------------------------------------------------------------- wejscie

def _registry():
    g = globals()
    sfx = {k[4:]: v for k, v in g.items() if k.startswith("sfx_") and callable(v)}
    mus = {k[6:]: v for k, v in g.items() if k.startswith("music_") and callable(v)}
    return sfx, mus


def build_sfx(id_, fn):
    r = random.Random(zlib.crc32(id_.encode()))
    raw = fn(r)
    loop = id_.endswith("_loop")
    sig = finish(raw) if not loop else \
        [v * (10 ** (PEAK_DB / 20.0) / (max(abs(x) for x in raw) or 1.0)) for v in raw]
    path = os.path.join(SFX_DIR, id_ + ".wav")
    write_wav(path, sig)
    return path, len(sig) / SR


def build_music(id_, fn):
    r = random.Random(zlib.crc32(id_.encode()))
    sig = fn(r)
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        path = os.path.join(MUSIC_DIR, id_ + ".wav")
        write_wav(path, sig)
        return path, len(sig) / SR
    with tempfile.TemporaryDirectory() as td:
        tmp = os.path.join(td, id_ + ".wav")
        # natywny koder Vorbis ffmpeg (eksperymentalny) – stereo; libvorbis/oggenc lepszy (Q-009)
        write_wav(tmp, [v for v in sig for _ in (0, 1)], channels=2)
        path = os.path.join(MUSIC_DIR, id_ + ".ogg")
        subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-i", tmp, "-c:a", "vorbis", "-strict", "-2",
                        "-q:a", "4", path], check=True)
    return path, len(sig) / SR


def main(argv):
    sfx, mus = _registry()
    if "--list" in argv:
        print("\n".join(sorted(sfx)) + "\n--\n" + "\n".join(sorted(mus)))
        return 0
    ids = [a for a in argv if not a.startswith("--")]
    want_sfx = "--music" not in argv
    want_mus = "--sfx" not in argv
    os.makedirs(SFX_DIR, exist_ok=True)
    os.makedirs(MUSIC_DIR, exist_ok=True)
    for id_ in sorted(sfx):
        if want_sfx and (not ids or id_ in ids):
            p, d = build_sfx(id_, sfx[id_])
            print("%-32s %5.2f s  %s" % (id_, d, os.path.relpath(p, ROOT)))
    for id_ in sorted(mus):
        if want_mus and (not ids or id_ in ids):
            p, d = build_music(id_, mus[id_])
            print("%-32s %5.2f s  %s" % (id_, d, os.path.relpath(p, ROOT)))
    unknown = [i for i in ids if i not in sfx and i not in mus]
    if unknown:
        print("nieznane id:", ", ".join(unknown))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
