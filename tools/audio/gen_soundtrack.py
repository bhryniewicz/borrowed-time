#!/usr/bin/env python3
"""Ścieżka dźwiękowa „Borrowed Time” (01.01.2027, autor: „może jakiś taki soundtrack trzeba byłoby dodać”) – 5 pętli.

  python3 tools/audio/gen_soundtrack.py [menu prep battle boss event] [--preview DIR]   # → assets/music/<id>_loop.ogg

Własne, proste kompozycje (nic cudzego), te same instrumenty i pogłos co próby A/B z gen_music.py (struny
Karplusa-Stronga, organy addytywne, chór z formantów, dzwony modalne, perkusja z szumu) plus maszyneria: tłok, kowadło.
Pętle bez szwu (ogony nut i pogłosu zawinięte na początek – Song.mix). Głośność: data/audio.json → music.<id>.volume_db
i wspólna poprawka balance audio.music_gain_db. Która pętla kiedy gra: data/audio.json → phase_music, screen_music.

  menu    60 BPM, d-moll, 24 takty = 96 s   organy nisko, dzwony rurowe, chór „u”, rzadki kontrabas
  prep    72 BPM, c-moll, 24 takty = 80 s   sala / przygotowanie: pomruk, puls tłoka, kowadło w oddali, klawesyn rzadko
  battle 112 BPM, d-moll, 40 taktów = 85,7 s fala: ostinato basu i klawesynu, stopa, werbel, hi-hat, chór w części B
  boss    92 BPM, c-moll, 32 takty = 83,5 s  ciężki: stopa + kowadło, riff basu, organy nisko, dzwon, chór w sekundach
  event   56 BPM, a-moll, 20 taktów = 85,7 s eventy / Sklep: klawesyn pojedynczo, dzwonki, chór „u”, tykanie
"""
import sys

import gen_music as gm
import numpy as np
from dsp import PLATE, bp, lp, midi_hz, modal, n_of, noise, room_ir, rng_for, strike, t_of, thump


def piston(rng, dur=0.3, f=700.0):
    """Sapnięcie tłoka: szum w paśmie z miękkim wejściem."""
    n = n_of(dur)
    t = t_of(n)
    return bp(noise(n, rng), f * 0.6, f * 1.8) * np.clip(t / 0.03, 0, 1) * np.exp(-t / (dur * 0.3))


def anvil(rng, f=310.0, dur=1.2):
    x = modal(dur, f, PLATE[0], [d * 0.7 for d in PLATE[1]], PLATE[2], rng, detune=0.004)
    return x + 0.7 * strike(len(x), rng, 4500, 0.004) + 0.5 * thump(dur, f * 0.4, f * 0.2, rng, 0.1, 0.4, 900)


def hum(rng, m, dur):
    """Niski pomruk (dwa rozstrojone sinusy + oktawa), wolne wejście i zejście – do 6 s."""
    n = n_of(dur)
    t = t_of(n)
    f = midi_hz(m)
    x = np.sin(2 * np.pi * f * t) + 0.8 * np.sin(2 * np.pi * f * 1.006 * t + 1.0) + 0.3 * np.sin(2 * np.pi * 2 * f * t)
    x += 0.15 * lp(noise(n, rng), 200)
    return x * np.clip(t / 1.2, 0, 1) ** 2 * np.clip((dur - t) / 1.5, 0, 1) ** 2


def choir(s, notes, bar, bars, vowel="u", gain=0.3):
    dur = min(5.6, bars * 16 * s.s16 + 0.6)
    for j, m in enumerate(notes):
        v = gm.formant_voice(dur, midi_hz(m), s.rng, vowel, att=0.9, rel=1.2)
        s.add("choir", v, s.t(bar, 0) + 0.03 * j, gain, pan=-0.4 + 0.8 * j / max(1, len(notes) - 1), hum=0.0)


def pad(s, chord, bar, bars=1.0):
    s.add("organ", gm.organ(s.rng, chord, min(5.6, bars * 16 * s.s16 + 0.2)), s.t(bar, 0), 1.0, hum=0.0)


# d-moll: i – VI – iv – V (z obniżoną sekundą w ostatnim takcie frazy)
MENU = [([50, 57, 62, 65], 38), ([46, 53, 58, 62], 34), ([43, 50, 55, 58], 31), ([45, 52, 57, 61], 33),
        ([50, 57, 62, 65], 38), ([48, 55, 60, 64], 36), ([46, 53, 58, 62], 34), ([45, 51, 57, 61], 33)]
MENU_BELLS = [(0, 0, 74), (1, 8, 69), (2, 0, 70), (3, 4, 73), (4, 0, 77), (5, 8, 76), (6, 0, 74), (7, 8, 73)]


def song_menu():
    s = gm.Song("menu", 60, 24)
    r = s.rng
    for rep in range(3):
        for i, (chord, bass) in enumerate(MENU):
            bar = rep * 8 + i
            pad(s, chord, bar)
            s.add("bass", gm.pizz(r, bass, 2.2), s.t(bar, 0), s.vel(0.8))
            if i % 2 == 1:
                s.add("bass", gm.pizz(r, bass + 7, 1.4), s.t(bar, 10), s.vel(0.45))
            if rep > 0 and i % 2 == 0:
                choir(s, chord[1:3], bar, 1)
        for b, pos, m in MENU_BELLS:
            if rep > 0 or b % 2 == 0:
                s.add("bell", gm.tube_bell(r, m - (12 if rep == 2 and b % 4 == 3 else 0), 5.0), s.t(rep * 8 + b, pos),
                      s.vel(0.5), pan=0.4 * (-1) ** b)
    ir = room_ir(3.4, rng_for("hall_menu"), damp=2000, size=2.0, pre=0.03)
    return s.mix({"organ": 0.16, "bass": 0.3, "choir": 0.2, "bell": 0.22},
                 {"organ": 0.5, "bass": 0.1, "choir": 0.7, "bell": 0.6}, ir)


# c-moll, wolno: i – i – VI – v
PREP = [([48, 55, 60, 63], 36), ([48, 55, 60, 63], 36), ([44, 51, 56, 60], 32), ([43, 50, 55, 58], 31),
        ([48, 55, 60, 63], 36), ([46, 53, 58, 62], 34), ([44, 51, 56, 60], 32), ([43, 50, 55, 59], 31)]
PREP_HARP = [(0, 6, 75), (0, 12, 72), (2, 4, 68), (2, 10, 72), (3, 8, 67), (4, 6, 79), (4, 12, 75), (6, 4, 72),
             (6, 10, 68), (7, 8, 71)]


def song_prep():
    s = gm.Song("prep", 72, 24)
    r = s.rng
    for rep in range(3):
        for i, (chord, bass) in enumerate(PREP):
            bar = rep * 8 + i
            s.add("hum", hum(r, bass - 12, 16 * s.s16 + 2.4), s.t(bar, 0), 1.0, hum=0.0)
            # puls maszynerii: stopa na 1 i 3, sapnięcie tłoka na „i”
            for pos, v in ((0, 0.9), (8, 0.6)):
                s.add("kick", gm.soft_kick(r, 0.6), s.t(bar, pos), s.vel(v))
            for pos in (4, 12):
                s.add("piston", piston(r), s.t(bar, pos), s.vel(0.7), pan=0.3 * (-1) ** (pos // 4))
            if rep > 0:
                for pos in (2, 6, 10, 14):
                    s.add("piston", piston(r, 0.12, 1500), s.t(bar, pos), s.vel(0.25), pan=-0.3)
            if i % 2 == 1:
                s.add("anvil", anvil(r, 290 if i % 4 == 1 else 246), s.t(bar, 12), s.vel(0.6), pan=0.5 * (-1) ** (i // 2))
            s.add("bass", gm.pizz(r, bass, 1.8), s.t(bar, 0), s.vel(0.7))
            if rep == 2:
                pad(s, chord[:3], bar)
        if rep > 0:
            for b, pos, m in PREP_HARP:
                s.add("harp", gm.harpsichord(r, m, 2.6), s.t(rep * 8 + b, pos), s.vel(0.6), pan=-0.3 + 0.1 * (b % 4))
        s.add("bell", gm.tube_bell(r, 60, 5.0), s.t(rep * 8, 0), 0.5, pan=0.4)
    ir = room_ir(3.0, rng_for("hall_prep"), damp=1900, size=2.0, pre=0.03)
    return s.mix({"hum": 0.2, "kick": 0.26, "piston": 0.1, "anvil": 0.07, "bass": 0.26, "harp": 0.2, "organ": 0.1,
                  "bell": 0.16},
                 {"hum": 0.2, "kick": 0.1, "piston": 0.5, "anvil": 0.8, "bass": 0.1, "harp": 0.5, "organ": 0.5,
                  "bell": 0.6}, ir)


# d-moll, napięcie: i – i – VI – VII | i – iv – V – V
BATTLE = [([62, 65, 69], 38), ([62, 65, 69], 38), ([58, 62, 65], 34), ([60, 64, 67], 36),
          ([62, 65, 69], 38), ([55, 58, 62], 31), ([57, 61, 64], 33), ([57, 61, 64, 67], 33)]
BATTLE_B = [([58, 62, 65], 34), ([60, 64, 67], 36), ([62, 65, 69], 38), ([62, 65, 69], 38),
            ([55, 58, 62], 31), ([56, 59, 62, 65], 32), ([57, 61, 64], 33), ([57, 61, 64, 67], 33)]
BATTLE_BASS = [(0, 0, 0.9), (2, 0, 0.5), (3, 0, 0.55), (6, 12, 0.7), (8, 0, 0.85), (10, 0, 0.5), (11, 3, 0.6),
               (14, 7, 0.7)]


def song_battle():
    s = gm.Song("battle", 112, 40, swing=0.04)
    r = s.rng
    sections = ["A1", "A2", "B", "A2", "B"]
    for sec_i, sec in enumerate(sections):
        for i, (chord, bass) in enumerate(BATTLE_B if sec == "B" else BATTLE):
            bar = sec_i * 8 + i
            for pos, iv, v in BATTLE_BASS:
                s.add("bass", gm.finger_bass(r, bass + iv, 0.3), s.t(bar, pos), s.vel(v))
            for pos, v in ((0, 0.9), (6, 0.5), (8, 0.8)) + (((14, 0.5),) if i % 2 else ()):
                s.add("kick", gm.soft_kick(r), s.t(bar, pos), s.vel(v))
            for pos in (4, 12):
                s.add("snare", gm.snare(r), s.t(bar, pos), s.vel(0.7), pan=-0.1)
            if sec != "A1":
                for k in range(16):
                    s.add("hat", gm.hat(r, k == 14 and i % 4 == 3), s.t(bar, k),
                          s.vel(0.5 if k % 4 == 2 else (0.3 if k % 2 == 0 else 0.16)), pan=0.35)
                s.add("snare", gm.snare(r, 0.15, True), s.t(bar, 15), s.vel(0.2), pan=-0.1)
            # klawesyn: łamany akord szesnastkami z akcentem co trzy (3+3+2)
            arp = chord + [chord[1] + 12]
            for k in range(0, 16, 2 if sec == "A1" else 1):
                acc = k in (0, 3, 6, 8, 11, 14)
                s.add("harp", gm.harpsichord(r, arp[(k * 3) % len(arp)] + (12 if acc else 0), 0.9), s.t(bar, k),
                      s.vel(0.8 if acc else 0.4), pan=-0.3)
            if sec == "B":
                pad(s, [c - 12 for c in chord[:3]], bar)
                if i % 2 == 0:
                    choir(s, [chord[0], chord[2]], bar, 2, "a", 0.3)
            if i == 7:
                for k in (12, 13, 14, 15):
                    s.add("snare", gm.snare(r, 0.2), s.t(bar, k), s.vel(0.3 + 0.1 * (k - 12)), pan=-0.1)
        s.add("bell", gm.tube_bell(r, 62, 4.5), s.t(sec_i * 8, 0), 0.5, pan=0.4)
    ir = room_ir(2.4, rng_for("hall_battle"), damp=2300, size=1.6, pre=0.02)
    return s.mix({"bass": 0.34, "kick": 0.3, "snare": 0.2, "hat": 0.08, "harp": 0.22, "organ": 0.13, "choir": 0.2,
                  "bell": 0.16},
                 {"bass": 0.05, "kick": 0.05, "snare": 0.25, "hat": 0.1, "harp": 0.35, "organ": 0.45, "choir": 0.6,
                  "bell": 0.6}, ir)


# c-moll, ciężko: i – i – bII – i | i – iv – bVI – V
BOSS = [([36, 43, 48], 24), ([36, 43, 48], 24), ([37, 44, 49], 25), ([36, 43, 48], 24),
        ([36, 43, 48], 24), ([41, 48, 53], 29), ([44, 51, 56], 32), ([43, 50, 55], 31)]
BOSS_RIFF = [(0, 0, 1.0), (3, 0, 0.7), (6, 0, 0.8), (8, 3, 0.6), (10, 0, 0.8), (12, 1, 0.75), (14, 0, 0.6)]


def song_boss():
    s = gm.Song("boss", 92, 32)
    r = s.rng
    for sec in range(4):
        for i, (chord, bass) in enumerate(BOSS):
            bar = sec * 8 + i
            for pos, iv, v in BOSS_RIFF:
                s.add("bass", gm.finger_bass(r, bass + 12 + iv, 0.42), s.t(bar, pos), s.vel(v))
            for pos, v in ((0, 1.0), (3, 0.6), (8, 0.9), (10, 0.7)):
                s.add("kick", gm.soft_kick(r, 0.6), s.t(bar, pos), s.vel(v))
            for pos in (4, 12):
                s.add("anvil", anvil(r, 210 if pos == 4 else 236, 0.9), s.t(bar, pos), s.vel(0.8), pan=0.3 * (-1) ** (pos // 8))
                s.add("snare", gm.snare(r, 0.45), s.t(bar, pos), s.vel(0.55), pan=-0.1)
            if sec > 0:
                for k in range(0, 16, 2):
                    s.add("hat", gm.hat(r), s.t(bar, k), s.vel(0.4 if k % 4 == 0 else 0.22), pan=0.35)
            pad(s, chord, bar)
            if sec in (1, 3) and i % 2 == 0:
                choir(s, [chord[2] + 12, chord[2] + 13], bar, 2, "a", 0.3)
            if sec >= 2 and i % 2 == 0:
                for k, m in ((0, 0), (4, 3), (8, 7), (12, 3)):
                    s.add("harp", gm.harpsichord(r, chord[2] + 12 + m, 1.5), s.t(bar, k), s.vel(0.6), pan=-0.3)
            if i == 7:
                for k in range(8, 16):
                    s.add("snare", gm.snare(r, 0.2), s.t(bar, k), s.vel(0.2 + 0.06 * (k - 8)), pan=-0.1)
        s.add("bell", gm.tube_bell(r, 48, 5.5), s.t(sec * 8, 0), 0.7, pan=0.4)
        s.add("bell", gm.tube_bell(r, 49, 5.0), s.t(sec * 8 + 2, 0), 0.45, pan=-0.4)
    ir = room_ir(2.8, rng_for("hall_boss"), damp=2000, size=1.9, pre=0.025)
    return s.mix({"bass": 0.36, "kick": 0.36, "anvil": 0.09, "snare": 0.18, "hat": 0.07, "organ": 0.2, "choir": 0.2,
                  "harp": 0.18, "bell": 0.2},
                 {"bass": 0.05, "kick": 0.06, "anvil": 0.6, "snare": 0.3, "hat": 0.1, "organ": 0.4, "choir": 0.6,
                  "harp": 0.4, "bell": 0.6}, ir)


# a-moll / frygijsko: i – bII – i – v | iv – bII – i – i
EVENT = [([57, 60, 64], 45), ([58, 62, 65], 46), ([57, 60, 64], 45), ([52, 55, 59], 40),
         ([50, 53, 57], 38), ([46, 53, 58], 46), ([57, 60, 64], 45), ([57, 60, 64], 45),
         ([53, 57, 60], 41), ([52, 56, 59], 40)]
EVENT_FIG = [(0, 0), (3, 1), (6, 2), (9, 1), (12, 3)]


def song_event():
    s = gm.Song("event", 56, 20)
    r = s.rng
    for rep in range(2):
        for i, (chord, bass) in enumerate(EVENT):
            bar = rep * 10 + i
            notes = chord + [chord[0] + 12]
            for pos, k in EVENT_FIG:
                if rep == 1 or pos % 6 == 0:
                    s.add("harp", gm.harpsichord(r, notes[k], 3.0), s.t(bar, pos), s.vel(0.6), pan=-0.25 + 0.15 * k)
            if i % 2 == 0:
                choir(s, [chord[0], chord[2]], bar, 1, "u", 0.3)
                s.add("bass", gm.pizz(r, bass - 12, 2.4), s.t(bar, 0), s.vel(0.7))
            if i in (1, 5, 8):
                s.add("bell", modal(3.0, midi_hz(chord[1] + 24), [1.0, 2.0, 2.76, 4.07], [2.0, 1.2, 0.8, 0.4],
                                    [1.0, 0.35, 0.25, 0.1], r), s.t(bar, 8), s.vel(0.5), pan=0.45)
            for pos in (0, 4, 8, 12):  # zegar w kącie
                s.add("tick", gm.hat(r)[:n_of(0.04)], s.t(bar, pos), s.vel(0.5 if pos % 8 == 0 else 0.3), pan=0.6)
    ir = room_ir(3.2, rng_for("hall_event"), damp=2100, size=1.8, pre=0.03)
    return s.mix({"harp": 0.26, "choir": 0.2, "bass": 0.24, "bell": 0.12, "tick": 0.03},
                 {"harp": 0.5, "choir": 0.7, "bass": 0.1, "bell": 0.7, "tick": 0.3}, ir)


gm.SONGS = {"menu": (song_menu, "menu_loop"), "prep": (song_prep, "prep_loop"), "battle": (song_battle, "battle_loop"),
            "boss": (song_boss, "boss_loop"), "event": (song_event, "event_loop")}

if __name__ == "__main__":
    gm.main(sys.argv[1:])
