#!/usr/bin/env python3
"""Metal pułapek → tokeny `steel` / `steel-dark` (próba autora 25.12.2026; cofnięcie: README.md).

python3 przemaluj.py <katalog z wersją sprzed zmiany> [--out <katalog>]

Metal poznajemy po barwie: szarości z lekkim różem między `ash-light` a `bone` (dawne mieszanki `steel-1..3`). Czysta
kość, sól, papier i tarcze (róż ≥ 24), prąd (niebieski), zieleń i żar zostają. Wyjątki per pułapka: `KEEP` (to nie metal)
i `ALSO` (metal malowany tonami ciała). Maska alfa bez zmian. Skrypt zawsze liczy z wersji sprzed zmiany.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
SRC = ROOT / "assets/sprites/v3/roj"
BUILD = ROOT / "assets/ui/machines/build"
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
PX = 240
FAM = {"mech": ["horn_crusher", "salt_pump", "exorcism_bell", "relic_mill"],
       "tesla": ["fear_condenser", "sacred_light", "sigil_projector", "penance_clock"],
       "ecto": ["resonance_cage", "mist_compressor", "soul_separator", "ecto_still"],
       "seal": ["seal_generator", "cleansing_furnace", "curse_splitter", "sin_archive"]}
ALL = (0, 0, PX, PX)
# prostokąty (x0, y0, x1, y1) w px klatki 240, których nie ruszamy
KEEP = {
    "horn_crusher": [(122, 186, 222, 232)],                                 # stos kości
    "salt_pump": [(20, 134, 78, 198)],                                      # kupka soli (dysza wyżej = metal)
    "relic_mill": [(80, 0, 158, 41), (82, 168, 152, 206)],                  # relikwie na tacy, proszek
    "fear_condenser": [(72, 90, 168, 170), (0, 50, 42, 110)],               # kryształy, proporzec
    "sacred_light": [(75, 138, 108, 184)],                                  # uzwojenie z miedzi
    "mist_compressor": [(182, 86, 192, 122)],                               # blik na szkle
    "ecto_still": [(204, 96, 206, 150)],
    "cleansing_furnace": [(48, 208, 118, 240)],                             # kamienne stopnie
    "sin_archive": [(58, 84, 126, 124)],                                    # akta na półce
}
# prostokąty, w których tony ciała i kości (róż ≥ 24) to też metal; opcjonalnie po nich prostokąty wyjęte
ALSO = {
    "salt_pump": ([ALL], [(114, 86, 152, 140), (82, 132, 113, 162), (14, 118, 78, 200), (190, 0, 240, 130)]),
    "relic_mill": ([(164, 90, 240, 160), (20, 100, 42, 150), (90, 70, 150, 116)], []),
    "fear_condenser": ([ALL], [(106, 38, 136, 68), (0, 50, 42, 110), (72, 90, 168, 170)]),
    "sigil_projector": ([(108, 14, 184, 108), (92, 160, 150, 226)], [(124, 44, 156, 86)]),
    "resonance_cage": ([ALL], [(208, 46, 240, 116), (94, 84, 148, 134)]),
}
STONE = {"relic_mill": ((62, 84, 172, 164), ["#605560", "#6a5a63", "#8a6a6c", "#73545c"])}   # kamień młyński
SMOKE = {"horn_crusher": (10, 10, 64, 66), "salt_pump": (0, 0, 136, 34), "exorcism_bell": (166, 24, 240, 116), "relic_mill": (0, 14, 50, 74)}
# sypka sól i proszek rozsypane dopiero w stanach uszkodzeń
SPILL = {("salt_pump", "damaged"): (110, 168, 136, 218), ("salt_pump", "broken"): (96, 188, 168, 240), ("relic_mill", "broken"): (0, 220, 184, 240)}
# odrobina czerwieni w rodzinie mechanicznej: prostokąt + z czego (stal / stare bordo)
RED = {"horn_crusher": [((218, 168, 240, 194), "steel")], "salt_pump": [((58, 62, 86, 82), "scab")],
       "exorcism_bell": [((92, 80, 164, 144), "sigil")], "relic_mill": [((194, 120, 202, 128), "hub")]}


def lum(a):
    return a[..., :3] @ (.3, .59, .11)


def box(shape, r):
    m = np.zeros(shape, bool)
    m[r[1]:r[3], r[0]:r[2]] = True
    return m


def metal_like(a):
    """(metal, tony ciała): szarość z domieszką różu / wyraźny róż rampy flesh–bone."""
    r, g, b, l = a[..., 0], a[..., 1], a[..., 2], lum(a)
    pink, green = r - (g + b) / 2, g - (r + b) / 2
    ok = (a[..., 3] > 0) & (l > 79) & (green < 3)
    return ok & (pink > -13) & (pink < 24) & (b - r < 24), ok & (pink >= 24) & (pink < 45)


def ramp(l, bright):
    """Jasność dawnego metalu → 5 stopni stali; `bright` = rodzina mechaniczna (jaśniejsza)."""
    keys = [92, 112, 134, 212] if bright else [100, 126, 150, 212]
    tones = np.array([(C["ash-light"] + C["steel-dark"]) / 2, C["steel-dark"], (C["steel-dark"] + C["steel"]) / 2, C["steel"], C["bone"]])
    return tones[np.digitize(l, keys)]


def frame(a, tid, still=None, red_hub=True, spill=None):
    """`still` = klatka spoczynku (tylko stany uszkodzeń): dym w `SMOKE` nie jest metalem."""
    sh, l = a.shape[:2], lum(a)
    m, flesh = metal_like(a)
    if tid == "penance_clock":                                               # zębatki w błękitnej poświacie
        b_r = a[..., 2] - a[..., 0]
        m |= box(sh, (14, 84, 76, 174)) & (b_r >= 24) & (b_r < 34) & (l > 90)
    inc, exc = ALSO.get(tid, ([], []))
    more = np.zeros(sh, bool)
    for r in inc:
        more |= box(sh, r)
    for r in exc:
        more &= ~box(sh, r)
    m |= flesh & more
    for r in KEEP.get(tid, []):
        m &= ~box(sh, r)
    if tid in STONE:
        r, cols = STONE[tid]
        for h in cols:
            m &= ~(box(sh, r) & (np.abs(a[..., :3] - [int(h[i:i + 2], 16) for i in (1, 3, 5)]).max(-1) < 2))
    if still is not None and tid in SMOKE:
        m &= ~(box(sh, SMOKE[tid]) & (np.abs(a - still).max(-1) > 2))
    if spill:
        m &= ~box(sh, spill)
    o = a.copy()
    o[m, :3] = ramp(l[m], tid in FAM["mech"])
    for r, how in RED.get(tid, []):
        w = box(sh, r)
        if how == "steel":                                                   # koło zaworu
            hot = w & m
            o[hot, :3] = np.array([C["scab"], C["blood"], C["alarm"]])[np.digitize(l[hot], [100, 150])]
        elif how == "scab":
            hot = w & (a[..., 3] > 0) & (a[..., 0] - a[..., 1] > 22) & (l < 90)
            o[hot, :3] = np.array([C["scab"], C["blood"]])[np.digitize(l[hot], [np.median(l[hot]) if hot.any() else 1])]
        elif how == "sigil":                                                 # wygaszony znak na dzwonie (w pracy żarzy się sam)
            o[w & (np.abs(a[..., :3] - [42, 23, 26]).max(-1) < 2) & (a[..., 3] > 0), :3] = C["scab"]
        elif red_hub:                                                        # piasta zębatki
            hot = w & (a[..., 3] > 0)
            for x, y in ((0, 0), (6, 0), (0, 6), (6, 6)):                    # ścięte rogi
                hot &= ~box(sh, (r[0] + x, r[1] + y, r[0] + x + 2, r[1] + y + 2))
            o[hot, :3] = C["blood"]
            o[hot & box(sh, (r[0] + 2, r[1] + 2, r[0] + 6, r[1] + 6)), :3] = C["alarm"]
    return o, m


def load(p):
    return np.asarray(Image.open(p).convert("RGBA")).astype(float)


def save(o, a, p):
    o[..., 3] = a[..., 3]
    Image.fromarray(np.rint(o).clip(0, 255).astype(np.uint8), "RGBA").save(p, optimize=True)


def strip(a, tid):
    fr = [frame(a[:, x:x + PX], tid)[0] for x in range(0, a.shape[1], PX)]
    return np.concatenate(fr, 1)


def state(a, tid, before, kind):
    still = load(before / f"trap_v3_{tid}.png") if kind == "damaged" else None
    return frame(a, tid, still, kind == "damaged", SPILL.get((tid, kind)))[0]


def glyph(a, kind):
    """Kamień rodziny (UI, tylko tokeny): kość okuć → stal; trzonek młota zostaje."""
    o, (y, x) = a.copy(), np.mgrid[0:a.shape[0], 0:a.shape[1]]
    shaft = np.zeros(a.shape[:2], bool)
    if kind == "mech":
        ux, uy = np.array([55 - 17, 22 - 70]) / np.hypot(38, 48)
        shaft = np.abs((x - 17) * uy - (y - 70) * ux) < 4.5
    for old, new in (("flesh-dark", "steel-dark"), ("flesh", "steel"), ("bone-shade", "steel")):
        o[(np.abs(a[..., :3] - C[old]).max(-1) < 1) & (a[..., 3] > 0) & ~shaft, :3] = C[new]
    return o


def effect(a):
    """Efekty: bez wyjątków, sama reguła barwy (zegarek, nity obręczy, trzpienie szczęk, gwiazdki)."""
    o, m = a.copy(), metal_like(a)[0]
    o[m, :3] = ramp(lum(a)[m], True)
    return o


def jobs(before):
    for fam, ids in FAM.items():
        for t in ids:
            for s in ("", "_idle", "_work"):
                yield f"trap_v3_{t}{s}.png", lambda a, t=t: strip(a, t)
            for s in ("damaged", "broken"):
                yield f"trap_states_{fam}_{t}_{s}.png", lambda a, t=t, s=s: state(a, t, before, s)
    for f in ("fx_slow_mark", "fx_cage_hold_back", "fx_cage_hold_front", "fx_hits_mech_crush", "fx_hits_mech_grind", "fx_hits_mech_stun"):
        yield f"{f}.png", effect
    for k in FAM:
        yield f"glyph_{k}.png", lambda a, k=k: glyph(a, k)


if __name__ == "__main__":
    before = Path(sys.argv[1])
    out = Path(sys.argv[3]) if "--out" in sys.argv else None
    n = 0
    for f, fn in jobs(before):
        a = load(before / f)
        save(fn(a.copy()), a, (out or (BUILD if f.startswith("glyph") else SRC)) / f)
        n += 1
    print(n, "plików →", out or "gra")
