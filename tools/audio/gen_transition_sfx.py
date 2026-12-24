#!/usr/bin/env python3
"""Dźwięki przejść między ekranami (24.12.2026, SceneTransition3D): stempel z teczką, brama lochu, winda. Czysta synteza.

  python3 tools/audio/gen_transition_sfx.py            # wszystko → assets/sfx/ui/*.wav
  python3 tools/audio/gen_transition_sfx.py --list     # lista id i opisów

Format i normalizacja jak tools/audio/gen_ui_sfx.py; miks ustawia `volume_db` w data/audio.json.

Oś czasu (klatki 30/s z data/assets.json, stałe w scene_transition_3d.gd; 0,00 = chwila zagrania):
- transition_stamp_hit – uderzenie stempla (klatka 10). Okładka rusza w FLIP_AT, zatrzask w CLOSE_AT (kl. 23).
- transition_stamp_open – podmiana ekranu: okładka odwija się po OPEN_AT, papier kładzie się w LAND_AT.
- transition_portcullis_drop – start: łańcuch puszcza, brona leci w prowadnicach do SLAM_AT (klatka 7).
- transition_portcullis_slam – kolce wbijają się w kamień, krata i łańcuchy dzwonią.
- transition_portcullis_raise – podmiana ekranu: kołowrót szarpie kratę w górę, zapadka w chwilach NOTCHES, żar z dołu.
Winda (nieużywana w grze od 24.12.2026, zastąpiła ją brama):
- transition_lift_gate – start: krata sunie i trzaska w GATE_HIT (klatka 8).
- transition_lift_ride – trzask kraty: szarpnięcie, silnik i łańcuch do podmiany ekranu, dalej gaśnie pod następnym.
- transition_lift_arrive – podmiana ekranu: hamowanie, stuk zatrzymania w STOP_AT (klatka 25), krata odsuwa się.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_ui_sfx as ui  # noqa: E402
from dsp import (BAR, PLATE, SR, bp, empty, env_ad, hp, lp, modal, n_of, noise, pink, place, reverb,  # noqa: E402
                 room_ir, rng_for, strike, sweep_bp, t_of, thump, write_wav)

FLIP_AT, CLOSE_AT = 0.22, 0.50
OPEN_AT, LAND_AT = 0.10, 0.42
GATE_HIT = 0.27
STOP_AT = 0.30
SLAM_AT = 0.235
NOTCHES = [0.0, 0.07, 0.15, 0.23, 0.31]

_IR: dict = {}


def ir(kind: str) -> np.ndarray:
    if kind not in _IR:
        r = rng_for("trans_ir_" + kind)
        _IR[kind] = {"room": lambda: room_ir(0.8, r, damp=2600, size=0.7),
                     "shaft": lambda: room_ir(2.2, r, damp=1900, size=1.7, pre=0.02)}[kind]()
    return _IR[kind]


def ring(dur: float, f0: float, kind, k: float, rng) -> np.ndarray:
    """Metal z proporcji dsp (BAR / PLATE), wybrzmienie skrócone k razy."""
    return modal(dur, f0, kind[0], [d * k for d in kind[1]], kind[2], rng)


def flap(rng, dur: float, up: bool) -> np.ndarray:
    """Tektura przewijana przez biurko: szum papieru z falowaniem i kilka trzasków."""
    n = n_of(dur)
    e = ui.swell(n, 0.03, 0.06, 0.6 if up else 0.4)
    x = sweep_bp(pink(n, rng), 420 if up else 900, 1500 if up else 480, q=1.4, blocks=24) * e
    x = x * (0.7 + 0.3 * ui.smooth_rand(n, rng, 28.0)) + 0.5 * ui.crackle(n, rng, 90.0, 900, 4200) * e
    return x


def s_stamp_hit(rng):
    buf = place(empty(), ui.s_stamp(rng, f_body=112.0, f_desk=165.0, ink=1.1)[: n_of(0.9)], 0.0, gain=1.0)
    n = n_of(0.5)
    buf = place(buf, thump(0.5, 74, 38, rng, body=0.22, noise_amt=0.2, nf=300), 0.0, gain=0.9)      # biurko
    buf = place(buf, ring(0.4, 640, PLATE, 0.25, rng), 0.004, gain=0.07)
    buf = place(buf, flap(rng, CLOSE_AT - FLIP_AT, True), FLIP_AT, gain=0.5, pan=-0.25)
    clap = thump(0.4, 135, 62, rng, body=0.1, noise_amt=0.8, nf=1100) + 0.9 * bp(noise(n_of(0.4), rng), 380, 2300) \
        * env_ad(n_of(0.4), 0.001, 0.05)
    buf = place(buf, clap, CLOSE_AT, gain=0.62, pan=0.1)
    buf = place(buf, bp(pink(n, rng), 200, 900) * env_ad(n, 0.02, 0.18), CLOSE_AT + 0.02, gain=0.1)  # podmuch
    return reverb(buf, ir("room"), wet=0.16)


def s_stamp_open(rng):
    buf = place(empty(), flap(rng, LAND_AT - OPEN_AT, False), OPEN_AT, gain=0.8, pan=0.2)
    land = 0.5 * thump(0.25, 120, 70, rng, body=0.06, noise_amt=0.9, nf=900)
    land += 0.5 * bp(noise(len(land), rng), 500, 2400) * env_ad(len(land), 0.002, 0.04)
    return reverb(place(buf, land, LAND_AT, gain=0.7, pan=-0.3), ir("room"), wet=0.14)


def rattle(rng, dur: float, r0: float, r1: float) -> np.ndarray:
    """Nożycowa krata: coraz gęstsze / rzadsze stuki ogniw i zgrzyt szyny."""
    buf, at = empty(), 0.0
    while at < dur - 0.02:
        k = at / dur
        ping = ring(0.16, rng.uniform(420, 1000), BAR, 0.14, rng)
        buf = place(buf, ping + 0.6 * strike(len(ping), rng, bright=3800, dur=0.003), at, gain=rng.uniform(0.25, 0.6),
                    pan=rng.uniform(-0.5, 0.5))
        at += 1.0 / (r0 + (r1 - r0) * k) * rng.uniform(0.7, 1.3)
    n = n_of(dur)
    sc = sweep_bp(noise(n, rng), 1300, 2300, q=5.0, blocks=24) * (0.5 + 0.5 * ui.smooth_rand(n, rng, 45.0))
    return place(buf, sc * ui.swell(n, 0.03, 0.05, 0.6), 0.0, gain=0.35)


def clang(rng, f0: float, dur: float = 0.9) -> np.ndarray:
    x = ring(dur, f0, PLATE, 0.8, rng) * 0.4
    x += 0.8 * ring(dur, f0 * 2.37, BAR, 0.4, rng) * 0.6
    x = 0.55 * x + 0.9 * strike(len(x), rng, bright=3000, dur=0.005)
    return x + 0.9 * thump(dur, 120, 52, rng, body=0.14, nf=700)


def s_lift_gate(rng):
    return reverb(rattle(rng, GATE_HIT, 26, 52), ir("shaft"), wet=0.2)


def motor(rng, dur: float, f0: float, f1: float) -> np.ndarray:
    n = n_of(dur)
    k = np.linspace(0, 1, n)
    f = (f0 + (f1 - f0) * k) * (1 + 0.012 * ui.smooth_rand(n, rng, 9.0, -1, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(a * np.sin(h * ph + rng.uniform(0, 6.28)) for h, a in [(1, 1), (2, 0.6), (3, 0.4), (5, 0.22), (8, 0.12)])
    x = x * (0.75 + 0.25 * np.sin(2 * np.pi * 11.5 * t_of(n)))
    return x + 1.2 * lp(pink(n, rng), 420)


def chain(rng, dur: float, rate: float) -> np.ndarray:
    buf, i = empty(), 0
    while i / rate < dur - 0.05:
        p = ring(0.12, 640 if i % 2 else 500, BAR, 0.1, rng)
        buf = place(buf, p + 0.5 * strike(len(p), rng, bright=3200, dur=0.003), i / rate + rng.uniform(0, 0.012),
                    gain=rng.uniform(0.5, 0.9), pan=0.3 if i % 2 else -0.3)
        i += 1
    return buf


def s_lift_ride(rng):
    buf = place(empty(), clang(rng, 210), 0.0, gain=0.85)
    d = 0.85
    n = n_of(d)
    env = np.interp(np.linspace(0, d, n), [0, 0.06, 0.2, 0.34, d], [0, 0.3, 1, 0.9, 0])
    buf = place(buf, motor(rng, d, 46, 62) * env, 0.02, gain=0.3)
    groan = sweep_bp(noise(n, rng), 260, 520, q=9.0, blocks=32) * env
    buf = place(buf, groan, 0.05, gain=0.5, pan=0.15)
    buf = place(buf, chain(rng, 0.5, 17.0), 0.09, gain=0.32)
    return reverb(buf, ir("shaft"), wet=0.26)


def s_lift_arrive(rng):
    n = n_of(STOP_AT + 0.04)
    k = np.linspace(1, 0, n)
    buf = place(empty(), motor(rng, STOP_AT + 0.04, 60, 34) * k ** 0.6, 0.0, gain=0.3)
    buf = place(buf, chain(rng, STOP_AT, 13.0), 0.0, gain=0.28)
    brake = hp(sweep_bp(noise(n, rng), 1500, 820, q=11.0, blocks=24), 400) * ui.swell(n, 0.05, 0.03, 0.7)
    buf = place(buf, brake, 0.0, gain=0.3, pan=-0.2)
    buf = place(buf, clang(rng, 132, 1.1), STOP_AT, gain=0.9)                       # stuk zatrzymania
    buf = place(buf, thump(0.6, 66, 34, rng, body=0.25, noise_amt=0.2, nf=260), STOP_AT, gain=0.8)
    buf = place(buf, rattle(rng, 0.26, 46, 24), STOP_AT + 0.03, gain=0.55)          # krata się odsuwa
    return reverb(buf, ir("shaft"), wet=0.24)


def s_portcullis_drop(rng):
    buf = place(empty(), clang(rng, 300, 0.4), 0.0, gain=0.3)                       # puszczona zapadka
    buf = place(buf, chain(rng, SLAM_AT + 0.05, 34.0), 0.01, gain=0.5)
    n = n_of(SLAM_AT)
    rush = sweep_bp(pink(n, rng), 260, 900, q=1.6, blocks=24) * np.linspace(0, 1, n) ** 1.6
    scrape = sweep_bp(noise(n, rng), 900, 2100, q=6.0, blocks=24) * np.linspace(0.1, 1, n) ** 2
    buf = place(place(buf, rush, 0.0, gain=0.8), scrape, 0.0, gain=0.3, pan=0.2)
    return reverb(buf, ir("shaft"), wet=0.2)


def s_portcullis_slam(rng):
    buf = place(empty(), thump(0.9, 88, 30, rng, body=0.32, noise_amt=0.35, nf=320), 0.0, gain=1.2)
    buf = place(buf, clang(rng, 118, 1.3), 0.0, gain=0.75)
    for i in range(6):                                                              # groty jeden po drugim
        at, d = 0.004 * i + rng.uniform(0, 0.006), 0.22
        hit = 0.7 * strike(n_of(d), rng, bright=2400, dur=0.006) + 0.35 * ring(d, rng.uniform(330, 620), BAR, 0.16, rng)
        buf = place(buf, hit, at, gain=0.4, pan=(i - 2.5) / 4)
    grit = ui.crackle(n_of(0.35), rng, 160.0, 500, 2600) * env_ad(n_of(0.35), 0.002, 0.12)  # okruchy kamienia
    buf = place(buf, grit, 0.02, gain=0.35)
    buf = place(buf, chain(rng, 0.4, 19.0), 0.06, gain=0.22)
    return reverb(buf, ir("shaft"), wet=0.28)


def s_portcullis_raise(rng):
    d = 0.46
    n = n_of(d)
    buf = empty()
    for i, at in enumerate(NOTCHES):                                                # zapadka kołowrotu
        k = thump(0.2, 150 - 8 * i, 80, rng, body=0.06, noise_amt=0.7, nf=900)
        k = 0.8 * k + 0.5 * ring(0.2, 380 + 24 * i, BAR, 0.14, rng) + 0.6 * strike(len(k), rng, bright=2600, dur=0.004)
        buf = place(buf, k, at, gain=0.75, pan=-0.25)
    e = ui.swell(n, 0.02, 0.1, 0.45)
    pull = 0.45 + 0.55 * np.abs(np.sin(np.pi * t_of(n) / 0.078))                    # szarpnięcia w takt zapadki
    groan = sweep_bp(noise(n, rng), 330, 610, q=12.0, blocks=32) + 0.5 * sweep_bp(noise(n, rng), 1150, 1700, q=14.0, blocks=32)
    buf = place(buf, groan * e * pull, 0.0, gain=0.75, pan=0.15)
    buf = place(buf, chain(rng, d, 26.0), 0.01, gain=0.4)
    m = n_of(0.95)
    buf = place(buf, lp(pink(m, rng), 260) * ui.swell(m, 0.1, 0.4, 0.45), 0.05, gain=1.1)   # oddech z dołu schodów
    return reverb(buf, ir("shaft"), wet=0.3)


SOUNDS = {
    "transition_stamp_hit": (s_stamp_hit, "stempel w papier i biurko (0,00), okładka teczki zatrzaskuje się (0,50)"),
    "transition_stamp_open": (s_stamp_open, "teczka się otwiera, papier kładzie się (0,42)"),
    "transition_portcullis_drop": (s_portcullis_drop, "łańcuch puszcza, brona leci w dół (uderzenie gra …_slam)"),
    "transition_portcullis_slam": (s_portcullis_slam, "kolce wbijają się w kamienny próg (0,00), łańcuchy dzwonią"),
    "transition_portcullis_raise": (s_portcullis_raise, "kołowrót i łańcuch podnoszą kratę (zapadki 0,00–0,31)"),
    "transition_lift_gate": (s_lift_gate, "krata windy sunie i zgrzyta (trzask gra transition_lift_ride)"),
    "transition_lift_ride": (s_lift_ride, "trzask kraty (0,00), silnik, łańcuch i jęk szybu"),
    "transition_lift_arrive": (s_lift_arrive, "hamowanie, stuk zatrzymania (0,30), krata się odsuwa"),
}


def main(argv: list[str]) -> None:
    if "--list" in argv:
        for k, (_, d) in SOUNDS.items():
            print(f"{k:28s} {d}")
        return
    ui.SOUNDS.update(SOUNDS)
    for sid in [a for a in argv if not a.startswith("-")] or list(SOUNDS):
        x = ui.render(sid)
        write_wav(os.path.join(ui.OUT, sid + ".wav"), x)
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        print(f"{sid:24s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {ui.LOUD[sid]:6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
