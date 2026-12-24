#!/usr/bin/env python3
"""Maszyny, łup i wygrane w brzmieniu automatu + ostatnie 30 s (24.12.2026, życzenie autora: „w takie dźwięki pójdźmy
we wszystkich maszynach, we wszystkich wygranych”). Te same klocki i ta sama obróbka co zestaw v3 automatu
(gen_reel_sfx.py): zapadka, drewniana szafa, mosiężna sprężyna, miedziana misa, szkło, dzwonki, krótki pogłos skrzyni.

  python3 tools/audio/gen_machine_sfx.py [id…]     # → assets/sfx/v3/<id>.wav
  python3 tools/audio/gen_machine_sfx.py --list

Rozstrzygnięcie pod Maszyną gra WARSTWAMI (jak symbol + stopień wygranej na automacie), wszystkie od tej samej klatki:
- machine_<def>_hit – podpis Maszyny (machine_cycle_finished): własny ton sprężyny, rytm zapadek, materiał, długość,
- machine_hit_kill / machine_hit_spare – zabójstwo / ocalenie w Pokucie,
- machine_trial_win / machine_trial_lose – wynik Próby (wygrana mocniejsza niż zwykły łup),
- loot_blood / loot_souls – łup; w pliku 0,07 s ciszy, żeby padał tuż PO uderzeniu.
machine_<def>_work – start cyklu: nakręcenie tej samej Maszyny, ciemniej i ciszej.
alembic_win_1/2/3 – trafienie w 0,20 / 0,20 / 0,50 s pliku (AlembicWinFx.SND_LEAD).
alarm_enter – JEDNO tyknięcie zegara przy zejściu poniżej progu alarmu (timer robi się czerwony).
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import (bp, empty, fade, hp, lp, midi_hz, modal, n_of, noise, place, reverb, rng_for, soft_limit,  # noqa: E402
                 st_loudness, strike, thump, to_st, write_wav)
from gen_old_sfx import WIN_AT, bubble, bubbling, chain, creak, crystal, hammer, lp_st, pipe  # noqa: E402
from gen_reel_sfx import (MAX_LIMIT_DB, OUT, PEAK_MAX, TARGET_ST, bowl, breath, cabinet, coins, glass_tone,  # noqa: E402
                          ir, organ, pawl, sand, trim_tail, wet_drop)
from gen_sfx import bone, church_bell, click_metal, clunk, handbell  # noqa: E402

LOOT_AT = 0.07


# =========================================================== Maszyny: materiał

def m_sand_cage(rng):
    b = place(empty(), clunk(rng, f=92, metal=520, body=0.14, dur=0.3, metal_amt=0.5), 0.0)
    return place(b, sand(rng, 0.28, peak=0.3) * 0.5, 0.03)


def m_acid_vat(rng):
    b = place(empty(), bowl(rng, 236, 0.4, 0.5) * 0.6, 0.0)
    for i, f in enumerate((360, 520, 700)):
        b = place(b, bubble(rng, f, dur=0.06, rise=1.8, glass=0.0) * 0.6, 0.02 + 0.07 * i, pan=0.2 * (i - 1))
    return place(b, hp(noise(n_of(0.3), rng), 4200) * np.linspace(1, 0, n_of(0.3)) ** 2 * 0.12, 0.03)


def m_iron_maiden(rng):
    b = place(empty(), clunk(rng, f=78, metal=330, body=0.2, dur=0.35, amp=1.1, metal_amt=0.55), 0.0, pan=-0.15)
    return place(b, clunk(rng, f=104, metal=460, body=0.12, dur=0.25, amp=0.7, metal_amt=0.6), 0.11, pan=0.15)


def m_great_wheel(rng):
    b = place(empty(), clunk(rng, f=66, metal=250, body=0.24, dur=0.4, amp=1.1, metal_amt=0.4), 0.0)
    return place(b, creak(rng, 0.3, 170, 120, rough=45) * 0.25, 0.04)


def m_glass_walk(rng):
    b = place(empty(), crystal(rng, 2349, 0.3, 0.25) * 0.5, 0.0, pan=-0.2)
    b = place(b, crystal(rng, 2960, 0.25, 0.2) * 0.4, 0.07, pan=0.2)
    return place(b, crystal(rng, 3730, 0.2, 0.14) * 0.2, 0.11)


def m_cage_of_shame(rng):
    b = place(empty(), handbell(rng, midi_hz(77), 0.4, 0.45, 0.35), 0.0)  # F5 – dzwonek pręgierza
    return place(b, to_st(chain(rng, 0.25, 4, 900, 2100)) * 0.25, 0.03)


def m_needle_chair(rng):
    b = empty()
    for i in range(4):  # igły wchodzą szybko, jedna po drugiej
        b = place(b, click_metal(rng, f0=3300 + 260 * i, dec=0.04, amp=0.55, wood=0.2), 0.035 * i, pan=0.25 * (-1) ** i)
    return b


def m_breath_chamber(rng):
    b = place(empty(), breath(rng, 0.38, 420, 1500, peak=0.3) * 0.7, 0.0)
    return place(b, pipe(rng, midi_hz(50), 0.32, att=0.03, rel=0.18, reed=0.2) * 0.35, 0.02)


def m_key_chest(rng):
    b = place(empty(), click_metal(rng, f0=2700, dec=0.05, amp=0.6, wood=0.2), 0.0, pan=0.1)
    return place(b, clunk(rng, f=118, metal=640, body=0.12, dur=0.25, amp=0.8, metal_amt=0.55), 0.08)


def m_clock_collar(rng):
    b = place(empty(), pawl(rng, 2700, 0.7), 0.0, pan=-0.2)
    b = place(b, pawl(rng, 2050, 0.8), 0.13, pan=0.2)  # tik – tak
    return place(b, handbell(rng, midi_hz(81), 0.3, 0.2, 0.25), 0.13)


def m_blood_jar(rng):
    b = place(empty(), glass_tone(rng, midi_hz(69), 0.4, att=0.004) * 0.35, 0.0)
    return place(b, wet_drop(rng, 400, 0.8) * 0.7, 0.05)


def m_coil_of_fate(rng):
    n = n_of(0.42)
    k = np.linspace(0, 1, n)
    spring = modal(0.42, 233, [1.0, 1.52, 2.31, 3.4, 4.9], [0.4, 0.34, 0.26, 0.18, 0.12], [1.0, 0.7, 0.5, 0.35, 0.2],
                   rng, detune=0.01, drift=0.05)
    return place(empty(), spring * (1 + 0.6 * np.sin(2 * np.pi * (26 - 14 * k) * k * 0.42)) * 0.45, 0.0)


# def: (materiał, ton sprężyny MIDI, szafa Hz, zapadka Hz, chwile zapadek, długość s, opis)
MACHINES = {
    "sand_cage": (m_sand_cage, 86, 104, 2150, (0.0,), 0.34, "krata i sypnięcie piasku, jedna zapadka"),
    "acid_vat": (m_acid_vat, 81, 92, 1900, (0.0, 0.12), 0.40, "kadź: misa, trzy bąble, syk"),
    "iron_maiden": (m_iron_maiden, 77, 80, 1750, (0.0, 0.11), 0.42, "dwa ciężkie domknięcia żelaza"),
    "great_wheel": (m_great_wheel, 74, 72, 1650, (0.0, 0.10, 0.18), 0.48, "koło: trzy zapadki, skrzyp, najniższe"),
    "glass_walk": (m_glass_walk, 93, 128, 2500, (0.0,), 0.32, "trzy pęknięcia szkła coraz wyżej"),
    "cage_of_shame": (m_cage_of_shame, 89, 112, 2250, (0.0, 0.09), 0.40, "dzwonek pręgierza i łańcuszek"),
    "needle_chair": (m_needle_chair, 91, 120, 2600, (0.0,), 0.30, "cztery szybkie igły"),
    "breath_chamber": (m_breath_chamber, 82, 98, 2000, (0.0,), 0.44, "wydech i niska piszczałka"),
    "key_chest": (m_key_chest, 88, 116, 2350, (0.0, 0.08), 0.34, "klucz i rygiel"),
    "clock_collar": (m_clock_collar, 84, 108, 2700, (0.0, 0.13), 0.38, "tik–tak i mały dzwonek"),
    "blood_jar": (m_blood_jar, 79, 96, 2050, (0.0,), 0.38, "szkło słoja i jedna ciężka kropla"),
    "coil_of_fate": (m_coil_of_fate, 76, 86, 1850, (0.0, 0.07, 0.14), 0.46, "drgająca cewka, trzy zapadki"),
}


def machine_hit(mid: str):
    mat, ton, cab, pf, beats, dur, _ = MACHINES[mid]

    def f(rng):
        b = empty(0.5)
        for i, tt in enumerate(beats):  # podpis `mech` automatu przestrojony na tę Maszynę
            b = place(b, pawl(rng, pf * (1 + 0.06 * i), 0.8 - 0.15 * i), tt)
        b = place(b, cabinet(rng, cab, 0.9), 0.004)
        b = place(b, modal(0.4, midi_hz(ton), [1.0, 2.76, 5.4], [0.24, 0.12, 0.06], [1.0, 0.4, 0.2], rng) * 0.2, 0.012)
        b = place(b, mat(rng) * 1.1, 0.01)
        return cut(reverb(b, ir("box"), 0.2), dur)
    return f


def machine_work(mid: str):
    mat, _, cab, pf, beats, dur, _ = MACHINES[mid]

    def f(rng):
        b = empty(0.5)
        k = len(beats) + 2
        for i in range(k):  # nakręcanie: zapadki w górę, potem Maszyna siada
            b = place(b, pawl(rng, pf * (0.78 + 0.06 * i), 0.3 + 0.1 * i), 0.045 * i, pan=-0.1)
        b = place(b, cabinet(rng, cab * 0.85, 0.7), 0.045 * k)
        b = place(b, lp_st(mat(rng), 2600) * 0.5, 0.045 * k)
        return cut(reverb(b, ir("box"), 0.18), dur + 0.02)
    return f


def cut(x: np.ndarray, dur: float) -> np.ndarray:
    """Krótko: twardy limit długości z miękkim ogonem (dźwięk pada dziesiątki razy na minutę)."""
    return fade(x[:n_of(dur)], 0.0, dur * 0.45)


# =========================================================== wynik i łup

def s_kill(rng):
    """Zabójstwo: jedno pęknięcie kości, mokry tępy cios (bez trzech stuków i dzwonu – to czaszka automatu)."""
    b = place(empty(0.4), bone(rng, dur=0.14, amp=0.9), 0.0, pan=-0.1)
    b = place(b, thump(0.32, 210, 62, rng, body=0.15, noise_amt=0.7, nf=900), 0.004)
    b = place(b, bp(noise(n_of(0.2), rng), 700, 2800) * np.exp(-np.linspace(0, 7, n_of(0.2))) * 0.35, 0.012)
    return cut(reverb(b, ir("box"), 0.18), 0.32)


def s_spare(rng):
    """Ocalenie: zapadka puszcza (w górę), oddech."""
    b = empty(0.4)
    for i in range(2):
        b = place(b, pawl(rng, 1900 + 450 * i, 0.5), 0.055 * i, pan=0.1)
    b = place(b, breath(rng, 0.36, 600, 2000, peak=0.3) * 0.55, 0.03)
    return cut(reverb(b, ir("box"), 0.2), 0.40)


def s_trial_win(rng):
    """Wygrana Próba: podpis automatu, trzy zapadki w górę, dwa mosiężne dzwonki (A, E), kwinta dętych, monety."""
    b = place(empty(0.6), cabinet(rng, 100, 1.0), 0.0)
    for i in range(3):
        b = place(b, pawl(rng, 1950 + 330 * i, 0.6 + 0.1 * i), 0.05 * i, pan=0.2 * (i - 1))
    b = place(b, handbell(rng, midi_hz(69), 0.6, 0.7, 0.6), 0.02, pan=-0.15)
    b = place(b, handbell(rng, midi_hz(76), 0.5, 0.55, 0.6), 0.12, pan=0.2)
    b = place(b, organ(rng, (45, 50, 57), 0.45, reed=0.5, sag=0.0, att=0.02, rel=0.2) * 0.4, 0.01)
    b = place(b, coins(rng, 0.2, 4) * 0.4, 0.12)
    return fade(reverb(b, ir("stone"), 0.2)[:n_of(0.5)], 0.0, 0.16)


def s_trial_lose(rng):
    """Przegrana Próba: skrócone „prawie” – zapadka ześlizguje się w dół, tępe siadnięcie szafy."""
    b = empty(0.5)
    for i, tt in enumerate((0.0, 0.05, 0.11, 0.18)):
        b = place(b, lp(pawl(rng, 1700 - 260 * i, 0.75 - 0.12 * i, wood=1.2), 4200 - 600 * i), tt, pan=-0.1)
    b = place(b, creak(rng, 0.24, 480, 230, rough=45) * 0.35, 0.02)
    b = place(b, cabinet(rng, 78, 0.9), 0.23)
    return cut(reverb(b, ir("box"), 0.2), 0.48)


def s_loot_blood(rng):
    """Krew: dwie krople w miedzianą misę (skrót symbolu Krwi z automatu)."""
    b = empty(0.4)
    for i, (tt, f) in enumerate(((0.0, 380), (0.11, 450))):
        b = place(b, wet_drop(rng, f, 0.9 - 0.2 * i), LOOT_AT + tt, pan=(-0.15, 0.15)[i])
        b = place(b, bowl(rng, 306, 0.4, 0.5) * (0.4 - 0.1 * i), LOOT_AT + tt + 0.006)
    return cut(reverb(b, ir("box"), 0.18), 0.40)


def s_loot_souls(rng):
    """Dusze: szkło harmoniki D–A (skrót symbolu Duszy z automatu)."""
    b = place(empty(0.45), glass_tone(rng, midi_hz(74), 0.4, att=0.012) * 0.7, LOOT_AT, pan=-0.15)
    b = place(b, glass_tone(rng, midi_hz(81), 0.35, att=0.012) * 0.45, LOOT_AT + 0.08, pan=0.2)
    b = place(b, breath(rng, 0.3, 700, 2200, peak=0.4) * 0.2, LOOT_AT)
    return cut(reverb(b, ir("box"), 0.22), 0.45)


def s_streak_up(rng):
    """Stopień Passy: małe kowalskie „ting” po łupie."""
    b = place(empty(0.3), pawl(rng, 2300, 0.5), 0.12)
    b = place(b, handbell(rng, midi_hz(74), 0.3, 0.4, 0.3), 0.125)
    return cut(reverb(b, ir("box"), 0.18), 0.38)


def s_backfire(rng):
    """Odbicie / przegrany zakład: ześlizg zapadki, głuche tąpnięcie, wydech."""
    b = place(empty(0.8), thump(0.5, 130, 46, rng, body=0.26, noise_amt=0.5, nf=500), 0.0)
    for i in range(4):
        b = place(b, lp(pawl(rng, 1800 - 270 * i, 0.8 - 0.12 * i, wood=1.2), 4000 - 500 * i), 0.055 * i)
    b = place(b, creak(rng, 0.35, 430, 170, rough=40) * 0.45, 0.03)
    b = place(b, cabinet(rng, 72, 0.9), 0.30)
    b = place(b, breath(rng, 0.4, 900, 320, peak=0.25) * 0.4, 0.26)
    return fade(reverb(b, ir("box"), 0.22)[:n_of(0.75)], 0.0, 0.3)


def s_choir_income(rng):
    """Zwrot piasku (automat, moc Zegarmistrza): zapadka, sypnięcie, szkło."""
    b = place(empty(0.6), pawl(rng, 2250, 0.6), 0.0)
    b = place(b, sand(rng, 0.35, peak=0.3) * 0.5, 0.02)
    b = place(b, crystal(rng, 2090, 0.4, 0.35) * 0.45, 0.03, pan=-0.2)
    b = place(b, crystal(rng, 2640, 0.35, 0.3) * 0.35, 0.16, pan=0.2)
    return cut(reverb(b, ir("box"), 0.2), 0.5)


def s_card_r7(rng):
    """Wygrane Va banque (rzadkie): podpis automatu, akord dętych d-moll, trzy dzwonki, monety."""
    b = place(empty(1.4), thump(0.5, 120, 46, rng, body=0.26, noise_amt=0.4, nf=500), 0.0)
    b = place(b, cabinet(rng, 100, 0.8), 0.0)
    b = place(b, organ(rng, (38, 45, 50, 53), 1.0, reed=0.45, sag=0.01, att=0.03) * 0.6, 0.01)
    for i, m in enumerate((69, 74, 77)):
        b = place(b, handbell(rng, midi_hz(m), 1.0, 0.45, 0.6), 0.02 + 0.09 * i, pan=0.25 * (i - 1))
    b = place(b, coins(rng, 0.7, 8) * 0.45, 0.2)
    return fade(reverb(b, ir("stone"), 0.25)[:n_of(1.6)], 0.0, 0.6)


# =========================================================== Alembik, odbiory

def _alembic_win(rng, tier: int):
    """Jak dotąd: bulgot do trafienia. Trafienie = podpis automatu + szkło + warstwa stopnia (kwinta / akord, monety)."""
    at = WIN_AT[tier]
    k = np.linspace(0, 1, n_of(at))
    pre = bubbling(rng, at, 18 + 60 * k ** 2, 300, 600 + 1400 * k, pan_w=0.4) * (0.3 + 0.7 * k[:, None] ** 1.5)
    b = place(empty(at + 0.5), lp_st(pre, 4200) * 0.5, 0.0)
    b = place(b, pawl(rng, 2250, 0.8), at)
    b = place(b, cabinet(rng, 104 - 10 * tier, 0.9), at + 0.004)
    b = place(b, modal(0.4, 1480, [1.0, 2.76, 5.4], [0.22, 0.12, 0.06], [1.0, 0.4, 0.2], rng) * 0.16, at + 0.012)
    for i, f in enumerate(((2090,), (1568, 2349), (1175, 1760, 2349))[tier]):
        b = place(b, crystal(rng, f, (0.7, 1.0, 1.6)[tier], (0.5, 0.7, 1.1)[tier]) * (0.6, 0.5, 0.42)[tier],
                  at + 0.02 + 0.07 * i, pan=-0.2 + 0.2 * i)
    if tier == 1:
        b = place(b, handbell(rng, midi_hz(69), 1.0, 0.45, 0.6), at + 0.02)
        b = place(b, organ(rng, (38, 45), 0.7, reed=0.5, sag=0.01, att=0.05) * 0.4, at)
        b = place(b, coins(rng, 0.3, 3) * 0.4, at + 0.15)
    if tier == 2:
        b = place(b, thump(0.6, 110, 44, rng, body=0.3, noise_amt=0.4, nf=500) * 0.9, at)
        b = place(b, organ(rng, (38, 45, 50, 53, 57), 1.3, reed=0.4, sag=0.015) * 0.6, at + 0.01)
        b = place(b, church_bell(rng, midi_hz(38), 1.8, 0.4, 0.45), at)
        b = place(b, handbell(rng, midi_hz(76), 1.2, 0.35, 0.7), at + 0.34)  # drugi błysk (AlembicWinFx.SECOND_AT)
        b = place(b, coins(rng, 1.0, 12) * 0.45, at + 0.15)
    end = at + (0.9, 1.4, 2.4)[tier]
    return fade(reverb(b, ir("hall" if tier == 2 else "stone"), (0.2, 0.24, 0.3)[tier])[:n_of(end)], 0.0, 0.4 * (end - at))


def s_alembic_land(rng):
    """Odbiór: kryształ ląduje na tabliczce – szafa, zapadka, żeton, krótkie szkło."""
    b = place(empty(0.4), cabinet(rng, 118, 0.9), 0.0)
    b = place(b, pawl(rng, 2400, 0.5), 0.003)
    b = place(b, coins(rng, 0.05, 1) * 0.5, 0.01)
    b = place(b, crystal(rng, 2480, 0.35, 0.25) * 0.35, 0.01, pan=0.15)
    return cut(reverb(b, ir("box"), 0.2), 0.42)


def s_alembic_ready(rng):
    """Naczynie gotowe: bąbel, zapadka i jeden ton szkła."""
    b = place(empty(0.6), bubble(rng, 420, dur=0.08, rise=1.8, glass=0.2) * 0.5, 0.0)
    b = place(b, pawl(rng, 2250, 0.5), 0.09)
    b = place(b, crystal(rng, 1760, 0.6, 0.45) * 0.5, 0.10)
    return cut(reverb(b, ir("stone"), 0.2), 0.62)


def s_helper_recruit(rng):
    """Pomocnik dołącza: podpis automatu, dzwon kaplicy (jak Ocalony), krótko."""
    b = place(empty(0.8), pawl(rng, 2250, 0.6), 0.0)
    b = place(b, cabinet(rng, 104, 0.8), 0.004)
    b = place(b, church_bell(rng, midi_hz(55), 0.9, 0.7, 0.3), 0.02)
    return fade(reverb(b, ir("stone"), 0.22)[:n_of(0.85)], 0.0, 0.45)


# =========================================================== ostatnie 30 s

def s_clock_tick(rng):
    """Jedno tyknięcie starego zegara stojącego: paleta wychwytu o ząb (suche stal–mosiądz), 24 ms później koło dosiada
    na drugiej palecie, drewniana skrzynia zegara odpowiada głucho; lekki pogłos kamiennej hali."""
    b = place(empty(0.3), click_metal(rng, f0=1650, dec=0.035, amp=0.9, wood=0.5, dur=0.10), 0.0)
    b = place(b, strike(n_of(0.02), rng, bright=6500, dur=0.0018) * 0.5, 0.0)
    b = place(b, click_metal(rng, f0=1180, dec=0.05, amp=0.55, wood=0.9, dur=0.12), 0.024, pan=0.08)
    b = place(b, thump(0.25, 330, 190, rng, body=0.085, noise_amt=0.35, nf=1200) * 0.7, 0.025)
    b = place(b, modal(0.25, 205, [1.0, 1.72, 2.6], [0.14, 0.09, 0.05], [1.0, 0.5, 0.3], rng) * 0.3, 0.026)
    return fade(reverb(lp_st(b, 6000), ir("stone"), 0.2)[:n_of(0.9)], 0.0, 0.5)


SOUNDS = {
    **{f"machine_{k}_hit": (machine_hit(k), f"rozstrzygnięcie – {v[6]}") for k, v in MACHINES.items()},
    **{f"machine_{k}_work": (machine_work(k), f"start cyklu – {v[6]}") for k, v in MACHINES.items()},
    "machine_hit_kill": (s_kill, "zabójstwo: pęknięcie kości, mokry cios"),
    "machine_hit_spare": (s_spare, "ocalenie (Pokuta): zapadka puszcza, oddech"),
    "machine_trial_win": (s_trial_win, "Próba wygrana: zapadki w górę, dzwonki A–E, dęte, monety"),
    "machine_trial_lose": (s_trial_lose, "Próba przegrana: krótkie „prawie” – ześlizg i siadnięcie"),
    "loot_blood": (s_loot_blood, "łup Krwi: dwie krople w miedzianą misę"),
    "loot_souls": (s_loot_souls, "łup Dusz: szkło D–A"),
    "streak_up": (s_streak_up, "stopień Passy: małe „ting”"),
    "backfire": (s_backfire, "odbicie / przegrany zakład: ześlizg, tąpnięcie, wydech"),
    "choir_income": (s_choir_income, "zwrot piasku: zapadka, sypnięcie, szkło"),
    "card_r7": (s_card_r7, "wygrane Va banque: dęte, trzy dzwonki, monety"),
    "alembic_win_1": (lambda r: _alembic_win(r, 0), "Alembik – zwykła wygrana (trafienie 0,20 s)"),
    "alembic_win_2": (lambda r: _alembic_win(r, 1), "Alembik – dobra wygrana (trafienie 0,20 s)"),
    "alembic_win_3": (lambda r: _alembic_win(r, 2), "Alembik – najlepsza wygrana (trafienie 0,50 s)"),
    "alembic_land": (s_alembic_land, "Alembik – odbiór: lądowanie w magazynie"),
    "alembic_ready": (s_alembic_ready, "Alembik – naczynie gotowe"),
    "helper_recruit": (s_helper_recruit, "pomocnik dołącza: podpis automatu, dzwon"),
    "alarm_enter": (s_clock_tick, "zostało 30 s: jedno tyknięcie starego zegara"),
}


def render(sid: str) -> np.ndarray:
    """Ta sama normalizacja co gen_reel_sfx.render (głośność TARGET_ST, szczyt ≤ PEAK_MAX)."""
    x = trim_tail(hp(to_st(SOUNDS[sid][0](rng_for("mach_" + sid))), 28))
    g_loud = 10 ** ((TARGET_ST - st_loudness(x)) / 20)
    g_peak = 10 ** ((PEAK_MAX + MAX_LIMIT_DB) / 20) / (np.abs(x).max() + 1e-12)
    y = x * min(g_loud, g_peak)
    lim = 10 ** (PEAK_MAX / 20)
    return soft_limit(y, lim) if np.abs(y).max() > lim else y


def main(argv: list[str]) -> None:
    if "--list" in argv:
        for k, (_, d) in SOUNDS.items():
            print(f"{k:32s} {d}")
        return
    for sid in argv or list(SOUNDS):
        x = render(sid)
        write_wav(os.path.join(OUT, sid + ".wav"), x)
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        print(f"{sid:32s} {len(x) / 44100:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {st_loudness(x):6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
