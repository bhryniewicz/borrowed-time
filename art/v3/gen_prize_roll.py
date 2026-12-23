#!/usr/bin/env python3
"""Zwinięty druk Maszyny – leci do zakładki MASZYNY po „ZDOBYTO SCHEMAT!” (Grafik, 23.12.2026 – ROBOCZE).
Kolory z karty machine_sheet_prize (kremowy papier, bordowy pasek), poszarpane końce, obrys void. Podmienia same piksele
klatek w istniejących taśmach (układ atlasu, regiony i czasy z reels_prize_v2_schematic.tres bez zmian):
  fly_schematic.png          8 klatek, komórka 2 px pliku = 3 px ekranu (piksel bębna), pół obrotu na pętlę
  arrive_schematic.png       błysk w celu w kolorach papieru zamiast różu
  icon_schematic_out.png     klatki 9–15 (po zwinięciu karty): rulon maleje do rozmiaru lotu
Użycie: python3 art/v3/gen_prize_roll.py   potem godot --headless --import"""
import math
import re
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DIR = ROOT / "assets/anim/reels_prize_v2"
SHEET = ROOT / "assets/ui/form/machine_sheet_prize.png"
LEN, R = 25.0, 4.6  # długość i promień rulonu w komórkach lotu
TEAR = (0, 1.4, .4, 1.8, .9, 0, 1.2, .3, 1.6, .6)  # wyszczerbienia końców wzdłuż obwodu


def tokens(*names: str) -> list:
    pal = re.findall(r'"([a-z0-9-]+)": "#([0-9a-fA-F]{6})"', (ROOT / "assets/palette/palette.json").read_text())
    d = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) for k, v in pal}
    return [d[n] for n in names]


def tones() -> tuple:
    a = np.asarray(Image.open(SHEET).convert("RGB")).astype(float)
    paper, band = np.median(a[120:300, 100:450], (0, 1)), np.median(a[24:44, 200:400], (0, 1))
    cream = [tuple(int(min(255, c * k)) for c in paper) for k in (1.05, .95, .80, .60)]
    red = [tuple(int(min(255, c * k)) for c in band) for k in (1.2, .95, .68, .45)]
    return cream, red


CREAM, RED = tones()
VOID, *PINK = tokens("void", "bone", "bone-shade", "flesh", "flesh-dark")


def roll(size: int, angle: float, k: float = 1.0) -> np.ndarray:
    """Rulon w siatce size×size: oś pod `angle` stopni, skala k; światło zawsze z lewej-góry ekranu."""
    out = np.zeros((size, size, 4), np.uint8)
    ca, sa = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    side = 1 if (sa - ca) >= 0 else -1  # po której stronie osi jest światło
    c = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            u = ((x - c) * ca + (y - c) * sa) / k
            v = (-(x - c) * sa + (y - c) * ca) / k * side
            if abs(v) > R:
                continue
            tear = TEAR[int((v + R) / (2 * R + .01) * 9) + (0 if u < 0 else 1)]
            if abs(u) > LEN / 2 - tear:
                continue
            t = (v + R) / (2 * R)  # 0 = ciemny brzeg, 1 = jasny
            tone = 0 if .52 < t < .86 else 1 if t >= .32 else 2 if t >= .12 else 3
            ramp = RED if abs(u) < 2.6 else CREAM
            if k > 1.6 and abs(abs(u) - 3.7) < .5 and ramp is CREAM:  # cienka linia obok paska, jak na druku
                ramp, tone = RED, max(tone, 1)
            elif ramp is CREAM and abs(v + R * .25) < .5 and abs(u) < LEN / 2 - 1.5:  # brzeg zawiniętej kartki
                tone = 3
            elif ramp is CREAM and abs(u) > LEN / 2 - tear - 1.1:
                tone = min(3, tone + 1)
            out[y, x] = ramp[tone] + (255,)
    a = np.pad(out[..., 3] > 0, 1)
    near = a[:-2, 1:-1] | a[2:, 1:-1] | a[1:-1, :-2] | a[1:-1, 2:]
    out[near & (out[..., 3] == 0)] = VOID + (255,)
    return out


def scraps(a: np.ndarray, f: int) -> None:
    """Dwa skrawki papieru wlokące się za rulonem."""
    n = len(a)
    for i, (r, k) in enumerate(((12.5, 1), (10.5, 2))):
        t = 2 * math.pi * (f / 8 + i * .45)
        x, y = round(n / 2 + r * math.cos(t)), round(n / 2 + r * math.sin(t))
        for dx in range(k):
            if a[y, x + dx, 3] == 0:
                a[y, x + dx] = CREAM[1] + (255,)


def big(a: np.ndarray, px: int) -> np.ndarray:
    return a.repeat(px, 0).repeat(px, 1)


def regions(name: str) -> list:
    t = (DIR / "reels_prize_v2_schematic.tres").read_text()
    ext = re.search(rf'path="res://assets/anim/reels_prize_v2/{name}\.png" id="([^"]+)"', t)[1]
    subs = {m[1]: [int(float(v)) for v in f"{m[2]},{m[3]}".split(",")] for m in re.finditer(
        rf'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\natlas = ExtResource\("{ext}"\)\n'
        r"region = Rect2\((.*?)\)\nmargin = Rect2\((.*?)\)", t)}
    return [subs[i] for i in re.findall(r'SubResource\("([^"]+)"\)', t[t.index("[resource]"):]) if i in subs]


def put(name: str, frames: dict) -> None:
    im = np.asarray(Image.open(DIR / f"{name}.png").convert("RGBA")).copy()
    regs = regions(name)
    for i, fr in frames.items():
        x, y, w, h, mx, my = regs[i][:6]
        cut = fr[my:my + h, mx:mx + w]
        lost = int((fr[..., 3] > 0).sum() - (cut[..., 3] > 0).sum())
        assert lost == 0, (name, i, "poza regionem", lost)
        im[y:y + h, x:x + w] = cut
    Image.fromarray(im).save(DIR / f"{name}.png", optimize=True)


def canvas(w: int, h: int, a: np.ndarray, cx: int, cy: int) -> np.ndarray:
    out = np.zeros((h, w, 4), np.uint8)
    y, x = cy - len(a) // 2, cx - len(a) // 2
    out[y:y + len(a), x:x + len(a)] = a
    return out


def main() -> None:
    fly = {}
    for f in range(8):
        a = roll(48, -45 + 22.5 * f)
        fly[f] = a
        scraps(a, f)
        fly[f] = canvas(96, 96, big(a, 2), 48, 48)
    put("fly_schematic", fly)
    # wyjście: płótno 360×300, na ekranie ×2 – lot ma 3 px na komórkę, czyli tu docelowo skala 1,5
    out = {}
    for i in range(9, 16):
        k = 1.5 + 1.1 * ((15 - i) / 6) ** 2
        out[i] = canvas(360, 300, roll(110, -45 - 6 * (15 - i), k), 180, 150)
    put("icon_schematic_out", out)
    # błysk w celu: ten sam rysunek, różowe tokeny → krem papieru
    im = np.asarray(Image.open(DIR / "arrive_schematic.png").convert("RGBA")).copy()
    for src, dst in zip(PINK, CREAM):
        im[(im[..., :3] == src).all(-1) & (im[..., 3] > 0), :3] = dst
    Image.fromarray(im).save(DIR / "arrive_schematic.png", optimize=True)


if __name__ == "__main__":
    main()
