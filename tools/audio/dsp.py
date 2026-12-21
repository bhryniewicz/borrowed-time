"""Wspólne klocki syntezy dźwięku „Borrowed Time” (numpy + scipy) – SFX (gen_sfx.py) i muzyka (gen_music.py).

Zasada brzmienia: zero gołych fal prostokątnych/piły. Źródła to szum filtrowany, rezonanse modalne (sumy tłumionych
sinusów o nieharmonicznych proporcjach – dzwony, metal, kamień), struny Karplusa-Stronga (klawesyn, pizzicato),
formanty (chór) i pogłos ze splotu z wygenerowaną odpowiedzią impulsową. Wszystko deterministyczne (Generator z seedem).
"""
from __future__ import annotations

import os
import subprocess
import zlib

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100


def rng_for(name: str, seed: int = 1) -> np.random.Generator:
    return np.random.default_rng(zlib.crc32(name.encode()) ^ (seed * 7919))


def n_of(d: float) -> int:
    return max(1, int(round(d * SR)))


def t_of(n: int) -> np.ndarray:
    return np.arange(n) / SR


# ------------------------------------------------------------------ filtry

def _sos(kind: str, f, order: int = 2):
    ny = SR * 0.5
    if isinstance(f, (tuple, list)):
        w = [max(10.0, min(ny * 0.98, x)) / ny for x in f]
    else:
        w = max(10.0, min(ny * 0.98, f)) / ny
    return butter(order, w, btype=kind, output="sos")


def lp(x: np.ndarray, f: float, order: int = 2) -> np.ndarray:
    return sosfilt(_sos("lowpass", f, order), x, axis=0)


def hp(x: np.ndarray, f: float, order: int = 2) -> np.ndarray:
    return sosfilt(_sos("highpass", f, order), x, axis=0)


def bp(x: np.ndarray, lo: float, hi: float, order: int = 2) -> np.ndarray:
    return sosfilt(_sos("bandpass", (lo, hi), order), x, axis=0)


def sweep_bp(x: np.ndarray, f0: float, f1: float, q: float = 4.0, blocks: int = 64) -> np.ndarray:
    """Pasmowy z przesuwaną częstotliwością środkową (blokami z nakładaniem – bez trzasków)."""
    n = len(x)
    out = np.zeros(n)
    hop = max(1, n // blocks)
    win = np.hanning(hop * 2)
    for b in range(blocks + 1):
        s = b * hop - hop
        a0, a1 = max(0, s), min(n, s + 2 * hop)
        if a1 <= a0:
            continue
        k = b / blocks
        fc = f0 * (f1 / f0) ** k
        seg = bp(x[a0:a1], fc / (1 + 0.5 / q), fc * (1 + 0.5 / q))
        out[a0:a1] += seg * win[a0 - s:a1 - s]
    return out


# ------------------------------------------------------------------ obwiednie

def env_ad(n: int, att: float, dec: float, curve: float = 1.0) -> np.ndarray:
    """Miękki atak (sin²) i wykładniczy zanik (dec = czas spadku o 60 dB)."""
    t = t_of(n)
    a = np.ones(n)
    na = n_of(att)
    if na > 1:
        a[:na] = np.sin(np.linspace(0, np.pi / 2, na)) ** 2
    d = np.exp(-6.9 * np.maximum(0.0, t - att) / max(1e-3, dec)) ** curve
    return a * d


def fade(x: np.ndarray, fin: float = 0.002, fout: float = 0.02) -> np.ndarray:
    x = x.copy()
    a, b = n_of(fin), n_of(fout)
    if a > 1:
        x[:a] *= np.linspace(0, 1, a)[:, None] if x.ndim > 1 else np.linspace(0, 1, a)
    if b > 1:
        x[-b:] *= np.linspace(1, 0, b)[:, None] if x.ndim > 1 else np.linspace(1, 0, b)
    return x


# ------------------------------------------------------------------ źródła

def noise(n: int, rng: np.random.Generator) -> np.ndarray:
    return rng.standard_normal(n)


def pink(n: int, rng: np.random.Generator) -> np.ndarray:
    w = rng.standard_normal(n)
    b = [0.049922035, -0.095993537, 0.050612699, -0.004408786]
    a = [1, -2.494956002, 2.017265875, -0.522189400]
    return lfilter(b, a, w) * 4.0


def modal(dur: float, f0: float, ratios, decays, amps, rng: np.random.Generator, detune: float = 0.002,
          drift: float = 0.0, att: float = 0.0008) -> np.ndarray:
    """Suma tłumionych sinusów (rezonator modalny). decays – czasy T60 [s] dla każdej składowej."""
    n = n_of(dur)
    t = t_of(n)
    out = np.zeros(n)
    for r, d, a in zip(ratios, decays, amps):
        f = f0 * r * (1.0 + rng.uniform(-detune, detune))
        # lekki dryf wysokości (uderzony metal opada minimalnie po ataku)
        fdr = f * (1.0 + drift * np.exp(-t / 0.05))
        ph = 2 * np.pi * np.cumsum(fdr) / SR + rng.uniform(0, 2 * np.pi)
        # dudnienie: para modów rozstrojonych (prawdziwe dzwony mają rozszczepione mody)
        beat = 1.0 + 0.15 * np.sin(2 * np.pi * rng.uniform(0.3, 2.5) * t + rng.uniform(0, 6.28))
        out += a * np.sin(ph) * np.exp(-6.9 * t / max(1e-3, d)) * beat
    na = n_of(att)
    out[:na] *= np.linspace(0, 1, na)
    return out


# proporcje modów
BELL = ([0.5, 1.0, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011, 4.166, 5.433],  # dzwon kościelny (tercja mała)
        [6.0, 4.0, 3.2, 2.6, 2.2, 1.4, 1.3, 1.0, 0.7, 0.5],
        [0.35, 0.6, 0.45, 0.3, 0.5, 0.2, 0.18, 0.15, 0.1, 0.06])
HANDBELL = ([1.0, 2.0, 2.76, 3.0, 4.07, 5.4, 6.8], [2.2, 1.3, 0.9, 0.8, 0.5, 0.35, 0.25],
            [1.0, 0.35, 0.3, 0.12, 0.15, 0.08, 0.05])
BAR = ([1.0, 2.756, 5.404, 8.933, 13.34], [1.0, 0.55, 0.3, 0.18, 0.1], [1.0, 0.5, 0.3, 0.18, 0.1])  # sztaba
PLATE = ([1.0, 1.59, 2.14, 2.30, 2.65, 2.92, 3.16, 3.50, 4.15, 4.6], [0.9, 0.7, 0.6, 0.55, 0.5, 0.42, 0.4, 0.35,
                                                                        0.3, 0.25],
         [1.0, 0.8, 0.6, 0.7, 0.5, 0.45, 0.4, 0.35, 0.3, 0.25])  # blacha
TUBE = ([1.0, 2.0, 3.0, 4.2, 5.43, 6.9], [3.5, 2.6, 1.8, 1.2, 0.8, 0.5], [0.8, 0.6, 0.35, 0.2, 0.12, 0.06])


def strike(n: int, rng: np.random.Generator, bright: float = 4000.0, dur: float = 0.004) -> np.ndarray:
    """Krótki impuls uderzenia (szum z oknem, filtrowany) – transjent ataku."""
    out = np.zeros(n)
    k = n_of(dur)
    b = noise(k, rng) * np.hanning(k * 2)[k:]
    out[:k] = lp(b, bright)
    return out


def thump(dur: float, f0: float, f1: float, rng: np.random.Generator, body: float = 0.25,
          noise_amt: float = 0.4, nf: float = 900.0) -> np.ndarray:
    """Głuche uderzenie (kamień, drewno, beczka): sinus z opadającą wysokością + szum dolnoprzepustowy."""
    n = n_of(dur)
    t = t_of(n)
    f = f1 + (f0 - f1) * np.exp(-t / 0.04)
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) * np.exp(-6.9 * t / body)
    nz = lp(noise(n, rng), nf) * np.exp(-6.9 * t / (body * 0.5))
    s = s + noise_amt * nz
    s[:n_of(0.002)] *= np.linspace(0, 1, n_of(0.002))
    return s


def ks(dur: float, f: float, rng: np.random.Generator, decay: float = 0.996, bright: float = 0.5,
       pluck_lp: float = 6000.0, pos: float = 0.13) -> np.ndarray:
    """Struna Karplusa-Stronga z ułamkowym opóźnieniem (strojenie dokładne) – lfilter w C."""
    n = n_of(dur)
    p = SR / f - 0.5
    N = int(np.floor(p))
    fr = p - N
    exc_len = N + 2
    e = noise(exc_len, rng)
    e = lp(e, pluck_lp * (0.3 + bright))
    # filtr grzebieniowy pozycji szarpnięcia
    d = max(1, int(pos * N))
    e = e - np.concatenate([np.zeros(d), e[:-d]])
    x = np.zeros(n)
    x[:exc_len] = e
    a = np.zeros(N + 3)
    a[0] = 1.0
    a[N] -= decay * (1 - fr) * 0.5
    a[N + 1] -= decay * 0.5
    a[N + 2] -= decay * fr * 0.5
    y = lfilter([1.0], a, x)
    return y / (np.abs(y).max() + 1e-9)


def formant_voice(dur: float, f0: float, rng: np.random.Generator, vowel: str = "a", vib: float = 0.006,
                  breath: float = 0.08, att: float = 0.25, rel: float = 0.6) -> np.ndarray:
    """Głos „aah/ooh” z formantów: harmoniczne o widmie źródła głośni ważone obwiednią formantów (addytywnie)."""
    F = {"a": [(700, 110, 1.0), (1150, 130, 0.5), (2500, 180, 0.18), (3300, 250, 0.08)],
         "o": [(450, 90, 1.0), (800, 110, 0.45), (2600, 180, 0.08), (3300, 250, 0.04)],
         "u": [(325, 70, 1.0), (700, 90, 0.25), (2530, 170, 0.04)]}[vowel]
    n = n_of(dur)
    t = t_of(n)
    vr = rng.uniform(4.6, 5.6)
    fm = f0 * (1 + vib * np.sin(2 * np.pi * vr * t + rng.uniform(0, 6.28))
               + 0.003 * np.sin(2 * np.pi * 0.37 * t + rng.uniform(0, 6.28)))
    ph = 2 * np.pi * np.cumsum(fm) / SR
    out = np.zeros(n)
    kmax = int(5000 / f0)
    for k in range(1, kmax + 1):
        fk = k * f0
        g = 0.0
        for fc, bw, amp in F:
            g += amp / (1 + ((fk - fc) / bw) ** 2)
        g *= k ** -0.6
        out += g * np.sin(k * ph + rng.uniform(0, 0.3))
    br = bp(noise(n, rng), 500, 3000) * breath
    out = out / (np.abs(out).max() + 1e-9) + br
    e = np.ones(n)
    na, nr = n_of(att), n_of(rel)
    e[:na] = np.sin(np.linspace(0, np.pi / 2, na)) ** 2
    e[-nr:] *= np.cos(np.linspace(0, np.pi / 2, nr)) ** 2
    return out * e


# ------------------------------------------------------------------ pogłos

def room_ir(t60: float, rng: np.random.Generator, pre: float = 0.012, damp: float = 3500.0, size: float = 1.0,
            stereo: bool = True) -> np.ndarray:
    """Odpowiedź impulsowa: wczesne odbicia + ogon z szumu, wysokie pasmo gaśnie szybciej. (n, 2)."""
    n = n_of(t60 * 1.1 + pre)
    t = t_of(n)
    chans = []
    for c in range(2 if stereo else 1):
        tail = noise(n, rng)
        lo = lp(tail, damp) * np.exp(-6.9 * t / t60)
        hi = hp(tail, damp) * np.exp(-6.9 * t / (t60 * 0.35))
        ir = (lo + 0.5 * hi) * np.clip((t - pre) / 0.03, 0, 1)
        for _ in range(10):  # wczesne odbicia
            k = int((pre + rng.uniform(0.002, 0.045) * size) * SR)
            if k < n:
                ir[k] += rng.uniform(-1.5, 1.5)
        chans.append(ir / np.sqrt((ir ** 2).sum()))
    return np.stack(chans, axis=1)


def reverb(x: np.ndarray, ir: np.ndarray, wet: float = 0.25, tail: bool = True) -> np.ndarray:
    """Splot: x mono (n,) lub stereo (n,2) → stereo (n+ir,2)."""
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    m = len(x) + (len(ir) if tail else 0)
    out = np.zeros((m, 2))
    out[:len(x)] = x * (1 - wet * 0.5)
    for c in range(2):
        w = fftconvolve(x[:, c], ir[:, c])[:m]
        out[:len(w), c] += wet * w
    return out


# ------------------------------------------------------------------ miks

def to_st(x: np.ndarray, pan: float = 0.0) -> np.ndarray:
    if x.ndim == 2:
        return x
    l = np.cos((pan + 1) * np.pi / 4)
    r = np.sin((pan + 1) * np.pi / 4)
    return np.stack([x * l * 1.414, x * r * 1.414], axis=1)


def place(buf: np.ndarray, x: np.ndarray, at: float, gain: float = 1.0, pan: float = 0.0) -> np.ndarray:
    """Dodaje x od chwili at [s] (bufor rośnie, gdy trzeba). Zwraca bufor."""
    x = to_st(x, pan) * gain
    s = int(round(at * SR))
    if s < 0:
        x = x[-s:]
        s = 0
    need = s + len(x)
    if need > len(buf):
        buf = np.concatenate([buf, np.zeros((need - len(buf), 2))])
    buf[s:s + len(x)] += x
    return buf


def empty(d: float = 0.0) -> np.ndarray:
    return np.zeros((n_of(d) if d > 0 else 0, 2))


def st_loudness(x: np.ndarray, win: float = 0.4) -> float:
    """Maks. RMS w oknie (przybliżona „short-term loudness”) w dBFS, po lekkim ważeniu (HP 100 Hz, presence)."""
    m = x.mean(axis=1) if x.ndim == 2 else x
    m = hp(m, 100)
    k = n_of(win)
    if len(m) <= k:
        return 20 * np.log10(np.sqrt((m ** 2).mean()) + 1e-12)
    c = np.cumsum(np.concatenate([[0], m ** 2]))
    r = (c[k:] - c[:-k]) / k
    return 10 * np.log10(r.max() + 1e-12)


def normalize(x: np.ndarray, target_st: float = -18.0, peak_max: float = -1.0) -> np.ndarray:
    g = 10 ** ((target_st - st_loudness(x)) / 20)
    y = x * g
    pk = np.abs(y).max()
    lim = 10 ** (peak_max / 20)
    if pk > lim:
        y = soft_limit(y, lim)
    return y


def soft_limit(x: np.ndarray, lim: float) -> np.ndarray:
    """Miękkie ograniczenie szczytów (tanh powyżej 70% progu) – bez twardego clippingu."""
    k = 0.7 * lim
    a = np.abs(x)
    over = a > k
    y = x.copy()
    y[over] = np.sign(x[over]) * (k + (lim - k) * np.tanh((a[over] - k) / (lim - k)))
    return y


def write_wav(path: str, x: np.ndarray) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.clip(x, -1.0, 1.0)
    wavfile.write(path, SR, (x * 32767).astype(np.int16))


def write_ogg(path: str, x: np.ndarray, q: int = 5) -> None:
    tmp = path + ".tmp.wav"
    write_wav(tmp, x)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), path],
                   check=True)
    os.remove(tmp)


def midi_hz(m: float) -> float:
    return 440.0 * 2 ** ((m - 69) / 12)
