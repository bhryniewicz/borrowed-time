#!/usr/bin/env python3
"""Emblematy klas w łuku prawego panelu v6 (18.12.2026, prośba autora: „czaszka w łuku ma się zmieniać zależnie
od postaci i uruchamiać jej funkcję na maszynie – w tym samym stylu”).

Nakładka na łuk ramy (rama `side-panel-top.png` bez zmian): gotycka tarcza-ostrołuk z kamienną obwódką zakrywa
wpieczoną czaszkę, w niej emblemat klasy. Styl i silnik jak ikony zakładek (gen_panel_tab_icons.py): bryły
wektorowe w nadpróbkowaniu, światło z lewej-góry, zejście do siatki „malarskich” pikseli jak ofiary v4, walor →
rampa tokenów materiału z lekkim ditherem. ŚCIŚLE 21 tokenów (assets/palette/tokens.json), alfa 0/255, obrys 1 px
`void`. Placeholder do podmiany na grafikę z ComfyUI.

Gra rysuje plik ×2 (Nearest): 52×60 → 104×120 px panelu, lewy górny róg (207, 61) – ponad slotem `hourglass`
(pozycja liczona w PanelCrest od środka slotu). Generator sprawdza, że tarcza zakrywa czaszkę z ramy.

Emblematy (`panel_crest_<postać>`):
* condemned  – czaszka w żelaznej obroży z łańcuchem przez szczękę (Skazaniec);
* butcher    – czaszka z tasakiem wbitym w czerep, krew ze szczeliny (Rzeźnik);
* clockmaker – czaszka na tle trybu, w oczodole monokl-tarcza zegara ze wskazówkami (Zegarmistrz);
* gambler    – czaszka z kościanym żetonem w oczodole i dwiema kośćmi do gry pod szczęką (Hazardzista);
* penitent   – czaszka w kapturze pokutnym z cierniową koroną i krwawymi łzami (Pokutnik).
Stany: `` (spoczynek – oczodoły ciemne), `-lit` (naładowany / gotowy – oczy żarzą się bordo, całość o stopień
jaśniej; pulsowanie = podmiana klatek z spoczynkiem), `-active` (aktywacja – oczy białe, jeszcze jaśniej).

Wyjście: assets/ui/side_panel/v6/crest/crest-<id>[-stan].png + podgląd art/previews/panel_crests.png (×3 i w ramie).
Użycie: python3 art/v3/gen_panel_crests.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/side_panel/v6/crest"
PREVIEW = ROOT / "art/previews/panel_crests.png"
FRAME = ROOT / "assets/ui/side_panel/v6/side-panel-top.png"
LW, LH = 52, 60  # siatka malarskich pikseli
PX = 2  # skala w grze
POS = (207, 61)  # lewy górny róg w px ramy (kontrola zakrycia czaszki)
SKULL_BOX = (210, 68, 308, 178)  # czaszka z ramy (x0, y0, x1, y1) – musi być pod tarczą
SS = 8
W, H = LW * SS, LH * SS
LIGHT = np.array([-0.55, -0.65, 0.75])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
       if t["value"].startswith("#")}


def rgb(name: str) -> tuple:
    v = TOK[name].lstrip("#")
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4))


RAMPS = {
    "iron": ["iron-shadow", "void-2", "panel", "ash-light", "flesh-dark", "bone-shade"],
    "plate": ["iron-shadow", "pause-stripe", "void-2", "wall-seam", "panel"],
    "stone": ["iron-shadow", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark"],
    "blood": ["scab-deep", "scab-dark", "scab", "blood"],
    "bone": ["ash-light", "flesh-dark", "flesh", "bone-shade", "bone"],
    "socket": ["void-deep", "iron-shadow", "void"],
    "ember": ["scab-dark", "scab", "blood", "bone-shade"],
    "hot": ["blood", "flesh", "bone-shade", "bone"],
    "cloth": ["void-deep", "scab-deep", "scab-dark", "scab"],
    "thorn": ["void-deep", "iron-shadow", "scab-deep", "flesh-dark"],
    "pip": ["void-deep", "scab-dark", "scab"],
}
STATE_SHIFT = {"rest": 0.0, "lit": 0.10, "active": 0.20}
# Rampy, które przy stanie „lit/active” nie jaśnieją (tło tarczy i oczodoły zostają ciemne – kontrast z żarem).
NO_SHIFT = {"plate", "socket"}


class Canvas:
    def __init__(self) -> None:
        self.parts: list[dict] = []

    def part(self, mat: str, draw_fn, bevel: float = 2.5, gloss: float = 0.0, flat: float = 0.0, bias: float = 0.0):
        m = Image.new("L", (W, H), 0)
        draw_fn(ImageDraw.Draw(m), SS)
        self.parts.append({"mask": np.asarray(m) > 127, "mat": mat, "bevel": bevel * SS, "gloss": gloss,
                           "flat": flat, "bias": bias})
        return self

    def render(self, state: str) -> Image.Image:
        owner = np.full((H, W), -1, np.int32)
        shade = np.zeros((H, W), np.float32)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        glob = 0.18 * (1.0 - (xx / W + yy / H))
        for i, p in enumerate(self.parts):
            m = p["mask"]
            d = ndimage.distance_transform_edt(m).astype(np.float32)
            h = np.clip(d / max(p["bevel"], 1.0), 0.0, 1.0)
            h = 1.0 - (1.0 - h) ** 2
            gy, gx = np.gradient(h * p["bevel"] / SS * 1.6)
            nrm = np.stack([-gx, -gy, np.ones_like(h)], -1)
            nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
            lam = np.clip(nrm @ LIGHT, 0.0, 1.0)
            s = 0.46 + 1.6 * (lam - LIGHT[2]) * (1.0 - p["flat"]) + glob - 0.09 + p["bias"]
            if p["gloss"] > 0:
                r = 2 * (nrm @ LIGHT)[..., None] * nrm - LIGHT
                s = s + p["gloss"] * np.clip(r[..., 2], 0, 1) ** 14
            shade = np.where(m, s, shade)
            owner = np.where(m, i, owner)
        ow = owner.reshape(LH, SS, LW, SS).transpose(0, 2, 1, 3).reshape(LH, LW, SS * SS)
        sh = shade.reshape(LH, SS, LW, SS).transpose(0, 2, 1, 3).reshape(LH, LW, SS * SS)
        cell_owner = np.full((LH, LW), -1, np.int32)
        cell_shade = np.zeros((LH, LW), np.float32)
        for y in range(LH):
            for x in range(LW):
                o = ow[y, x]
                vals, cnt = np.unique(o, return_counts=True)
                k = int(np.argmax(np.where(vals >= 0, cnt, -1)))
                if vals[k] < 0 or (o >= 0).sum() < SS * SS * 0.45:
                    continue
                cell_owner[y, x] = vals[k]
                cell_shade[y, x] = float(sh[y, x][o == vals[k]].mean())
        rng = np.random.default_rng(11)
        noise = rng.uniform(-0.5, 0.5, (LH // 2 + 1, LW // 2 + 1)).repeat(2, 0).repeat(2, 1)[:LH, :LW]
        noise = 0.6 * noise + 0.4 * rng.uniform(-0.5, 0.5, (LH, LW))
        img = Image.new("RGBA", (LW, LH), (0, 0, 0, 0))
        px = img.load()
        for y in range(LH):
            for x in range(LW):
                i = cell_owner[y, x]
                if i < 0:
                    continue
                p = self.parts[i]
                ramp = RAMPS[p["mat"]]
                n_r = len(ramp)
                v = cell_shade[y, x] + (0.0 if p["mat"] in NO_SHIFT else STATE_SHIFT[state])
                idx = int(np.floor(np.clip(v, 0, 0.999) * n_r + noise[y, x] * 0.55))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < LW and 0 <= ny < LH and 0 <= cell_owner[ny, nx] < i and \
                            self.parts[cell_owner[ny, nx]]["mat"] != p["mat"]:
                        idx -= 1
                        break
                idx = max(0, min(n_r - 1, idx))
                px[x, y] = rgb(ramp[idx]) + (255,)
        a = np.asarray(img)[..., 3] > 0
        ring = ndimage.binary_dilation(a, np.ones((3, 3), bool)) & ~a
        for y, x in zip(*np.nonzero(ring)):
            px[int(x), int(y)] = rgb("void") + (255,)
        return img


def poly(pts, s):
    return [(x * s, y * s) for x, y in pts]


def ell(cx, cy, rx, ry, s):
    return [(cx - rx) * s, (cy - ry) * s, (cx + rx) * s, (cy + ry) * s]


CX = 26.0


def lancet(inset: float):
    """Ostrołuk: dwa łuki koła ze szpicem u góry, pionowe boki, prosty dół (jak łuk ramy)."""
    import math
    top, bot, half, spring = 0.5 + inset * 1.6, 58.0 - inset, 24.5 - inset, 38.0
    h = spring - top
    r = (half * half + h * h) / (2 * half)
    cl = CX - half + r  # środek lewego łuku (po prawej stronie osi)
    a_end = math.atan2(top - spring, CX - cl)
    pts = []
    for k in range(25):
        a = -math.pi + (a_end + math.pi) * k / 24
        pts.append((cl + r * math.cos(a), spring + r * math.sin(a)))
    pts += [(2 * CX - x, y) for x, y in reversed(pts)]
    pts += [(CX + half, bot), (CX - half, bot)]
    return pts


def plate(c: Canvas) -> None:
    def rim(d, s):
        d.polygon(poly(lancet(0.0), s), fill=255)

    c.part("stone", rim, bevel=1.6, gloss=0.25, bias=0.02)

    def inner(d, s):
        d.polygon(poly(lancet(3.0), s), fill=255)

    c.part("plate", inner, bevel=3.0, flat=0.4, bias=-0.05)

    def keystone(d, s):  # klin u szpicu i dwa nity u dołu
        d.polygon(poly([(CX, 0.2), (CX + 2.6, 3.6), (CX, 6.4), (CX - 2.6, 3.6)], s), fill=255)
        for x in (CX - 20.5, CX + 20.5):
            d.ellipse(ell(x, 54.6, 1.3, 1.3, s), fill=255)

    c.part("iron", keystone, bevel=0.8, gloss=0.5, bias=0.05)


SK = 1.12  # skala czaszki względem rysunku bazowego (wokół (CX, cy))


def skull(c: Canvas, state: str, cy: float = 30.0, eyes: tuple = (True, True), jaw: bool = True) -> None:
    """Czaszka bazowa (bone) z oczodołami; `eyes` – które oczodoły puste (False = zakryty czymś innym)."""
    def poly(pts, s):  # noqa: F811 – skala czaszki wokół (CX, cy)
        return [((CX + (x - CX) * SK) * s, (cy + (y - cy) * SK) * s) for x, y in pts]

    def ell(ex, ey, rx, ry, s):  # noqa: F811
        ex, ey = CX + (ex - CX) * SK, cy + (ey - cy) * SK
        return [(ex - rx * SK) * s, (ey - ry * SK) * s, (ex + rx * SK) * s, (ey + ry * SK) * s]

    def cranium(d, s):
        d.ellipse(ell(CX, cy - 6.0, 13.0, 12.6, s), fill=255)
        d.polygon(poly([(CX - 12.4, cy - 4), (CX + 12.4, cy - 4), (CX + 11.2, cy + 4.6), (CX + 7.6, cy + 8.0),
                        (CX - 7.6, cy + 8.0), (CX - 11.2, cy + 4.6)], s), fill=255)

    c.part("bone", cranium, bevel=4.2, gloss=0.3, bias=0.06)
    if jaw:
        def jawf(d, s):
            d.polygon(poly([(CX - 7.4, cy + 7.0), (CX + 7.4, cy + 7.0), (CX + 6.6, cy + 14.4), (CX - 6.6, cy + 14.4)],
                           s), fill=255)

        c.part("bone", jawf, bevel=1.6, bias=-0.06)

        def teeth(d, s):
            for k in (-1.5, -0.5, 0.5, 1.5):
                x = CX + k * 3.2
                d.line(poly([(x, cy + 8.4), (x, cy + 14.0)], s), fill=255, width=int(1.15 * s))
            d.line(poly([(CX - 7.0, cy + 8.6), (CX + 7.0, cy + 8.6)], s), fill=255, width=int(0.9 * s))

        c.part("socket", teeth, bevel=0.4, flat=0.5)

    def sockets(d, s):
        for on, x in zip(eyes, (CX - 5.6, CX + 5.6)):
            if on:
                d.polygon(poly([(x - 4.2, cy - 2.2), (x - 1.4, cy - 4.0), (x + 3.4, cy - 2.6), (x + 3.6, cy + 1.6),
                                (x + 0.6, cy + 3.0), (x - 3.6, cy + 2.0)] if x < CX else
                               [(x + 4.2, cy - 2.2), (x + 1.4, cy - 4.0), (x - 3.4, cy - 2.6), (x - 3.6, cy + 1.6),
                                (x - 0.6, cy + 3.0), (x + 3.6, cy + 2.0)], s), fill=255)
        d.polygon(poly([(CX, cy + 2.6), (CX + 1.8, cy + 6.4), (CX - 1.8, cy + 6.4)], s), fill=255)

    c.part("socket", sockets, bevel=1.0, flat=0.3, bias=-0.1)
    if state != "rest":
        hot = state == "active"

        def glow(d, s):
            for on, x in zip(eyes, (CX - 5.6, CX + 5.6)):
                if on:
                    d.ellipse(ell(x + (0.3 if x < CX else -0.3), cy - 0.4, 2.0 if hot else 1.6,
                                  1.8 if hot else 1.5, s), fill=255)

        c.part("hot" if hot else "ember", glow, bevel=1.4, gloss=0.6, bias=0.25 if hot else 0.15)


# --- emblematy ------------------------------------------------------------------------------------------------------
def condemned(state: str) -> Canvas:
    c = Canvas()
    plate(c)

    def chain_back(d, s):  # łańcuch zwisający po bokach tarczy
        for x0, x1 in ((7.0, 13.0), (45.0, 39.0)):
            for k in range(5):
                t = k / 4
                x, y = x0 + (x1 - x0) * t, 14.0 + 30.0 * t
                d.ellipse(ell(x, y, 2.2, 3.2, s), outline=255, width=int(1.4 * s))

    c.part("iron", chain_back, bevel=0.6, gloss=0.5, bias=0.12)
    skull(c, state, cy=28.0)

    def collar(d, s):  # obroża pod szczęką
        d.rectangle([(CX - 12.0) * s, 43.4 * s, (CX + 12.0) * s, 47.6 * s], fill=255)

    c.part("iron", collar, bevel=1.4, gloss=0.45, bias=0.04)

    def rivets(d, s):
        for x in (CX - 9.0, CX - 3.0, CX + 3.0, CX + 9.0):
            d.ellipse(ell(x, 45.5, 0.9, 0.9, s), fill=255)

    c.part("bone", rivets, bevel=0.5, bias=-0.15)

    def lock(d, s):  # kłódka zwisająca z obroży
        d.ellipse(ell(CX, 49.6, 2.6, 2.4, s), outline=255, width=int(1.0 * s))
        d.rectangle([(CX - 3.6) * s, 50.4 * s, (CX + 3.6) * s, 55.4 * s], fill=255)

    c.part("iron", lock, bevel=1.0, gloss=0.6, bias=0.06)

    def keyhole(d, s):
        d.ellipse(ell(CX, 52.2, 0.8, 0.8, s), fill=255)
        d.line(poly([(CX, 52.4), (CX, 54.4)], s), fill=255, width=int(0.7 * s))

    c.part("socket", keyhole, bevel=0.3, flat=0.6)
    return c


def butcher(state: str) -> Canvas:
    c = Canvas()
    plate(c)
    skull(c, state, cy=31.0)

    def crack(d, s):  # szczelina w czerepie i krew
        d.polygon(poly([(CX + 1.0, 15.5), (CX + 5.5, 17.0), (CX + 3.0, 21.0), (CX + 4.0, 23.6), (CX + 1.6, 22.2)], s),
                  fill=255)
        d.line(poly([(CX + 3.6, 22.0), (CX + 3.2, 26.4)], s), fill=255, width=int(1.2 * s))
        d.ellipse(ell(CX + 3.1, 27.4, 0.9, 1.3, s), fill=255)
        d.line(poly([(CX - 9.0, 34.0), (CX - 9.6, 37.6)], s), fill=255, width=int(1.0 * s))

    c.part("blood", crack, bevel=0.8, gloss=0.6, bias=0.0)

    def blade(d, s):  # tasak wbity skośnie w czerep (ostrze w dół-lewo)
        d.polygon(poly([(CX + 2.0, 17.6), (CX + 14.5, 5.0), (CX + 22.0, 12.4), (CX + 9.6, 24.4)], s), fill=255)

    c.part("iron", blade, bevel=1.8, gloss=0.7, bias=0.08)

    def edge(d, s):  # krew na ostrzu
        d.polygon(poly([(CX + 2.0, 17.6), (CX + 6.0, 13.6), (CX + 10.0, 17.6), (CX + 6.4, 21.6)], s), fill=255)

    c.part("blood", edge, bevel=0.8, gloss=0.5, bias=0.02)

    def hole(d, s):
        d.ellipse(ell(CX + 16.6, 10.6, 1.3, 1.3, s), fill=255)

    c.part("plate", hole, bevel=0.4, flat=0.6)

    def handle(d, s):  # trzonek
        d.line(poly([(CX + 18.4, 8.6), (CX + 23.8, 3.2)], s), fill=255, width=int(3.0 * s))

    c.part("cloth", handle, bevel=1.0, gloss=0.3, bias=0.1)

    def hook(d, s):  # hak rzeźnicki po lewej
        d.line(poly([(CX - 18.0, 8.0), (CX - 18.0, 20.0)], s), fill=255, width=int(1.2 * s))
        d.arc(ell(CX - 15.6, 21.0, 2.6, 3.0, s), 0, 200, fill=255, width=int(1.2 * s))

    c.part("iron", hook, bevel=0.6, gloss=0.5, bias=0.0)
    return c


def clockmaker(state: str) -> Canvas:
    c = Canvas()
    plate(c)
    cy = 31.0

    def gear(d, s):  # tryb za czaszką
        pts = []
        teeth = 12
        for k in range(teeth):
            a0 = k * 2 * np.pi / teeth
            for r, da in ((18.6, -0.16), (21.2, -0.08), (21.2, 0.08), (18.6, 0.16)):
                pts.append((CX + r * np.cos(a0 + da), cy - 6 + r * np.sin(a0 + da)))
        d.polygon(poly(pts, s), fill=255)

    c.part("iron", gear, bevel=1.4, gloss=0.45, bias=0.1)

    def gear_hole(d, s):
        d.ellipse(ell(CX, cy - 6, 16.4, 16.4, s), fill=255)

    c.part("plate", gear_hole, bevel=1.0, flat=0.4, bias=-0.06)
    skull(c, state, cy=cy, eyes=(True, False))

    def monocle(d, s):  # oprawa monokla na prawym oczodole
        d.ellipse(ell(CX + 6.4, cy - 0.6, 5.2, 5.2, s), fill=255)

    c.part("iron", monocle, bevel=1.2, gloss=0.8, bias=0.1)

    def face(d, s):
        d.ellipse(ell(CX + 6.4, cy - 0.6, 3.8, 3.8, s), fill=255)

    c.part("ember" if state != "rest" else "bone", face, bevel=1.6, gloss=0.5, bias=0.1 if state == "rest" else 0.2)

    def hands(d, s):
        d.line(poly([(CX + 6.4, cy - 0.6), (CX + 6.4, cy - 3.8)], s), fill=255, width=int(0.8 * s))
        d.line(poly([(CX + 6.4, cy - 0.6), (CX + 8.8, cy + 0.6)], s), fill=255, width=int(0.8 * s))

    c.part("socket", hands, bevel=0.3, flat=0.6)

    def chain(d, s):  # łańcuszek monokla
        d.arc(ell(CX + 8.0, cy + 8.0, 4.0, 7.0, s), 270, 60, fill=255, width=int(0.8 * s))

    c.part("bone", chain, bevel=0.3, bias=-0.1)

    def key(d, s):  # kluczyk do nakręcania nad czerepem
        d.line(poly([(CX - 3.0, 9.0), (CX - 7.0, 3.2)], s), fill=255, width=int(1.2 * s))
        d.ellipse(ell(CX - 8.0, 2.6, 2.6, 1.6, s), fill=255)

    c.part("iron", key, bevel=0.6, gloss=0.6, bias=0.04)
    return c


def gambler(state: str) -> Canvas:
    c = Canvas()
    plate(c)
    cy = 27.0
    skull(c, state, cy=cy, eyes=(True, False))

    def coin_rim(d, s):  # żelazna obwódka żetonu
        d.ellipse(ell(CX + 6.3, cy - 0.4, 5.0, 5.0, s), fill=255)

    c.part("iron", coin_rim, bevel=1.0, gloss=0.7, bias=0.0)

    def coin(d, s):  # kościany żeton w prawym oczodole
        d.ellipse(ell(CX + 6.3, cy - 0.4, 3.7, 3.7, s), fill=255)

    c.part("bone", coin, bevel=1.6, gloss=0.4, bias=0.08)

    def coin_mark(d, s):  # klepsydra na żetonie
        x, y = CX + 6.3, cy - 0.4
        d.polygon(poly([(x - 1.8, y - 2.2), (x + 1.8, y - 2.2), (x, y)], s), fill=255)
        d.polygon(poly([(x, y), (x + 1.8, y + 2.2), (x - 1.8, y + 2.2)], s), fill=255)

    c.part("blood", coin_mark, bevel=0.4, flat=0.3)

    def dice(d, s):  # dwie kości pod szczęką, przechylone
        d.polygon(poly([(CX - 15.0, 44.0), (CX - 7.6, 42.0), (CX - 5.6, 49.6), (CX - 13.0, 51.6)], s), fill=255)
        d.polygon(poly([(CX + 5.0, 43.0), (CX + 12.6, 44.6), (CX + 11.2, 52.4), (CX + 3.6, 50.8)], s), fill=255)

    c.part("bone", dice, bevel=1.4, gloss=0.3, bias=0.02)

    def pips(d, s):
        for x, y in ((CX - 12.6, 44.8), (CX - 10.4, 46.8), (CX - 8.2, 48.8),  # 3
                     (CX + 6.0, 45.4), (CX + 10.4, 46.4), (CX + 5.4, 49.6), (CX + 9.6, 50.6)):  # 4
            d.ellipse(ell(x, y, 0.75, 0.75, s), fill=255)

    c.part("pip", pips, bevel=0.3, flat=0.5)

    return c


def penitent(state: str) -> Canvas:
    c = Canvas()
    plate(c)
    cy = 31.0

    def hood(d, s):  # kaptur pokutny (szpic jak łuk)
        d.polygon(poly([(CX, 6.0), (CX + 11.0, 13.0), (CX + 17.6, 30.0), (CX + 19.0, 50.0), (CX + 9.0, 53.6),
                        (CX - 9.0, 53.6), (CX - 19.0, 50.0), (CX - 17.6, 30.0), (CX - 11.0, 13.0)], s), fill=255)

    c.part("cloth", hood, bevel=4.0, gloss=0.15, bias=0.08)

    def hollow(d, s):  # cień wnętrza kaptura
        d.ellipse(ell(CX, cy - 1.0, 14.6, 17.6, s), fill=255)

    c.part("plate", hollow, bevel=2.0, flat=0.5, bias=-0.1)
    skull(c, state, cy=cy + 1.0)

    def tears(d, s):  # krwawe łzy
        for x in (CX - 6.0, CX + 6.4):
            d.line(poly([(x, cy + 4.0), (x - 0.2, cy + 10.0)], s), fill=255, width=int(1.1 * s))
            d.ellipse(ell(x - 0.2, cy + 10.8, 0.9, 1.3, s), fill=255)

    c.part("blood", tears, bevel=0.6, gloss=0.7, bias=0.0)

    def thorns(d, s):  # cierniowa korona na czole
        d.line(poly([(CX - 13.0, 21.0), (CX - 6.0, 18.6), (CX, 18.0), (CX + 6.0, 18.6), (CX + 13.0, 21.0)], s),
               fill=255, width=int(1.4 * s), joint="curve")
        d.line(poly([(CX - 12.0, 19.2), (CX - 5.0, 21.0), (CX + 1.0, 19.6), (CX + 7.0, 21.0), (CX + 12.6, 19.0)], s),
               fill=255, width=int(1.0 * s))
        for x, y, dx, dy in ((-10.0, 19.8, -1.2, -2.8), (-4.0, 18.6, 0.6, -3.0), (2.4, 18.2, -0.4, -3.2),
                             (8.0, 19.2, 1.4, -2.8), (12.0, 20.4, 2.6, -1.4), (-7.0, 20.6, -0.6, 2.6),
                             (5.0, 20.8, 0.8, 2.6)):
            d.polygon(poly([(CX + x - 0.6, y), (CX + x + 0.6, y), (CX + x + dx, y + dy)], s), fill=255)

    c.part("thorn", thorns, bevel=0.5, gloss=0.4, bias=0.12)

    def scourge(d, s):  # sznur pokutny (trzy węzły) zwisający z boku kaptura
        d.line(poly([(CX + 15.0, 36.0), (CX + 16.0, 44.0), (CX + 14.6, 52.0)], s), fill=255, width=int(1.0 * s))
        for y in (40.0, 46.0, 52.0):
            d.ellipse(ell(CX + 15.4 - (0.8 if y > 50 else 0), y, 1.2, 1.2, s), fill=255)

    c.part("bone", scourge, bevel=0.5, bias=-0.18)
    return c


CRESTS = {"condemned": condemned, "butcher": butcher, "clockmaker": clockmaker, "gambler": gambler,
          "penitent": penitent}
STATES = [("", "rest"), ("-lit", "lit"), ("-active", "active")]


def check_cover(im: Image.Image) -> None:
    a = np.asarray(im)[..., 3] > 0
    big = a.repeat(PX, 0).repeat(PX, 1)
    x0, y0, x1, y1 = SKULL_BOX
    frame = np.asarray(Image.open(FRAME).convert("RGB")).astype(int)
    lum = frame[y0:y1, x0:x1].sum(-1)
    ys, xs = np.nonzero(lum > 230)
    miss = 0
    for y, x in zip(ys + y0, xs + x0):
        gx, gy = x - POS[0], y - POS[1]
        if not (0 <= gx < big.shape[1] and 0 <= gy < big.shape[0] and big[gy, gx]):
            miss += 1
    if miss:
        print(f"UWAGA: {miss} jasnych pikseli czaszki ramy poza tarczą")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    for name, fn in CRESTS.items():
        row = []
        for suf, st in STATES:
            im = fn(st).render(st)
            im.save(OUT / f"crest-{name}{suf}.png")
            row.append(im)
        rows.append((name, row))
    check_cover(rows[0][1][0])
    # podgląd: wiersz ×3 (spoczynek, lit, active) + kadr łuku ramy z emblematem (×1 → ×2 Nearest)
    k = 3
    frame = Image.open(FRAME).convert("RGBA")
    crop_box = (150, 20, 370, 230)
    cw, ch = (crop_box[2] - crop_box[0]) * 2, (crop_box[3] - crop_box[1]) * 2
    cell_w = LW * k + 12
    pv = Image.new("RGBA", (12 + 3 * cell_w + cw + 12, 12 + len(rows) * (max(LH * k, ch) + 12) + ch + 12),
                   rgb("void-2") + (255,))
    for r, (name, row) in enumerate(rows):
        y = 12 + r * (max(LH * k, ch) + 12)
        for i, im in enumerate(row):
            pv.alpha_composite(im.resize((LW * k, LH * k), Image.NEAREST), (12 + i * cell_w, y))
        f = frame.copy()
        f.alpha_composite(row[1].resize((LW * PX, LH * PX), Image.NEAREST), POS)
        pv.alpha_composite(f.crop(crop_box).resize((cw, ch), Image.NEAREST), (12 + 3 * cell_w, y))
    pv.alpha_composite(frame.crop(crop_box).resize((cw, ch), Image.NEAREST),
                       (12 + 3 * cell_w, 12 + len(rows) * (max(LH * k, ch) + 12)))
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    pv.save(PREVIEW)
    print("ok:", ", ".join(CRESTS))


if __name__ == "__main__":
    main()
