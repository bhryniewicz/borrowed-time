"""Wspólny rdzeń syntezy dla sfx.py i music.py (tylko biblioteka standardowa).

Głos = oscylator (square/saw/sine/triangle/noise/noise_short) + obwiednia
+ modulacje wysokości (slide, vibrato, arpeggio, pitch_env) + duty/PWM.
Filtry, bitcrush, echo, pogłos i zapis WAV działają na listach floatów.
"""
import math
import random
import struct
import wave

SR = 44100
TWO_PI = 2.0 * math.pi
BLOCK = 32  # co ile próbek liczymy częstotliwość (oszczędność czasu CPU)

NOTE_INDEX = {"C": 0, "C#": 1, "DB": 1, "D": 2, "D#": 3, "EB": 3, "E": 4,
              "F": 5, "F#": 6, "GB": 6, "G": 7, "G#": 8, "AB": 8, "A": 9,
              "A#": 10, "BB": 10, "B": 11, "H": 11}


def note_to_freq(name):
    """'A4' -> 440.0, 'C#3', 'Eb2'. Liczba zwracana bez zmian."""
    if isinstance(name, (int, float)):
        return float(name)
    s = name.strip().upper()
    i = 1
    if len(s) > 1 and s[1] in "#B" and s[:2] in NOTE_INDEX and not s[1:].lstrip("-").isdigit():
        i = 2
    pc = NOTE_INDEX[s[:i]]
    octave = int(s[i:])
    midi = (octave + 1) * 12 + pc
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def _polyblep(t, dt):
    if t < dt:
        t /= dt
        return t + t - t * t - 1.0
    if t > 1.0 - dt:
        t = (t - 1.0) / dt
        return t * t + t + t + 1.0
    return 0.0


def envelope(p, n_gate, sr=SR):
    """Zwraca (lista poziomów, długość w próbkach).

    Styl sfxr (sfx): attack, sustain, decay, punch.
    Styl ADSR (muzyka, gdy jest 'sustain_level'): attack, decay,
    sustain_level, release; n_gate = długość wciśnięcia nuty.
    'curve' > 1 robi wykładnicze opadanie (poziom ** curve).
    """
    curve = float(p.get("curve", 1.0))
    pts = []
    if "sustain_level" in p:
        a = max(1, int(p.get("attack", 0.005) * sr))
        d = max(1, int(p.get("decay", 0.1) * sr))
        sl = float(p["sustain_level"])
        r = max(1, int(p.get("release", 0.05) * sr))
        gate = max(1, n_gate)
        lv = []
        for i in range(gate):
            if i < a:
                v = i / a
            elif i < a + d:
                v = 1.0 - (1.0 - sl) * (i - a) / d
            else:
                v = sl
            lv.append(v)
        last = lv[-1]
        for i in range(r):
            lv.append(last * (1.0 - i / r))
        if curve != 1.0:
            lv = [v ** curve for v in lv]
        return lv, len(lv)
    a = int(p.get("attack", 0.0) * sr)
    s = int(p.get("sustain", 0.1) * sr)
    d = int(p.get("decay", 0.2) * sr)
    punch = float(p.get("punch", 0.0))
    lv = []
    for i in range(a):
        lv.append(i / a)
    for i in range(s):
        lv.append(1.0 + punch * (1.0 - i / max(1, s)))
    for i in range(d):
        lv.append(1.0 - i / max(1, d))
    if not lv:
        lv = [0.0]
    if curve != 1.0:
        lv = [max(0.0, v) ** curve for v in lv]
    return lv, len(lv)


def render_voice(p, freq, n_gate=0, sr=SR, seed=0):
    """Renderuje jeden głos do listy floatów (bez filtrów globalnych)."""
    rng = random.Random(seed)
    env, n = envelope(p, n_gate, sr)
    wavef = p.get("wave", "square")
    vol = float(p.get("volume", 1.0))
    duty0 = float(p.get("duty", 0.5))
    duty_sweep = float(p.get("duty_sweep", 0.0))      # zmiana duty na sekundę
    pwm_depth = float(p.get("pwm_depth", 0.0))        # LFO duty
    pwm_rate = float(p.get("pwm_rate", 0.0))
    slide = float(p.get("slide", 0.0))                # półtony / s
    dslide = float(p.get("dslide", 0.0))              # półtony / s^2
    fmin = float(p.get("freq_min", 10.0))
    fmax = float(p.get("freq_max", 18000.0))
    vib = p.get("vibrato") or {}
    vib_d = float(vib.get("depth", 0.0))              # półtony
    vib_r = float(vib.get("rate", 5.0))
    vib_delay = float(vib.get("delay", 0.0))
    arp = p.get("arp")                                # [[czas_s, półtony], ...]
    arp_cycle = p.get("arp_cycle")                    # {"notes":[0,3,7], "rate": 30}
    penv = p.get("pitch_env") or {}                   # start wyżej o 'semis', zanika w 'time'
    pe_s = float(penv.get("semis", 0.0))
    pe_t = float(penv.get("time", 0.05))
    repeat = float(p.get("repeat", 0.0))              # retrigger wysokości co X s
    trem = p.get("tremolo") or {}
    tr_d = float(trem.get("depth", 0.0))
    tr_r = float(trem.get("rate", 6.0))
    tr_sq = bool(trem.get("square", False))
    ring = float(p.get("ring", 0.0))                  # modulacja kołowa (Hz)
    tri_steps = int(p.get("steps", 0))                # trójkąt schodkowy jak NES (16)
    drive = float(p.get("drive", 0.0))                # przester tanh
    if arp:
        arp = sorted([(float(t), float(s)) for t, s in arp])
    out = [0.0] * n
    phase = float(p.get("phase", 0.0))
    nv = rng.uniform(-1.0, 1.0)
    lfsr = 1
    short = wavef == "noise_short"
    inv_sr = 1.0 / sr
    for b0 in range(0, n, BLOCK):
        t = b0 * inv_sr
        tl = (t % repeat) if repeat > 0 else t
        semis = slide * tl + 0.5 * dslide * tl * tl
        if vib_d and t >= vib_delay:
            semis += vib_d * math.sin(TWO_PI * vib_r * (t - vib_delay))
        if arp:
            a_s = 0.0
            for at, s in arp:
                if tl >= at:
                    a_s = s
                else:
                    break
            semis += a_s
        if arp_cycle:
            notes = arp_cycle["notes"]
            semis += notes[int(t * float(arp_cycle.get("rate", 30))) % len(notes)]
        if pe_s:
            semis += pe_s * math.exp(-tl / max(1e-4, pe_t))
        f = freq * (2.0 ** (semis / 12.0))
        if f < fmin:
            f = fmin
        elif f > fmax:
            f = fmax
        dt = f * inv_sr
        duty = duty0 + duty_sweep * t
        if pwm_depth:
            duty += pwm_depth * math.sin(TWO_PI * pwm_rate * t)
        if duty < 0.02:
            duty = 0.02
        elif duty > 0.98:
            duty = 0.98
        b1 = min(n, b0 + BLOCK)
        if wavef == "square":
            for i in range(b0, b1):
                phase += dt
                if phase >= 1.0:
                    phase -= 1.0
                v = 1.0 if phase < duty else -1.0
                v += _polyblep(phase, dt)
                t2 = phase - duty
                if t2 < 0.0:
                    t2 += 1.0
                v -= _polyblep(t2, dt)
                out[i] = v
        elif wavef == "saw":
            for i in range(b0, b1):
                phase += dt
                if phase >= 1.0:
                    phase -= 1.0
                out[i] = 2.0 * phase - 1.0 - _polyblep(phase, dt)
        elif wavef == "triangle":
            for i in range(b0, b1):
                phase += dt
                if phase >= 1.0:
                    phase -= 1.0
                v = 4.0 * abs(phase - 0.5) - 1.0
                if tri_steps:
                    v = round(v * tri_steps * 0.5) / (tri_steps * 0.5)
                out[i] = v
        elif wavef == "sine":
            for i in range(b0, b1):
                phase += dt
                if phase >= 1.0:
                    phase -= 1.0
                out[i] = math.sin(TWO_PI * phase)
        else:  # noise / noise_short: próbka i trzymanie z częstotliwością f
            for i in range(b0, b1):
                phase += dt
                while phase >= 1.0:
                    phase -= 1.0
                    if short:
                        bit = (lfsr ^ (lfsr >> 6)) & 1
                        lfsr = (lfsr >> 1) | (bit << 14)
                        nv = 1.0 if lfsr & 1 else -1.0
                    else:
                        nv = rng.uniform(-1.0, 1.0)
                out[i] = nv
    # obwiednia, tremolo, ring, przester
    if tr_d or ring:
        for i in range(n):
            t = i * inv_sr
            g = 1.0
            if tr_d:
                lfo = math.sin(TWO_PI * tr_r * t)
                if tr_sq:
                    lfo = 1.0 if lfo >= 0 else -1.0
                g = 1.0 - tr_d * 0.5 * (1.0 - lfo)
            if ring:
                g *= math.sin(TWO_PI * ring * t)
            out[i] *= g
    if drive:
        k = 1.0 + drive * 10.0
        norm = 1.0 / math.tanh(k)
        out = [math.tanh(k * v) * norm for v in out]
    return [o * e * vol for o, e in zip(out, env)]


# ---------- przetwarzanie bufora ----------

def svf(buf, ftype, cutoff, cutoff_end=None, res=0.0, sr=SR):
    """Filtr stanowy Chamberlina (lp/bp/hp), cutoff przesuwany log-liniowo."""
    n = len(buf)
    if n == 0:
        return buf
    c0 = float(cutoff)
    c1 = float(cutoff_end if cutoff_end is not None else cutoff)
    q = 1.0 - min(0.95, max(0.0, float(res)))
    q = q * 2.0 * 0.7071
    low = band = 0.0
    out = [0.0] * n
    lmax = sr / 6.5
    for b0 in range(0, n, BLOCK):
        frac = b0 / n
        c = c0 * (c1 / c0) ** frac if c0 > 0 and c1 > 0 else c0
        c = min(lmax, max(20.0, c))
        f = 2.0 * math.sin(math.pi * c / sr)
        for i in range(b0, min(n, b0 + BLOCK)):
            low += f * band
            high = buf[i] - low - q * band
            band += f * high
            if ftype == "lp":
                out[i] = low
            elif ftype == "bp":
                out[i] = band
            else:
                out[i] = high
    return out


def lowpass1(buf, cutoff, sr=SR, passes=1):
    """Prosty jednobiegunowy dolnoprzepustowy (można powtórzyć)."""
    a = 1.0 - math.exp(-TWO_PI * cutoff / sr)
    for _ in range(passes):
        y = 0.0
        out = [0.0] * len(buf)
        for i, x in enumerate(buf):
            y += a * (x - y)
            out[i] = y
        buf = out
    return buf


def highpass1(buf, cutoff, sr=SR):
    a = math.exp(-TWO_PI * cutoff / sr)
    out = [0.0] * len(buf)
    px = py = 0.0
    for i, x in enumerate(buf):
        py = a * (py + x - px)
        px = x
        out[i] = py
    return out


def bitcrush(buf, bits=0, rate=0.0, sr=SR):
    out = buf
    if rate and rate < sr:
        step = sr / float(rate)
        acc = 0.0
        hold = 0.0
        out = [0.0] * len(buf)
        for i, x in enumerate(buf):
            acc += 1.0
            if acc >= step:
                acc -= step
                hold = x
            out[i] = hold
    if bits:
        lv = float(2 ** (int(bits) - 1))
        out = [round(x * lv) / lv for x in out]
    return out


def echo(buf, delay_s, feedback=0.35, mix=0.3, sr=SR, damp=0.3, tail=True):
    d = max(1, int(delay_s * sr))
    n = len(buf)
    extra = 0
    if tail and feedback > 0:
        reps = math.log(0.001) / math.log(max(1e-3, feedback))
        extra = int(d * min(12, reps))
    wet = [0.0] * (n + extra)
    src = buf + [0.0] * extra
    lp = 0.0
    for i in range(d, n + extra):
        lp += (1.0 - damp) * ((src[i - d] + wet[i - d] * feedback) - lp)
        wet[i] = lp
    return [s + w * mix for s, w in zip(src, wet)]


def reverb(buf, size=0.5, mix=0.3, damp=0.4, sr=SR, tail_s=1.2):
    """Mały pogłos Schroedera (4 grzebienie + 2 wszechprzepustowe)."""
    n = len(buf)
    total = n + int(tail_s * sr)
    src = buf + [0.0] * (total - n)
    combs = [int(x * (0.6 + 0.8 * size) * sr / 44100) for x in (1557, 1617, 1491, 1422)]
    fb = 0.7 + 0.25 * size
    wet = [0.0] * total
    for d in combs:
        line = [0.0] * d
        idx = 0
        f = 0.0
        for i in range(total):
            y = line[idx]
            f = y * (1.0 - damp) + f * damp
            line[idx] = src[i] + f * fb
            idx += 1
            if idx >= d:
                idx = 0
            wet[i] += y
    for d in (225, 556):
        line = [0.0] * d
        idx = 0
        for i in range(total):
            bo = line[idx]
            x = wet[i]
            line[idx] = x + bo * 0.5
            wet[i] = bo - x * 0.5
            idx += 1
            if idx >= d:
                idx = 0
    return [s + w * mix * 0.25 for s, w in zip(src, wet)]


def peak(buf):
    return max((abs(x) for x in buf), default=0.0)


def normalize(buf, peak_db=-1.0):
    pk = peak(buf)
    if pk <= 1e-9:
        return buf
    g = (10.0 ** (peak_db / 20.0)) / pk
    return [x * g for x in buf]


def fade(buf, fade_in_s=0.0, fade_out_s=0.004, sr=SR):
    n = len(buf)
    fi = min(n, int(fade_in_s * sr))
    fo = min(n, int(fade_out_s * sr))
    for i in range(fi):
        buf[i] *= i / fi
    for i in range(fo):
        buf[n - 1 - i] *= i / fo
    return buf


def trim_tail(buf, thresh_db=-60.0, sr=SR, keep_s=0.01):
    th = 10.0 ** (thresh_db / 20.0)
    end = len(buf)
    while end > 1 and abs(buf[end - 1]) < th:
        end -= 1
    end = min(len(buf), end + int(keep_s * sr))
    return buf[:end]


def write_wav(path, chans, sr=SR):
    """chans: lista kanałów (lista floatów -1..1). Zapis 16-bit PCM."""
    import array
    n = len(chans[0])
    nc = len(chans)
    data = array.array("h", [0]) * (n * nc)
    for c, ch in enumerate(chans):
        j = c
        for x in ch:
            if x > 1.0:
                x = 1.0
            elif x < -1.0:
                x = -1.0
            data[j] = int(round(x * 32767.0))
            j += nc
    if struct.pack("=h", 1) != struct.pack("<h", 1):
        data.byteswap()
    with wave.open(str(path), "wb") as w:
        w.setnchannels(nc)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(data.tobytes())


def read_wav_stats(path):
    """(długość_s, szczyt_dBFS, rms_dBFS, kanały) – do sprawdzania wyników."""
    import array
    with wave.open(str(path), "rb") as w:
        nc = w.getnchannels()
        sr = w.getframerate()
        n = w.getnframes()
        raw = w.readframes(n)
    a = array.array("h")
    a.frombytes(raw)
    pk = max((abs(x) for x in a), default=0)
    rms = math.sqrt(sum(x * x for x in a) / max(1, len(a)))
    db = lambda v: 20.0 * math.log10(v / 32767.0) if v > 0 else -999.0
    return n / sr, db(pk), db(rms), nc
