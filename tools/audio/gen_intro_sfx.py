#!/usr/bin/env python3
"""Robocze dźwięki intra gry i wbudowania Maszyny (02.01.2027, autor: „Intro i animacja budowy maszyny. Tak, dorobić
dźwięk.”).

  python3 tools/audio/gen_intro_sfx.py [id…] [--list]    # → assets/sfx/v7/<id>.wav

Te same klocki, pogłos i normalizacja co zestaw v6 (gen_event_sfx.py; czysta synteza numpy + scipy, deterministyczna,
seed z nazwy, żadnych nagrań). Głośność w grze: `volume_db` w data/audio.json.

INTRO (scripts/ui/intro/shot_*.gd – każdy plik zaczyna się w chwili swojego `cue`, czasy niżej liczone od startu pliku):
  intro_eyes    oczy w mroku 0,00; dwa mignięcia światła 0,32 i 0,43; światło zostaje 0,65 (LIGHT_AT − EYES_AT)
  intro_roar    ryk: narasta 0,00–0,35, trzyma do 1,0, gaśnie do 1,4 (ramiona opadają przed ciosem)
  intro_crash   cios w krzesło 0,00, drzazgi do 0,7
  intro_door    drzwi wywalone 0,00 (skrzydła o ścianę 0,30), światło i powiew
  intro_steps   dwóch idzie 2,9 s (do końca ujęcia), kroki coraz bliżej
  intro_vacuum  silnik rusza 0,00–0,5, ciąg; od 1,9 (GO_AT) wyje coraz wyżej, 3,15 (IN_AT) korek, zjazd do 3,9
  intro_pull    demon wyciągany 1,25 s – wycie w górę, urwane w 1,25 (IN_AT)
  intro_gulp    wessanie 0,00; bulwa jedzie wężem 0,08–0,60; połknięcie kapsuły 0,60 (GULP_AT)
  intro_splash  demon wpada do kapsuły 0,00
  intro_lid     pokrywa 0,00, zamek 0,09, syk
  intro_bang    łapa w szkło 0,00 (6 razy, wysokość losowana w grze)
  intro_paper   druk wjeżdża 0,7 s
  intro_stamp   pieczątka 0,00
  intro_cart    wózek jedzie 5,1 s: koło piszczy co 1 s (obrót = cykl chodu), kroki, hala
  intro_press   prasa uderza 0,00, para, zapadka podnosi stempel 0,15–0,9
  intro_title   sala gaśnie 0,00–0,6, zostaje pomruk (stempel tytułu gra MenuTitle: `title_stamp` w 0,65)

WBUDOWANIE MASZYNY (scripts/ui/machine_build_fx.gd; taśma 34 klatki w 1,13 s = 33 ms na klatkę, osiadanie w klatce 21):
  machine_build_rise   od klatki 0: klapa się rozsuwa 0,00–0,20, podest jedzie na śrubach 0,20–0,62 (coraz wolniej)
  machine_build_lock   klatka 21: cztery kotwy w posadzkę (0,00 / 0,03 / 0,06 / 0,09) + osiadanie
  machine_build_steam  klatka 22: spust pary spod podestu i iskry
  machine_build_ready  klatka 29: zatrzask i krótki dzwonek warsztatowy – Maszyna stoi
"""
import os
import sys

import gen_ui_sfx as ui
import numpy as np
from dsp import (BAR, BELL, HANDBELL, PLATE, SR, bp, empty, env_ad, hp, lp, n_of, noise, place, reverb, strike,
                 sweep_bp, t_of, thump)
from gen_event_sfx import (GLASS, boom, bubbles, chain, clank, creak, demon_voice, drone, hum, mix, mod, ratchet,
                           rustle, squelch, steam, zap)

ui.OUT = os.path.join(ui.ROOT, "assets", "sfx", "v7")


# =========================================================== klocki

def ramp(n, a, b, p=1.0):
    return a + (b - a) * np.linspace(0, 1, n) ** p


def gate(n, att, rel):
    """Obwiednia długiego tła: miękkie wejście i zejście."""
    t = t_of(n)
    return np.clip(t / att, 0, 1) ** 1.5 * np.clip((n / SR - t) / rel, 0, 1) ** 1.5


def wood(rng, f=210.0, dur=0.35, k=0.35):
    """Suche drewno: krótka sztaba + głuchy spód + trzask włókien."""
    n = n_of(dur)
    x = mod(rng, f, BAR, dur, k, 3200.0, 0.8) + 0.8 * thump(dur, f * 0.8, f * 0.4, rng, 0.09, 0.7, 1500)[:n]
    return x + 0.8 * ui.crackle(n, rng, 500 * np.exp(-t_of(n) * 14), 700, 5200, 0.006)


def step(rng, f=120.0, hard=1.0):
    """But na kamieniu: obcas (głucho) + podeszwa (szuranie)."""
    n = n_of(0.16)
    x = thump(0.16, f * 1.6, f * 0.7, rng, 0.06, 0.8, 1400)
    x += 0.5 * hard * strike(n, rng, 3000, 0.004)
    x += 0.35 * bp(noise(n, rng), 900, 3200) * env_ad(n, 0.02, 0.09)
    return x


def whine(rng, dur, f, mult=3.0, rough=0.2):
    """Wirnik: piłokształtny ton o zmiennej wysokości f [Hz, tablica] + świst łopat."""
    n = n_of(dur)
    f = np.broadcast_to(np.asarray(f, dtype=float), (n,))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * ph + rng.uniform(0, 6)) / k for k in range(1, 9))
    x += 0.4 * np.sin(mult * ph) * (0.6 + 0.4 * np.sin(0.5 * ph))
    return lp(x, 4200) * (1 - rough + rough * ui.smooth_rand(n, rng, 30, 0.0, 1.0))


def wind(rng, dur, f0, f1, q=0.9, flutter=14.0):
    """Ciąg powietrza: szerokie pasmo szumu z przesuwanym środkiem i trzepotem."""
    n = n_of(dur)
    return sweep_bp(noise(n, rng), f0, f1, q, 48) * ui.smooth_rand(n, rng, flutter, 0.55, 1.0)


def rumble(rng, dur, cut=160.0, rate=9.0):
    """Toczenie ciężkiego koła po kamieniu."""
    n = n_of(dur)
    return lp(noise(n, rng), cut, 4) * ui.smooth_rand(n, rng, rate, 0.45, 1.0) * 6.0


# =========================================================== intro 1: demon w dworze

def intro_eyes(r):
    """Oczy w mroku: oddech z gardzieli, dwa szkliste błyski, iskrzące mignięcia światła, niski pomruk."""
    n = n_of(1.3)
    breath = sweep_bp(noise(n, r), 300, 700, 1.1, 24) * ui.swell(n, 0.1, 0.6, 0.35)
    return mix((drone(1.6, [65.4, 69.3, 98], 0.5, 0.8), 0.0, 0.3), (breath, 0.0, 1.6),
               (demon_voice(r, 1.2, 62, "u", -0.08, 0.6, 0.4, 0.6), 0.1, 0.7),
               (mod(r, 1480, GLASS, 0.9, 1.4, 6000, 0.1), 0.0, 0.3, -0.25),
               (mod(r, 1568, GLASS, 0.9, 1.4, 6000, 0.1), 0.04, 0.3, 0.25),
               (zap(r, 0.07, 1800), 0.32, 0.4, 0.4), (zap(r, 0.07, 1600), 0.43, 0.4, 0.4),
               (hum(r, 0.9, 100.0, 0.25, 0.5), 0.65, 0.2, 0.4), room="cellar", wet=0.3)


def intro_roar(r):
    """Ryk demona: trzy rozstrojone gardła „a”, osuwające się w dół, charkot, podmuch i tąpnięcie pod spodem."""
    b = empty(1.5)
    for i, (f, pan) in enumerate(((58.0, 0.0), (87.5, -0.5), (116.8, 0.5), (61.0, 0.2))):
        v = demon_voice(r, 1.45 - 0.03 * i, f, "a" if i < 3 else "o", -0.16, 0.75, 0.3, 0.45, 0.7)
        b = place(b, hp(v, 45), 0.03 * i, 0.6 if i else 0.8, pan)
    n = n_of(1.45)
    rasp = bp(noise(n, r), 500, 3400) * ui.smooth_rand(n, r, 45, 0.0, 1.0) ** 2 * ui.swell(n, 0.05, 0.5, 0.3)
    return mix((b, 0.0, 1.0), (rasp, 0.0, 0.32), (wind(r, 1.4, 250, 900, 0.8) * ui.swell(n_of(1.4), 0.05, 0.6, 0.3),
               0.0, 0.35), (boom(r, 75, 30, 1.2, 0.9, 0.15), 0.02, 0.5), (chain(r, 0.9, 7, 700, 0.3), 0.3, 0.1),
               room="cellar", wet=0.3)


def intro_crash(r):
    """Krzesło w drzazgi: cios łapy, pękające drewno, deszczułki po posadzce."""
    parts = [(wood(r, 180 + 90 * r.uniform(0, 1), 0.3, 0.3), abs(r.normal(0.12, 0.16)), r.uniform(0.25, 0.6),
              r.uniform(-0.7, 0.7)) for _ in range(7)]
    return mix((thump(0.5, 140, 45, r, 0.25, 0.8, 900), 0.0, 1.0), (wood(r, 150, 0.45, 0.45), 0.0, 0.9),
               (wood(r, 260, 0.3, 0.3), 0.03, 0.6, 0.3),
               (ui.crackle(n_of(0.5), r, 420 * np.exp(-t_of(n_of(0.5)) * 7), 500, 6000, 0.008), 0.0, 0.9), *parts,
               room="room", wet=0.2)


# =========================================================== intro 2: ekipa wchodzi

def intro_door(r):
    """Dwuskrzydłowe drzwi z kopa: łomot, zamek puszcza, skrzydła o ścianę, zawiasy, powiew z korytarza."""
    n = n_of(0.9)
    gust = wind(r, 0.9, 500, 180, 0.7, 8.0) * ui.swell(n, 0.02, 0.6, 0.15)
    return mix((thump(0.6, 120, 38, r, 0.35, 0.8, 800), 0.0, 1.0), (wood(r, 130, 0.5, 0.5), 0.0, 0.9),
               (ui._lock_click(r, 700, 0.09, 0.2), 0.0, 0.5), (wood(r, 170, 0.4, 0.4), 0.3, 0.55, -0.7),
               (wood(r, 160, 0.4, 0.4), 0.33, 0.55, 0.7), (creak(r, 0.3, 430, 50, 110), 0.04, 0.22, -0.5),
               (creak(r, 0.3, 470, 50, 110), 0.06, 0.2, 0.5), (gust, 0.02, 0.45), room="cellar", wet=0.3)


def intro_steps(r):
    """Dwóch pracowników idzie przez salę: ciężkie buty na kamieniu (lewy–prawy kanał), brzęk sprzętu; coraz bliżej."""
    dur = 2.9
    b = empty(dur)
    for pan, start, pace, f in ((-0.35, 0.0, 0.52, 118.0), (0.35, 0.21, 0.55, 104.0)):
        at = start
        while at < dur - 0.25:
            near = 0.45 + 0.55 * at / dur
            b = place(b, step(r, f * r.uniform(0.93, 1.07), near), at, near * r.uniform(0.8, 1.0), pan * (0.6 + near))
            at += pace * r.uniform(0.96, 1.04)
    b = place(b, chain(r, 2.6, 9, 2100) * ramp(n_of(2.6), 0.4, 1.0)[:, None], 0.1, 0.12)
    n = len(b)
    b *= np.clip((n / SR - t_of(n)) / 0.3, 0, 1)[:, None]
    return reverb(b, ui.ir("cellar"), 0.24)


# =========================================================== intro 3: ssawka

def intro_vacuum(r):
    """Ssawka: silnik wchodzi na obroty, ciąg w rurze; przy wciąganiu wyje coraz wyżej; korek – dławi się i zjeżdża."""
    dur = 3.9
    n = n_of(dur)
    t = t_of(n)
    f = 55 + 85 * np.clip(t / 0.5, 0, 1) ** 0.6 + 60 * np.clip((t - 1.9) / 1.25, 0, 1) ** 1.6
    f = f * (1 - 0.72 * np.clip((t - 3.2) / 0.7, 0, 1) ** 0.8)
    power = np.clip(t / 0.45, 0, 1) * (1 - np.clip((t - 3.2) / 0.7, 0, 1)) ** 1.3
    air = sweep_bp(noise(n, r), 700, 700, 0.6, 8) + 0.8 * sweep_bp(noise(n, r), 1600, 3600, 1.2, 40)
    air *= ui.smooth_rand(n, r, 16, 0.6, 1.0) * power * (0.7 + 0.5 * np.clip((t - 1.9) / 1.25, 0, 1))
    motor = whine(r, dur, f, 6.0, 0.25) * power
    rattle = ui.crackle(n, r, 55 * power, 600, 4000, 0.006) * power
    return mix((motor, 0.0, 0.8), (whine(r, dur, f * 1.007, 6.0, 0.25) * power, 0.0, 0.5, 0.5), (air, 0.0, 3.2),
               (rattle, 0.0, 0.5, -0.4), (ui._lock_click(r, 600, 0.08, 0.2), 0.0, 0.6),
               (thump(0.3, 90, 45, r, 0.15, 0.5, 600), 3.17, 0.5), room="room", wet=0.18)


def intro_pull(r):
    """Demon wyciągany jak ciasto: wycie jedzie w górę, ciąg gwiżdże coraz wyżej; urwane w chwili wessania."""
    dur = 1.25
    n = n_of(dur)
    b = empty(dur)
    for f, pan, vow in ((92.0, -0.3, "o"), (138.5, 0.3, "a"), (69.0, 0.0, "o")):
        b = place(b, hp(demon_voice(r, dur, f, vow, 0.75, 0.55, 0.25, 0.04, 0.8), 50), 0.0, 0.7, pan)
    rise = ramp(n, 0.25, 1.0, 1.6)
    whistle = wind(r, dur, 500, 4200, 1.6, 22.0) * rise
    stretch = creak(r, dur, 300, 18, 95) * rise
    out = mix((b * rise[:, None], 0.0, 1.0), (whistle, 0.0, 0.7), (stretch, 0.0, 0.18), wet=0.0)
    cut = n_of(dur)
    out = out[:cut]
    out[-n_of(0.025):] *= np.linspace(1, 0, n_of(0.025))[:, None]
    return reverb(out, ui.ir("room"), 0.16)


def intro_gulp(r):
    """Wessanie: mokre „flup” w ustniku, bulwa przeciska się wężem (z prawej do lewej), kapsuła połyka – bulgot, szkło."""
    parts = [(squelch(r, 0.11, 700 - 45 * i), 0.08 + 0.085 * i, 0.5, 0.7 - 0.28 * i) for i in range(6)]
    parts += [(thump(0.14, 170 - 10 * i, 80, r, 0.06, 0.5, 700), 0.08 + 0.085 * i, 0.35, 0.7 - 0.28 * i)
              for i in range(6)]
    return mix((thump(0.35, 180, 50, r, 0.16, 0.7, 1200), 0.0, 1.0), (squelch(r, 0.2, 1000), 0.0, 0.8, 0.5),
               (steam(r, 0.25, 3500, 700, 0.1, 1.5), 0.0, 0.5, 0.5), *parts,
               (thump(0.5, 110, 42, r, 0.3, 0.5, 500), 0.6, 1.0, -0.6), (bubbles(r, 0.5, 12, 260, 800), 0.6, 0.6, -0.6),
               (mod(r, 520, GLASS, 0.8, 0.9, 3500, 0.3), 0.61, 0.3, -0.6), room="room", wet=0.18)


# =========================================================== intro 4: kapsuła i druk

def intro_splash(r):
    """Demon wpada do kapsuły jak ciasto: ciężki plask, chlupot, sprężyste odbicie, szkło odpowiada."""
    return mix((thump(0.45, 150, 44, r, 0.24, 0.8, 900), 0.0, 1.0), (squelch(r, 0.3, 650), 0.0, 0.9),
               (squelch(r, 0.2, 900), 0.09, 0.5, 0.3), (bubbles(r, 0.5, 10, 220, 700, -1.0), 0.05, 0.5),
               (thump(0.2, 120, 60, r, 0.1, 0.4, 600), 0.16, 0.4), (mod(r, 430, GLASS, 0.9, 1.0, 3000, 0.2), 0.01, 0.25),
               room="room", wet=0.16)


def intro_lid(r):
    """Pokrywa kapsuły: ciężki brzęk, rygiel, uszczelka syczy."""
    return mix((clank(r, 210, 0.7, 0.7), 0.0, 1.0), (thump(0.4, 100, 42, r, 0.22, 0.5, 600), 0.0, 0.8),
               (mod(r, 390, GLASS, 0.8, 0.8, 3000, 0.2), 0.0, 0.25), (ui._lock_click(r, 950, 0.07, 0.16), 0.09, 0.7, 0.2),
               (ui._lock_click(r, 760, 0.07, 0.16), 0.15, 0.5, -0.2), (steam(r, 0.55, 3800, 1500, 0.08, 1.4), 0.1, 0.45),
               room="cellar", wet=0.26)


def intro_bang(r):
    """Łapa w grube szkło od środka: stłumiony łomot, niski szklany rezonans, kapsuła dzwoni o wózek."""
    return mix((thump(0.3, 135, 52, r, 0.16, 0.5, 450), 0.0, 1.0), (mod(r, 236, GLASS, 0.6, 0.55, 1800, 0.25), 0.0, 0.55),
               (mod(r, 351, GLASS, 0.5, 0.45, 1800, 0.0), 0.0, 0.25, 0.3), (clank(r, 520, 0.2, 0.18), 0.02, 0.14, -0.3),
               room="room", wet=0.2)


def intro_paper(r):
    """Druk wjeżdża w kadr: szelest sunącej kartki, trzask sztywnego papieru, klaps o podkładkę."""
    n = n_of(0.6)
    slide = sweep_bp(noise(n, r), 1600, 3400, 0.9, 20) * ui.smooth_rand(n, r, 35, 0.4, 1.0) * ui.swell(n, 0.03, 0.2, 0.55)
    return mix((slide, 0.0, 0.9), (rustle(r, 0.5, 1400, 7000, 150), 0.05, 0.5),
               (thump(0.12, 420, 240, r, 0.05, 0.5, 2400), 0.56, 0.5), room="desk", wet=0.1)


def intro_stamp(r):
    """Pieczątka „PRZYJĘTO”: ciężki stempel urzędowy, blat, tusz; odpowiada sala."""
    return mix((ui.s_stamp(r, 128, 190, 1.0), 0.0, 1.0), (thump(0.4, 90, 40, r, 0.2, 0.4, 500), 0.0, 0.25),
               (mod(r, 147, BELL, 1.2, 0.3, 2000, 0.0), 0.0, 0.12), room="room", wet=0.14)


# =========================================================== intro 5 i 6: sala Maszyn

def intro_cart(r):
    """Wózek z kapsułą między Maszynami: toczenie, piszczące koło co obrót (1 s), łączenia płyt, kroki, palenisko."""
    dur = 5.1
    n = n_of(dur)
    b = place(empty(dur), rumble(r, dur, 330, 9.0), 0.0, 0.3, -0.1)
    b = place(b, bp(noise(n, r), 250, 900) * ui.smooth_rand(n, r, 12, 0.3, 1.0), 0.0, 0.5, 0.1)
    fire = lp(noise(n, r), 300, 2) * ui.smooth_rand(n, r, 5, 0.5, 1.0) * 2.5 + ui.crackle(n, r, 9, 900, 5000, 0.008)
    b = place(b, fire, 0.0, 0.22, 0.6)
    at = 0.28
    while at < dur - 0.5:
        sq = creak(r, 0.2, 1650 * r.uniform(0.97, 1.03), 70, 130)
        b = place(b, sq, at, 0.4, -0.3)
        b = place(b, clank(r, 560 * r.uniform(0.9, 1.1), 0.18, 0.16), at + 0.52, 0.4, -0.2)
        b = place(b, thump(0.12, 95, 55, r, 0.06, 0.4, 500), at + 0.52, 0.5, -0.2)
        at += 1.0
    at = 0.1
    while at < dur - 0.3:
        b = place(b, step(r, 110 * r.uniform(0.94, 1.06), 0.7), at, 0.6, 0.25 if int(at * 2) % 2 else 0.05)
        at += 0.5 * r.uniform(0.97, 1.03)
    b = place(b, bubbles(r, dur, 14, 240, 620), 0.0, 0.3, -0.2)
    return reverb(b[:n] * gate(n, 0.25, 0.5)[:, None], ui.ir("cellar"), 0.26)


def intro_press(r):
    """Prasa: stempel bije w kowadło – huk i żelazo, spust pary, zapadka podnosi stempel."""
    return mix((boom(r, 82, 28, 1.3, 0.8, 0.35), 0.0, 1.0), (clank(r, 165, 0.8, 0.8), 0.0, 0.9),
               (clank(r, 248, 0.5, 0.5), 0.012, 0.4, 0.3), (steam(r, 0.75, 2800, 900, 0.1, 1.2), 0.06, 0.5, 0.2),
               (ratchet(r, 0.75, 8, 420, -0.3), 0.15, 0.2, 0.2), (chain(r, 0.5, 5, 800, 0.3), 0.1, 0.12),
               room="cellar", wet=0.3)


def intro_title(r):
    """Sala gaśnie: palenisko i pomruk kotłów opadają, zostaje niski ton pod stempel tytułu."""
    dur = 2.7
    n = n_of(dur)
    t = t_of(n)
    fall = 1 - 0.75 * np.clip(t / 0.6, 0, 1) ** 0.7
    fire = (lp(noise(n, r), 320, 2) * ui.smooth_rand(n, r, 5, 0.5, 1.0) * 2.5
            + ui.crackle(n, r, 14 * fall, 900, 5000, 0.008)) * fall
    return mix((fire * gate(n, 0.05, 1.4), 0.0, 0.8), (steam(r, 0.7, 2200, 500, 0.08, 1.0), 0.0, 1.2),
               (drone(dur, [55, 82.4, 83.1, 110.4], 0.5, 1.5), 0.0, 0.3), (mod(r, 110, BELL, 2.6, 0.5, 900, 0.0), 0.0, 0.12),
               room="cellar", wet=0.3)


# =========================================================== wbudowanie Maszyny

def machine_build_rise(r):
    """Klapa w posadzce rozsuwa się (zgrzyt żelaza po kamieniu, rygiel), podest wyjeżdża na śrubach: zapadka coraz
    wolniej, wycie śruby opada, łańcuch przeciwwagi."""
    n = n_of(0.22)
    scrape = bp(noise(n, r), 350, 1900) * ui.smooth_rand(n, r, 60, 0.3, 1.0) * ui.swell(n, 0.01, 0.06, 0.4)
    m = n_of(0.46)
    screw = whine(r, 0.46, ramp(m, 330, 150, 0.6), 4.0, 0.3) * ui.swell(m, 0.03, 0.12, 0.25)
    return mix((ui._lock_click(r, 820, 0.06, 0.14), 0.0, 0.6), (scrape, 0.0, 0.8, -0.3), (np.roll(scrape, 900), 0.0, 0.8,
               0.3), (creak(r, 0.2, 380, 60, 120), 0.0, 0.2), (thump(0.2, 110, 55, r, 0.1, 0.5, 600), 0.19, 0.6),
               (ratchet(r, 0.48, 10, 640, -0.55), 0.2, 0.55), (screw, 0.2, 0.3), (chain(r, 0.4, 5, 1000, 0.3), 0.22,
               0.16, 0.3), (lp(noise(m, r), 200, 2) * ui.swell(m, 0.03, 0.15, 0.3) * 3.0, 0.2, 0.5), wet=0.16)


def machine_build_lock(r):
    """Cztery kotwy wbijają się w posadzkę jedna po drugiej, Maszyna osiada całym ciężarem."""
    pans = (-0.6, 0.6, -0.3, 0.3)
    bolts = [(clank(r, 300 + 22 * i, 0.35, 0.3), 0.03 * i, 0.75, pans[i]) for i in range(4)]
    bolts += [(thump(0.25, 150, 60, r, 0.1, 0.7, 1300), 0.03 * i, 0.6, pans[i]) for i in range(4)]
    return mix(*bolts, (boom(r, 88, 34, 0.8, 0.45, 0.3), 0.0, 1.0),
               (ui.crackle(n_of(0.3), r, 240, 400, 3500, 0.01) * env_ad(n_of(0.3), 0.004, 0.3), 0.01, 0.5),
               (clank(r, 175, 0.6, 0.6), 0.09, 0.6), room="cellar", wet=0.22)


def machine_build_steam(r):
    """Spod podestu schodzi para, z kotew sypią się iskry."""
    n = n_of(0.45)
    sparks = ui.crackle(n, r, 380 * np.exp(-t_of(n) * 6), 2500, 9500, 0.002)
    return mix((steam(r, 0.6, 3600, 1100, 0.07, 1.1), 0.0, 1.0, -0.2), (steam(r, 0.45, 5200, 2400, 0.1, 2.0), 0.02, 0.5,
               0.4), (sparks, 0.0, 0.6), (zap(r, 0.12, 3400), 0.03, 0.25, 0.3), wet=0.16)


def machine_build_ready(r):
    """Gotowe: rygiel zaskakuje, krótki dzwonek warsztatowy – Maszyna stoi."""
    return mix((ui._lock_click(r, 1050, 0.06, 0.14), 0.0, 0.8), (clank(r, 470, 0.25, 0.22), 0.0, 0.35),
               (mod(r, 740, HANDBELL, 0.9, 0.5), 0.05, 0.5), (mod(r, 110, PLATE, 0.5, 0.5, 1500, 0.0), 0.0, 0.2),
               wet=0.18)


ui.SOUNDS = {
    "intro_eyes": (intro_eyes, "intro 1: oczy w mroku, mignięcia światła"),
    "intro_roar": (intro_roar, "intro 1: ryk demona"),
    "intro_crash": (intro_crash, "intro 1: krzesło w drzazgi"),
    "intro_door": (intro_door, "intro 2: drzwi wywalone"),
    "intro_steps": (intro_steps, "intro 2: dwóch idzie przez salę"),
    "intro_vacuum": (intro_vacuum, "intro 3: ssawka – silnik i ciąg"),
    "intro_pull": (intro_pull, "intro 3: demon wyciągany, wycie w górę"),
    "intro_gulp": (intro_gulp, "intro 3: wessanie, bulwa w wężu, połknięcie"),
    "intro_splash": (intro_splash, "intro 4: demon wpada do kapsuły"),
    "intro_lid": (intro_lid, "intro 4: pokrywa i rygiel"),
    "intro_bang": (intro_bang, "intro 4: łapa w szkło"),
    "intro_paper": (intro_paper, "intro 4: druk wjeżdża"),
    "intro_stamp": (intro_stamp, "intro 4: pieczątka"),
    "intro_cart": (intro_cart, "intro 5: wózek z kapsułą"),
    "intro_press": (intro_press, "intro 5: prasa uderza"),
    "intro_title": (intro_title, "intro 6: sala gaśnie"),
    "machine_build_rise": (machine_build_rise, "wbudowanie: klapa i podest na śrubach"),
    "machine_build_lock": (machine_build_lock, "wbudowanie: kotwy w posadzkę, osiadanie"),
    "machine_build_steam": (machine_build_steam, "wbudowanie: para i iskry"),
    "machine_build_ready": (machine_build_ready, "wbudowanie: zatrzask i dzwonek – gotowe"),
}

if __name__ == "__main__":
    ui.main(sys.argv[1:])
