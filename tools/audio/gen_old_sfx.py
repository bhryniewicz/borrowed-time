#!/usr/bin/env python3
"""Robocze „starodawne” dźwięki ekranów (23.12.2026, decyzja autora: bulgot, kucie, stempel – bardziej starodawne;
bulgot Alembiku może być bardziej syntetyczny) oraz „Wizyta kontrolera” na automacie. Stara kancelaria, kuźnia
i pracownia alchemika w kamiennym pomieszczeniu: drewno, żelazo, mosiądz, skóra, papier czerpany, szkło, organy.
Czysta synteza (numpy + scipy), bez sampli.

  python3 tools/audio/gen_old_sfx.py            # wszystko → assets/sfx/ui/*.wav
  python3 tools/audio/gen_old_sfx.py --list     # lista id i opisów
  python3 tools/audio/gen_old_sfx.py stamp_hit_1 alembic_win_3

Format i normalizacja jak tools/audio/gen_ui_sfx.py (WAV 44,1 kHz 16 bit stereo, głośność krótkoterminowa TARGET_ST,
szczyt ≤ PEAK_MAX dBFS); miks ustawia `volume_db` w data/audio.json. `alembic_bubble_loop` to pętla bez szwu
(import: edit/loop_mode=2).

Zgranie z animacją:
- stamp_hit_1/2: uderzenie od 0,00 s (zastępują pliki z gen_ui_sfx.py – tamte leżą w assets/sfx/_nieuzywane/).
- alembic_win_1/2/3 (AlembicWinFx.SND_HIT, puszczane SND_LEAD przed trafieniem): trafienie w WIN_AT = 0,20 / 0,20 /
  0,50 s pliku, przed nim wzbierający bulgot; najlepsza ma drugi brzęk WIN_SECOND = 0,34 s po trafieniu (drugi błysk).
- alembic_bubble: pojedynczy bąbel – kod gra go kilka razy coraz wyżej w napięciu przed wydobyciem (SND_TICK).
- alembic_fly: lot ikony 0,38 s (FLY_S); alembic_land: stuk o kamienną tabliczkę od 0,00 s.
- crystal_insert: kamień siada w oprawie 0,03 s, łapy zatrzaskują się w CLAW_AT = 0,09 s.
- forge_build: dwa uderzenia młota 0,00 i 0,34 s, łańcuch 0,62 s. forge_dismantle: zgrzyt 0,00 s, upadek 0,30 s.
- controller_alarm: narasta od 0,00 do ok. 1,2 s (syrena na korbę + dzwonek alarmowy).
- controller_sting_1/2: uderzenie 0,00 s (wybuch), akcent w STING_ACCENT = 0,57 s (stempel „KONTROLA” gra kod –
  `stamp_hit`; w pliku wchodzi wtedy druga nuta i dzwon), dalej opadająca fraza. Bez własnego stempla w pliku.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import (BAR, BELL, PLATE, SR, bp, empty, env_ad, fade, hp, lp, midi_hz, modal, n_of, noise,  # noqa: E402
                 pink, place, reverb, rng_for, room_ir, soft_limit, st_loudness, strike, sweep_bp, t_of, thump, to_st,
                 write_wav)
from gen_ui_sfx import droplet, smooth_rand, swell  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sfx", "ui")
TARGET_ST = -18.0
PEAK_MAX = -1.0
MAX_LIMIT_DB = 3.0
LOOPS = ("alembic_bubble_loop",)

WIN_AT = (0.20, 0.20, 0.50)
WIN_SECOND = 0.34
CLAW_AT = 0.09
STING_ACCENT = 0.57  # ControllerVisitFx.FLY_S: wybuch → stempel „KONTROLA” (kod gra wtedy `stamp_hit`)

_IR: dict = {}


def ir(kind: str) -> np.ndarray:
    if kind not in _IR:
        r = rng_for("old_ir_" + kind)
        _IR[kind] = {"desk": lambda: room_ir(0.4, r, damp=2600, size=0.4),
                     "stone": lambda: room_ir(1.1, r, damp=2200, size=1.0),
                     "vault": lambda: room_ir(2.2, r, damp=1900, size=1.6, pre=0.02)}[kind]()
    return _IR[kind]


def lp_st(x: np.ndarray, f: float) -> np.ndarray:
    return np.stack([lp(x[:, 0], f), lp(x[:, 1], f)], axis=1)


# =========================================================== klocki

GLASS = ([1.0, 2.32, 4.25, 6.63, 9.38], [1.0, 0.7, 0.45, 0.3, 0.2], [1.0, 0.55, 0.35, 0.2, 0.1])  # kielich / kryształ


def creak(rng, dur: float, f0: float, f1: float, rough: float = 55.0) -> np.ndarray:
    """Skrzyp drewna / zgrzyt żelaza: wąskie pasmo o wędrującej wysokości, rwane (tarcie poślizgowe)."""
    n = n_of(dur)
    x = sweep_bp(noise(n, rng), f0, f1, q=7.0, blocks=20) * 3.0
    x += 0.5 * sweep_bp(noise(n, rng), f0 * 2.02, f1 * 2.02, q=6.0, blocks=20) * 3.0
    gate = smooth_rand(n, rng, rough, 0.0, 1.0)
    return x * (0.25 + 0.75 * (gate > 0.42)) * swell(n, 0.01, dur * 0.3, 0.4)


def chain(rng, dur: float, links: int, f_lo: float = 900.0, f_hi: float = 2400.0) -> np.ndarray:
    """Ciężki łańcuch: nieregularne, ciemne brzęki ogniw, gęste na początku."""
    out = np.zeros(n_of(dur))
    for _ in range(links):
        at = dur * 0.8 * rng.uniform(0, 1) ** 1.7
        f = rng.uniform(f_lo, f_hi)
        d = rng.uniform(0.06, 0.16)
        lk = modal(0.22, f, [1.0, 1.47, 2.09, 2.56, 3.3], [d, d * 0.8, d * 0.6, d * 0.5, d * 0.35],
                   [1.0, 0.6, 0.5, 0.3, 0.2], rng, detune=0.006)
        lk += 0.5 * strike(n_of(0.22), rng, bright=5000, dur=0.002)
        s = n_of(at)
        e = min(len(out), s + len(lk))
        out[s:e] += lk[:e - s] * rng.uniform(0.4, 1.0) * (1 - 0.6 * at / dur)
    return out


def hammer(rng, f_ring: float = 1180.0, weight: float = 1.0, ring: float = 1.0) -> np.ndarray:
    """Młot w kowadło: tępy cios + jasne dzwonienie kowadła (dwa bliskie tony – dudni) + odbicie młota."""
    dur = 1.1
    n = n_of(dur)
    x = 0.9 * weight * thump(dur, 210, 82, rng, body=0.12, noise_amt=0.7, nf=1500)
    x += 1.0 * strike(n, rng, bright=7000, dur=0.003)
    x += 0.5 * bp(noise(n, rng), 1500, 6000) * env_ad(n, 0.0005, 0.03)
    for f, a in ((f_ring, 1.0), (f_ring * 1.013, 0.7)):
        x += 0.3 * ring * a * modal(dur, f, [1.0, 2.71, 4.3, 5.2], [0.9, 0.5, 0.3, 0.2], [1.0, 0.45, 0.2, 0.12], rng,
                                    detune=0.001, drift=0.002)
    reb = n_of(0.075)  # młot odbija się raz od lica kowadła
    x[reb:reb + n_of(0.03)] += 0.35 * strike(n_of(0.03), rng, bright=6000, dur=0.002)
    return x


def bubble(rng, f: float, dur: float = 0.07, rise: float = 1.5, glass: float = 0.25) -> np.ndarray:
    """Jeden bąbel (syntetyczny): sinus o rosnącej wysokości z miękkim atakiem + lekka modulacja pierścieniowa
    („alchemiczny prąd”) + rezonans szkła. Ciemny i miękki – bez gołych fal prostokątnych."""
    n = n_of(dur)
    k = np.linspace(0, 1, n)
    fr = f * (1 + (rise - 1) * k ** 1.6)
    ph = 2 * np.pi * np.cumsum(fr) / SR
    x = np.sin(ph) * np.sin(np.pi * k ** 0.5) ** 1.5 * np.exp(-2.5 * k)
    x *= 1.0 + 0.35 * np.sin(2 * np.pi * rng.uniform(55, 95) * t_of(n) + rng.uniform(0, 6.28))
    x += glass * np.sin(2.32 * ph + 1.0) * np.exp(-6 * k) * np.sin(np.pi * k) ** 2
    return x


def bubbling(rng, dur: float, rate, f_lo: float, f_hi, pan_w: float = 0.5) -> np.ndarray:
    """Bulgot: bąble w losowych chwilach (gęstość `rate` [1/s], stała albo tablica), wysokość f_lo…f_hi. Stereo."""
    n = n_of(dur)
    rate = np.broadcast_to(np.asarray(rate, dtype=float), (n,))
    f_hi = np.broadcast_to(np.asarray(f_hi, dtype=float), (n,))
    buf = empty(dur)
    for s in np.nonzero(rng.random(n) < rate / SR)[0]:
        f = f_lo * (f_hi[s] / f_lo) ** rng.uniform(0, 1)
        b = bubble(rng, f, dur=rng.uniform(0.035, 0.11) * (600 / f) ** 0.3, rise=rng.uniform(1.25, 1.9))
        buf = place(buf, b, s / SR, gain=rng.uniform(0.35, 1.0), pan=rng.uniform(-pan_w, pan_w))
    return buf[:n]


def crystal(rng, f: float, dur: float = 1.2, dec: float = 1.0) -> np.ndarray:
    """Brzęk kryształu: szklane, nieharmoniczne składowe z dudnieniem + twardy, krótki atak."""
    x = modal(dur, f, GLASS[0], [d * dec for d in GLASS[1]], GLASS[2], rng, detune=0.003, drift=0.001)
    x += 0.5 * modal(dur, f * 1.008, GLASS[0][:3], [d * dec * 0.8 for d in GLASS[1][:3]], GLASS[2][:3], rng)
    x += 0.5 * hp(strike(n_of(dur), rng, bright=9000, dur=0.0015), 2000)
    return x


def pipe(rng, f, dur: float, att: float = 0.07, rel: float = 0.25, reed: float = 0.0, sag: float = 0.0) -> np.ndarray:
    """Piszczałka starych organów: kilka rozstrojonych rzędów harmonicznych, „chuff” powietrza na wejściu, miech
    faluje; `reed` > 0 – ostrzejszy języczek (dęte); `sag` – wysokość opada pod koniec (miech siada)."""
    n = n_of(dur)
    t = t_of(n)
    k = t / dur
    out = np.zeros(n)
    harm = ((1, 1.0), (2, 0.55), (3, 0.3 + 0.4 * reed), (4, 0.18 + 0.3 * reed), (5, 0.08 + 0.3 * reed),
            (6, 0.05 + 0.2 * reed), (8, 0.03 + 0.1 * reed))
    for det in (-0.007, 0.0, 0.009):
        fm = f * (1 + det + rng.uniform(-0.002, 0.002)) * (1 - sag * k ** 3)
        fm = fm * (1 + 0.003 * np.sin(2 * np.pi * rng.uniform(3.5, 5.0) * t + rng.uniform(0, 6.28)))
        ph = 2 * np.pi * np.cumsum(fm) / SR
        for h, a in harm:
            out += a * np.sin(h * ph + rng.uniform(0, 6.28))
    out /= 3.0
    chuff = bp(noise(n, rng), f * 1.5, f * 5) * env_ad(n, 0.004, 0.09) * 0.5
    wind = bp(noise(n, rng), 400, 2500) * 0.04
    e = np.ones(n)
    na, nr = n_of(att), n_of(min(rel, dur * 0.6))
    e[:na] = np.sin(np.linspace(0, np.pi / 2, na)) ** 2
    e[-nr:] *= np.cos(np.linspace(0, np.pi / 2, nr)) ** 2
    e *= 0.85 + 0.15 * smooth_rand(n, rng, 5.0, 0.0, 1.0)
    return lp((out + wind) * e + chuff, 2600 + 2500 * reed)


# =========================================================== 1. stempel (starodawny)

def s_stamp_old(rng, f_handle=118.0, f_desk=168.0, ink=1.0, leather=1.0):
    """Ciężki drewniany stempel: trzonek z toczonego drewna w gruby papier czerpany na dębowym blacie, skórzana
    poduszka pod spodem, skrzyp trzonka przy dociśnięciu, lepki tusz przy odrywaniu; kamienna izba."""
    dur = 0.6
    n = n_of(dur)
    x = 1.0 * thump(dur, f_handle, f_handle * 0.5, rng, body=0.2, noise_amt=0.5, nf=520)
    x += 0.6 * modal(dur, f_desk, [1.0, 1.58, 2.44, 3.3, 4.6], [0.22, 0.14, 0.1, 0.07, 0.05],
                     [1.0, 0.6, 0.35, 0.2, 0.1], rng, detune=0.006)  # dębowy blat
    x += 0.4 * modal(dur, 640.0, [1.0, 2.3, 3.9], [0.035, 0.022, 0.014], [1.0, 0.4, 0.2], rng)  # stuk drewna
    x += 0.7 * strike(n, rng, bright=2800, dur=0.006)
    x += 1.0 * bp(noise(n, rng), 450, 2200) * env_ad(n, 0.001, 0.055)  # gruby papier – niższe plaśnięcie
    x += 0.5 * leather * lp(noise(n, rng), 380) * env_ad(n, 0.002, 0.09)  # skórzana podkładka
    buf = place(empty(), x, 0.0)
    buf = place(buf, creak(rng, 0.09, 520, 410, rough=70), 0.02, gain=0.06, pan=0.15)
    m = n_of(0.06)
    sq = sweep_bp(noise(m, rng), 700, 2800, q=3.0, blocks=12) * swell(m, 0.004, 0.02, 0.3)
    sq *= 0.6 + 0.4 * np.sin(2 * np.pi * 80 * t_of(m) + rng.uniform(0, 6.28))
    buf = place(buf, sq, 0.07, gain=0.45 * ink, pan=0.1)
    buf = place(buf, droplet(rng, 560, 1200, 0.016), 0.105, gain=0.14 * ink, pan=-0.1)
    return reverb(reverb(buf, ir("desk"), wet=0.12, tail=False), ir("stone"), wet=0.13)


def s_stamp_hit_1(rng):
    return s_stamp_old(rng)


def s_stamp_hit_2(rng):
    return s_stamp_old(rng, f_handle=98.0, f_desk=142.0, ink=1.35, leather=1.3)


# =========================================================== 2. kuźnia

def s_forge_build(rng):
    """Budowa Maszyny: dwa uderzenia młota w kowadło z dzwonieniem (drugie cięższe), zgrzyt dokręcanego żelaza,
    łańcuch napina się i opada; kamienna piwnica."""
    buf = place(empty(), hammer(rng, 1180.0, weight=0.9, ring=0.9), 0.0, gain=0.8, pan=-0.1)
    buf = place(buf, hammer(rng, 1105.0, weight=1.15, ring=1.1), 0.34, gain=1.0, pan=0.05)
    buf = place(buf, creak(rng, 0.26, 310, 520, rough=48), 0.5, gain=0.3, pan=0.25)
    buf = place(buf, chain(rng, 0.7, 12), 0.62, gain=0.2, pan=-0.3)
    buf = place(buf, thump(0.4, 120, 55, rng, body=0.25, noise_amt=0.5, nf=500), 0.95, gain=0.6)  # osadzenie
    return reverb(buf, ir("stone"), wet=0.3)


def s_forge_dismantle(rng):
    """Rozbiórka: zgrzyt wyrywanego żelaza, łańcuch zsuwa się, części walą się o kamień i odbijają."""
    buf = place(empty(), creak(rng, 0.34, 620, 240, rough=40), 0.0, gain=0.6, pan=-0.2)
    buf = place(buf, chain(rng, 0.8, 14, 800, 2000), 0.18, gain=0.2, pan=0.25)
    hit = thump(0.5, 150, 58, rng, body=0.3, noise_amt=0.7, nf=700)
    hit += 0.4 * modal(0.5, 240.0, PLATE[0][:7], [d * 0.5 for d in PLATE[1][:7]], PLATE[2][:7], rng, detune=0.01)
    buf = place(buf, hit, 0.30, gain=1.0)
    for at, f, g in ((0.47, 330.0, 0.5), (0.61, 410.0, 0.32), (0.72, 290.0, 0.2)):  # odbijające się kawałki
        p = modal(0.3, f, BAR[0][:4], [0.2, 0.12, 0.08, 0.05], BAR[2][:4], rng, detune=0.01)
        p += 0.6 * thump(0.3, 200, 110, rng, body=0.06, noise_amt=0.6, nf=1200)
        buf = place(buf, p, at, gain=g, pan=rng.uniform(-0.4, 0.4))
    return reverb(buf, ir("stone"), wet=0.3)


# =========================================================== 3. kryształ w oprawę

def s_crystal_insert(rng):
    """Włożenie kryształu: kamień siada w metalowym gnieździe (zgrzyt + stuk z krótkim dźwięczeniem kamienia),
    po chwili cztery łapy oprawy zatrzaskują się prawie razem."""
    m = n_of(0.05)
    gr = bp(noise(m, rng), 900, 3800) * (0.3 + 0.7 * (smooth_rand(m, rng, 300, 0.0, 1.0) > 0.4))
    buf = place(empty(), gr * swell(m, 0.004, 0.01, 0.6), 0.0, gain=0.25)
    seat = thump(0.2, 260, 140, rng, body=0.06, noise_amt=0.5, nf=1800)
    seat += 0.5 * crystal(rng, 2650.0, dur=0.2, dec=0.12)
    seat += 0.35 * modal(0.2, 720.0, BAR[0][:4], [0.12, 0.08, 0.05, 0.03], BAR[2][:4], rng)  # mosiężne gniazdo
    buf = place(buf, seat, 0.03, gain=0.9)
    for i in range(4):
        at = CLAW_AT + i * 0.011 + rng.uniform(-0.003, 0.003)
        cl = strike(n_of(0.14), rng, bright=6500, dur=0.0025)
        cl += 0.7 * modal(0.14, rng.uniform(1500, 2100), BAR[0][:4], [0.07, 0.045, 0.03, 0.02], BAR[2][:4], rng)
        cl += 0.4 * thump(0.14, 420, 260, rng, body=0.03, noise_amt=0.4, nf=2500)
        buf = place(buf, cl, at, gain=0.55 - 0.05 * i, pan=(-0.4, 0.4, -0.2, 0.2)[i])
    return reverb(buf, ir("stone"), wet=0.14)


# =========================================================== 4. Alembik

def _brew(rng, d):
    """Tło gotowego naczynia: rzadkie niskie bąble + drobne wysokie + cichy prąd w szkle (wolno falujący ton)."""
    n = n_of(d)
    t = t_of(n)
    x = bubbling(rng, d, 5.0, 230, 520, pan_w=0.35)
    x += 0.5 * bubbling(rng, d, 9.0, 600, 1500, pan_w=0.6)
    simmer = bp(pink(n, rng), 300, 1100) * smooth_rand(n, rng, 6, 0.4, 1.0) * 0.05
    cur = np.zeros(n)
    for f, a in ((110.0, 1.0), (165.3, 0.5), (220.7, 0.3)):
        cur += a * np.sin(2 * np.pi * f * t + 1.5 * np.sin(2 * np.pi * 0.7 * t + f))
    cur *= 0.035 * (0.6 + 0.4 * smooth_rand(n, rng, 1.5, 0.0, 1.0))
    x += to_st(simmer + cur)
    return reverb(lp_st(x, 3800), ir("desk"), wet=0.18, tail=False)


def s_alembic_bubble_loop(rng):
    L = 4.0
    x = _brew(rng, 3 * L)
    a = x[n_of(L):n_of(2 * L)].copy()
    xf = n_of(0.08)
    w = np.linspace(0, 1, xf)[:, None]
    a[:xf] = a[:xf] * w + x[n_of(2 * L):n_of(2 * L) + xf] * (1 - w)
    return a


def s_alembic_bubble(rng):
    """Pojedynczy tłusty bąbel (kod podnosi mu wysokość w napięciu przed wydobyciem)."""
    buf = place(empty(), bubble(rng, 420.0, dur=0.085, rise=1.7, glass=0.35), 0.0)
    buf = place(buf, bubble(rng, 690.0, dur=0.05, rise=1.5), 0.03, gain=0.4, pan=0.3)
    return reverb(lp_st(buf, 4200), ir("desk"), wet=0.15)


def s_alembic_glass(rng):
    """Brzęk szkła: szkło o szkło – cichy, krótki, z drobnym bąblem w środku."""
    buf = place(empty(), crystal(rng, 1760.0, dur=0.45, dec=0.3), 0.0, gain=0.8, pan=-0.1)
    buf = place(buf, bubble(rng, 520.0, dur=0.06), 0.05, gain=0.25, pan=0.2)
    return reverb(buf, ir("stone"), wet=0.16)


def _win(rng, tier: int):
    """Wygrana z naczynia: wzbierający bulgot do WIN_AT, w trafieniu korek/buchnięcie + brzęk kryształu."""
    at = WIN_AT[tier]
    k = np.linspace(0, 1, n_of(at))
    pre = bubbling(rng, at, 18 + 60 * k ** 2, 300, 600 + 1400 * k, pan_w=0.4) * (0.3 + 0.7 * k[:, None] ** 1.5)
    buf = place(empty(), lp_st(pre, 4200), 0.0, gain=0.5)
    pop = thump(0.3, (300, 250, 200)[tier], (120, 95, 62)[tier], rng, body=(0.1, 0.15, 0.3)[tier], noise_amt=0.5,
                nf=900)
    puff = sweep_bp(noise(n_of(0.18), rng), 500, 2600, q=1.0, blocks=12) * env_ad(n_of(0.18), 0.004, 0.14)
    buf = place(buf, pop, at, gain=(0.7, 0.85, 1.0)[tier])
    buf = place(buf, puff, at, gain=0.3)
    notes = ((1568.0,), (1396.9, 2093.0), (1174.7, 1396.9, 1760.0, 2349.3))[tier]  # d-moll u góry przy najlepszej
    for i, f in enumerate(notes):
        c = crystal(rng, f, dur=(0.7, 1.1, 2.0)[tier], dec=(0.5, 0.8, 1.4)[tier])
        buf = place(buf, c, at + i * (0.0, 0.045, 0.03)[tier], gain=(0.6, 0.5, 0.42)[tier],
                    pan=-0.3 + 0.6 * i / max(1, len(notes) - 1))
    if tier == 2:  # drugi błysk: niższa misa z mosiądzu + rozsypane okruchy
        bowl = modal(1.8, 293.7, [1.0, 2.71, 5.2, 8.4], [1.6, 0.9, 0.5, 0.3], [1.0, 0.5, 0.25, 0.1], rng, drift=0.003)
        buf = place(buf, bowl, at, gain=0.35)
        buf = place(buf, crystal(rng, 3520.0, dur=1.2, dec=0.9), at + WIN_SECOND, gain=0.35, pan=0.25)
        buf = place(buf, crystal(rng, 2637.0, dur=1.2, dec=0.9), at + WIN_SECOND + 0.02, gain=0.3, pan=-0.25)
        for _ in range(9):
            buf = place(buf, crystal(rng, rng.uniform(3000, 5200), dur=0.25, dec=0.2),
                        at + WIN_SECOND + rng.uniform(0.05, 0.7), gain=rng.uniform(0.04, 0.1),
                        pan=rng.uniform(-0.6, 0.6))
    return reverb(buf, ir(("stone", "stone", "vault")[tier]), wet=(0.2, 0.26, 0.34)[tier])


def s_alembic_win_1(rng):
    return _win(rng, 0)


def s_alembic_win_2(rng):
    return _win(rng, 1)


def s_alembic_win_3(rng):
    return _win(rng, 2)


def s_alembic_fly(rng):
    """Lot do magazynu (0,38 s): miękki świst z rosnącym pasmem + szklany poblask lecącego kryształu."""
    n = n_of(0.4)
    k = np.linspace(0, 1, n)
    x = sweep_bp(noise(n, rng), 500, 2800, q=1.6, blocks=24) * swell(n, 0.04, 0.05, 0.75) * 0.6
    ph = 2 * np.pi * np.cumsum(1500 * (1 + 0.6 * k ** 2)) / SR
    sh = np.sin(ph) + 0.5 * np.sin(2.32 * ph)
    x += 0.07 * sh * swell(n, 0.05, 0.05, 0.7) * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * t_of(n)))
    return reverb(np.stack([x * (1.2 - 0.6 * k), x * (0.6 + 0.6 * k)], axis=1), ir("stone"), wet=0.15)


def s_alembic_land(rng):
    """Lądowanie na kamiennej tabliczce: twardy stuk kamienia + krótkie dźwięknięcie kryształu + drobny odskok."""
    x = thump(0.25, 190, 84, rng, body=0.12, noise_amt=0.6, nf=1100)
    x += 0.35 * modal(0.25, 380.0, PLATE[0][:6], [0.09, 0.07, 0.06, 0.05, 0.045, 0.04], PLATE[2][:6], rng)
    x += 0.6 * strike(n_of(0.25), rng, bright=5000, dur=0.003)
    buf = place(empty(), x, 0.0)
    buf = place(buf, crystal(rng, 2480.0, dur=0.4, dec=0.3), 0.0, gain=0.3, pan=0.15)
    buf = place(buf, crystal(rng, 2790.0, dur=0.2, dec=0.15), 0.085, gain=0.12, pan=-0.1)
    return reverb(buf, ir("stone"), wet=0.18)


# =========================================================== 5. wizyta kontrolera

def s_controller_alarm(rng):
    """Ostrzeżenie: ręczna syrena na korbę rozkręca się (wysokość i siła rosną) + stary dzwonek alarmowy – młoteczek
    bije w czaszę coraz gęściej. Urywa się miękko po ok. 1,25 s (dalej gra żądło)."""
    dur = 1.25
    n = n_of(dur)
    t = t_of(n)
    k = t / dur
    f = 150 + 330 * k ** 0.8  # wirnik syreny przyspiesza
    ph = 2 * np.pi * np.cumsum(f) / SR
    sir = np.zeros(n)
    for h, a in ((1, 1.0), (2, 0.6), (3, 0.42), (4, 0.25), (5, 0.16), (6, 0.1)):
        sir += a * np.sin(h * ph + rng.uniform(0, 6.28))
    air = bp(noise(n, rng), 300, 2400) * (0.5 + 0.5 * np.sin(ph)) ** 2  # powietrze siekane wirnikiem
    sir = lp(0.4 * sir + 0.5 * air, 2600) * (0.15 + 0.85 * k ** 1.3)
    sir += 0.05 * creak(rng, dur, 240, 300, rough=30)  # korba
    buf = place(empty(), sir * swell(n, 0.03, 0.08, 0.9), 0.0, gain=0.55, pan=-0.2)
    at, gap, i = 0.06, 0.13, 0
    while at < dur - 0.08:  # dzwonek: młoteczek o mosiężną czaszę
        b = modal(0.5, 1960.0, [1.0, 2.0, 2.76, 4.07, 5.4], [0.5, 0.3, 0.22, 0.14, 0.1], [1.0, 0.4, 0.35, 0.2, 0.1],
                  rng, detune=0.002)
        b += 0.5 * strike(n_of(0.5), rng, bright=7000, dur=0.002)
        buf = place(buf, b, at, gain=0.16 + 0.2 * at / dur, pan=0.25)
        gap = max(0.062, gap * 0.9)
        at += gap + rng.uniform(-0.004, 0.004)
        i += 1
    return fade(reverb(buf, ir("stone"), wet=0.22)[:n_of(dur + 0.35)], 0.003, 0.3)


def _sting(rng, notes, lens, reed: float, bell_f: float, pedal: float):
    """Żądło przegranej: cios + dzwon → zstępująca fraza na rozstrojonych piszczałkach nad pedałem, ostatnia nuta
    siada (miech się kończy). Stempel „KONTROLA” gra kod osobno (`stamp_hit`, STING_ACCENT po starcie pliku) – tu
    w tej chwili wchodzi druga nuta frazy i drugie uderzenie dzwonu, bez własnego stempla."""
    hit = thump(0.9, 110, 40, rng, body=0.6, noise_amt=0.5, nf=420)
    hit += 0.5 * bp(noise(n_of(0.9), rng), 400, 2400) * env_ad(n_of(0.9), 0.001, 0.1)
    buf = place(empty(), np.tanh(hit * 1.3) / 1.3, 0.0, gain=1.7)
    toll = modal(3.0, bell_f, BELL[0][:8], [d * 0.5 for d in BELL[1][:8]], BELL[2][:8], rng, drift=0.002)
    buf = place(buf, toll, 0.0, gain=0.3, pan=-0.15)
    at = STING_ACCENT - lens[0]
    total = sum(lens)
    buf = place(buf, toll * np.exp(-t_of(len(toll)) / 0.5), STING_ACCENT, gain=0.22, pan=0.15)
    for i, (m, ln) in enumerate(zip(notes, lens)):
        last = i == len(notes) - 1
        p = pipe(rng, midi_hz(m), ln + 0.12, att=0.06, rel=0.5 if last else 0.14, reed=reed,
                 sag=0.045 if last else 0.0)
        buf = place(buf, p, at, gain=0.5 - 0.04 * i, pan=0.1)
        at += ln
    ped = pipe(rng, midi_hz(pedal), total + 0.3, att=0.2, rel=0.7, reed=0.0, sag=0.02)
    buf = place(buf, ped, 0.2, gain=0.42, pan=-0.05)
    buf = reverb(buf, ir("vault"), wet=0.38)
    return fade(buf[:n_of(STING_ACCENT + total + 0.75)], 0.0, 0.45)


def s_controller_sting_1(rng):
    """Organy: F–E–D nad pedałem D (d-moll), trzy wolne kroki w dół; druga nuta w 0,57 s (stempel z kodu)."""
    return _sting(rng, (65, 64, 62), (0.45, 0.62, 1.05), 0.0, 73.42, 38)


def s_controller_sting_2(rng):
    """Dęte (języczkowe): A–G–F–D nad pedałem D, cztery kroki, ostatni skok o tercję; druga nuta w 0,57 s."""
    return _sting(rng, (57, 55, 53, 50), (0.45, 0.45, 0.5, 0.95), 0.55, 61.74, 38)


SOUNDS = {
    "stamp_hit_1": (s_stamp_hit_1, "stempel starodawny: drewniany trzonek w papier czerpany na dębie, tusz"),
    "stamp_hit_2": (s_stamp_hit_2, "stempel starodawny – niższy, cięższy, więcej tuszu i skóry (wariant 2)"),
    "forge_build": (s_forge_build, "budowa Maszyny: dwa uderzenia młota w kowadło, zgrzyt, łańcuch, osadzenie"),
    "forge_dismantle": (s_forge_dismantle, "rozbiórka: zgrzyt żelaza, łańcuch, części o kamień"),
    "crystal_insert": (s_crystal_insert, "kryształ w oprawę: kamień w metal (0,03 s) + zatrzask łap (0,09 s)"),
    "alembic_bubble": (s_alembic_bubble, "pojedynczy bąbel (napięcie przed wydobyciem – kod podnosi wysokość)"),
    "alembic_bubble_loop": (s_alembic_bubble_loop, "pętla 4 s: bulgot gotowego naczynia (syntetyczne bąble)"),
    "alembic_glass": (s_alembic_glass, "brzęk szkła – najechanie na gotowe naczynie"),
    "alembic_win_1": (s_alembic_win_1, "wydobycie, zwykła wygrana: bulgot → korek + jeden brzęk kryształu (0,20 s)"),
    "alembic_win_2": (s_alembic_win_2, "wydobycie, dobra: bulgot → korek + dwa kryształy (0,20 s)"),
    "alembic_win_3": (s_alembic_win_3, "wydobycie, najlepsza: bulgot → cios, akord kryształów, misa, okruchy (0,50 s)"),
    "alembic_fly": (s_alembic_fly, "lot wygranej do magazynu (0,38 s)"),
    "alembic_land": (s_alembic_land, "lądowanie na kamiennej tabliczce magazynu"),
    "controller_alarm": (s_controller_alarm, "wizyta kontrolera: syrena na korbę + dzwonek alarmowy, narasta 1,25 s"),
    "controller_sting_1": (s_controller_sting_1, "przegrana: cios, dzwon, organy F–E–D w dół, akcent 0,57 s"),
    "controller_sting_2": (s_controller_sting_2, "przegrana: cios, dzwon, dęte A–G–F–D w dół, akcent 0,57 s"),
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
    if sid in LOOPS:  # filtr na trzech okresach, brany środkowy – inaczej rozbieg filtru stuka na szwie pętli
        x = hp(np.concatenate([x, x, x]), 28)[len(x):2 * len(x)]
    else:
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
            print(f"{k:20s} {d}")
        return
    ids = [a for a in argv if not a.startswith("-")] or list(SOUNDS)
    for sid in ids:
        x = render(sid)
        write_wav(os.path.join(OUT, sid + ".wav"), x)
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        print(f"{sid:20s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {LOUD[sid]:6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
