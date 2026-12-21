#!/usr/bin/env python3
"""Generator pętli muzyki tła rozgrywki „Borrowed Time” (21.12.2026): mroczny, lekko funkowy gotyk.

  python3 tools/audio/gen_music.py               # obie próby → assets/music/game_loop_a.ogg, game_loop_b.ogg
  python3 tools/audio/gen_music.py a             # jedna
  python3 tools/audio/gen_music.py --preview DIR # + DIR/muzyka_A.mp3, DIR/muzyka_B.mp3 (po 45 s)

Próba A (96 BPM, d-moll, 32 takty = 80 s): klawesyn (struny Karplusa-Stronga 8' + 4'), kontrabas pizzicato,
  miotełki (szum), dzwony rurowe (rezonans modalny). Bas chromatyczny D–C#–C–B♭–G–G#–A.
Próba B (100 BPM, c-moll, 32 takty = 76,8 s): cicho organy piszczałkowe (addytywnie + szum wejścia), bas palcowy,
  lekki funk na werblu/hi-hacie/stopie (szum), chór „aah” z formantów.
Nuty jako sekwencje (takt, szesnastka, wysokość MIDI, długość), humanizacja czasu i dynamiki (seed), pogłos sali
(splot z wygenerowaną odpowiedzią impulsową). Pętla bez szwu: ogony nut i pogłosu za końcem dodane na początek.
"""
from __future__ import annotations

import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import (SR, TUBE, bp, formant_voice, hp, ks, lp, midi_hz, modal, n_of, noise, room_ir, rng_for,  # noqa: E402
                 soft_limit, strike, t_of, thump, write_ogg, write_wav)
from scipy.signal import fftconvolve  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "music")
TARGET_RMS = -20.0  # dBFS (cała pętla)
PEAK_MAX = -3.0
TAIL = 6.0


class Song:
    def __init__(self, name: str, bpm: float, bars: int, swing: float = 0.0):
        self.name = name
        self.bpm = bpm
        self.bars = bars
        self.swing = swing
        self.s16 = 60.0 / bpm / 4
        self.L = bars * 16 * self.s16
        self.rng = rng_for("music_" + name)
        self.bus: dict[str, np.ndarray] = {}

    def t(self, bar: int, pos16: float) -> float:
        """Czas nuty: takt (0..), szesnastka (0..15) ze swingiem parzystych/nieparzystych szesnastek."""
        sw = self.swing * self.s16 if int(pos16) % 2 == 1 and pos16 == int(pos16) else 0.0
        return (bar * 16 + pos16) * self.s16 + sw

    def add(self, bus: str, x: np.ndarray, at: float, gain: float = 1.0, pan: float = 0.0, hum: float = 0.008):
        """Nuta na szynę (stereo, panorama), z humanizacją czasu; czas modulo długość pętli."""
        if bus not in self.bus:
            self.bus[bus] = np.zeros((n_of(self.L + TAIL), 2))
        at = (at + self.rng.uniform(-hum, hum)) % self.L
        s = int(at * SR)
        b = self.bus[bus]
        x = x[:len(b) - s]
        l, r = np.cos((pan + 1) * np.pi / 4) * 1.414, np.sin((pan + 1) * np.pi / 4) * 1.414
        b[s:s + len(x), 0] += x * l * gain
        b[s:s + len(x), 1] += x * r * gain

    def vel(self, v: float) -> float:
        return v * self.rng.uniform(0.85, 1.1)

    def mix(self, levels: dict[str, float], reverb: dict[str, float], ir: np.ndarray) -> np.ndarray:
        n = n_of(self.L + TAIL)
        dry = np.zeros((n, 2))
        send = np.zeros((n, 2))
        for k, b in self.bus.items():
            g = levels.get(k, 1.0)
            dry += b * g
            send += b * g * reverb.get(k, 0.2)
        wet = np.zeros((n, 2))
        for c in range(2):
            wet[:, c] = fftconvolve(send[:, c], ir[:, c])[:n]
        full = dry + wet
        # zawinięcie ogona: pętla bez szwu
        nl = n_of(self.L)
        loop = full[:nl].copy()
        tail = full[nl:]
        k = 0
        while k < len(tail):
            m = min(nl, len(tail) - k)
            loop[:m] += tail[k:k + m]
            k += m
        loop = seamless_hp(loop, 30)  # filtr liczony na dwóch obiegach – bez stanu startowego na szwie
        rms = np.sqrt((loop ** 2).mean())
        loop *= 10 ** (TARGET_RMS / 20) / rms
        return soft_limit(loop, 10 ** (PEAK_MAX / 20))


def seamless_hp(x: np.ndarray, f: float) -> np.ndarray:
    y = hp(np.concatenate([x, x]), f)
    return y[len(x):]


# =========================================================== instrumenty

def harpsichord(rng, m: float, dur: float = 2.2) -> np.ndarray:
    f = midi_hz(m)
    dec = 0.9985 if f < 300 else (0.9975 if f < 700 else 0.996)
    a = ks(dur, f, rng, decay=dec, bright=0.9, pluck_lp=9000, pos=0.08)
    b = ks(dur, f * 2 * 1.0015, rng, decay=dec - 0.001, bright=0.8, pluck_lp=9000, pos=0.1)  # rejestr 4'
    x = a + 0.3 * b + 0.25 * strike(n_of(dur), rng, bright=6000, dur=0.003)  # pióro
    x = lp(x, 6500)
    x[-n_of(0.05):] *= np.linspace(1, 0, n_of(0.05))
    return x


def pizz(rng, m: float, dur: float = 1.2, ghost: bool = False) -> np.ndarray:
    f = midi_hz(m)
    x = ks(dur, f, rng, decay=0.992 if not ghost else 0.96, bright=0.1, pluck_lp=1200, pos=0.2)
    x = lp(x, 900 if not ghost else 500)
    x += 0.25 * thump(dur, f * 1.01, f, rng, body=0.12 if not ghost else 0.04, noise_amt=0.15, nf=400)  # pudło
    x[-n_of(0.04):] *= np.linspace(1, 0, n_of(0.04))
    return x / (np.abs(x).max() + 1e-9)


def finger_bass(rng, m: float, dur: float = 0.9, ghost: bool = False) -> np.ndarray:
    f = midi_hz(m)
    x = ks(dur, f, rng, decay=0.997 if not ghost else 0.95, bright=0.3, pluck_lp=2200, pos=0.15)
    x = lp(x, 1400 if not ghost else 700)
    t = t_of(len(x))
    x += 0.6 * np.sin(2 * np.pi * f * t) * np.exp(-t / 0.5)  # ciało
    x *= np.clip((dur - t) / 0.04, 0, 1)
    return x / (np.abs(x).max() + 1e-9)


def tube_bell(rng, m: float, dur: float = 5.0) -> np.ndarray:
    x = modal(dur, midi_hz(m), TUBE[0], TUBE[1], TUBE[2], rng, detune=0.001)
    x += 0.2 * strike(n_of(dur), rng, bright=3500, dur=0.003)
    return x


def brush_slap(rng, dur: float = 0.35) -> np.ndarray:
    n = n_of(dur)
    t = t_of(n)
    x = bp(noise(n, rng), 1200, 7000) * np.exp(-t / 0.07)
    x += 0.4 * np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.05)
    return x


def brush_sweep(rng, dur: float) -> np.ndarray:
    n = n_of(dur)
    x = bp(noise(n, rng), 2000, 8000)
    e = np.sin(np.linspace(0, np.pi, n)) ** 1.5
    return x * e


def soft_kick(rng, dur: float = 0.5) -> np.ndarray:
    return thump(dur, 110, 48, rng, body=0.3, noise_amt=0.15, nf=300)


def snare(rng, dur: float = 0.4, ghost: bool = False) -> np.ndarray:
    n = n_of(dur)
    t = t_of(n)
    x = bp(noise(n, rng), 1500, 9000) * np.exp(-t / (0.12 if not ghost else 0.04))
    x += 0.6 * np.sin(2 * np.pi * 185 * t) * np.exp(-t / 0.06)
    x += 0.3 * np.sin(2 * np.pi * 330 * t) * np.exp(-t / 0.04)
    return x


def hat(rng, open_: bool = False) -> np.ndarray:
    dur = 0.4 if open_ else 0.08
    n = n_of(dur)
    t = t_of(n)
    x = hp(noise(n, rng), 7000) * np.exp(-t / (0.12 if open_ else 0.018))
    x += 0.3 * modal(dur, 6200, [1.0, 1.34, 1.81], [0.06, 0.05, 0.04], [0.3, 0.2, 0.15], rng) * (open_ * 1.0)
    return x


def organ(rng, ms: list[float], dur: float) -> np.ndarray:
    """Organy piszczałkowe, cicho: 8' + 4' + słaby 2' (sinusy z lekką niestabilnością) + szum wejścia powietrza."""
    n = n_of(dur)
    t = t_of(n)
    x = np.zeros(n)
    trem = 1 + 0.04 * np.sin(2 * np.pi * 5.2 * t)
    for m in ms:
        f = midi_hz(m) * (1 + rng.uniform(-0.0015, 0.0015))
        for k, a in [(1, 1.0), (2, 0.45), (3, 0.12), (4, 0.18), (6, 0.04)]:
            x += a * np.sin(2 * np.pi * f * k * t + rng.uniform(0, 6.28))
        ch = bp(noise(n_of(0.12), rng), f * 2, f * 6) * np.exp(-t_of(n_of(0.12)) / 0.03) * 0.6  # „chiff”
        x[:len(ch)] += ch
    e = np.clip(t / 0.09, 0, 1) * np.clip((dur - t) / 0.25, 0, 1)
    return x * e * trem / max(1, len(ms))


# =========================================================== Próba A

A_PROG = [  # (akord – dźwięki klawesynu, bas)
    ([62, 65, 69], 38), ([61, 64, 69], 37), ([60, 65, 69], 36), ([58, 62, 65, 69], 34),
    ([55, 58, 62], 31), ([56, 59, 62, 65], 32), ([57, 61, 64], 33), ([57, 61, 64, 67], 33),
]
A_PROG_B = [
    ([58, 62, 65], 34), ([57, 62, 65], 33), ([55, 58, 62], 31), ([53, 55, 58, 62], 29),
    ([52, 55, 58, 62], 28), ([57, 61, 64, 67], 33), ([62, 65, 69], 38), ([57, 61, 64, 67], 33),
]
A_MELODY = [
    [(0, 69, 2), (3, 74, 2), (6, 77, 2), (8, 76, 2), (10, 74, 4)],
    [(0, 73, 3), (4, 76, 2), (6, 73, 2), (8, 69, 6)],
    [(0, 72, 2), (2, 74, 2), (4, 77, 2), (6, 81, 4), (12, 79, 2), (14, 77, 2)],
    [(0, 77, 6), (8, 74, 2), (10, 70, 2), (12, 69, 4)],
    [(0, 70, 2), (2, 74, 2), (4, 79, 4), (10, 77, 2), (12, 74, 4)],
    [(0, 71, 2), (2, 74, 2), (4, 77, 4), (8, 80, 4), (12, 77, 4)],
    [(0, 81, 4), (4, 76, 2), (6, 73, 2), (8, 76, 4), (12, 69, 4)],
    [(0, 73, 2), (2, 76, 2), (4, 79, 2), (6, 76, 2), (8, 73, 4), (14, 68, 2)],
]
# bas funkowy (szesnastka, interwał od basu taktu w półtonach albo "app" – podejście chromatyczne, akcent/duch)
A_BASS = [(0, 0, 1.0), (3, 12, 0.35), (6, 7, 0.7), (8, 0, 0.9), (10, 12, 0.5), (11, 10, 0.4), (14, "app", 0.75)]


def song_a() -> np.ndarray:
    s = Song("a", 96, 32, swing=0.18)
    r = s.rng
    sections = ["A1", "A2", "B", "A3"]
    for sec_i, sec in enumerate(sections):
        prog = A_PROG_B if sec == "B" else A_PROG
        for i, (chord, bass) in enumerate(prog):
            bar = sec_i * 8 + i
            nxt_bass = (A_PROG_B if sections[(sec_i + (i + 1) // 8) % 4] == "B" else A_PROG)[(i + 1) % 8][1]
            # --- kontrabas pizzicato
            for pos, iv, v in A_BASS:
                m = (nxt_bass - 1 if nxt_bass > bass else nxt_bass + 1) if iv == "app" else bass + iv
                ghost = v < 0.45
                s.add("bass", pizz(r, m, 0.5 if ghost else 1.0, ghost), s.t(bar, pos), s.vel(v), pan=0.0)
            # --- miotełki: zamiatanie na każdą ćwierćnutę, klaśnięcie na 2 i 4, duchy na szesnastkach
            for beat in range(4):
                s.add("brush", brush_sweep(r, s.s16 * 3.6), s.t(bar, beat * 4), s.vel(0.22), pan=-0.25)
            for pos in (4, 12):
                s.add("brush", brush_slap(r), s.t(bar, pos), s.vel(0.8), pan=-0.15)
            for pos in (7, 10, 15):
                s.add("brush", brush_slap(r, 0.15), s.t(bar, pos), s.vel(0.22), pan=-0.2)
            s.add("kick", soft_kick(r), s.t(bar, 0), s.vel(0.55))
            s.add("kick", soft_kick(r), s.t(bar, 10), s.vel(0.35))
            # --- klawesyn
            tones = sorted(chord)
            up = [tones[0], tones[-1] - 12 if tones[-1] - 12 > tones[0] else tones[1], tones[1], tones[-1],
                  tones[0] + 12, tones[-1], tones[1] + 12 if sec in ("B", "A3") else tones[1], tones[-1]]
            if sec == "B":  # bardziej gęsto: szesnastki łamane
                for k in range(16):
                    m = [tones[0], tones[1], tones[-1], tones[1] + 12][k % 4] + (12 if k >= 8 else 0) - 12
                    s.add("harp", harpsichord(r, m, 1.2), s.t(bar, k), s.vel(0.32 if k % 4 else 0.45),
                          pan=0.35)
            else:
                pattern = [0, 2, 3, 6, 8, 10, 11, 14]  # synkopowane ósemki
                for k, pos in enumerate(pattern):
                    if sec == "A1" and k % 2 == 1:
                        continue
                    s.add("harp", harpsichord(r, up[k], 1.8), s.t(bar, pos), s.vel(0.4), pan=0.3)
            if sec in ("A2", "A3"):
                for pos, m, ln in A_MELODY[i]:
                    mm = m + (12 if sec == "A3" and i in (6, 7) else 0)
                    s.add("mel", harpsichord(r, mm, ln * s.s16 + 1.2), s.t(bar, pos), s.vel(0.75), pan=-0.2)
            # --- dzwony rurowe: początek fraz
            if i in (0, 4) and sec != "A1" or (sec == "A1" and i == 0):
                s.add("bell", tube_bell(r, 62 if i == 0 else (58 if sec == "B" else 55)), s.t(bar, 0), 0.5, 0.4)
            if sec == "B" and i == 7:
                s.add("bell", tube_bell(r, 69), s.t(bar, 8), 0.35, 0.4)
    ir = room_ir(2.4, rng_for("hall_a"), damp=2500, size=1.6, pre=0.02)
    return s.mix({"bass": 0.32, "brush": 0.2, "kick": 0.2, "harp": 0.3, "mel": 0.4, "bell": 0.2},
                 {"bass": 0.08, "brush": 0.15, "kick": 0.05, "harp": 0.3, "mel": 0.35, "bell": 0.55}, ir)


# =========================================================== Próba B

B_PROG = [([60, 63, 67], 36), ([60, 63, 67], 36), ([56, 60, 63], 32), ([56, 60, 63], 32),
          ([53, 56, 60], 29), ([53, 56, 60], 29), ([55, 59, 62], 31), ([55, 59, 62, 65], 31)]
B_PROG_2 = [([56, 60, 63], 32), ([58, 62, 65], 34), ([55, 58, 62], 31), ([60, 63, 67], 36),
            ([53, 56, 60], 29), ([49, 53, 56], 25), ([55, 59, 62], 31), ([55, 59, 62, 65], 31)]
# szesnastka, interwał (półtony od basu), siła; duchy (< 0,45) krótkie
B_BASS = [(0, 0, 1.0), (2, 0, 0.3), (3, 12, 0.6), (5, 0, 0.3), (7, 10, 0.55), (8, 0, 0.85), (10, 12, 0.6),
          (11, 0, 0.3), (13, 7, 0.55), (14, 10, 0.6)]


def song_b() -> np.ndarray:
    s = Song("b", 100, 32, swing=0.10)
    r = s.rng
    sections = ["A1", "A2", "B", "A3"]
    for sec_i, sec in enumerate(sections):
        prog = B_PROG_2 if sec == "B" else B_PROG
        for i, (chord, bass) in enumerate(prog):
            bar = sec_i * 8 + i
            for pos, iv, v in B_BASS:
                ghost = v < 0.45
                s.add("bass", finger_bass(r, bass + iv, 0.18 if ghost else 0.45, ghost), s.t(bar, pos), s.vel(v))
            # perkusja: stopa / werbel z duchami / hi-hat szesnastki
            for pos, v in [(0, 0.9), (7, 0.5), (10, 0.7)] + ([(15, 0.35)] if i % 2 else []):
                s.add("kick", soft_kick(r), s.t(bar, pos), s.vel(v))
            for pos in (4, 12):
                s.add("snare", snare(r), s.t(bar, pos), s.vel(0.75), pan=-0.1)
            for pos in (6, 9, 14):
                s.add("snare", snare(r, 0.15, True), s.t(bar, pos), s.vel(0.18), pan=-0.1)
            if sec != "A1" or i >= 4:
                for k in range(16):
                    op = k == 14 and i % 2 == 1
                    s.add("hat", hat(r, op), s.t(bar, k), s.vel(0.5 if k % 4 == 2 else (0.32 if k % 2 == 0 else 0.18)),
                          pan=0.35)
            # organy – akord na cały takt (cicho)
            s.add("organ", organ(r, chord, 16 * s.s16 + 0.15), s.t(bar, 0), 1.0, pan=0.1, hum=0.0)
            # chór – w A2 i A3 dwa takty na akord
            if sec in ("A2", "A3", "B") and i % 2 == 0:
                vow = "a" if sec != "B" else "o"
                for j, m in enumerate(chord[:3]):
                    v = formant_voice(32 * s.s16 + 0.6, midi_hz(m), r, vow, att=0.5, rel=0.9)
                    s.add("choir", v, s.t(bar, 0) + 0.02 * j, 0.33, pan=-0.4 + 0.4 * j, hum=0.0)
            if i == 0 and sec in ("A2", "A3"):
                s.add("bell", tube_bell(r, 72, 4.0), s.t(bar, 0), 0.4, 0.5)
    ir = room_ir(2.8, rng_for("hall_b"), damp=2200, size=1.8, pre=0.025)
    return s.mix({"bass": 0.33, "kick": 0.28, "snare": 0.24, "hat": 0.1, "organ": 0.14, "choir": 0.22, "bell": 0.15},
                 {"bass": 0.05, "kick": 0.04, "snare": 0.25, "hat": 0.1, "organ": 0.45, "choir": 0.6, "bell": 0.6}, ir)


SONGS = {"a": (song_a, "game_loop_a"), "b": (song_b, "game_loop_b")}


def main(argv: list[str]) -> None:
    prev = None
    if "--preview" in argv:
        prev = argv[argv.index("--preview") + 1]
        argv = [a for a in argv if a not in ("--preview", prev)]
    ids = [a for a in argv if not a.startswith("-")] or list(SONGS)
    for k in ids:
        fn, name = SONGS[k]
        x = fn()
        write_ogg(os.path.join(OUT, name + ".ogg"), x)
        print(f"{name}: {len(x) / SR:.1f} s, rms {20 * np.log10(np.sqrt((x ** 2).mean())):.1f} dBFS, "
              f"szczyt {20 * np.log10(np.abs(x).max()):.1f} dBFS")
        if prev:
            os.makedirs(prev, exist_ok=True)
            n = n_of(45.0)
            y = np.concatenate([x, x])[:n].copy()
            y[-n_of(2.0):] *= np.linspace(1, 0, n_of(2.0))[:, None]
            tmp = os.path.join(prev, f"_{k}.wav")
            write_wav(tmp, y)
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libmp3lame", "-q:a", "2",
                            os.path.join(prev, f"muzyka_{k.upper()}.mp3")], check=True)
            os.remove(tmp)


if __name__ == "__main__":
    main(sys.argv[1:])
