#!/usr/bin/env python3
"""Dźwięki automatu – zestaw „v3” (23.12.2026, życzenie autora: „na wylosowaniu każdej rzeczy trochę inny dźwięk,
bonus – większy”). Ton starodawny: drewniana szafa automatu, żelazne zapadki, łańcuch, koło zamachowe, mosiądz,
kamienna hala. Czysta synteza (numpy + scipy), bez sampli, bez gołych fal prostokątnych.

  python3 tools/audio/gen_reel_sfx.py            # wszystko → assets/sfx/v3/*.wav
  python3 tools/audio/gen_reel_sfx.py --list     # lista id i opisów
  python3 tools/audio/gen_reel_sfx.py reel_win_blood reel_big_shot
  python3 tools/audio/gen_reel_sfx.py --review DIR   # + DIR/wszystkie_po_kolei.wav i .txt (czasy)

To ALTERNATYWA dla plików v2 (tools/audio/gen_sfx.py) – stare zostają. W data/audio.json wpisy mają id z końcówką
`_v3` (np. `reel_win_blood_v3`), a klucz `reel_set` wybiera zestaw: "v3" – ReelSfx bierze `<id>_v3`, gdy jest;
"" – stare dźwięki. Format i normalizacja jak gen_sfx.py (WAV 44,1 kHz 16 bit stereo, ta sama głośność
krótkoterminowa TARGET_ST, szczyt ≤ PEAK_MAX dBFS); miks („bonus głośniej”) ustawia `volume_db` w data/audio.json.

Zgranie z osią animacji (sekundy pliku – te same miejsca co w plikach v2, kod gra je od zadanego miejsca):
- reel_spin: zapadka wajchy 0,20–0,38, dobicie + łańcuch 0,40 (zdarzenie reels_spun), koło zamachowe i trzy bębny,
  stopy 1,20 / 1,50 / 1,80 (każdy inny: drewno, żelazo, żelazo + mosiężny brzęk), powrót wajchy 0,62.
- reel_bonus_spin: dobicie 0,20, stopy 1,20 / 1,70 / 2,40 (ReelBonusTime: stuk 2,4 s = stop trzeciego bębna).
- reel_stop_1/2/3: te same stopy osobno (uderzenie w 0,00 s) – zapas, w grze stopy są w pliku reel_spin.
- reel_stop_tense: ostatni bęben przy „prawie trafione” – uderzenie w TENSE_AT = 0,08 s (ReelNearMiss gra plik
  SND_STOP_LEAD_S przed zatrzymaniem); reel_near_miss: zawód od 0,00 s; tick: jedno tyknięcie zapadki (napięcie).
- reel_win_<symbol>, reel_win_tier_2/3, reel_wild: PRE = 0,20 s ciszy (ReelPlay.SND_PREROLL_S), potem dźwięk.
  Każdy symbol = ten sam „instrument” (zapadka + szafa automatu, `mech`) i własny materiał. Stopień wygranej to
  WARSTWA dogrywana obok (tier_2 – niskie dęte + monety, tier_3 – akord organów, dzwon, monety), nie osobny motyw.
- reel_bonus_tease_1/2/3: czaszka (symbol bonusu) na kolejnym bębnie – od 0,00 s, coraz wyżej i ciężej.
- reel_bonus_trigger: nakręcanie + trzy zapadki 0,00 / 0,23 / 0,47 (ReelBigShot ucina plik w 0,50), dzwon 0,62.
- reel_big_shot: wejście bonusu – cios w 0,00 s, łańcuchy i wrota, fanfara rozstrojonych organów 0,30–2,9 s.
- reel_bonus_morph: maszyna się otwiera – zgrzyt wrót, zębatki, łańcuch, zaryglowanie w MORPH_LOCK = 1,72 s.
- reel_bonus_win_<nagroda>: kulminacja w PEAK = 0,30 s (ReelBonusPrize.SND_PEAK_S).

Poza zestawem (id bez końcówki, gra je AudioHub): gorąca seria Hazardzisty `hot_start` / `hot_step` / `hot_end`
(ReelHotView; `hot_step` kod gra coraz wyżej z poziomem) i umiejętność „pioruny” `skill_bolt_charge` (trzy symbole
ładują się w 0,00 / 0,36 / 0,72 s, wdech w 1,10 s – ReelSkillFx.T_SUCK), `skill_bolt_cast` (trzask w 0,00 s + grzmot),
`skill_bolt_strike` / `_2` / `_3` (krótkie uderzenie w posadzkę od 0,00 s – wołane seriami).
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import (PLATE, SR, bp, empty, env_ad, fade, formant_voice, hp, lp, midi_hz, modal, n_of, noise,  # noqa: E402
                 place, reverb, rng_for, room_ir, soft_limit, st_loudness, strike, sweep_bp, t_of, thump, to_st,
                 write_wav)
from gen_old_sfx import bubble, chain, crystal, creak, hammer, pipe  # noqa: E402
from gen_sfx import bone, church_bell, click_metal, clunk, coin, handbell, riser, tubebell, whoomp  # noqa: E402
from gen_ui_sfx import crackle, smooth_rand, swell  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sfx", "v3")
TARGET_ST = -18.0
PEAK_MAX = -1.0
MAX_LIMIT_DB = 3.0

PRE = 0.20
PEAK = 0.30
TENSE_AT = 0.08
MORPH_LOCK = 1.72

_IR: dict = {}


def ir(kind: str) -> np.ndarray:
    if kind not in _IR:
        r = rng_for("reel_ir_" + kind)
        _IR[kind] = {"box": lambda: room_ir(0.45, r, damp=2600, size=0.4),
                     "stone": lambda: room_ir(1.2, r, damp=2300, size=1.0),
                     "hall": lambda: room_ir(2.6, r, damp=1900, size=1.8, pre=0.022)}[kind]()
    return _IR[kind]


# =========================================================== klocki

def pawl(rng, f0=2100.0, amp=1.0, wood=0.9) -> np.ndarray:
    """Żelazna zapadka o drewnianą szafę – krótka, ciemniejsza niż klik v2."""
    return lp(click_metal(rng, f0=f0, dec=0.04, amp=amp, wood=wood, dur=0.10), 5200)


def cabinet(rng, f=96.0, amp=1.0) -> np.ndarray:
    """Głuche stuknięcie drewnianej szafy automatu."""
    x = thump(0.35, f * 1.9, f, rng, body=0.13, noise_amt=0.5, nf=900)
    x += 0.35 * modal(0.35, f * 2.9, [1.0, 1.7, 2.55, 3.8], [0.12, 0.08, 0.05, 0.04], [1.0, 0.5, 0.3, 0.15], rng)
    return x * amp


def mech(rng, amp=1.0) -> np.ndarray:
    """Wspólny podpis wygranej: zapadka wskakuje, szafa stuka, drży mosiężna sprężyna. Stereo, start w PRE."""
    b = place(empty(PRE + 0.5), pawl(rng, 2250, 0.8), PRE)
    b = place(b, cabinet(rng, 104, 0.9), PRE + 0.004)
    b = place(b, modal(0.4, 1480, [1.0, 2.76, 5.4], [0.22, 0.12, 0.06], [1.0, 0.4, 0.2], rng) * 0.16, PRE + 0.012)
    return b * amp


def wet_drop(rng, f=420.0, heavy=1.0) -> np.ndarray:
    """Ciężka kropla w misę: plaśnięcie + bąbel wody o rosnącej wysokości."""
    x = np.zeros(n_of(0.3))
    th = heavy * thump(0.3, 190, 70, rng, body=0.09, noise_amt=0.8, nf=1100)
    x[:len(th)] += th
    b = bubble(rng, f, dur=0.085, rise=1.9, glass=0.0)
    x[n_of(0.012):n_of(0.012) + len(b)] += 0.8 * b
    sp = bp(noise(n_of(0.3), rng), 900, 3800) * env_ad(n_of(0.3), 0.002, 0.07) * 0.35
    return x + sp


def bowl(rng, f=312.0, dur=1.3, dec=1.0) -> np.ndarray:
    """Miedziana misa: niski, krótki dzwon blachy."""
    return modal(dur, f, PLATE[0][:7], [d * 1.4 * dec for d in PLATE[1][:7]], [1.0, 0.5, 0.45, 0.3, 0.25, 0.2, 0.15],
                 rng, detune=0.004, drift=0.002)


def sand(rng, dur: float, peak=0.35, lo=2600.0, hi=9000.0) -> np.ndarray:
    """Sypnięcie piasku: szum wysoki, ziarnisty (wolna losowa obwiednia), z wybrzuszeniem."""
    n = n_of(dur)
    g = 0.55 + 0.45 * smooth_rand(n, rng, 60.0, 0.0, 1.0)
    return bp(noise(n, rng), lo, hi) * g * swell(n, 0.01, dur * 0.4, peak)


def breath(rng, dur: float, f0=500.0, f1=1400.0, peak=0.4) -> np.ndarray:
    """Oddech / westchnienie powietrza: szum w wędrującym paśmie."""
    n = n_of(dur)
    return sweep_bp(noise(n, rng), f0, f1, q=1.6, blocks=24) * swell(n, 0.03, dur * 0.5, peak)


def glass_tone(rng, f: float, dur=1.4, att=0.06) -> np.ndarray:
    """Szklana harmonika: prawie czysty ton o miękkim wejściu, lekko dudniący."""
    x = modal(dur, f, [1.0, 1.004, 2.01, 3.02], [dur * 1.1, dur, dur * 0.5, dur * 0.3], [1.0, 0.6, 0.18, 0.06], rng,
              detune=0.0008, att=att)
    return x


def screws(rng, dur: float, count: int, f_plate=430.0) -> np.ndarray:
    """Śruby o blachę: jasne stuki + dzwonienie blachy po każdym, coraz gęściej podskakują."""
    out = np.zeros(n_of(dur + 0.5))
    for i in range(count):
        at = dur * rng.uniform(0, 1) ** 1.5
        s = n_of(at)
        c = click_metal(rng, f0=rng.uniform(3000, 5200), dec=0.03, amp=rng.uniform(0.4, 1.0), wood=0.0, dur=0.06)
        out[s:s + len(c)] += c
        pl = modal(0.4, f_plate * rng.uniform(0.9, 1.15), PLATE[0], [d * 0.35 for d in PLATE[1]], PLATE[2], rng,
                   detune=0.01) * rng.uniform(0.15, 0.4)
        out[s:s + len(pl)] += pl
    return out


def coins(rng, dur: float, count: int, dark=0.8, pan_w=0.6) -> np.ndarray:
    """Monety / żetony sypią się na drewnianą tackę (stereo)."""
    b = empty(dur + 0.4)
    for _ in range(count):
        at = dur * rng.uniform(0, 1) ** 1.3
        pan = rng.uniform(-pan_w, pan_w)
        b = place(b, coin(rng, dark=dark, amp=rng.uniform(0.3, 0.8)), at, pan=pan)
        if rng.random() < 0.45:
            b = place(b, bone(rng, amp=rng.uniform(0.2, 0.5)), at + rng.uniform(0.0, 0.03), pan=pan)
    return b


def organ(rng, notes, dur: float, reed=0.25, sag=0.012, att=0.06, rel=0.3) -> np.ndarray:
    """Akord starych, rozstrojonych organów (każda piszczałka trochę obok)."""
    out = np.zeros(n_of(dur))
    for m in notes:
        f = midi_hz(m) * (1 + rng.uniform(-0.012, 0.012))
        out += pipe(rng, f, dur, att=att * rng.uniform(0.8, 1.5), rel=rel, reed=reed, sag=sag)
    return out / max(1, len(notes)) ** 0.5


def flywheel(rng, dur: float, rate0: float, rate1: float, f_click: float, hum: float) -> np.ndarray:
    """Jeden bęben na kole zamachowym: drewniane kołki o zapadkę, tempo zwalnia rate0 → rate1; pomruk osi."""
    n = n_of(dur)
    t = t_of(n)
    out = np.zeros(n)
    ph = 0.0
    at = 0.0
    while at < dur:
        c = pawl(rng, f_click * rng.uniform(0.95, 1.05), rng.uniform(0.45, 0.7), wood=1.1)[:n_of(0.06)]
        s = n_of(at)
        e = min(n, s + len(c))
        out[s:e] += c[:e - s]
        r = rate0 + (rate1 - rate0) * (at / dur)
        at += 1.0 / r + rng.uniform(-0.003, 0.003)
        ph += 1
    rate_t = rate0 + (rate1 - rate0) * t / dur
    rot = np.sin(2 * np.pi * np.cumsum(rate_t) / SR)
    rumble = bp(noise(n, rng), hum * 0.6, hum * 2.4) * (0.6 + 0.4 * rot) * 0.45
    whir = sweep_bp(noise(n, rng), 1500, 700, q=1.2, blocks=16) * 0.05
    return out + rumble + whir


def stop_hit(rng, k: int, heavy=1.0) -> np.ndarray:
    """Zatrzymanie bębna k (0..2): 1 – suche drewno, 2 – żelazo o żelazo, 3 – najcięższe + mosiężny brzęk. Stereo."""
    b = empty(0.9)
    f = (124.0, 108.0, 90.0)[k] / heavy
    b = place(b, clunk(rng, f=f, metal=(760.0, 540.0, 430.0)[k], body=0.14 + 0.03 * k, amp=1.0,
                       metal_amt=(0.15, 0.5, 0.4)[k]), 0.0)
    b = place(b, pawl(rng, 2500 - 220 * k, 0.5), 0.004)
    if k == 0:
        b = place(b, cabinet(rng, 150, 0.7), 0.0)
    if k == 1:
        b = place(b, modal(0.3, 1180, [1.0, 2.71, 4.3], [0.2, 0.1, 0.06], [1.0, 0.4, 0.2], rng) * 0.2, 0.006)
    if k == 2:
        b = place(b, handbell(rng, 1320, 0.7, 0.16, 0.35), 0.008)
        b = place(b, pawl(rng, 1900, 0.25), 0.07)  # zapadka dosiada
    return reverb(b, ir("box"), 0.22)


# =========================================================== wajcha, rozbieg, stopy

def _spin(rng, lever_at: float, hit_at: float, stops, rates, heavy: float, dur: float) -> np.ndarray:
    b = empty(dur)
    if lever_at >= 0.0:  # wajcha w dół: skrzyp drewna + zapadka przyspiesza
        b = place(b, creak(rng, hit_at - lever_at + 0.02, 210, 330, rough=70) * 0.35, lever_at)
        for i, tt in enumerate((0.0, 0.055, 0.10, 0.14, 0.17)):
            b = place(b, pawl(rng, 1900 + 90 * i, 0.3 + 0.1 * i), lever_at + tt)
    pull = place(empty(0.9), clunk(rng, f=92 / heavy, metal=210, body=0.2 * heavy, amp=1.1, metal_amt=0.5), 0.0)
    pull = place(pull, to_st(chain(rng, 0.55, int(7 * heavy), 800, 2100)) * 0.3, 0.03)
    b = place(b, reverb(pull, ir("stone"), 0.2), hit_at)
    if lever_at >= 0.0:  # powrót wajchy: sprężyna i skrzyp, cicho
        b = place(b, creak(rng, 0.4, 320, 200, rough=60) * 0.12, lever_at + 0.42)
    for i, st in enumerate(stops):
        d = st - hit_at
        tex = flywheel(rng, d, rates[0] * (1 + 0.03 * i), rates[1], (1500 + 130 * i) / heavy,
                       (200 + 25 * i) / heavy)
        n = len(tex)
        e = np.clip(t_of(n) / 0.14, 0, 1) ** 2 * np.clip((d - t_of(n)) / 0.05, 0, 1)
        b = place(b, reverb(tex * e * 0.5, ir("box"), 0.12, tail=False), hit_at, pan=(i - 1) * 0.4)
        b = place(b, stop_hit(rng, i, heavy), st, gain=0.95, pan=(i - 1) * 0.4)
    return b


def s_reel_spin(rng):
    return _spin(rng, 0.20, 0.40, (1.20, 1.50, 1.80), (24.0, 9.0), 1.0, 2.7)


def s_reel_bonus_spin(rng):
    b = _spin(rng, -1.0, 0.20, (1.20, 1.70, 2.40), (11.0, 3.5), 1.35, 3.3)
    return place(b, tubebell(rng, midi_hz(50), 1.6, 0.22, 0.5), 2.40)  # D3 – ciężkie domknięcie


def s_reel_stop_1(rng):
    return stop_hit(rng, 0)


def s_reel_stop_2(rng):
    return stop_hit(rng, 1)


def s_reel_stop_3(rng):
    return stop_hit(rng, 2)


def s_reel_stop_tense(rng):
    """Ostatni bęben po długim hamowaniu: skrzyp dojazdu, potem najcięższy stop – żelazo, łańcuch, niski dzwon."""
    b = place(empty(1.6), creak(rng, TENSE_AT, 260, 420, rough=90) * 0.3, 0.0)
    hit = place(empty(1.4), clunk(rng, f=66, metal=300, body=0.32, amp=1.3, metal_amt=0.55), 0.0)
    hit = place(hit, pawl(rng, 1700, 0.7), 0.004)
    hit = place(hit, to_st(chain(rng, 0.3, 4, 700, 1600)) * 0.25, 0.03)
    hit = place(hit, tubebell(rng, midi_hz(45), 1.3, 0.3, 0.45), 0.0)  # A2
    return place(b, reverb(hit, ir("stone"), 0.28), TENSE_AT)


def s_reel_near_miss(rng):
    """„Prawie”: zapadka nie zaskoczyła – ześlizguje się po zębach coraz niżej, skrzyp opada, tępy stuk i wydech."""
    b = empty(1.0)
    for i, tt in enumerate((0.0, 0.07, 0.15, 0.25, 0.37)):
        b = place(b, lp(pawl(rng, 1700 - 230 * i, 0.75 - 0.11 * i, wood=1.2), 4200 - 500 * i), tt, pan=-0.1)
    b = place(b, creak(rng, 0.5, 520, 210, rough=45) * 0.4, 0.03)
    b = place(b, cabinet(rng, 78, 0.8), 0.47)
    b = place(b, breath(rng, 0.55, 900, 320, peak=0.25) * 0.5, 0.40)
    return reverb(b, ir("box"), 0.2)


def s_tick(rng):
    """Jedno tyknięcie zapadki pod napięcie (kod podnosi wysokość i głośność)."""
    b = place(empty(0.15), pawl(rng, 2000, 0.9, wood=1.0), 0.0)
    return reverb(place(b, cabinet(rng, 170, 0.25), 0.002), ir("box"), 0.1, tail=False)


# =========================================================== wygrane symboli (start w PRE)

def s_reel_win_blood(rng):
    """Krew: trzy ciężkie, mokre krople w miedzianą misę."""
    b = mech(rng)
    for i, (tt, f) in enumerate(((0.03, 380), (0.25, 330), (0.40, 440))):
        b = place(b, wet_drop(rng, f, 1.0 - 0.15 * i), PRE + tt, pan=(-0.2, 0.15, 0.0)[i])
        b = place(b, bowl(rng, 306, 1.1, 0.9) * (0.4 - 0.08 * i), PRE + tt + 0.006)
    return reverb(b, ir("stone"), 0.2)


def s_reel_win_soul(rng):
    """Dusze: szklany ton harmoniki i wydech powietrza w górę."""
    b = mech(rng, 0.6)
    b = place(b, glass_tone(rng, midi_hz(74), 1.5) * 0.7, PRE + 0.02, pan=-0.15)  # D5
    b = place(b, glass_tone(rng, midi_hz(81), 1.2) * 0.35, PRE + 0.16, pan=0.2)  # A5
    b = place(b, breath(rng, 1.0, 600, 2200, peak=0.45) * 0.3, PRE + 0.02)
    return reverb(b, ir("hall"), 0.3)


def s_reel_win_skull(rng):
    """Czaszka: trzy puste stuki kości i niski, krótki dzwon rurowy."""
    b = mech(rng)
    for i, tt in enumerate((0.03, 0.15, 0.24)):
        k = bone(rng, dur=0.16, amp=0.9) + 0.6 * thump(0.16, 420 - 50 * i, 250 - 30 * i, rng, body=0.05, nf=1500)
        b = place(b, k, PRE + tt, pan=(-0.25, 0.25, 0.0)[i])
    b = place(b, tubebell(rng, midi_hz(41), 1.3, 0.4, 0.4), PRE + 0.24)  # F2
    return reverb(b, ir("stone"), 0.22)


def s_reel_win_key(rng):
    """Klucz: zgrzyt klucza w zamku, trzy zapadki bębenka, rygiel odskakuje."""
    b = mech(rng, 0.8)
    n = n_of(0.11)
    scrape = sweep_bp(noise(n, rng), 2600, 5200, q=3.0, blocks=10) * swell(n, 0.005, 0.03, 0.5)
    b = place(b, scrape * 0.5, PRE + 0.03)
    for i, tt in enumerate((0.16, 0.23, 0.30)):
        b = place(b, click_metal(rng, f0=2900 + 260 * i, dec=0.05, amp=0.6, wood=0.2), PRE + tt, pan=0.1)
    bolt = clunk(rng, f=98, metal=640, body=0.16, amp=1.0, metal_amt=0.55)
    b = place(b, bolt, PRE + 0.42)
    b = place(b, modal(0.7, 880, [1.0, 2.76, 5.4], [0.5, 0.25, 0.12], [1.0, 0.4, 0.15], rng) * 0.18, PRE + 0.43)
    return reverb(b, ir("stone"), 0.2)


def s_reel_win_crown(rng):
    """Korona: mosiężny dzwon (A i kwinta wyżej) i trzy monety."""
    b = mech(rng)
    b = place(b, handbell(rng, midi_hz(69), 1.7, 0.8, 0.9), PRE + 0.02, pan=-0.1)  # A4
    b = place(b, handbell(rng, midi_hz(76), 1.3, 0.4, 0.8), PRE + 0.13, pan=0.2)  # E5
    b = place(b, coins(rng, 0.35, 3, dark=0.85) * 0.5, PRE + 0.22)
    return reverb(b, ir("stone"), 0.24)


def s_reel_win_hourglass(rng):
    """Klepsydra: sypnięcie piasku i dwa brzęki szkła."""
    b = mech(rng, 0.7)
    b = place(b, crystal(rng, 2090, 0.9, 0.7) * 0.5, PRE + 0.02, pan=-0.2)
    b = place(b, sand(rng, 0.75, peak=0.3) * 0.55, PRE + 0.05)
    b = place(b, crystal(rng, 2640, 0.8, 0.6) * 0.35, PRE + 0.50, pan=0.25)
    return reverb(b, ir("stone"), 0.2)


def _seal(rng, at: float, amp=1.0) -> np.ndarray:
    b = place(empty(at + 0.9), thump(0.4, 170, 62, rng, body=0.16, noise_amt=0.6, nf=700) * amp, at)
    n = n_of(0.55)
    hiss = hp(noise(n, rng), 4200) * env_ad(n, 0.01, 0.4) * (0.5 + 0.5 * smooth_rand(n, rng, 40.0, 0.0, 1.0))
    b = place(b, hiss * 0.3 * amp, at + 0.03)  # syk gorącego laku
    return place(b, handbell(rng, 660, 0.6, 0.2 * amp, 0.4), at + 0.01)


def s_reel_win_seal(rng):
    """Pieczęć: sygnet w gorący lak – tępy docisk, syk, krótki mosiężny brzęk i drugi, wyższy."""
    b = place(mech(rng), _seal(rng, PRE + 0.03), 0.0)
    b = place(b, handbell(rng, 990, 0.9, 0.25, 0.6), PRE + 0.30, pan=0.15)
    return reverb(b, ir("stone"), 0.2)


def s_reel_wild(rng):
    """Akcent wilda na linii: sam docisk pieczęci i syk laku (krótko, pod dźwięk symbolu)."""
    return reverb(_seal(rng, 0.0, 0.9), ir("box"), 0.18)


def s_reel_win_survivor(rng):
    """Ocalony: jeden dzwon kaplicy i ludzkie westchnienie."""
    b = mech(rng, 0.7)
    b = place(b, church_bell(rng, midi_hz(55), 2.2, 0.8, 0.45), PRE + 0.02)  # G3 – ton uderzeniowy G4
    sigh = formant_voice(0.9, midi_hz(53), rng, vowel="a", vib=0.002, breath=0.5, att=0.12, rel=0.6)
    sigh = sigh * np.linspace(1.0, 0.5, len(sigh))
    b = place(b, lp(sigh, 2400) * 0.25, PRE + 0.30, pan=0.1)
    b = place(b, breath(rng, 0.9, 1100, 380, peak=0.2) * 0.35, PRE + 0.28)
    return reverb(b, ir("hall"), 0.3)


def s_reel_win_tier_2(rng):
    """Warstwa średniej wygranej: niskie dęte (kwinta D–A) i kilka monet."""
    b = place(empty(PRE + 1.4), organ(rng, (38, 45), 1.1, reed=0.5, sag=0.01, att=0.05) * 0.6, PRE)
    b = place(b, coins(rng, 0.7, 6) * 0.45, PRE + 0.12)
    return reverb(b, ir("stone"), 0.25)


def s_reel_win_tier_3(rng):
    """Warstwa dużej wygranej: cios, akord organów d-moll, niski dzwon, deszcz monet."""
    b = place(empty(PRE + 2.0), thump(0.6, 110, 44, rng, body=0.3, noise_amt=0.4, nf=500), PRE)
    b = place(b, organ(rng, (38, 45, 50, 53, 57), 1.6, reed=0.4, sag=0.015) * 0.7, PRE + 0.01)
    b = place(b, church_bell(rng, midi_hz(38), 2.0, 0.45, 0.45), PRE)
    b = place(b, coins(rng, 1.2, 14) * 0.45, PRE + 0.15)
    return reverb(b, ir("hall"), 0.3)


def s_reel_payout(rng):
    """Wypłata: żetony i kostki sypią się na drewnianą tackę, tacka stuka."""
    b = place(empty(2.3), coins(rng, 1.7, 26, dark=0.75), 0.0)
    for tt in (0.0, 0.5, 1.15):
        b = place(b, cabinet(rng, 140, 0.35), tt + 0.02)
    return reverb(b, ir("box"), 0.2)


# =========================================================== bonus

def _tease(rng, k: int) -> np.ndarray:
    m = (50, 53, 57)[k]  # D3, F3, A3 – coraz wyżej
    b = place(empty(1.6), bone(rng, dur=0.16, amp=0.9) + thump(0.16, 380, 220, rng, body=0.05, nf=1500), 0.0)
    b = place(b, cabinet(rng, 96 - 12 * k, 0.7 + 0.35 * k), 0.003)
    b = place(b, tubebell(rng, midi_hz(m), 0.9 + 0.35 * k, 0.45 + 0.1 * k, 0.4 + 0.15 * k), 0.008)
    if k >= 1:
        b = place(b, to_st(chain(rng, 0.3, 3 + 2 * k, 700, 1700)) * 0.22, 0.03)
        b = place(b, thump(0.5, 100, 46, rng, body=0.25, noise_amt=0.3, nf=400) * (0.5 * k), 0.0)
    if k == 2:
        b = place(b, organ(rng, (38, 45), 1.0, reed=0.6, sag=0.0, att=0.12) * 0.4, 0.02)
        b = place(b, church_bell(rng, midi_hz(45), 1.5, 0.3, 0.4), 0.0)
    return reverb(b, ir("stone"), 0.22 + 0.05 * k)


def s_reel_bonus_tease_1(rng):
    return _tease(rng, 0)


def s_reel_bonus_tease_2(rng):
    return _tease(rng, 1)


def s_reel_bonus_tease_3(rng):
    return _tease(rng, 2)


def s_reel_bonus_trigger(rng):
    """Nakręcanie: miech nabiera powietrza, skrzyp w górę, trzy coraz wyższe zapadki; w 0,62 s dzwon i cios."""
    b = place(empty(2.5), riser(rng, 0.5, 250, 2600, 0.55, tone=(38, 45)), 0.0)
    b = place(b, creak(rng, 0.5, 180, 520, rough=80) * 0.3, 0.0)
    for i, tt in enumerate((0.0, 0.23, 0.47)):
        hit = clunk(rng, f=84 + 14 * i, metal=420 + 120 * i, body=0.12, amp=0.7 + 0.15 * i, metal_amt=0.5)
        b = place(b, hit, tt, pan=(i - 1) * 0.3)
        b = place(b, pawl(rng, 1900 + 300 * i, 0.7), tt + 0.004, pan=(i - 1) * 0.3)
        for j in range(3 + i):  # drobna zapadka nakręcania między uderzeniami
            b = place(b, pawl(rng, 2300 + 200 * i, 0.2), tt + 0.05 + 0.16 * (j + 1) / (4 + i))
    b = place(b, church_bell(rng, midi_hz(38), 1.8, 0.8, 0.5), 0.62)
    b = place(b, thump(0.6, 120, 48, rng, body=0.3, noise_amt=0.4, nf=500), 0.62)
    return reverb(b, ir("stone"), 0.25)


def s_reel_big_shot(rng):
    """Wejście bonusu: wielki cios (kamień + kowadło + blacha), łańcuchy, fanfara rozstrojonych organów d-moll
    (trzy kroki D–F–A i trzymany akord z dzwonem), miech siada na końcu."""
    b = place(empty(4.2), thump(1.2, 130, 36, rng, body=0.6, noise_amt=0.5, nf=420) * 1.3, 0.0)
    b = place(b, hammer(rng, 820, 1.2, 0.7), 0.0)
    b = place(b, modal(1.6, 150, PLATE[0], [d * 1.6 for d in PLATE[1]], PLATE[2], rng, detune=0.012) * 0.5, 0.0)
    b = place(b, church_bell(rng, midi_hz(38), 3.0, 0.7, 0.6), 0.0)
    b = place(b, to_st(chain(rng, 1.1, 16, 650, 1900)) * 0.3, 0.08, pan=-0.3)
    b = place(b, to_st(chain(rng, 0.9, 10, 800, 2200)) * 0.22, 0.25, pan=0.35)
    at = 0.30
    for i, (m, ln) in enumerate(((50, 0.26), (53, 0.26), (57, 0.30))):  # D3, F3, A3
        b = place(b, organ(rng, (m, m - 12), ln + 0.08, reed=0.55, sag=0.0, att=0.03, rel=0.1) * 0.75, at,
                  pan=-0.15 + 0.15 * i)
        at += ln
    b = place(b, organ(rng, (38, 50, 57, 62, 65), 1.9, reed=0.5, sag=0.03, att=0.04, rel=0.6) * 0.95, at)
    b = place(b, church_bell(rng, midi_hz(50), 2.4, 0.5, 0.55), at)
    b = place(b, thump(0.6, 110, 42, rng, body=0.35, noise_amt=0.3, nf=400) * 0.8, at)
    return reverb(b, ir("hall"), 0.3)


def s_reel_bonus_morph(rng):
    """Maszyna się otwiera: zgrzyt żelaznych wrót, zębatki coraz szybciej, łańcuch; rygiel i dzwon w 1,72 s."""
    b = place(empty(2.6), creak(rng, 1.5, 150, 95, rough=40) * 0.55, 0.05, pan=-0.2)
    b = place(b, creak(rng, 1.0, 420, 300, rough=70) * 0.2, 0.5, pan=0.25)
    b = place(b, to_st(chain(rng, 1.3, 14, 700, 2000)) * 0.3, 0.25)
    at, gap = 0.10, 0.20
    while at < MORPH_LOCK - 0.08:
        b = place(b, pawl(rng, 1700 + 500 * at, 0.35 + 0.2 * at), at, pan=0.3 * np.sin(at * 9))
        gap = max(0.045, gap * 0.9)
        at += gap
    lock = place(empty(1.2), clunk(rng, f=74, metal=330, body=0.3, amp=1.3, metal_amt=0.6), 0.0)
    lock = place(lock, hammer(rng, 980, 0.8, 0.6) * 0.6, 0.0)
    lock = place(lock, tubebell(rng, midi_hz(57), 1.0, 0.35, 0.45), 0.0)
    b = place(b, lock, MORPH_LOCK)
    return reverb(b, ir("stone"), 0.25)[:n_of(2.6)]


def _prize_hit(rng, weight=1.0) -> np.ndarray:
    """Wspólny cios nagrody bonusu w PEAK: narastanie miecha, szafa, niski dzwon – ta sama maszyna, tylko duża."""
    b = place(empty(PEAK + 2.2), riser(rng, PEAK, 300, 2200, 0.35), 0.0)
    b = place(b, thump(0.7, 120, 44, rng, body=0.35, noise_amt=0.4, nf=450) * weight, PEAK)
    b = place(b, cabinet(rng, 88, 0.9), PEAK)
    b = place(b, pawl(rng, 2000, 0.8), PEAK)
    return place(b, church_bell(rng, midi_hz(38), 2.0, 0.4 * weight, 0.45), PEAK)


def s_reel_bonus_win_big_blood(rng):
    """Bonus – Krew: chlust z wiadra do kotła, misa dzwoni, cztery ciężkie krople."""
    b = _prize_hit(rng)
    n = n_of(0.55)
    splash = (lp(noise(n, rng), 1700) + 0.5 * bp(noise(n, rng), 900, 4200)) * env_ad(n, 0.004, 0.4) * 0.8
    b = place(b, splash, PEAK)
    b = place(b, bowl(rng, 208, 1.8, 1.3) * 0.6, PEAK + 0.01)
    for i, tt in enumerate((0.38, 0.62, 0.80, 1.10)):
        b = place(b, wet_drop(rng, 300 + 40 * i, 0.8), PEAK + tt, gain=0.7, pan=(-0.3, 0.2, -0.1, 0.3)[i])
        b = place(b, bowl(rng, 208, 0.9, 0.8) * 0.2, PEAK + tt + 0.006)
    return reverb(b, ir("hall"), 0.28)


def s_reel_bonus_win_big_souls(rng):
    """Bonus – Dusze: akord szklanej harmoniki (g-moll), cichy chór i wydech."""
    b = _prize_hit(rng, 0.7)
    for i, m in enumerate((67, 74, 79, 82)):  # G4 D5 G5 Bb5
        b = place(b, glass_tone(rng, midi_hz(m), 2.0 - 0.15 * i) * (0.6 - 0.08 * i), PEAK + 0.05 * i,
                  pan=-0.4 + 0.27 * i)
    ch = formant_voice(1.7, midi_hz(55), rng, vowel="o", breath=0.25, att=0.2, rel=0.8)
    b = place(b, lp(ch, 2600) * 0.2, PEAK + 0.02)
    b = place(b, breath(rng, 1.4, 500, 2400, peak=0.4) * 0.3, PEAK)
    return reverb(b, ir("hall"), 0.34)


def s_reel_bonus_win_big_sand(rng):
    """Bonus – piasek: długie sypnięcie, duże szkło klepsydry, dzwon rurowy."""
    b = _prize_hit(rng, 0.8)
    b = place(b, sand(rng, PEAK + 0.05, peak=0.9) * 0.3, 0.0)
    b = place(b, crystal(rng, 1570, 1.4, 1.0) * 0.6, PEAK, pan=-0.2)
    b = place(b, crystal(rng, 2090, 1.1, 0.8) * 0.4, PEAK + 0.12, pan=0.25)
    b = place(b, tubebell(rng, midi_hz(62), 1.8, 0.35, 0.6), PEAK)
    b = place(b, sand(rng, 1.5, peak=0.15) * 0.5, PEAK + 0.03)
    return reverb(b, ir("hall"), 0.28)


def s_reel_bonus_win_schematic(rng):
    """Bonus – schemat (części): garść śrub o blachę, lekki młotek, pergamin."""
    b = _prize_hit(rng, 0.7)
    n = n_of(PEAK)
    paper = bp(noise(n, rng), 1200, 5000) * swell(n, 0.02, 0.05, 0.7) * smooth_rand(n, rng, 30.0, 0.3, 1.0)
    b = place(b, paper * 0.25, 0.0)
    b = place(b, hammer(rng, 1420, 0.6, 0.5) * 0.6, PEAK)
    b = place(b, modal(1.2, 410, PLATE[0], [d * 1.2 for d in PLATE[1]], PLATE[2], rng, detune=0.01) * 0.35, PEAK)
    b = place(b, screws(rng, 0.9, 9) * 0.7, PEAK + 0.04, pan=0.1)
    return reverb(b, ir("stone"), 0.24)


def s_reel_bonus_win_scar(rng):
    """Bonus – Blizna: ostrze po osełce, cięcie, niski języczek i jedna kropla."""
    b = _prize_hit(rng, 0.9)
    n = n_of(PEAK)
    b = place(b, sweep_bp(noise(n, rng), 2200, 6500, q=3.5, blocks=16) * swell(n, 0.01, 0.03, 0.8) * 0.45, 0.0)
    b = place(b, modal(1.3, 196, PLATE[0], [d * 1.3 for d in PLATE[1]], PLATE[2], rng, detune=0.01) * 0.45, PEAK)
    b = place(b, organ(rng, (33, 40), 1.3, reed=0.7, sag=0.03, att=0.08) * 0.5, PEAK + 0.02)
    b = place(b, wet_drop(rng, 340, 0.8), PEAK + 0.75, gain=0.6, pan=0.2)
    return reverb(b, ir("hall"), 0.28)


def s_reel_bonus_win_jackpot(rng):
    """Bonus – jackpot: cios, bicie dzwonów (D-F-A-D dwa razy), organy d-moll kończone durowo, deszcz monet."""
    b = _prize_hit(rng, 1.3)
    b = place(b, hammer(rng, 820, 1.2, 0.7) * 0.8, PEAK)
    for r in range(2):
        for i, m in enumerate((62, 65, 69, 74)):
            b = place(b, handbell(rng, midi_hz(m), 1.6, 0.5 - 0.1 * r, 0.9), PEAK + 0.06 + 0.11 * i + 0.62 * r,
                      pan=-0.45 + 0.3 * i)
    b = place(b, organ(rng, (38, 50, 57, 62, 65), 1.5, reed=0.45, sag=0.0, rel=0.25) * 0.9, PEAK + 0.02)
    b = place(b, organ(rng, (38, 50, 57, 62, 66), 1.9, reed=0.5, sag=0.025, rel=0.7) * 0.95, PEAK + 1.45)
    b = place(b, church_bell(rng, midi_hz(50), 2.4, 0.5, 0.6), PEAK + 1.45)
    b = place(b, coins(rng, 2.6, 34) * 0.45, PEAK + 0.2)
    return reverb(b, ir("hall"), 0.32)


# =========================================================== gorąca seria (Hazardzista)

def embers(rng, dur: float, dens0: float, dens1: float) -> np.ndarray:
    """Żar: trzaski węgli (gęstość dens0 → dens1 na sekundę) i cichy szum płomienia."""
    n = n_of(dur)
    x = crackle(n, rng, np.linspace(dens0, dens1, n), 900, 6000, grain=0.006) * 2.2
    return x + lp(noise(n, rng), 500) * 0.12 * (0.6 + 0.4 * smooth_rand(n, rng, 9.0, 0.0, 1.0))


def s_hot_start(rng):
    """Zapłon: krzesiwo, buchnięcie ognia, kamień pęka od żaru, węgle trzaskają."""
    b = place(empty(1.7), click_metal(rng, f0=3400, dec=0.03, amp=0.6, wood=0.0), 0.0)
    b = place(b, whoomp(rng, 1.0, 1.0), 0.05)
    b = place(b, cabinet(rng, 70, 0.8), 0.06)
    b = place(b, to_st(embers(rng, 1.3, 60, 8)) * swell(n_of(1.3), 0.02, 0.6, 0.2)[:, None] * 0.6, 0.08)
    b = place(b, organ(rng, (38, 45), 0.9, reed=0.6, sag=0.0, att=0.2, rel=0.5) * 0.25, 0.1)
    return reverb(b, ir("stone"), 0.22)


def s_hot_step(rng):
    """Kolejny stopień: dmuchnięcie miecha, żar bucha, kowalskie „ting” (kod podnosi wysokość z poziomem)."""
    b = place(empty(0.9), breath(rng, 0.3, 300, 1600, peak=0.7) * 0.6, 0.0)
    b = place(b, whoomp(rng, 0.5, 0.6), 0.12)
    b = place(b, hammer(rng, 1320, 0.4, 0.8) * 0.4, 0.13)
    b = place(b, embers(rng, 0.5, 70, 10) * 0.5, 0.14)
    return reverb(b, ir("stone"), 0.2)


def s_hot_end(rng):
    """Zgaśnięcie: woda na węgle – długi syk, para opada, ostatnie trzaski, kamień stygnie tępym stukiem."""
    n = n_of(1.2)
    hiss = hp(noise(n, rng), 3500) * env_ad(n, 0.015, 0.9) * (0.6 + 0.4 * smooth_rand(n, rng, 30.0, 0.0, 1.0))
    b = place(empty(1.6), hiss * 0.5, 0.0)
    b = place(b, breath(rng, 1.1, 1800, 350, peak=0.15) * 0.6, 0.02)
    b = place(b, embers(rng, 0.9, 25, 2) * 0.35, 0.1)
    b = place(b, cabinet(rng, 62, 0.7), 0.04)
    return reverb(b, ir("stone"), 0.25)


# =========================================================== umiejętność „pioruny”

def zap(rng, dur: float, bright=1.0) -> np.ndarray:
    """Suchy trzask wyładowania: ostry impuls + rwany, szeroki szum (iskra), bez tonu."""
    n = n_of(dur)
    gate = (smooth_rand(n, rng, 180.0, 0.0, 1.0) > 0.45) * 1.0
    x = hp(noise(n, rng), 1200 / bright) * gate * env_ad(n, 0.0005, dur * 0.8)
    x[:n_of(0.003)] += noise(n_of(0.003), rng) * 0.7
    return lp(x, 9000 * bright)


def thunder(rng, dur: float, amp=1.0) -> np.ndarray:
    """Grzmot w kamiennej hali: niski, toczący się szum z kilkoma nawrotami."""
    n = n_of(dur)
    roll = 0.4 + 0.6 * smooth_rand(n, rng, 7.0, 0.0, 1.0)
    return lp(noise(n, rng), 260) * roll * env_ad(n, 0.004, dur * 0.9) * 3.0 * amp


def s_skill_bolt_charge(rng):
    """Ładowanie: trzy symbole po kolei – iskrzenie coraz gęstsze i wyżej, szkło butelki lejdejskiej; wdech w 1,10 s."""
    b = empty(1.35)
    for i, tt in enumerate((0.0, 0.36, 0.72)):
        n = n_of(0.5)
        sp = crackle(n, rng, np.linspace(40, 160 + 80 * i, n), 1500, 8000, grain=0.003) * swell(n, 0.01, 0.1, 0.8)
        b = place(b, sp * (1.2 + 0.4 * i), tt, pan=(i - 1) * 0.4)
        b = place(b, glass_tone(rng, midi_hz(62 + 5 * i), 0.6, att=0.12) * 0.3, tt, pan=(i - 1) * 0.4)
        b = place(b, pawl(rng, 2200 + 300 * i, 0.5), tt, pan=(i - 1) * 0.4)
    b = place(b, breath(rng, 0.25, 400, 3200, peak=0.9) * 0.8, 1.10)
    return reverb(b, ir("stone"), 0.18)[:n_of(1.38)]


def s_skill_bolt_cast(rng):
    """Błysk umiejętności: ostry trzask pioruna, buchnięcie, grzmot toczy się po hali."""
    b = place(empty(2.2), zap(rng, 0.22, 1.2) * 1.2, 0.0)
    b = place(b, thump(0.8, 140, 40, rng, body=0.4, noise_amt=0.5, nf=500) * 1.2, 0.005)
    b = place(b, whoomp(rng, 0.8, 0.7), 0.02)
    b = place(b, thunder(rng, 1.8), 0.03)
    b = place(b, zap(rng, 0.12, 0.8) * 0.4, 0.16, pan=0.4)
    return reverb(b, ir("hall"), 0.3)


def _strike(rng, f: float, bright: float) -> np.ndarray:
    b = place(empty(0.5), zap(rng, 0.07, bright), 0.0)
    b = place(b, thump(0.3, f * 2.2, f, rng, body=0.11, noise_amt=0.7, nf=1200), 0.002)
    b = place(b, bone(rng, dur=0.1, amp=0.3), 0.05 + 0.02 * bright, pan=0.3)  # odprysk posadzki
    return reverb(b, ir("box"), 0.2)[:n_of(0.45)]


def s_skill_bolt_strike(rng):
    return _strike(rng, 82.0, 1.0)


def s_skill_bolt_strike_2(rng):
    return _strike(rng, 68.0, 0.8)


def s_skill_bolt_strike_3(rng):
    return _strike(rng, 96.0, 1.25)


# =========================================================== umiejętności „krwawy deszcz” i „nadgodziny”

def splat(rng, dur: float, heavy=1.0) -> np.ndarray:
    """Chlust gęstej cieczy o kamień: niski cios, rozlewający się mokry szum, bąble."""
    n = n_of(dur)
    x = lp(noise(n, rng), 1500) * env_ad(n, 0.012, dur * 0.7) * (0.45 + 0.55 * smooth_rand(n, rng, 24.0, 0.0, 1.0))
    th = thump(min(dur, 0.6), 120, 44, rng, body=0.25, noise_amt=0.7, nf=600) * heavy
    x[:len(th)] += th[:n]
    b = to_st(x)
    for i in range(int(9 * dur) + 3):
        b = place(b, bubble(rng, rng.uniform(170, 460), dur=0.09, rise=1.6, glass=0.0) * rng.uniform(0.2, 0.5),
                  rng.uniform(0.03, dur * 0.75), pan=rng.uniform(-0.6, 0.6))
    return b


def s_skill_rain_charge(rng):
    """Trzy ciężkie krople, coraz niżej i ciężej, wdech w 0,60 s."""
    b = empty(0.85)
    for i, tt in enumerate((0.0, 0.20, 0.40)):
        b = place(b, wet_drop(rng, 400 - 90 * i, 1.0 + 0.3 * i), tt, pan=(i - 1) * 0.4)
        b = place(b, organ(rng, (38 - 2 * i,), 0.4, reed=0.5, sag=0.0, att=0.08, rel=0.2) * 0.16, tt)
    b = place(b, breath(rng, 0.16, 300, 1500, peak=0.9) * 0.7, 0.58)
    return reverb(b, ir("stone"), 0.18)[:n_of(0.85)]


def s_skill_rain_cast(rng):
    """Chlust przez całe pole: cios, rozlew, głuchy pogłos hali."""
    b = place(empty(1.6), splat(rng, 1.1, 1.3), 0.0)
    b = place(b, whoomp(rng, 0.7, 0.8), 0.0)
    b = place(b, thunder(rng, 1.2, 0.6), 0.05)
    return reverb(b, ir("hall"), 0.26)


def s_skill_rain_fall(rng):
    """Ulewa krwi 4,1 s: gruby, ciemny deszcz, ciężkie krople o kamień, pomruk; narasta 0,35 s, cichnie od 2,9 s."""
    d = 4.1
    n = n_of(d)
    env = np.interp(t_of(n), [0, 0.35, 2.9, d], [0, 1, 1, 0])
    b = np.stack([(bp(noise(n, rng), 350, 2600) * 0.5 + bp(noise(n, rng), 2600, 6000) * 0.10)
                  * (0.7 + 0.3 * smooth_rand(n, rng, 5.0, 0.0, 1.0)) for _ in range(2)], axis=1)
    b += to_st(lp(noise(n, rng), 160) * 1.1)
    b *= env[:, None]
    for tt in np.sort(rng.uniform(0.1, 3.5, 95)):
        a = 0.5 * float(np.interp(tt, [0, 0.35, 2.9, d], [0, 1, 1, 0])) * rng.uniform(0.3, 1.0)
        b = place(b, wet_drop(rng, rng.uniform(180, 420), 0.7) * a, tt, pan=rng.uniform(-0.8, 0.8))
    return reverb(b, ir("stone"), 0.16)[:n_of(d + 0.4)]


def s_skill_rain_ash(rng):
    """Deszcz popiołu 4,1 s (bez krwi): głuchy wiatr i suche ziarna."""
    d = 4.1
    n = n_of(d)
    x = lp(noise(n, rng), 420) * (0.4 + 0.6 * smooth_rand(n, rng, 2.0, 0.0, 1.0))
    x += crackle(n, rng, np.full(n, 26.0), 1200, 5000, grain=0.004) * 0.5
    return reverb(x * np.interp(t_of(n), [0, 0.5, 2.9, d], [0, 1, 1, 0]), ir("hall"), 0.25)[:n_of(d + 0.4)]


def s_skill_overtime_charge(rng):
    """Zegar kontrolny: trzy ciężkie przeskoki wskazówki, sprężyna się napina."""
    b = empty(0.85)
    for i, tt in enumerate((0.0, 0.20, 0.40)):
        b = place(b, pawl(rng, 1500 + 250 * i, 1.0, wood=0.5), tt, pan=(i - 1) * 0.4)
        b = place(b, hammer(rng, 420 + 60 * i, 0.18, 0.5) * 0.35, tt + 0.004)
        b = place(b, cabinet(rng, 90, 0.6), tt)
    for i in range(6):
        b = place(b, pawl(rng, 2600 + 120 * i, 0.35), 0.56 + 0.024 * i)
    return reverb(b, ir("box"), 0.2)[:n_of(0.8)]


def s_skill_overtime_cast(rng):
    """Odbicie karty: „ka-czunk” prasy, blacha i jeden suchy dzwonek; potem zaskakują jarzeniówki."""
    b = place(empty(1.5), clunk(rng) * 1.0, 0.0)
    b = place(b, thump(0.5, 150, 52, rng, body=0.2, noise_amt=0.6, nf=900), 0.0)
    b = place(b, hammer(rng, 300, 0.35, 0.9) * 0.6, 0.045)
    b = place(b, handbell(rng, 1180.0) * 0.30, 0.06)
    for i in range(4):
        b = place(b, pawl(rng, 3100, 0.35, wood=0.0), 0.30 + 0.13 * i, pan=0.7 - 0.45 * i)
    hum = sum(np.sin(2 * np.pi * f * t_of(n_of(1.0))) * a for f, a in ((100, 0.10), (200, 0.05), (400, 0.02)))
    b = place(b, hum * swell(n_of(1.0), 0.05, 0.3, 0.4), 0.32)
    return reverb(b, ir("stone"), 0.2)


def s_skill_overtime_siren(rng):
    """Syrena zmiany 3,1 s: dwie zardzewiałe tuby rozpędzają się, wyją i opadają; pod spodem przyspieszona hala."""
    d = 3.1
    n = n_of(d)
    f = np.interp(t_of(n), [0, 0.75, 2.1, d], [105, 392, 400, 170])
    x = np.zeros(n)
    for k, det in enumerate((1.0, 1.012)):
        ph = 2 * np.pi * np.cumsum(f * det * (1 + 0.004 * smooth_rand(n, rng, 9.0, -1.0, 1.0))) / SR
        x += sum(np.sin(ph * h) / h ** 1.1 for h in range(1, 9)) * (0.6 if k else 1.0)
    x = lp(np.tanh(x * 0.9), 2300) * np.interp(t_of(n), [0, 0.35, 2.1, d], [0, 1, 0.9, 0]) * 0.42
    b = to_st(x)
    tt, step = 0.2, 0.26
    while tt < 2.9:  # tłoki coraz szybciej
        b = place(b, thump(0.18, 130, 60, rng, body=0.07, noise_amt=0.6, nf=1100) * 0.45, tt, pan=rng.uniform(-0.6, 0.6))
        b = place(b, pawl(rng, 1700, 0.3), tt + step * 0.5, pan=rng.uniform(-0.6, 0.6))
        tt += step
        step = max(0.09, step * 0.90)
    return fade(reverb(b, ir("hall"), 0.30)[:n_of(3.9)], 0.0, 0.5)


def s_skill_overtime_stamp(rng):
    """Stempel godziny: ciężka pieczęć o blat, blaszany odskok."""
    b = place(empty(0.9), thump(0.6, 170, 40, rng, body=0.3, noise_amt=0.8, nf=1000) * 1.3, 0.0)
    b = place(b, clunk(rng) * 0.7, 0.004)
    b = place(b, cabinet(rng, 58, 1.0), 0.006)
    b = place(b, pawl(rng, 1500, 0.5), 0.12)
    return reverb(b, ir("stone"), 0.22)


SOUNDS = {
    "reel_spin": (s_reel_spin, "wajcha i rozbieg: skrzyp, zapadka, dobicie z łańcuchem, koło zamachowe, stopy"),
    "reel_bonus_spin": (s_reel_bonus_spin, "spin bonusowy: cięższe dobicie, wolne ciężkie bębny, 3 stopy"),
    "reel_stop_1": (s_reel_stop_1, "stop bębna 1: suche drewno o szafę"),
    "reel_stop_2": (s_reel_stop_2, "stop bębna 2: żelazo o żelazo, krótki brzęk"),
    "reel_stop_3": (s_reel_stop_3, "stop bębna 3: najcięższy + mosiężny brzęk, zapadka dosiada"),
    "reel_stop_tense": (s_reel_stop_tense, "ostatni bęben przy „prawie”: skrzyp, ciężki cios, łańcuch, dzwon"),
    "reel_near_miss": (s_reel_near_miss, "„prawie”: zapadka nie zaskoczyła – ześlizg w dół, tępy stuk, wydech"),
    "tick": (s_tick, "tyknięcie zapadki (napięcie przed ostatnim bębnem)"),
    "reel_win_blood": (s_reel_win_blood, "Krew: trzy ciężkie mokre krople w miedzianą misę"),
    "reel_win_soul": (s_reel_win_soul, "Dusze: szklany ton harmoniki + wydech"),
    "reel_win_skull": (s_reel_win_skull, "czaszka: trzy puste stuki kości + niski dzwon rurowy"),
    "reel_win_key": (s_reel_win_key, "klucz: zgrzyt w zamku, trzy zapadki, rygiel"),
    "reel_win_crown": (s_reel_win_crown, "korona: mosiężny dzwon A + kwinta, trzy monety"),
    "reel_win_hourglass": (s_reel_win_hourglass, "klepsydra: sypnięcie piasku + dwa brzęki szkła"),
    "reel_win_seal": (s_reel_win_seal, "pieczęć: sygnet w gorący lak – docisk, syk, dwa mosiężne brzęki"),
    "reel_win_survivor": (s_reel_win_survivor, "Ocalony: jeden dzwon kaplicy + westchnienie"),
    "reel_win_tier_2": (s_reel_win_tier_2, "warstwa średniej wygranej: niskie dęte D–A + monety"),
    "reel_win_tier_3": (s_reel_win_tier_3, "warstwa dużej wygranej: cios, akord organów, dzwon, monety"),
    "reel_wild": (s_reel_wild, "wild na linii: docisk pieczęci + syk laku"),
    "reel_payout": (s_reel_payout, "wypłata: żetony i kostki na drewnianą tackę"),
    "reel_bonus_tease_1": (s_reel_bonus_tease_1, "zapowiedź bonusu 1: stuk kości + dzwon D3"),
    "reel_bonus_tease_2": (s_reel_bonus_tease_2, "zapowiedź bonusu 2: wyżej (F3), cięższy cios, łańcuch"),
    "reel_bonus_tease_3": (s_reel_bonus_tease_3, "zapowiedź bonusu 3: A3, cios, łańcuch, dęte, dzwon"),
    "reel_bonus_trigger": (s_reel_bonus_trigger, "nakręcanie: miech, skrzyp, 3 zapadki, dzwon 0,62"),
    "reel_big_shot": (s_reel_big_shot, "wejście bonusu: cios, łańcuchy, fanfara rozstrojonych organów"),
    "reel_bonus_morph": (s_reel_bonus_morph, "maszyna się otwiera: wrota, zębatki, łańcuch, rygiel 1,72"),
    "reel_bonus_win_big_blood": (s_reel_bonus_win_big_blood, "bonus – Krew: chlust do kotła, misa, krople"),
    "reel_bonus_win_big_souls": (s_reel_bonus_win_big_souls, "bonus – Dusze: szklany akord, chór, wydech"),
    "reel_bonus_win_big_sand": (s_reel_bonus_win_big_sand, "bonus – piasek: sypnięcie, szkło, dzwon"),
    "reel_bonus_win_schematic": (s_reel_bonus_win_schematic, "bonus – schemat: śruby o blachę, młotek"),
    "reel_bonus_win_scar": (s_reel_bonus_win_scar, "bonus – Blizna: ostrze, cięcie, niski języczek"),
    "reel_bonus_win_jackpot": (s_reel_bonus_win_jackpot, "bonus – jackpot: dzwony, organy, deszcz monet"),
    "hot_start": (s_hot_start, "gorąca seria – start: krzesiwo, buchnięcie ognia, trzask węgli"),
    "hot_step": (s_hot_step, "gorąca seria – kolejny stopień: miech, żar, kowalskie „ting”"),
    "hot_end": (s_hot_end, "gorąca seria – koniec: syk wody na węglach, para, tępy stuk"),
    "skill_bolt_charge": (s_skill_bolt_charge, "pioruny – ładowanie: trzy iskrzenia coraz wyżej, wdech 1,10"),
    "skill_bolt_cast": (s_skill_bolt_cast, "pioruny – błysk: trzask, buchnięcie, grzmot po hali"),
    "skill_bolt_strike": (s_skill_bolt_strike, "pioruny – uderzenie w posadzkę (krótkie)"),
    "skill_bolt_strike_2": (s_skill_bolt_strike_2, "pioruny – uderzenie, wariant niższy"),
    "skill_bolt_strike_3": (s_skill_bolt_strike_3, "pioruny – uderzenie, wariant jaśniejszy"),
    "skill_rain_charge": (s_skill_rain_charge, "krwawy deszcz – ładowanie: trzy ciężkie krople, wdech 0,60"),
    "skill_rain_cast": (s_skill_rain_cast, "krwawy deszcz – chlust krwi przez pole"),
    "skill_rain_fall": (s_skill_rain_fall, "krwawy deszcz – ulewa 4,1 s z narastaniem i cichnięciem"),
    "skill_rain_ash": (s_skill_rain_ash, "krwawy deszcz bez krwi – wiatr i suchy popiół 4,1 s"),
    "skill_overtime_charge": (s_skill_overtime_charge, "nadgodziny – trzy przeskoki zegara, naciąg sprężyny"),
    "skill_overtime_cast": (s_skill_overtime_cast, "nadgodziny – odbicie karty, jarzeniówki"),
    "skill_overtime_siren": (s_skill_overtime_siren, "nadgodziny – syrena zmiany 3,1 s, tłoki przyspieszają"),
    "skill_overtime_stamp": (s_skill_overtime_stamp, "nadgodziny – stempel godziny"),
}

# najdłuższy dopuszczalny plik [s] – ogon pogłosu ścinany miękko (pokaz linii trwa 1,1–2,0 s)
MAX_S = {"reel_win_": 2.4, "reel_win_tier_3": 3.2, "reel_bonus_tease_": 1.8, "reel_bonus_win_": 4.2,
         "reel_bonus_win_jackpot": 6.2, "tick": 0.15}
LOUD: dict = {}


def trim_tail(x: np.ndarray, floor_db: float = -66.0) -> np.ndarray:
    a = np.abs(x).max(axis=1)
    above = np.nonzero(a > 10 ** (floor_db / 20))[0]
    end = min(len(x), (above[-1] if len(above) else 0) + n_of(0.05))
    return fade(x[:end], 0.0, min(0.05, end / SR / 4))


def render(sid: str) -> np.ndarray:
    x = SOUNDS[sid][0](rng_for("v3_" + sid))
    x = to_st(x) if x.ndim == 1 else x
    x = trim_tail(hp(x, 28))
    pre = max((k for k in MAX_S if sid.startswith(k)), key=len, default="")  # najdłuższy pasujący przedrostek
    if pre and len(x) > n_of(MAX_S[pre]):
        x = fade(x[:n_of(MAX_S[pre])], 0.0, min(0.5, MAX_S[pre] * 0.3))
    g_loud = 10 ** ((TARGET_ST - st_loudness(x)) / 20)
    g_peak = 10 ** ((PEAK_MAX + MAX_LIMIT_DB) / 20) / (np.abs(x).max() + 1e-12)
    y = x * min(g_loud, g_peak)
    lim = 10 ** (PEAK_MAX / 20)
    if np.abs(y).max() > lim:
        y = soft_limit(y, lim)
    LOUD[sid] = st_loudness(y)
    return y


def make_review(done: dict, out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    gap = np.zeros((n_of(0.6), 2))
    parts, lines, t = [], [], 0.0
    for sid, x in done.items():
        lines.append(f"{t:7.2f} s  {sid:26s} {len(x) / SR:5.2f} s  {SOUNDS[sid][1]}")
        parts += [x, gap]
        t += len(x) / SR + 0.6
    write_wav(os.path.join(out_dir, "wszystkie_po_kolei.wav"), np.concatenate(parts) * 10 ** (-3 / 20))
    with open(os.path.join(out_dir, "wszystkie_po_kolei.txt"), "w", encoding="utf-8") as f:
        f.write("Dźwięki automatu v3 po kolei (start w pliku wszystkie_po_kolei.wav, id, długość, opis).\n"
                "Wszystkie znormalizowane do tej samej głośności; w grze miks ustawia data/audio.json → volume_db.\n\n")
        f.write("\n".join(lines) + "\n")


def main(argv: list[str]) -> None:
    if "--list" in argv:
        for k, (_, d) in SOUNDS.items():
            print(f"{k:26s} {d}")
        return
    review = None
    if "--review" in argv:
        review = argv[argv.index("--review") + 1]
        argv = [a for a in argv if a not in ("--review", review)]
    ids = [a for a in argv if not a.startswith("-")] or list(SOUNDS)
    done = {}
    for sid in ids:
        x = render(sid)
        write_wav(os.path.join(OUT, sid + ".wav"), x)
        done[sid] = x
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        print(f"{sid:26s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {LOUD[sid]:6.1f}")
    if review:
        make_review(done, review)


if __name__ == "__main__":
    main(sys.argv[1:])
