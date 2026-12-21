#!/usr/bin/env python3
"""Wspólne dla makiet Alembiku (Grafik, 21.12.2026) – tylko obraz, nic w grze się nie zmienia.

Ekran bazowy składany ze zrzutów sondy `tests/scenes/alembic_bg_probe.tscn` (katalog <src>):
  bg.png    – `--state=bg` (tło, sztandar, panel; przegrody puste),
  three.png – `--state=three` (z niego tylko papirus szans w prawym górnym rogu).
Warstwy przegród (zielone wnętrze, drzwiczki) – pliki `assets/sprites/v3/alembic_room/*` ×bg_scale, filtr liniowy
(jak w grze). Nowe elementy ilustracji rysuje `Ink`: siatka „malarskich pikseli” (blok B px ekranu, wygładzone
krawędzie z nadpróbkowania, szum, rozmycie) – ten sam charakter co tło autora (bloki ~5,7 px po ×1,13, miękkie).
Napisy – font gry BTSilkscreenPL bez antyaliasingu (UI).
"""
import json
import math
import os

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
ROOM = os.path.join(REPO, "assets", "sprites", "v3", "alembic_room")
GEO = json.load(open(os.path.join(ROOM, "alembic-room.json")))
K = float(GEO["bg_scale"])
SILK = os.path.join(REPO, "assets", "fonts", "BTSilkscreenPL.ttf")
FONT = {s: ImageFont.truetype(SILK, s) for s in (16, 24, 32)}

_tok = json.load(open(os.path.join(REPO, "assets", "palette", "tokens.json")))["color"]["tokens"]
TOK = {t["name"].replace("-", "_"): tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5)) for t in _tok if t["value"].startswith("#")}

# przegrody: klucz → (x, y, w, h) px ekranu
SLOT = {s["key"]: (s["pos"][0], s["pos"][1], s["size"][0], s["size"][1]) for s in GEO["slots"]}
SLOT_SRC = {s["key"]: s for s in GEO["slots"]}
COUNTER_TOP = float(GEO["counter_top_y"])


def slot_mid(key):
    x, y, w, h = SLOT[key]
    return x + w / 2, y + h / 2


def slot_box(key):
    x, y, w, h = SLOT[key]
    return (x, y, x + w, y + h)


# ------------------------------------------------------------------ ekran bazowy
def _layer(name):
    im = Image.open(os.path.join(ROOM, name)).convert("RGBA")
    return im.resize((round(im.width * K), round(im.height * K)), Image.BILINEAR)


def base_screen(src, states):
    """states: {'l': 'locked'|'work'|'empty', 'c': ..., 'r': ...} – warstwy przegród jak w sondzie."""
    bg = Image.open(os.path.join(src, "bg.png")).convert("RGBA")
    three = Image.open(os.path.join(src, "three.png")).convert("RGBA")
    box = (1080, 24, 1392, 420)  # papirus szans
    bg.paste(three.crop(box), box[:2])
    for key, st in states.items():
        x, y, w, h = SLOT[key]
        if st == "work":
            if key == "c":
                wp = SLOT_SRC["c"]["work_pos"]
                bg.alpha_composite(_layer("alembic-slot-work-c.png"), (round(wp[0]), round(wp[1])))
            else:
                bg.alpha_composite(_layer("alembic-slot-work-side.png"), (round(x), round(y)))
        elif st == "locked":
            bg.alpha_composite(_layer("alembic-slot-door-%s.png" % key), (round(x), round(y)))
    return bg


# ------------------------------------------------------------------ malarskie piksele
class Ink:
    """Płótno w niskiej rozdzielczości (1 blok = B px ekranu), nadpróbkowane SS×; kolory 0..255 RGB, alfa 0..1.

    Współrzędne kształtów – w blokach (float). Wynik `render()` – RGBA w px ekranu (bloki Nearest, potem miękkie
    rozmycie jak w tle autora) + pole emisji (dodawane do ekranu w obrębie przegrody)."""

    def __init__(self, w, h, B=4, SS=4, seed=1):
        self.B, self.SS = B, SS
        self.lw, self.lh = int(math.ceil(w / B)), int(math.ceil(h / B))
        hw, hh = self.lw * SS, self.lh * SS
        ys, xs = np.mgrid[0:hh, 0:hw].astype(np.float32)
        self.X = (xs + 0.5) / SS
        self.Y = (ys + 0.5) / SS
        self.P = np.zeros((hh, hw, 3), np.float32)
        self.A = np.zeros((hh, hw), np.float32)
        self.G = np.zeros((hh, hw, 3), np.float32)
        self.rng = np.random.default_rng(seed)

    # --- maski
    def ellipse(self, cx, cy, rx, ry):
        return (((self.X - cx) / rx) ** 2 + ((self.Y - cy) / ry) ** 2 <= 1.0).astype(np.float32)

    def rect(self, x0, y0, x1, y1):
        return ((self.X >= x0) & (self.X < x1) & (self.Y >= y0) & (self.Y < y1)).astype(np.float32)

    def rrect(self, x0, y0, x1, y1, r):
        cx = np.clip(self.X, x0 + r, x1 - r)
        cy = np.clip(self.Y, y0 + r, y1 - r)
        return (((self.X - cx) ** 2 + (self.Y - cy) ** 2 <= r * r) & (self.X >= x0) & (self.X < x1)
                & (self.Y >= y0) & (self.Y < y1)).astype(np.float32)

    def poly(self, pts):
        im = Image.new("L", (self.lw * self.SS, self.lh * self.SS))
        ImageDraw.Draw(im).polygon([(x * self.SS, y * self.SS) for x, y in pts], fill=255)
        return np.asarray(im, np.float32) / 255.0

    def line(self, pts, width):
        im = Image.new("L", (self.lw * self.SS, self.lh * self.SS))
        d = ImageDraw.Draw(im)
        d.line([(x * self.SS, y * self.SS) for x, y in pts], fill=255, width=max(1, round(width * self.SS)),
               joint="curve")
        r = width * self.SS / 2
        for x, y in (pts[0], pts[-1]):
            d.ellipse((x * self.SS - r, y * self.SS - r, x * self.SS + r, y * self.SS + r), fill=255)
        return np.asarray(im, np.float32) / 255.0

    def ring(self, cx, cy, rx, ry, t):
        return np.clip(self.ellipse(cx, cy, rx, ry) - self.ellipse(cx, cy, rx - t, ry - t), 0, 1)

    def soft(self, cx, cy, rx, ry, p=2.0):
        d = np.sqrt(((self.X - cx) / rx) ** 2 + ((self.Y - cy) / ry) ** 2)
        return np.clip(1.0 - d, 0, 1) ** p

    def grow(self, m, t=1.0):
        im = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8))
        k = max(3, int(round(t * self.SS)) * 2 + 1)
        return np.asarray(im.filter(ImageFilter.MaxFilter(k)), np.float32) / 255.0

    def outline(self, m, t=1.0):
        return np.clip(self.grow(m, t) - m, 0, 1)

    def shift(self, m, dx, dy):
        sx, sy = int(round(dx * self.SS)), int(round(dy * self.SS))
        return np.roll(np.roll(m, sy, 0), sx, 1)

    def stamp(self, mask_img, cx, cy, scale=1.0):
        """Maska z obrazu L (np. napis) wpisana w płótno: środek (cx, cy) w blokach, 1 px obrazu = scale/B bloku."""
        s = self.SS * scale / self.B
        im = mask_img.resize((max(1, round(mask_img.width * s)), max(1, round(mask_img.height * s))), Image.NEAREST)
        out = Image.new("L", (self.lw * self.SS, self.lh * self.SS))
        out.paste(im, (round(cx * self.SS - im.width / 2), round(cy * self.SS - im.height / 2)))
        return np.asarray(out, np.float32) / 255.0

    # --- farba
    def paint(self, m, col, a=1.0):
        m = np.clip(m * a, 0, 1)
        col = np.asarray(col, np.float32)
        if col.ndim == 1:
            col = col[None, None, :]
        self.P = col * m[..., None] + self.P * (1 - m[..., None])
        self.A = m + self.A * (1 - m)

    def emit(self, m, col, k=1.0):
        self.G += np.asarray(col, np.float32)[None, None, :] * (np.clip(m, 0, 1) * k)[..., None]

    def shade(self, base, lo=0.55, hi=1.15, lx=-0.6, ly=-0.6, cx=0, cy=0, rx=1, ry=1):
        """Pole RGB: kolor z kierunkowym światłem na elipsoidzie (cx, cy, rx, ry)."""
        nx = np.clip((self.X - cx) / rx, -1, 1)
        ny = np.clip((self.Y - cy) / ry, -1, 1)
        nz = np.sqrt(np.clip(1 - nx * nx - ny * ny, 0, 1))
        lz = math.sqrt(max(0.0, 1 - lx * lx - ly * ly))
        dot = np.clip(nx * lx + ny * ly + nz * lz, 0, 1)
        f = lo + (hi - lo) * dot
        return np.asarray(base, np.float32)[None, None, :] * f[..., None]

    def vgrad(self, c0, c1, y0, y1):
        t = np.clip((self.Y - y0) / max(1e-3, y1 - y0), 0, 1)[..., None]
        return np.asarray(c0, np.float32) * (1 - t) + np.asarray(c1, np.float32) * t

    def hgrad(self, c0, c1, x0, x1):
        t = np.clip((self.X - x0) / max(1e-3, x1 - x0), 0, 1)[..., None]
        return np.asarray(c0, np.float32) * (1 - t) + np.asarray(c1, np.float32) * t

    # --- wynik
    def _down(self, arr):
        s = self.SS
        h, w = arr.shape[:2]
        return arr.reshape(h // s, s, w // s, s, *arr.shape[2:]).mean(axis=(1, 3))

    def render(self, noise=0.035, blur=1.0):
        P = self._down(self.P)
        A = self._down(self.A)
        G = self._down(self.G)
        n = 1.0 + self.rng.normal(0, noise, A.shape)[..., None]
        P = np.clip(P * n, 0, 255)
        B = self.B
        P = np.repeat(np.repeat(P, B, 0), B, 1)
        A = np.repeat(np.repeat(A, B, 0), B, 1)
        G = np.repeat(np.repeat(G, B, 0), B, 1)
        if blur > 0:
            P = _blur(P, blur)
            A = _blur(A[..., None], blur)[..., 0]
        if G.max() > 0:
            G = _blur(G, B * 1.5)
        rgb = np.where(A[..., None] > 1e-4, P / np.maximum(A[..., None], 1e-4), 0)
        out = np.dstack([np.clip(rgb, 0, 255), np.clip(A * 255, 0, 255)]).astype(np.uint8)
        return Image.fromarray(out, "RGBA"), np.clip(G, 0, 255)


def _blur(arr, r):
    out = cv2.GaussianBlur(arr.astype(np.float32), (0, 0), r)
    return out.reshape(arr.shape)


def put(screen, ink_out, xy, clip=None):
    """Wkleja wynik `Ink.render()` na ekran (lewy górny róg xy). Emisja – dodawanie, przycięta do `clip`
    (x0, y0, x1, y1) – światło zostaje w przegrodzie (bez nowych źródeł światła w pokoju)."""
    im, G = ink_out
    x, y = int(round(xy[0])), int(round(xy[1]))
    if G is not None and G.max() > 0:
        arr = np.asarray(screen, np.float32).copy()
        h, w = G.shape[:2]
        x0, y0, x1, y1 = max(0, x), max(0, y), min(screen.width, x + w), min(screen.height, y + h)
        g = G[y0 - y:y1 - y, x0 - x:x1 - x]
        if clip is not None:
            # miękka elipsa wpisana w przegrodę – światło gaśnie przed ramą, bez prostokątnych krawędzi
            cx0, cy0, cx1, cy1 = clip
            yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
            ex, ey = (cx0 + cx1) / 2, (cy0 + cy1) * 0.5 + (cy1 - cy0) * 0.12
            d = np.sqrt(((xx - ex) / ((cx1 - cx0) * 0.5)) ** 2 + ((yy - ey) / ((cy1 - cy0) * 0.62)) ** 2)
            cm = np.clip((1.0 - d) / 0.35, 0, 1)
            g = g * cm[..., None]
        arr[y0:y1, x0:x1, :3] = np.clip(arr[y0:y1, x0:x1, :3] + g, 0, 255)
        screen = Image.fromarray(arr.astype(np.uint8), "RGBA")
    screen.alpha_composite(im, (x, y))
    return screen


# ------------------------------------------------------------------ napisy (UI – piksel bez AA)
def tw(s, size):
    return int(ImageDraw.Draw(Image.new("L", (1, 1))).textlength(s, font=FONT[size]))


def text(im, xy, s, size, fill, anchor="mm", outline=None, ow=2, shadow=None):
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    f = FONT[size]
    x, y = xy
    if shadow is not None:
        d.text((x + shadow[0], y + shadow[1]), s, font=f, fill=shadow[2], anchor=anchor)
    if outline is not None:
        for dx in range(-ow, ow + 1):
            for dy in range(-ow, ow + 1):
                if dx or dy:
                    d.text((x + dx, y + dy), s, font=f, fill=outline, anchor=anchor)
    d.text((x, y), s, font=f, fill=fill, anchor=anchor)


def text_mask(s, size, pad=4):
    w = tw(s, size) + pad * 2
    h = size + pad * 2
    im = Image.new("L", (w, h))
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    d.text((w / 2, h / 2), s, font=FONT[size], fill=255, anchor="mm")
    return im


def engrave(screen, xy, s, size, fill, dark, light, depth=2):
    """Napis wyryty: ciemny rowek (góra-lewo), jasna krawędź (dół-prawo), wypełnienie `fill` (None – sam rowek)."""
    x, y = xy
    text(screen, (x - depth // 2, y - depth // 2), s, size, dark)
    text(screen, (x + depth // 2, y + depth // 2), s, size, light)
    text(screen, (x, y), s, size, fill if fill is not None else dark)


def soul_icon(scale=1):
    im = Image.open(os.path.join(REPO, "assets/ui/side_panel/v6/cur/cur-soul.png")).convert("RGBA")
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST) if scale > 1 else im


def tint(im, f, alpha=1.0, add=(0, 0, 0)):
    a = np.asarray(im, np.float32).copy()
    a[..., :3] = a[..., :3] * f + np.asarray(add, np.float32)
    a[..., 3] *= alpha
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


# ------------------------------------------------------------------ arkusze
def zoom(screen, box, k=2):
    c = screen.crop(tuple(int(round(v)) for v in box))
    return c.resize((c.width * k, c.height * k), Image.NEAREST)


def sheet(cells, cols, title, label_h=40, pad=16):
    cw = max(c[1].width for c in cells)
    ch = max(c[1].height for c in cells)
    rows = (len(cells) + cols - 1) // cols
    W = cols * (cw + pad) + pad
    H = 64 + rows * (ch + label_h + pad) + pad
    out = Image.new("RGBA", (W, H), TOK["void"] + (255,))
    text(out, (pad, 34), title, 32, TOK["bone"], anchor="lm")
    for i, (lab, im) in enumerate(cells):
        r, c = divmod(i, cols)
        x = pad + c * (cw + pad)
        y = 64 + r * (ch + label_h + pad)
        text(out, (x, y + label_h // 2), lab, 24, TOK["flesh"], anchor="lm")
        out.alpha_composite(im, (x, y + label_h))
    return out
