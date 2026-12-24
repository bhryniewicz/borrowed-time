#!/usr/bin/env python3
"""Wygrywające linie automatu i wielki bęben bonusu – zestaw „v4” (24.12.2026, życzenie autora: „zrób nowe dźwięki
do maszyn w sensie wygrywających linii”). Ten sam warsztat co zestaw v3 (gen_reel_sfx.py: zapadka, szafa automatu,
kowadło, mosiądz, monety, kamienna hala) – tu jeden spójny język: METAL + DZWON + krótki rozsyp monet, waga rośnie.

  python3 tools/audio/gen_win_sfx.py [id…]     # → assets/sfx/v4/<id>.wav
  python3 tools/audio/gen_win_sfx.py --list

Zgranie z kodem (sekundy pliku):
- reel_win_tier_1/2/3 – wygrana linia mała / średnia / duża: PRE = 0,20 s ciszy (ReelPlay.SND_PREROLL_S), potem cios.
  Gra przy pokazie KAŻDEJ linii obok dźwięku symbolu (ReelHud, punkt `show`), stopień = tier pociągnięcia.
- reel_line_step – zapalenie kolejnej linii przy kilku naraz: od 0,00 s; kod podnosi wysokość z numerem linii.
- reel_count_tick – jedno doliczenie do licznika (żeton doleciał): od 0,00 s, bardzo krótkie i ciche, bez ogona.
- reel_big_shot – wielki strzał: cios w 0,00 s (ReelBigShot gra plik od chwili wbicia), seria dzwonków w górę
  od 0,30 s, deszcz monet, drugi dzwon w 1,30 s.
- reel_drum_spin – jeden ciężki bęben: dobicie wajchy w 0,20 s (ReelBonusTime.SND_SPIN_FROM – kod gra od tej
  chwili), cofnięcie, rozpęd do ~1,1 s, bieg, tempo opada do ~5 s. BEZ kołków – tyknięcia kołków gra kod w rytm
  obrotu (`tick`), zatrzymanie to osobny plik.
- reel_drum_stop – zatrzymanie bębna: ciężki kołek o zapadkę w 0,00 s, stuk szafy, krótkie drżenie żelaza.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import (PLATE, SR, bp, empty, fade, hp, lp, midi_hz, modal, n_of, noise, place, reverb,  # noqa: E402
                 rng_for, soft_limit, st_loudness, sweep_bp, t_of, thump, to_st, write_wav)
from gen_old_sfx import chain, creak, hammer  # noqa: E402
from gen_reel_sfx import (MAX_LIMIT_DB, PEAK_MAX, PRE, ROOT, TARGET_ST, cabinet, coins, ir, pawl,  # noqa: E402
                          trim_tail)
from gen_sfx import bone, church_bell, clunk, coin, handbell, tubebell  # noqa: E402

OUT = os.path.join(ROOT, "assets", "sfx", "v4")
SPIN_FROM = 0.20


def anvil(rng, f: float, weight: float, ring: float) -> np.ndarray:
    """Cios w kowadło z szafą automatu pod spodem – wspólny atak całego zestawu."""
    x = hammer(rng, f, weight, ring)
    c = cabinet(rng, 100 / max(0.6, weight), 0.7 * weight)
    x[:len(c)] += c[:len(x)]
    return x


# =========================================================== wygrana linia

def s_reel_win_tier_1(rng):
    """Mała: lekki cios w kowadło, jeden mosiężny dzwonek (A5), trzy monety."""
    b = place(empty(PRE + 0.9), anvil(rng, 1480, 0.45, 0.6) * 0.7, PRE)
    b = place(b, handbell(rng, midi_hz(81), 0.7, 0.4, 0.3), PRE + 0.012)
    b = place(b, coins(rng, 0.28, 3, dark=0.85, pan_w=0.4) * 0.4, PRE + 0.09)
    return reverb(b, ir("box"), 0.2)


def s_reel_win_tier_2(rng):
    """Średnia: pełny cios, dzwon rurowy D4 pod mosiężnym dzwonkiem (A5 + kwinta), siedem monet."""
    b = place(empty(PRE + 1.6), anvil(rng, 1240, 0.8, 0.8) * 0.85, PRE)
    b = place(b, tubebell(rng, midi_hz(62), 1.5, 0.4, 0.5), PRE + 0.006)
    b = place(b, handbell(rng, midi_hz(81), 1.0, 0.36, 0.45), PRE + 0.012, pan=-0.2)
    b = place(b, handbell(rng, midi_hz(88), 0.8, 0.2, 0.4), PRE + 0.10, pan=0.25)
    b = place(b, coins(rng, 0.6, 7, dark=0.8) * 0.45, PRE + 0.12)
    return reverb(b, ir("stone"), 0.22)


def s_reel_win_tier_3(rng):
    """Duża: ciężki cios z blachą, dzwon kościelny D3, dwa mosiężne dzwonki, łańcuch, deszcz szesnastu monet."""
    b = place(empty(PRE + 2.6), anvil(rng, 980, 1.2, 1.0), PRE)
    b = place(b, thump(0.6, 120, 42, rng, body=0.32, noise_amt=0.4, nf=480) * 0.9, PRE)
    b = place(b, modal(1.2, 190, PLATE[0], [d * 1.3 for d in PLATE[1]], PLATE[2], rng, detune=0.01) * 0.3, PRE)
    b = place(b, church_bell(rng, midi_hz(38), 2.2, 0.55, 0.5), PRE + 0.004)
    b = place(b, handbell(rng, midi_hz(74), 1.3, 0.3, 0.6), PRE + 0.02, pan=-0.25)
    b = place(b, handbell(rng, midi_hz(81), 1.1, 0.24, 0.55), PRE + 0.16, pan=0.25)
    b = place(b, to_st(chain(rng, 0.7, 8, 800, 2000)) * 0.2, PRE + 0.05, pan=0.3)
    b = place(b, coins(rng, 1.3, 16, dark=0.78) * 0.5, PRE + 0.14)
    return reverb(b, ir("hall"), 0.26)


def s_reel_line_step(rng):
    """Kolejna linia się zapala: zapadka wskakuje i krótki mosiężny „ting” (E5) – kod gra coraz wyżej."""
    b = place(empty(0.5), pawl(rng, 2300, 0.7), 0.0)
    b = place(b, handbell(rng, midi_hz(76), 0.45, 0.6, 0.22), 0.004)
    b = place(b, coin(rng, f0=3300, amp=0.3, dark=1.0), 0.03, pan=0.2)
    return reverb(b, ir("box"), 0.16)


def s_reel_count_tick(rng):
    """Doliczenie: jeden żeton stuka o stos – ciemna moneta i drewniany stuk, 70 ms, bez dzwonienia."""
    x = coin(rng, f0=2500, dur=0.07, amp=0.7, dark=1.0)[:n_of(0.07)]
    k = bone(rng, dur=0.05, amp=0.5)
    x[:len(k)] += k
    return fade(lp(x, 5200), 0.0005, 0.02)


def s_reel_big_shot(rng):
    """Wielki strzał: cios (kamień + kowadło + blacha) w 0,00 s, dwa dzwony D, łańcuchy, pięć mosiężnych dzwonków
    w górę od 0,30 s (kwarty/kwinty – seria, nie melodia), długi deszcz monet, drugi cios z dzwonem w 1,30 s."""
    b = place(empty(4.4), thump(1.2, 130, 36, rng, body=0.6, noise_amt=0.5, nf=420) * 1.3, 0.0)
    b = place(b, anvil(rng, 820, 1.4, 0.9), 0.0)
    b = place(b, modal(1.6, 150, PLATE[0], [d * 1.6 for d in PLATE[1]], PLATE[2], rng, detune=0.012) * 0.5, 0.0)
    b = place(b, church_bell(rng, midi_hz(38), 3.2, 0.7, 0.6), 0.0)
    b = place(b, to_st(chain(rng, 1.1, 16, 650, 1900)) * 0.3, 0.08, pan=-0.3)
    b = place(b, to_st(chain(rng, 0.9, 10, 800, 2200)) * 0.22, 0.25, pan=0.35)
    for i, m in enumerate((62, 69, 74, 81, 86)):  # D4 A4 D5 A5 D6
        at = 0.30 + 0.17 * i
        b = place(b, pawl(rng, 2000 + 150 * i, 0.4), at, pan=-0.3 + 0.15 * i)
        b = place(b, handbell(rng, midi_hz(m), 1.4, 0.32 + 0.03 * i, 0.55), at + 0.004, pan=-0.3 + 0.15 * i)
    b = place(b, coins(rng, 2.4, 34, dark=0.76, pan_w=0.8) * 0.5, 0.35)
    b = place(b, anvil(rng, 1100, 1.0, 0.8) * 0.8, 1.30)
    b = place(b, church_bell(rng, midi_hz(50), 2.6, 0.55, 0.55), 1.30)
    b = place(b, thump(0.6, 110, 42, rng, body=0.35, noise_amt=0.3, nf=400) * 0.8, 1.30)
    return reverb(b, ir("hall"), 0.3)


# =========================================================== wielki bęben bonusu

def s_reel_drum_spin(rng):
    """Jeden ciężki bęben: dobicie wajchy z łańcuchem, skrzyp cofnięcia, dudnienie drewna i pomruk osi – rozpęd,
    bieg i długie hamowanie (obroty zwalniają 1,6 → 0,3 na sekundę). Kołki gra kod."""
    dur = 5.4
    pull = place(empty(0.9), clunk(rng, f=70, metal=180, body=0.28, amp=1.2, metal_amt=0.5), 0.0)
    pull = place(pull, to_st(chain(rng, 0.6, 9, 700, 1900)) * 0.28, 0.03)
    b = place(empty(dur), reverb(pull, ir("stone"), 0.2), SPIN_FROM)
    b = place(b, creak(rng, 0.34, 150, 230, rough=60) * 0.3, SPIN_FROM + 0.02)  # cofnięcie bębna
    n = n_of(dur - SPIN_FROM - 0.3)
    t = t_of(n)
    # obroty na sekundę: rozpęd 0,55 s, bieg do 1,5 s, potem hamowanie potęgowe (jak ReelBonusDrum._path)
    rev = 1.6 * np.clip(t / 0.55, 0, 1) ** 2 * np.clip(1.0 - (t - 1.5) / 3.3, 0.0, 1.0) ** 1.4
    k = rev / 1.6
    ph = 2 * np.pi * np.cumsum(rev) / SR
    wob = 0.62 + 0.38 * np.sin(ph) * np.sin(ph * 0.5 + 0.7)  # bęben nie jest równo wyważony
    low = bp(noise(n, rng), 38, 130) * 1.6
    wood = bp(noise(n, rng), 140, 520) * 1.1
    axle = sweep_bp(noise(n, rng), 900, 380, q=2.2, blocks=32) * 0.10
    tex = (low + wood * wob + axle * k) * k ** 0.8 * wob
    tex *= np.clip((t[-1] - t) / 0.4, 0, 1)
    b = place(b, reverb(tex * 1.7, ir("box"), 0.15, tail=False), SPIN_FROM + 0.3)
    b = place(b, creak(rng, 0.9, 190, 95, rough=38) * 0.14, 3.9)  # oś jęczy przy końcu hamowania
    return b


def s_reel_drum_stop(rng):
    """Zatrzymanie: żelazny kołek wali o zapadkę, szafa stuka, zapadka dosiada, krótkie drżenie żelaza."""
    b = place(empty(0.9), pawl(rng, 1500, 1.1, wood=1.2), 0.0)
    b = place(b, clunk(rng, f=64, metal=300, body=0.22, dur=0.5, amp=1.2, metal_amt=0.45), 0.002)
    b = place(b, cabinet(rng, 84, 0.9), 0.004)
    b = place(b, modal(0.5, 640, [1.0, 2.71, 4.3], [0.3, 0.16, 0.08], [1.0, 0.4, 0.2], rng) * 0.18, 0.008)
    b = place(b, pawl(rng, 1750, 0.35), 0.085, pan=0.15)
    return reverb(b, ir("box"), 0.2)


SOUNDS = {
    "reel_win_tier_1": (s_reel_win_tier_1, "wygrana linia – mała: lekki cios w kowadło, dzwonek A5, 3 monety"),
    "reel_win_tier_2": (s_reel_win_tier_2, "wygrana linia – średnia: cios, dzwon rurowy D4, dzwonki, 7 monet"),
    "reel_win_tier_3": (s_reel_win_tier_3, "wygrana linia – duża: ciężki cios, dzwon D3, łańcuch, 16 monet"),
    "reel_line_step": (s_reel_line_step, "kolejna linia: zapadka + mosiężny „ting” (kod gra coraz wyżej)"),
    "reel_count_tick": (s_reel_count_tick, "doliczenie do licznika: żeton o stos, 70 ms"),
    "reel_big_shot": (s_reel_big_shot, "wielki strzał: cios, dzwony, seria dzwonków w górę, deszcz monet"),
    "reel_drum_spin": (s_reel_drum_spin, "wielki bęben: dobicie 0,20 s, rozpęd, bieg, hamowanie (bez kołków)"),
    "reel_drum_stop": (s_reel_drum_stop, "wielki bęben: zatrzymanie – kołek o zapadkę + stuk szafy"),
}
MAX_S = {"reel_win_tier_1": 1.3, "reel_win_tier_2": 2.2, "reel_win_tier_3": 3.2, "reel_line_step": 0.6,
         "reel_count_tick": 0.08, "reel_big_shot": 4.6, "reel_drum_stop": 1.0}
LOUD: dict = {}


def render(sid: str) -> np.ndarray:
    x = SOUNDS[sid][0](rng_for("v4_" + sid))
    x = to_st(x) if x.ndim == 1 else x
    x = trim_tail(hp(x, 28))
    if sid in MAX_S and len(x) > n_of(MAX_S[sid]):
        x = fade(x[:n_of(MAX_S[sid])], 0.0, min(0.5, MAX_S[sid] * 0.3))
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
    for sid in [a for a in argv if not a.startswith("-")] or list(SOUNDS):
        x = render(sid)
        write_wav(os.path.join(OUT, sid + ".wav"), x)
        pk = 20 * np.log10(np.abs(x).max() + 1e-12)
        print(f"{sid:18s} {len(x) / SR:5.2f} s  szczyt {pk:5.1f} dBFS  głośność {LOUD[sid]:6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
