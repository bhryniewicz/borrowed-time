#!/usr/bin/env python3
"""Robocze dźwięki ekranu głównego „UNDEVIL INC.” (23.12.2026): sygnał startu gry i stempel tytułu – „między
korporacją a piekłem” (biuro: świetlówka, dzwonek recepcji, dalekopis, stempel w papier; pod spodem: niski dron,
daleki chór, metal, pogłos kamiennej hali). Czysta synteza (numpy + scipy), bez sampli.

  python3 tools/audio/gen_menu_sfx.py            # wszystko → assets/sfx/ui/*.wav
  python3 tools/audio/gen_menu_sfx.py --list     # lista id i opisów
  python3 tools/audio/gen_menu_sfx.py title_stamp_1

Format i normalizacja jak tools/audio/gen_ui_sfx.py (WAV 44,1 kHz 16 bit stereo, głośność krótkoterminowa TARGET_ST,
szczyt ≤ PEAK_MAX dBFS); miks ustawia `volume_db` w data/audio.json.

Oś czasu (zgrana z animacją – scripts/ui/main_menu_screen.gd, scripts/ui/menu_title.gd):
- menu_start_*: plik rusza z wejściem na ekran (0,00). Stempel uderza w T_HIT = LEAD_S menu (1,90) + (MenuTitle.HIT_AT
  − START_AT = 0,30) = 2,20 s. Narastanie urywa się CUT_S przed uderzeniem; po nim zostaje tylko gasnący pogłos hali
  (pod stemplem), plik kończy się w END_S.
- title_stamp_*: uderzenie w 0,00 s pliku (gra w chwili dobicia znaku); drugi, drobny akcent w BOUNCE_AT = zatrzymana
  klatka (LevelEnterStamp.HIT_STOP 0,08) + szczyt odskoku (ok. 0,4 × LIFT_S 0,2) = 0,16 s.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import (BAR, BELL, HANDBELL, PLATE, SR, bp, empty, env_ad, fade, formant_voice, hp, lp, modal,  # noqa: E402
                 n_of, noise, pink, place, reverb, rng_for, room_ir, soft_limit, st_loudness, strike, sweep_bp, t_of,
                 thump, to_st, write_wav)
from gen_ui_sfx import crackle, droplet, smooth_rand, swell  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sfx", "ui")
TARGET_ST = -18.0
PEAK_MAX = -1.0
MAX_LIMIT_DB = 3.0

T_HIT = 2.20      # chwila uderzenia stempla w pliku menu_start_* [s]
CUT_S = 0.035     # narastanie urywa się tyle przed uderzeniem
END_S = 4.0       # koniec pliku menu_start_* (ogon pogłosu wygaszony)
BOUNCE_AT = 0.16  # drugi akcent stempla (odskok znaku)

_IR: dict = {}


def ir(kind: str) -> np.ndarray:
    if kind not in _IR:
        r = rng_for("menu_ir_" + kind)
        _IR[kind] = {"desk": lambda: room_ir(0.35, r, damp=3200, size=0.35),
                     "office": lambda: room_ir(0.8, r, damp=3000, size=0.7),
                     "hall": lambda: room_ir(3.4, r, damp=1900, size=2.2, pre=0.03)}[kind]()
    return _IR[kind]


# =========================================================== klocki

def hum(n: int, rng, f0: float, harm, wob: float = 0.002) -> np.ndarray:
    """Przydźwięk sieci / silnika: kilka harmonicznych z wolnym dryfem fazy (bez gołej piły)."""
    t = t_of(n)
    out = np.zeros(n)
    for k, a in harm:
        f = f0 * k * (1 + wob * smooth_rand(n, rng, 3.0, -1.0, 1.0))
        out += a * np.sin(2 * np.pi * np.cumsum(f) / SR + rng.uniform(0, 6.28))
    return out


def cut_before(x: np.ndarray, at: float, rel: float = 0.03) -> np.ndarray:
    """Urywa sygnał w chwili `at` (krótkie zejście `rel` – bez trzasku)."""
    y = x.copy()
    e = n_of(at)
    r = n_of(rel)
    if e >= len(y):
        return y
    s = max(0, e - r)
    y[s:e] = (y[s:e].T * np.cos(np.linspace(0, np.pi / 2, e - s)) ** 2).T
    y[e:] = 0.0
    return y


def choir(rng, dur: float, notes, vowel: str = "o", att: float = 0.3, rel: float = 0.4) -> np.ndarray:
    """Daleki chór męski: kilka głosów na każdą nutę [Hz], lekko rozstrojonych."""
    out = np.zeros(n_of(dur))
    for f in notes:
        for d in (-0.006, 0.0, 0.007):
            out += formant_voice(dur, f * (1 + d + rng.uniform(-0.002, 0.002)), rng, vowel=vowel, vib=0.004,
                                 breath=0.05, att=att, rel=rel)
    return lp(out / (3 * len(notes)), 1800)


def drone(rng, dur: float, f0: float) -> np.ndarray:
    """Niski dron: prymy z dudnieniem + kwinta + mała sekunda u góry (napięcie), wolno falujący."""
    n = n_of(dur)
    t = t_of(n)
    out = np.zeros(n)
    for r, a in ((1.0, 1.0), (1.004, 0.8), (2.0, 0.5), (2.006, 0.35), (3.0, 0.22), (4.0, 0.1), (2.119, 0.16)):
        out += a * np.sin(2 * np.pi * f0 * r * t + rng.uniform(0, 6.28))
    out *= 0.8 + 0.2 * smooth_rand(n, rng, 2.0, 0.0, 1.0)
    out += 0.35 * lp(pink(n, rng), 140)
    return out / 2.5


def type_stroke(rng, heavy: float = 1.0) -> np.ndarray:
    """Jedno uderzenie czcionki dalekopisu: elektromagnes (niski stuk) + czcionka w wałek + brzęk mechanizmu."""
    dur = 0.11
    n = n_of(dur)
    x = 0.9 * thump(dur, rng.uniform(190, 230), 110, rng, body=0.05, noise_amt=0.7, nf=1500) * heavy
    x += 0.8 * strike(n, rng, bright=5200, dur=0.003)
    x += 0.35 * modal(dur, rng.uniform(1500, 1900), BAR[0][:4], [0.04, 0.025, 0.018, 0.012], BAR[2][:4], rng)
    x += 0.3 * bp(noise(n, rng), 1800, 5200) * env_ad(n, 0.001, 0.02)
    return x


# =========================================================== 1. sygnał startu

def s_menu_start_1(rng):
    """Puste biuro nocą: zapłon świetlówki i jej brzęczenie → rozstrojony dzwonek recepcji w kamiennej hali →
    spod spodu narasta niski dron z chórem, urwany tuż przed stemplem."""
    n = n_of(T_HIT)
    t = t_of(n)
    office = empty(T_HIT)
    # zapłon świetlówki: trzy szklane „tink” startera + migające brzęczenie, potem równy przydźwięk
    for at, f, g in ((0.03, 3900.0, 0.5), (0.13, 4300.0, 0.4), (0.21, 3600.0, 0.55)):
        tk = modal(0.09, f, [1.0, 1.52, 2.31], [0.05, 0.03, 0.02], [1.0, 0.5, 0.3], rng)
        tk += 0.6 * strike(n_of(0.09), rng, bright=8000, dur=0.002)
        office = place(office, tk, at, gain=g * 0.35, pan=-0.35)
    flick = np.ones(n)
    for a, b in ((0.0, 0.03), (0.07, 0.13), (0.16, 0.21)):
        flick[n_of(a):n_of(b)] = 0.0
    flick = lp(flick, 180)
    buzz = bp(noise(n, rng), 2600, 7000) * (0.55 + 0.45 * np.sin(2 * np.pi * 100 * t)) ** 2
    tube = 0.045 * buzz + 0.04 * hum(n, rng, 100.0, ((1, 1.0), (2, 0.6), (3, 0.45), (5, 0.25), (7, 0.12)))
    tube *= flick * (1.0 - 0.45 * np.clip((t - 0.3) / 0.5, 0, 1))  # po zapłonie cichnie do tła
    office = place(office, tube, 0.0, pan=-0.3)
    room = lp(pink(n, rng), 420) * 0.035 * np.clip(t / 0.25, 0, 1)
    office = place(office, room, 0.0)
    buf = reverb(office, ir("office"), wet=0.2, tail=False) * 2.2
    # dzwonek recepcji: dwa ciała o ćwierć tonu od siebie (dudni), tłuczek, długi pogłos hali
    bell = empty()
    for f, g, pan in ((1318.5, 1.0, 0.12), (1318.5 * 0.972, 0.55, 0.3)):
        b = modal(2.6, f, HANDBELL[0], [d * 1.25 for d in HANDBELL[1]], HANDBELL[2], rng, detune=0.002, drift=0.003)
        bell = place(bell, b, 0.0, gain=g, pan=pan)
    bell = place(bell, strike(n_of(0.05), rng, bright=6500, dur=0.003), 0.0, gain=0.6, pan=0.15)
    bell = place(bell, thump(0.08, 520, 300, rng, body=0.03, noise_amt=0.3, nf=2500), 0.0, gain=0.3, pan=0.15)
    buf = place(buf, reverb(bell, ir("hall"), wet=0.6), 0.52, gain=0.42)
    # narastanie: dron D1/D2 + chór D2, A2 i Es3 (tryton do A – niepokój), pasmo otwiera się ku końcowi
    d0, dd = 0.75, T_HIT - CUT_S - 0.75
    m = n_of(dd)
    k = np.linspace(0, 1, m)
    low = drone(rng, dd, 36.71) * k ** 2.2
    low += 0.7 * drone(rng, dd, 73.42) * k ** 2.8
    ch = choir(rng, dd, (73.42, 110.0, 155.56), vowel="o", att=dd * 0.9, rel=0.02) * k ** 1.8
    air = sweep_bp(pink(m, rng), 180, 1400, q=1.4, blocks=32) * k ** 3 * 0.25
    rise = cut_before(0.8 * low + 1.5 * ch + air, dd, rel=0.03)
    buf = place(buf, reverb(rise, ir("hall"), wet=0.2), d0, gain=2.0)
    return fade(buf[:n_of(END_S)], 0.004, 0.9)


def s_menu_start_2(rng):
    """Dalekopis wystukuje nagłówek zlecenia (silnik, czcionki, powrót karetki, dzwonek marginesu) → cisza →
    długi wdech wielkiej hali z dalekim chórem, urwany tuż przed stemplem."""
    tele = empty(T_HIT)
    # silnik dalekopisu: stuk przekaźnika, przydźwięk 50 Hz i szum przekładni; gaśnie po wierszu
    mlen = n_of(1.5)
    tm = t_of(mlen)
    me = np.clip(tm / 0.12, 0, 1) * np.clip((1.5 - tm) / 0.22, 0, 1)
    motor = 0.035 * hum(mlen, rng, 50.0, ((1, 0.4), (2, 1.0), (3, 0.5), (4, 0.4), (6, 0.25), (8, 0.15)), wob=0.004)
    motor += 0.05 * bp(noise(mlen, rng), 500, 1500) * (0.7 + 0.3 * np.sin(2 * np.pi * 25 * tm))
    tele = place(tele, motor * me, 0.0, pan=-0.1)
    tele = place(tele, thump(0.1, 300, 150, rng, body=0.04, noise_amt=0.6, nf=2000), 0.0, gain=0.4, pan=-0.1)
    # nagłówek: 14 znaków w nierównym rytmie (odstępy = spacje), karetka jedzie z lewej na prawo
    at = 0.16
    gaps = (0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
    for i, g in enumerate(gaps):
        at += 0.064 + (0.064 if g else 0.0) + rng.uniform(-0.006, 0.008)
        tele = place(tele, type_stroke(rng, heavy=rng.uniform(0.8, 1.1)), at, gain=rng.uniform(0.55, 0.75),
                     pan=-0.45 + 0.9 * i / len(gaps))
    # dzwonek marginesu i powrót karetki (terkot zębatki + dobicie o zderzak)
    at += 0.07
    ting = modal(0.5, 2350.0, [1.0, 2.41, 3.9], [0.4, 0.22, 0.12], [1.0, 0.35, 0.15], rng, drift=0.002)
    tele = place(tele, ting, at, gain=0.28, pan=0.4)
    cr = n_of(0.13)
    zip_ = sweep_bp(noise(cr, rng), 2800, 900, q=1.6, blocks=16) * swell(cr, 0.01, 0.02, 0.5)
    zip_ *= 0.5 + 0.5 * (np.sin(2 * np.pi * 140 * t_of(cr)) > 0)
    k = np.linspace(0, 1, cr)
    tele = place(tele, np.stack([zip_ * k, zip_ * (1 - k)], axis=1), at + 0.03, gain=0.5)
    tele = place(tele, thump(0.14, 240, 120, rng, body=0.07, noise_amt=0.7, nf=1600), at + 0.16, gain=0.5, pan=-0.45)
    buf = reverb(tele, ir("office"), wet=0.22, tail=True)
    # wdech hali: szeroki szum z pasmem idącym w górę + podziemne dudnienie + daleki chór na małej sekundzie
    d0 = 1.42
    dd = T_HIT - CUT_S - d0
    m = n_of(dd)
    k = np.linspace(0, 1, m)
    breath = sweep_bp(pink(m, rng), 140, 900, q=1.1, blocks=32) * smooth_rand(m, rng, 9, 0.7, 1.0)
    breath += 0.6 * lp(pink(m, rng), 110)
    breath *= np.sin(0.5 * np.pi * k) ** 2.2
    sub = drone(rng, dd, 32.7) * k ** 2
    ch = choir(rng, dd, (65.41, 69.3, 98.0), vowel="u", att=dd * 0.85, rel=0.02) * k ** 1.6
    rise = cut_before(0.9 * breath + 0.6 * sub + 1.3 * ch, dd, rel=0.03)
    buf = place(buf, reverb(rise, ir("hall"), wet=0.22), d0, gain=1.5)
    return fade(buf[:n_of(END_S)], 0.004, 0.9)


# =========================================================== 2. stempel tytułu

def office_hit(rng, f_body: float, f_desk: float, ink: float, spring: float) -> np.ndarray:
    """Biurowy atak: trzonek i guma w papier na blacie + sprężyna datownika + mokry tusz przy odrywaniu. Stereo."""
    dur = 0.5
    n = n_of(dur)
    x = 1.0 * thump(dur, f_body, f_body * 0.45, rng, body=0.17, noise_amt=0.55, nf=650)
    x += 0.5 * modal(dur, f_desk, [1.0, 1.72, 2.6, 3.9], [0.16, 0.1, 0.07, 0.045], [1.0, 0.5, 0.3, 0.15], rng)
    x += 0.9 * strike(n, rng, bright=4500, dur=0.005)
    x += 1.5 * bp(noise(n, rng), 650, 4200) * env_ad(n, 0.001, 0.05)  # plaśnięcie papieru
    x += 0.5 * hp(noise(n, rng), 3000) * env_ad(n, 0.0005, 0.02)  # trzask gumy o papier
    x += 0.5 * thump(dur, 430, 240, rng, body=0.05, noise_amt=0.6, nf=2400)  # klocek o blat
    buf = place(empty(), x, 0.0)
    # sprężyna mechanizmu: krótki, nieharmoniczny brzęk z opadającą wysokością
    sp = modal(0.3, 610.0, [1.0, 1.37, 2.08, 2.93, 3.71], [0.22, 0.18, 0.13, 0.09, 0.06], [1.0, 0.7, 0.5, 0.3, 0.2],
               rng, detune=0.01, drift=0.05)
    buf = place(buf, hp(sp, 400), 0.006, gain=0.22 * spring, pan=0.2)
    # tusz: lepki „cmok” + krople
    m = n_of(0.06)
    sq = sweep_bp(noise(m, rng), 800, 3600, q=3.0, blocks=12) * swell(m, 0.004, 0.02, 0.3)
    sq *= 0.6 + 0.4 * np.sin(2 * np.pi * 90 * t_of(m) + rng.uniform(0, 6.28))
    buf = place(buf, sq, BOUNCE_AT - 0.03, gain=0.5 * ink, pan=0.1)
    buf = place(buf, droplet(rng, 650, 1400, 0.016), BOUNCE_AT + 0.01, gain=0.15 * ink, pan=-0.15)
    buf = place(buf, droplet(rng, 800, 1700, 0.012), BOUNCE_AT + 0.05, gain=0.1 * ink, pan=0.25)
    return reverb(buf, ir("desk"), wet=0.14)


def s_title_stamp_1(rng):
    """Stempel firmowy: biurowe uderzenie w papier + piekielny ogon – podziemny cios, żelazna płyta, hala, pół tonu
    chóru. Drugi, drobny akcent przy odskoku znaku."""
    buf = place(empty(), office_hit(rng, 142.0, 205.0, ink=1.0, spring=1.0), 0.0, gain=1.0)
    # ogon: cios pod podłogą, rezonans żelaza (z dryfem w dół), chór na małej sekundzie
    dur = 1.5
    n = n_of(dur)
    low = 1.0 * thump(dur, 92, 34, rng, body=0.85, noise_amt=0.45, nf=380)
    low = np.tanh(low * 1.3) / 1.3
    iron = modal(dur, 98.0, PLATE[0][:8], [d * 1.9 for d in PLATE[1][:8]], PLATE[2][:8], rng, detune=0.004,
                 drift=0.02)
    iron += 0.5 * modal(dur, 261.0, BAR[0][:4], [0.9, 0.5, 0.3, 0.2], BAR[2][:4], rng, drift=0.01)
    ch = choir(rng, 1.3, (73.42, 77.78), vowel="o", att=0.05, rel=1.0) * np.exp(-t_of(n_of(1.3)) / 0.5)
    tail = np.zeros(n)
    tail += 0.8 * low + 0.45 * iron
    tail[:len(ch)] += 0.9 * ch
    crack = bp(noise(n, rng), 450, 2600) * env_ad(n, 0.001, 0.1)
    tail += 0.6 * crack
    buf = place(buf, reverb(tail, ir("hall"), wet=0.36), 0.0, gain=0.6)
    # drugi akcent: znak odskakuje – cichy stuk drewna i echo ciosu
    b2 = thump(0.25, 180, 80, rng, body=0.1, noise_amt=0.6, nf=900)
    b2 += 0.4 * bp(noise(n_of(0.25), rng), 700, 2800) * env_ad(n_of(0.25), 0.001, 0.025)
    buf = place(buf, reverb(b2, ir("hall"), wet=0.25), BOUNCE_AT, gain=0.22, pan=-0.1)
    return buf


def s_title_stamp_2(rng):
    """Prasa pieczętna: niższy, cięższy cios, więcej żelaza (kowadło, drgnięcie łańcucha), pedał organów zamiast
    chóru, dłuższy ogon i więcej tuszu."""
    buf = place(empty(), office_hit(rng, 120.0, 176.0, ink=1.35, spring=0.6), 0.0, gain=0.9)
    dur = 2.0
    n = n_of(dur)
    t = t_of(n)
    low = 1.0 * thump(dur, 78, 29, rng, body=1.1, noise_amt=0.5, nf=320)
    low = np.tanh(low * 1.5) / 1.5
    anvil = modal(dur, 186.0, BAR[0], [1.6, 1.0, 0.6, 0.35, 0.2], [1.0, 0.6, 0.4, 0.25, 0.12], rng, detune=0.003,
                  drift=0.008)
    plate = modal(dur, 71.0, PLATE[0][:8], [d * 2.2 for d in PLATE[1][:8]], PLATE[2][:8], rng, detune=0.004,
                  drift=0.02)
    gong = modal(dur, 55.0, BELL[0][:7], [d * 0.45 for d in BELL[1][:7]], BELL[2][:7], rng, drift=0.004)
    organ = np.zeros(n)
    for r, a in ((1.0, 1.0), (2.0, 0.6), (3.0, 0.3), (4.0, 0.18), (2.119, 0.2)):
        organ += a * np.sin(2 * np.pi * 36.71 * r * t + rng.uniform(0, 6.28))
    organ *= (1 - np.exp(-t / 0.03)) * np.exp(-t / 0.55) / 2.0
    tail = 0.8 * low + 0.5 * anvil + 0.35 * plate + 0.25 * gong + 0.45 * organ
    tail += 0.4 * bp(noise(n, rng), 400, 2400) * env_ad(n, 0.001, 0.12)
    buf = place(buf, reverb(tail, ir("hall"), wet=0.42), 0.0, gain=0.62)
    # łańcuch: kilka ogniw drga po ciosie
    for i in range(5):
        lk = modal(0.2, rng.uniform(1700, 3000), [1.0, 1.47, 2.09, 2.56], [0.12, 0.09, 0.07, 0.05],
                   [1.0, 0.6, 0.5, 0.3], rng, detune=0.004)
        buf = place(buf, lk, 0.05 + 0.04 * i + rng.uniform(-0.01, 0.01), gain=0.05 * (1 - 0.15 * i),
                    pan=rng.uniform(0.2, 0.6))
    b2 = thump(0.3, 150, 62, rng, body=0.14, noise_amt=0.6, nf=800)
    b2 += 0.3 * modal(0.3, 186.0, BAR[0][:3], [0.2, 0.12, 0.08], BAR[2][:3], rng)
    buf = place(buf, reverb(b2, ir("hall"), wet=0.28), BOUNCE_AT, gain=0.26, pan=0.1)
    # pył z sufitu
    m = n_of(0.9)
    dust = hp(pink(m, rng), 2800) * env_ad(m, 0.06, 0.8) * smooth_rand(m, rng, 35, 0.3, 1.0)
    dust += 0.6 * crackle(m, rng, 120 * np.exp(-t_of(m) / 0.3), 1800, 7000, grain=0.003)
    buf = place(buf, dust, 0.06, gain=0.05, pan=-0.3)
    return buf


SOUNDS = {
    "menu_start_1": (s_menu_start_1, "start gry: świetlówka → dzwonek recepcji w hali → narastający dron z chórem"),
    "menu_start_2": (s_menu_start_2, "start gry: dalekopis wystukuje nagłówek → cisza → wdech wielkiej hali"),
    "title_stamp_1": (s_title_stamp_1, "stempel tytułu: papier i tusz + podziemny cios, żelazo, pół tonu chóru"),
    "title_stamp_2": (s_title_stamp_2, "stempel tytułu: prasa pieczętna – cięższy, kowadło, łańcuch, pedał organów"),
}

LOUD: dict = {}


def trim_tail(x: np.ndarray, floor_db: float = -66.0) -> np.ndarray:
    a = np.abs(x).max(axis=1)
    above = np.nonzero(a > 10 ** (floor_db / 20))[0]
    end = min(len(x), (above[-1] if len(above) else 0) + n_of(0.05))
    return fade(x[:end], 0.0, min(0.05, end / SR / 4))


def render(sid: str) -> np.ndarray:
    x = SOUNDS[sid][0](rng_for(sid))
    x = to_st(x) if x.ndim == 1 else x
    x = fade(trim_tail(hp(x, 28)), 0.0007, 0.0)
    g_loud = 10 ** ((TARGET_ST - st_loudness(x)) / 20)
    g_peak = 10 ** ((PEAK_MAX + MAX_LIMIT_DB) / 20) / (np.abs(x).max() + 1e-12)
    y = x * min(g_loud, g_peak)
    lim = 10 ** (PEAK_MAX / 20)
    if np.abs(y).max() > lim:
        y = soft_limit(y, lim)
    LOUD[sid] = st_loudness(y)
    return y


def main(argv: list[str]) -> None:
    if "--list" in argv:
        for k, (_, d) in SOUNDS.items():
            print(f"{k:18s} {d}")
        return
    ids = [a for a in argv if not a.startswith("-")] or list(SOUNDS)
    for sid in ids:
        x = render(sid)
        write_wav(os.path.join(OUT, sid + ".wav"), x)
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        print(f"{sid:18s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {LOUD[sid]:6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
