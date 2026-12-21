#!/usr/bin/env python3
"""Ekran WYBORU POZIOMU – robocze tło Kręgu I i mapy światła trzech poziomów trudności (Grafik, 21.12.2026).

ROBOCZE – szkic kompozycji, nie finał (docelową ilustrację robi autor). Konwencja ilustracji postaci
(assets/sprites/characters/screen/): ciemny fiolet, mgła, jeden kolor akcentu, malowane „grube piksele”
(płótno 480×270 → ×2 Nearest → w grze ×2 liniowo = piksel ~4 px ekranu).

Kompozycja: lej / przepaść Kręgu I widziana z krawędzi. Ze ścian wystają trzy półki skalne, na każdej kamienna
brama (poziom trudności): G1 wysoko po lewej (blisko, duża), G2 niżej po prawej, G3 najgłębiej na środku (mała,
we mgle). Schody zakosami łączą krawędź (lewy górny róg) z bramami. Pod G3 lej schodzi dalej – słabe pierścienie
niższych Kręgów (zamknięte, tylko zasugerowane) gasną w czerni.

Mapy światła (`level-glow-<n>.png`, RGB na czerni) gra dodaje (blend ADD) z kryciem 0…1: wnętrze bramy, poświata
mgły, plama na półce, lekki akcent całego kadru; poziom 3 dodatkowo czerwień z dna leja. Akcent: 1 – blady fiolet
(spokój), 2 – żar, 3 – krew. Prostokąty bram (px ekranu 1920×1080) w level-select.json – kod stawia na nich
punkty kliknięcia (układ B) i kłódki.

Uruchom: python3 art/v3/gen_level_select.py
Wynik: assets/sprites/v3/level_select/{level-bg.png, level-glow-1..3.png, level-select.json}
"""
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "assets", "sprites", "v3", "level_select")

W, H = 480, 270  # płótno (1 px = 4 px ekranu)
UP = 2           # zapis ×2 Nearest (960×540), w grze display_scale 2 liniowo
SCREEN_K = 1920 / W

# bramy: środek podstawy (x, y), szerokość, wysokość (px płótna)
GATES = [
    {"cx": 205, "by": 120, "w": 48, "h": 76},
    {"cx": 330, "by": 172, "w": 32, "h": 50},
    {"cx": 238, "by": 214, "w": 20, "h": 32},
]
ACCENT = [(0.74, 0.68, 0.86), (0.86, 0.46, 0.33), (0.90, 0.10, 0.09)]
RNG = np.random.default_rng(21122026)


# --- narzędzia ---

def noise(scale: float, seed: int) -> np.ndarray:
    """Szum wartości: losowa siatka co `scale` px, powiększona dwuliniowo (0..1)."""
    r = np.random.default_rng(seed)
    gw, gh = int(W / scale) + 3, int(H / scale) + 3
    g = Image.fromarray((r.random((gh, gw)) * 255).astype(np.uint8))
    big = g.resize((int(gw * scale), int(gh * scale)), Image.BICUBIC)
    return np.asarray(big, np.float32)[:H, :W] / 255.0


def fbm(scale: float, seed: int, octaves: int = 4) -> np.ndarray:
    v = np.zeros((H, W), np.float32)
    a, tot = 1.0, 0.0
    for k in range(octaves):
        v += a * noise(max(1.5, scale / (2 ** k)), seed + k * 97)
        tot += a
        a *= 0.5
    return v / tot


def mask(draw_fn) -> np.ndarray:
    im = Image.new("L", (W, H), 0)
    draw_fn(ImageDraw.Draw(im))
    return np.asarray(im, np.float32) / 255.0


def blur(m: np.ndarray, r: int) -> np.ndarray:
    from PIL import ImageFilter
    im = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r)), np.float32) / 255.0


def lay(L: np.ndarray, m: np.ndarray, val) -> None:
    """L = L·(1−m) + val·m (val: liczba albo pole)."""
    L *= (1.0 - m)
    L += m * val


def gauss(cx: float, cy: float, rx: float, ry: float) -> np.ndarray:
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    return np.exp(-(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2))


def gate_shapes(g: dict) -> tuple:
    cx, by, w, h = g["cx"], g["by"], g["w"], g["h"]
    r = w / 2
    top = by - h + r
    t = max(3.0, w * 0.2)
    outer = mask(lambda d: (d.rectangle((cx - r, top, cx + r, by), fill=255),
                            d.ellipse((cx - r, top - r, cx + r, top + r), fill=255)))
    ri = r - t
    inner = mask(lambda d: (d.rectangle((cx - ri, top, cx + ri, by), fill=255),
                            d.ellipse((cx - ri, top - ri, cx + ri, top + ri), fill=255)))
    return outer, inner, (cx - ri, top - ri, 2 * ri, by - (top - ri))


def ledge(L: np.ndarray, x0: float, x1: float, y: float, depth: float, seed: int) -> np.ndarray:
    """Półka skalna: jasny wierzch (elipsa) + ciemne czoło. Zwraca maskę półki."""
    th = (x1 - x0) * 0.09
    n = fbm(10, seed)
    face = mask(lambda d: d.polygon([(x0, y), (x1, y), (x1 - th * 1.5, y + depth), ((x0 + x1) / 2, y + depth * 1.3),
                                     (x0 + th * 1.2, y + depth)], fill=255))
    lay(L, face, 0.16 + 0.12 * n)
    top = mask(lambda d: d.ellipse((x0, y - th, x1, y + th), fill=255))
    lay(L, top, 0.3 + 0.16 * n)
    rim = mask(lambda d: d.arc((x0, y - th, x1, y + th), 190, 350, fill=255, width=1))
    lay(L, rim * 0.6, 0.62)
    return np.maximum(face, top)


def stairs(L: np.ndarray, pts: list, width: float, seed: int) -> None:
    """Schody wzdłuż łamanej: pas kamienia z poprzecznymi stopniami (jasny brzeg stopnia)."""
    n = fbm(6, seed)
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        steps = max(4, int(math.hypot(bx - ax, by - ay) / 3.0))
        for i in range(steps):
            t0, t1 = i / steps, (i + 1) / steps
            x0, y0 = ax + (bx - ax) * t0, ay + (by - ay) * t0
            x1, y1 = ax + (bx - ax) * t1, ay + (by - ay) * t1
            hw = width * (0.75 + 0.25 * (1 - t0))
            m = mask(lambda d: d.polygon([(x0 - hw, y0), (x0 + hw, y0), (x1 + hw, y1), (x1 - hw, y1)], fill=255))
            lay(L, m, 0.24 + 0.1 * n)
            edge = mask(lambda d: d.line([(x0 - hw, y0), (x0 + hw, y0)], fill=255, width=1))
            lay(L, edge * 0.8, 0.56)


def fog(L: np.ndarray, amount: np.ndarray, seed: int, light: float = 0.5) -> None:
    f = fbm(40, seed) * 0.6 + fbm(14, seed + 5) * 0.4
    a = np.clip(amount * (0.55 + 0.9 * f), 0, 1)
    lay(L, a, light * (0.8 + 0.4 * f))


# --- tło ---

def gate(L: np.ndarray, g: dict, seed: int) -> tuple:
    """Kamienna brama: cokół, filary z głowicami, łuk z klińcami i zwornikiem, czarne wejście."""
    cx, by, w, h = g["cx"], g["by"], g["w"], g["h"]
    outer, inner, irect = gate_shapes(g)
    n = fbm(4, seed)
    lay(L, outer, 0.34 + 0.2 * n)
    r = w / 2
    top = by - h + r
    # głowice filarów na linii łuku i cokół szerszy od bramy
    cap = mask(lambda d: d.rectangle((cx - r - 2, top - 1, cx + r + 2, top + max(2, h * 0.04)), fill=255))
    lay(L, cap * outer.clip(0, 1) + cap * 0.0, 0.5)
    lay(L, np.clip(cap - inner, 0, 1), 0.5)
    base = mask(lambda d: d.rectangle((cx - r - 3, by - max(2, h * 0.06), cx + r + 3, by + 1), fill=255))
    lay(L, base, 0.4 + 0.1 * n)
    # klińce łuku: ciemne linie promieniste
    ring = np.clip(outer - inner, 0, 1)
    k = 7 if w > 30 else 5
    for j in range(1, k):
        a = math.pi * j / k
        ln = mask(lambda d: d.line([(cx - math.cos(a) * (r * 0.4), top - math.sin(a) * (r * 0.4)),
                                    (cx - math.cos(a) * (r + 1), top - math.sin(a) * (r + 1))], fill=255, width=1))
        lay(L, ln * ring * (top - 0.5 >= np.mgrid[0:H, 0:W][0]) * 0.7, 0.14)
    # światło z lewej-góry: jasna lewa / górna krawędź, ciemna prawa
    solid = np.clip(outer + base, 0, 1)
    lit = np.clip(solid - np.roll(np.roll(solid, 1, axis=1), 1, axis=0), 0, 1)
    lay(L, lit, 0.66)
    dark = np.clip(solid - np.roll(solid, -1, axis=1), 0, 1)
    lay(L, dark, 0.12)
    lay(L, inner, 0.02)
    kw = max(2, w * 0.1)
    key = mask(lambda d: d.rectangle((cx - kw, top - r - 2, cx + kw, top - r + kw * 2), fill=255))
    lay(L, key, 0.6)
    return outer, inner, irect


def cable(L: np.ndarray, pts: list, bulbs: int) -> None:
    """Zwisający kabel z żarówkami (łuk łańcuchowy między punktami)."""
    line = []
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        for t in np.linspace(0, 1, 24):
            line.append((ax + (bx - ax) * t, ay + (by - ay) * t + math.sin(math.pi * t) * 6))
    m = mask(lambda d: d.line(line, fill=255, width=1))
    lay(L, m * 0.8, 0.06)
    for b in range(bulbs):
        px, py = line[int((b + 0.5) / bulbs * (len(line) - 1))]
        glow = gauss(px, py + 2, 5, 5) * 0.25
        L += glow
        dot = mask(lambda d: d.ellipse((px - 1, py + 1, px + 1, py + 3), fill=255))
        lay(L, dot, 0.7)



def build_bg() -> tuple:
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    yn = y / H
    L = 0.30 + 0.18 * np.exp(-((yn - 0.5) / 0.22) ** 2) - 0.25 * yn ** 2
    L += (fbm(30, 1) - 0.5) * 0.12
    # dno leja: ciemny owal, pod nim słabe pierścienie niższych Kręgów (zamknięte – tylko zasugerowane)
    pit = mask(lambda d: d.ellipse((150, 205, 330, 300), fill=255))
    lay(L, blur(pit, 6), 0.04)
    for k, (ry, rx) in enumerate(((232, 70), (248, 52), (260, 38))):
        ring = mask(lambda d: d.arc((240 - rx, ry - rx * 0.22, 240 + rx, ry + rx * 0.22), 200, 340, fill=255,
                                    width=1))
        lay(L, ring * (0.35 - k * 0.09), 0.3)
    # ściany leja (bliżej widza, u góry; zwężają się ku dołowi) – ciemne sylwetki z jasną krawędzią od leja
    rock = fbm(9, 3)
    stria = noise(3, 4) * 0.5 + fbm(18, 6) * 0.5
    left = mask(lambda d: d.polygon([(0, 30), (60, 46), (112, 96), (140, 150), (170, 214), (188, 270), (0, 270)],
                                    fill=255))
    right = mask(lambda d: d.polygon([(480, 18), (424, 50), (384, 108), (366, 168), (326, 226), (300, 270),
                                      (480, 270)], fill=255))
    # mgła głębi – gęstsza nisko i w środku leja (za ścianami)
    fog(L, np.clip(0.6 * gauss(240, 240, 150, 70) + 0.12, 0, 1), 11, 0.42)
    for m in (left, right):
        mb = blur(m, 1)
        lay(L, mb, 0.10 + 0.14 * rock + 0.05 * stria)
        edge = np.clip(m - np.roll(np.roll(m, 3, axis=1), -2, axis=0), 0, 1) * m
        edge = np.maximum(edge, np.clip(m - np.roll(np.roll(m, -3, axis=1), -2, axis=0), 0, 1) * m)
        lay(L, blur(edge, 1) * 0.8, 0.30 + 0.12 * rock)
    gate_info = []
    order = [2, 1, 0]  # od najgłębszej
    ledges = {0: (112, 264, 7), 1: (290, 384, 5), 2: (212, 266, 3)}
    paths = {
        0: [(0, 80), (40, 88), (90, 104), (132, 118)],
        1: [(252, 124), (274, 148), (300, 172)],
        2: [(304, 178), (290, 198), (262, 214)],
    }
    for i in order:
        g = GATES[i]
        x0, x1, dep = ledges[i]
        if i == 2:  # najgłębsza brama stoi na kolumnie skalnej wyrastającej z mgły leja
            col = mask(lambda d: d.polygon([(214, 214), (262, 214), (254, 270), (222, 270)], fill=255))
            lay(L, col, 0.12 + 0.1 * rock)
        stairs(L, paths[i], 9 - i * 2.2, 30 + i)
        ledge(L, x0, x1, g["by"], dep * 3, 40 + i)
        outer, inner, irect = gate(L, g, 50 + i)
        gate_info.append((i, outer, inner, irect))
        # mgła przed bramą – im głębiej, tym gęstsza
        if i > 0:
            fog(L, np.full((H, W), 0.12 * i, np.float32) * gauss(240, 205, 200, 80), 60 + i, 0.4)
    # kabel z żarówkami nad schodami (firma oświetla zejście) – zgaszone, tylko blik
    cable(L, [(0, 52), (60, 66), (120, 84), (180, 40)], 4)
    cable(L, [(230, 44), (300, 120), (342, 118)], 3)
    # mgła przy widzu (dół i boki) + winieta
    fog(L, np.clip(0.4 * (yn - 0.7) / 0.3, 0, 1) * 0.6, 70, 0.22)
    vig = np.clip(1.0 - 0.75 * (((x - 240) / 300) ** 2 + ((y - 140) / 200) ** 2), 0.1, 1)
    L *= vig
    L += (RNG.random((H, W)).astype(np.float32) - 0.5) * 0.025
    gate_info.sort()
    return np.clip(L, 0, 1), gate_info, vig


def grade(L: np.ndarray) -> np.ndarray:
    """Luminancja → fioletowa rampa ilustracji postaci (ciemno, niski kontrast)."""
    stops = [(0.0, (8, 7, 10)), (0.15, (18, 14, 22)), (0.35, (33, 26, 39)), (0.55, (55, 44, 63)),
             (0.75, (86, 72, 96)), (1.0, (138, 120, 146))]
    xs = np.array([s[0] for s in stops])
    out = np.zeros((H, W, 3), np.float32)
    for c in range(3):
        out[..., c] = np.interp(L, xs, np.array([s[1][c] for s in stops], np.float32))
    return out


def build_glow(i: int, outer: np.ndarray, inner: np.ndarray, vig: np.ndarray) -> np.ndarray:
    g = GATES[i]
    acc = np.array(ACCENT[i], np.float32)
    cx, by, w, h = g["cx"], g["by"], g["w"], g["h"]
    y, _x = np.mgrid[0:H, 0:W].astype(np.float32)
    f = fbm(24, 80 + i) * 0.7 + 0.3
    door = inner * np.clip(0.55 + 0.6 * (y - (by - h)) / h, 0, 1.1)
    halo = gauss(cx, by - h * 0.45, h * 1.5, h * 1.1) * 0.42 * f
    spill = gauss(cx, by + 2, w * 1.3, w * 0.28) * 0.45
    rim = np.clip(outer - inner, 0, 1) * gauss(cx, by - h * 0.5, w, h) * 0.35
    amb = 0.06 * vig * f
    k = door * 0.8 + halo + spill + rim + amb
    if i == 2:  # poziom 3: czerwień z dna leja
        k = k + gauss(240, 275, 150, 60) * 0.34 * f
    out = k[..., None] * acc[None, None, :] * 255.0
    return np.clip(out, 0, 255)


def save(arr: np.ndarray, name: str) -> None:
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
    im = im.resize((W * UP, H * UP), Image.NEAREST)
    im.save(os.path.join(OUT, name))


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    L, info, vig = build_bg()
    save(grade(L), "level-bg.png")
    gates = []
    for i, outer, inner, irect in info:
        save(build_glow(i, outer, inner, vig), f"level-glow-{i + 1}.png")
        g = GATES[i]
        r = g["w"] / 2
        gates.append({
            "level": i + 1,
            "gate": [round((g["cx"] - r) * SCREEN_K), round((g["by"] - g["h"] - 2) * SCREEN_K),
                     round(g["w"] * SCREEN_K), round((g["h"] + 2) * SCREEN_K)],
            "door": [round(v * SCREEN_K) for v in irect],
        })
    meta = {"_note": "ROBOCZE (gen_level_select.py): prostokąty bram w px ekranu 1920×1080 [x, y, w, h].",
            "gates": gates}
    with open(os.path.join(OUT, "level-select.json"), "w", encoding="utf-8") as fh:
        json.dump(meta, fh, ensure_ascii=False, indent=1)
    print("level_select:", OUT, gates)


if __name__ == "__main__":
    main()
