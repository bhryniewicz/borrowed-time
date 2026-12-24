#!/usr/bin/env python3
"""Skórka panelu destylacji: python3 pack_panel.py <render pipes.js> → assets/ui/alembic_distill/panel_*.png, pipes_flow.png

Autor 24.12.2026: otoczenie bębna takie samo jak główny panel – szare, proste, bez miedzi; wokół grube rury z neonową
zielenią. Mur, filary i nadproża to piksele samej ramy v6 (bez wajchy, sztandarów, bębnów, kieszeni walut), wnęka
tabliczek zbudowana jak wnęka zakładek (gen_side_panel_tabs.py: kolumny, tło, parapet), rury z three.js w tej samej
rampie szarości. W łuku płyta z wyrytą kolbą. Rury są zgaszone – płyn rysuje gra (shaders/alembic_pipes.gdshader)
z mapy `pipes_flow.png`: R, G = droga wzdłuż rury (px, 16 bitów), B = pozycja w poprzek (0–255; 0 = poza rurą),
A = 255 w rurze, poza nią zanikanie poświaty (0–200).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, gaussian_filter
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/ui/alembic_distill"
V6 = ROOT / "assets/ui/side_panel/v6"
W, H, TOP, S = 519, 1080, 956, 4
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
NAMES = ["void-deep", "iron-shadow", "void", "pause-stripe", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark"]
VD, IS, VO, PS, V2, WS, PA, AL, FD = range(9)
RGB = np.array([[int(TOK[n][i:i + 2], 16) for i in (1, 3, 5)] for n in NAMES + ["grace-dark"]])
GD = 9
HOLE, HOLE_C = (128, 243, 390, 559), 20                    # otwór okna bębna (środek 259, 401)
SLAB = [(258, 58), (282, 72), (301, 92), (311, 118), (308, 142), (290, 166), (258, 191)]  # prawa połowa płyty w łuku
BAY = (697, 841)                                           # wnęka tabliczek
KEYS, KEY_W, KEY_H, KEY_Y = [186, 333], 78, 120, 711       # tabliczki (AlembicDistillKeys)
L, FLUID, REACH = 74, 8.5, 46                              # oś lewej nitki, promień płynu, zasięg poświaty
yy, xx = np.mgrid[0:H, 0:W]
rng = np.random.default_rng(2512)


def load(*names):
    return np.vstack([np.asarray(Image.open(V6 / f"side-panel-{n}.png").convert("RGB")) for n in names]).astype(int)


def index(c):
    return ((c[:, :, None] - RGB[:9]) ** 2).sum(-1).argmin(-1)


def tile(a, h, w):
    """Powiela wycinek z odbiciem – bez szwu."""
    a = np.concatenate([a, a[::-1]], 0)
    a = np.concatenate([a, a[:, ::-1]], 1)
    return np.tile(a, (h // a.shape[0] + 1, w // a.shape[1] + 1) + (1,) * (a.ndim - 2))[:h, :w]


WALL = load("top-wall", "bottom-wall")
OLD = index(load("top", "bottom"))                         # rama z łukami: czyste kolumny i tło wnęki
ROCK = tile(OLD[884:955, 60:98], H, W)
DARK = tile(np.minimum(OLD[912:985, 232:290], VO), H, W)
CELL = tile(OLD[366:446, 224:292], H, W)


def pillars(c):
    """Filary bez sztandarów (trzon i głowica z czystych odcinków), prawa strona lustrem lewej – znika wajcha."""
    c[226:430, 44:105] = tile(c[430:560, 44:105], 204, 61)[:, :61]
    c[668:846, 46:106] = tile(c[886:950, 46:106], 178, 60)[:, :60]
    for y0, x0, w in ((196, 44, 60), (637, 41, 60)):       # głowica: odcinek nadproża
        c[y0:y0 + 26, x0:x0 + w] = c[198:224, 130:130 + w]
        c[y0:y0 + 26, [x0, x0 + w - 1]] = RGB[IS]
        c[y0 + 26:y0 + 31, x0:x0 + w] = RGB[VD]
    m = np.roll(c[:, ::-1], 1, axis=1)
    c[190:880, 413:] = m[190:880, 413:]
    return c


def poly_mask(pts, grow=0):
    im = Image.new("L", (W, H))
    ImageDraw.Draw(im).polygon(pts, fill=255)
    if grow:
        im = im.filter(ImageFilter.MaxFilter(grow * 2 + 1) if grow > 0 else ImageFilter.MinFilter(1 - 2 * grow))
    return np.asarray(im) > 0


def octagon(x, y, w, h, k):
    X, Y = x + w - 1, y + h - 1
    return (xx >= x) & (xx <= X) & (yy >= y) & (yy <= Y) & (xx - x + yy - y >= k) & (X - xx + yy - y >= k) \
        & (xx - x + Y - yy >= k) & (X - xx + Y - yy >= k)


def groove():
    """Rowki symbolu i wgłębienie płynu: kolba z dziobem i odbieralnikiem."""
    def q(*v):
        return tuple(round((a - (259.5 if i % 2 == 0 else 130.5)) * 1.2 + (258.5 if i % 2 == 0 else 127)) for i, a in enumerate(v))
    line, fluid = Image.new("L", (W, H)), Image.new("L", (W, H))
    d, f = ImageDraw.Draw(line), ImageDraw.Draw(fluid)
    f.ellipse(q(230, 126, 264, 160), fill=255)
    f.ellipse(q(278, 135, 290, 147), fill=255)
    f.rectangle((0, 0, W, q(0, 144)[1]), fill=0)
    d.ellipse(q(224, 120, 270, 166), outline=255, width=5)
    d.rectangle(q(241, 98, 253, 122), fill=255)
    d.rectangle(q(245, 102, 249, 127), fill=0)
    d.rectangle(q(237, 95, 257, 98), fill=255)
    d.line([q(251, 105), q(276, 105), q(284, 113), q(284, 130)], fill=255, width=5, joint="curve")
    d.ellipse(q(273, 130, 295, 152), outline=255, width=5)
    line = np.asarray(line) > 0
    return line, (np.asarray(fluid) > 0) & ~line


def boss(ix):
    """Płyta z kamienia kafli bębna w łuku, z wyrytą kolbą."""
    pts = SLAB + [(516 - x, y) for x, y in SLAB[::-1]]
    full = poly_mask(pts)
    ix[poly_mask(pts, 4) & ~full] = VD
    d = distance_transform_edt(full)
    ix[full] = np.clip(CELL[full], WS, PA)
    lit = (yy - 125) + (xx - 258) * .6 < 0
    ix[full & (d > 1) & (d <= 4)] = np.where(lit, AL, V2)[full & (d > 1) & (d <= 4)]
    ix[full & (d > 1) & (d <= 2) & lit & (rng.random((H, W)) < .22)] = FD
    line, fluid = groove()
    ix[fluid] = IS
    low = np.zeros_like(line)
    low[1:, 1:] = line[:-1, :-1]
    ix[full & low & ~line] = AL                            # dolna ścianka rowka łapie światło
    ix[line] = VD
    return ix


def column(h):
    c = OLD[903:1003, 189:223].copy()                      # głowica 17, trzon, podstawa 11
    cap, shaft, base = c[:17], c[22:84], c[89:]
    mid = np.tile(np.concatenate([shaft, shaft[::-1]], 0), (3, 1))[:h - 28].copy()
    mid[:, :6] = mid[:, -6:] = -1
    for part in (cap, base):
        part[part <= IS] = VD
    return np.concatenate([cap, mid, base], 0)


def bay(ix):
    """Wnęka tabliczek: nadproże, trzy kolumny, tło w cieniu, parapet z belki; niżej mur cokołu."""
    y0, y1 = BAY
    back = np.maximum(DARK - np.clip((y0 + 30 - yy) / 16 + (rng.random((H, W)) - .5) * .9, 0, 2).round().astype(int), VD)
    holes = np.zeros((H, W), bool)
    for c in KEYS:
        holes |= octagon(c - KEY_W // 2, KEY_Y, KEY_W, KEY_H, 9)
    d = distance_transform_edt(~holes)
    back[d <= 6] = np.minimum(back[d <= 6], IS)
    back[d <= 3] = VD
    ix[y0:y1, 106:413] = back[y0:y1, 106:413]
    ix[y0:y0 + 4, 106:413] = VD
    col = column(y1 - 2 - y0 - 4)
    for x, flip in ((116, 0), (259, 0), (403, 1)):
        a = col[:, ::-1] if flip else col
        x0 = x - 17
        m = np.zeros((H, W), int) - 1
        m[y0 + 4:y1 - 2, x0:x0 + 34] = a
        m[:, :106] = m[:, 413:] = -1
        ix[m >= 0] = m[m >= 0]
    ix[y1 - 2:y1, 106:413] = VD
    ix[y1:y1 + 24, 106:413] = OLD[802:826, 106:413]
    wall = index(WALL)                                     # równe rzędy muru spod wnęki zakładek
    ix[y1 + 24:1002, 109:411] = wall[y1 + 24:1002, 109:411]
    ix[y1 + 24:y1 + 28, 106:413] = VD
    return ix


# --- rury -----------------------------------------------------------------------------------------------------------

def paths():
    """Osie rur jako punkty co 0,5 px z drogą od herbu; obie nitki płyną równo."""
    def walk(pts, s0):
        out, s = [], s0
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            n = max(1, int(np.hypot(bx - ax, by - ay) * 2))
            for i in range(n):
                k = i / n
                out.append((ax + (bx - ax) * k, ay + (by - ay) * k, s + np.hypot(bx - ax, by - ay) * k, bx - ax, by - ay))
            s += np.hypot(bx - ax, by - ay)
        return out
    allp = walk([(259, 188), (259, 240)], 70)
    for x, s in ((L, 1), (W - L, -1)):
        a = np.linspace(0, np.pi / 2, 25)
        bend = [(x + s * 45 * (1 - np.cos(t)), 880 + 45 * np.sin(t)) for t in a]
        allp += walk([(x, 214), *bend, (259, 925)], 125)
    return np.array(allp)


def pipes(ix, raw):
    im = np.asarray(Image.open(raw / "pipes_id_000.png").convert("RGBA")).astype(int)
    nr = np.asarray(Image.open(raw / "pipes_nrm_000.png").convert("RGBA")).astype(float)[..., :3] / 127.5 - 1
    ids = np.where(im[..., 3] > 200, im[..., 0], 0)
    ids[ids > 4] = 0
    cnt = np.stack([(ids == k).reshape(H, S, W, S).sum((1, 3)) for k in range(5)], -1)
    part = cnt.argmax(-1)
    n = np.zeros((H, W, 3))
    for k in range(1, 5):
        m = (ids == k)[..., None]
        s = (nr * m).reshape(H, S, W, S, 3).sum((1, 3)) / np.maximum(cnt[..., k:k + 1], 1)
        n[part == k] = s[part == k]
    lum = n @ (np.array([-.55, .62, .56]) / np.linalg.norm([-.55, .62, .56]))
    on = part > 0
    # cień na murze: w prawo i w dół, dwa stopnie
    for dx, dy, k in ((9, 11, 1), (5, 7, 2)):
        sh = np.roll(on, (dy, dx), (0, 1)) & ~on
        ix[sh] = np.maximum(ix[sh] - k, VD)
    ix[(distance_transform_edt(~on) <= 2) & ~on] = VD
    grain = gaussian_filter(rng.standard_normal((H, W)), 1.3)
    tone = lum * 4.6 + grain / grain.std() * .32
    metal = np.clip(np.round(tone + 3.4), V2, AL)
    metal[(lum > .93) & (grain > .0)] = AL
    m = part >= 2
    ix[m] = metal[m].astype(int)
    q = np.pad(part, 1, mode="edge")
    edge = np.zeros_like(on)
    for a, b in ((0, 1), (2, 1), (1, 0), (1, 2)):
        other = q[a:a + H, b:b + W]
        edge |= m & (other != part) & (other != 4) & (part != 4)
    ix[edge] = VD
    crest = np.zeros_like(on)                              # krawędź od światła, przetarta jak na kamieniu
    crest[1:] |= edge[:-1]
    crest[:, 1:] |= edge[:, :-1]
    ix[m & crest & ~edge & (lum > .2)] = AL
    ix[m & crest & ~edge & (lum > .55) & (grain > grain.std() * .7)] = FD
    # szkło: ciemne wnętrze, brzeg jaśniejszy od strony światła
    P = paths()
    tree = cKDTree(P[:, :2])
    dist, near = tree.query(np.stack([xx + .5, yy + .5], -1).reshape(-1, 2))
    dist, near = dist.reshape(H, W), near.reshape(H, W)
    p = P[near]
    lng = np.hypot(p[..., 3], p[..., 4])
    side = ((xx + .5 - p[..., 0]) * -p[..., 4] + (yy + .5 - p[..., 1]) * p[..., 3]) / lng
    g = part == 1
    ix[g] = IS
    ix[g & (dist > FLUID)] = PA
    ix[g & (dist > FLUID) & (lum > .45)] = AL
    ix[g & (dist > 11)] = WS
    ix[g & (dist > FLUID) & (dist <= FLUID + 1)] = VD
    flow = np.zeros((H, W, 4), np.uint8)
    s = np.clip(p[..., 2], 0, 65535).astype(int)
    flow[..., 0], flow[..., 1] = s >> 8, s & 255
    inside = g & (dist <= FLUID) & ((yy < 230) | (np.abs(xx - 259) > 60) | (yy > 600))  # pod ramą bębna nic
    bulb = groove()[1]                                     # płyn w wyrytej kolbie: spływa w dół
    s = (yy - 70) * .5
    flow[bulb] = np.stack([np.zeros((H, W)), s, np.full((H, W), 128), np.zeros((H, W))], -1)[bulb]
    body = inside & ~bulb
    flow[body, 2] = np.clip(side[body] / FLUID * 120 + 128, 1, 255)
    inside |= bulb
    gd = distance_transform_edt(~inside)                        # poświata od szkła, na kształtkach słabsza
    fall = np.clip(1 - gd / REACH, 0, 1) ** 2
    flow[..., 3] = np.where(inside, 255, (fall * 200).astype(int))
    flow[flow[..., 3] == 0] = 0
    return ix, flow


def save(c, name):
    Image.fromarray(c.astype(np.uint8)).save(OUT / f"{name}.png", optimize=True)
    print(name, c.shape)


if __name__ == "__main__":
    wall = pillars(WALL.copy())
    back = RGB[np.maximum(DARK - 1, VD)]
    wall[226:578, 108:411] = back[226:578, 108:411]
    ix = bay(boss(index(wall)))
    ix, flow = pipes(ix, Path(sys.argv[1]))
    rgba = np.dstack([RGB[ix], np.full((H, W), 255)])
    x0, y0, x1, y1 = HOLE
    rgba[octagon(x0, y0, x1 - x0, y1 - y0, HOLE_C)] = 0
    save(rgba[:TOP], "panel_top")
    save(rgba[TOP:], "panel_bottom")
    save(load("fill-wall"), "panel_fill")
    save(flow[:TOP], "pipes_flow")
