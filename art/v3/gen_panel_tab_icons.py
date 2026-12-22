#!/usr/bin/env python3
"""Ikony trzech zakładek prawego panelu v6 (MACHINES · SHOP · ALEMBIC), 18.12.2026 – prośba autora: „bardziej
fancy, malowane jak ofiary” zamiast prostych siatek 16×16 w kodzie (PanelTabButton).

Placeholder do podmiany na grafikę z ComfyUI: kształty rysowane wektorowo w nadpróbkowaniu (SS×), bryła liczona
z mapy odległości (kopuła/faza), światło z lewej-góry + połysk metalu i szkła, zejście do siatki 32×36 „malarskich”
pikseli (jak ofiary v4: zgrubne plamy walorów, ciemne krawędzie, akcenty krwi), walor → rampa tokenów materiału
z lekkim, skupionym ditherem. ŚCIŚLE 21 tokenów (assets/palette/tokens.json), alfa 0/255, obrys 1 px `void`.

Gra rysuje plik ×2 (Nearest) w łuku ramy – 64×72 px ekranu.

Ikony:
* machines – kolczaste koło tortur (żelazo) z piastą na śrubie, krew na zębach i kapiąca z dołu;
* shop     – sakiewka demona ze zszytej skóry, rzemień z supłem, kościany żeton z klepsydrą;
* alembic  – kolba z krwią na żelaznym trójnogu, hełm i rurka do odbieralnika, w nim kryształ (Alembik daje
             kryształy).
Stany: `` (zwykły), `-lit` (najechany / wciśnięty / fokus – rampy o stopień jaśniej), `-off` (nieaktywny – szarość
żelaza), Alembik `-ready` / `-ready-lit` (komora gotowa: płyn jaśniejszy, bąble, iskry przy krysztale).

18.12.2026 (autor: „tej samej wielkości, wyśrodkowane”): każda ikona jest przerysowana (afinicznie w nadpróbkowaniu,
nie skalowana po rastrze) tak, by jej niepuste piksele z obrysem zajmowały dokładnie FIT_BOX (28×32 na środku
płótna 32×36) – wszystkie trzy ikony mają tę samą wielkość optyczną, a środek płótna = środek ikony.
Warianty stanu (`-lit`, `-off`, `-ready`) używają przekształcenia ikony bazowej.

22.12.2026: STARE ikony – grę zasila gen_panel_tab_mono.py (jednokolorowe, ciemnoszare); ten plik zostaje jako
silnik brył dla gen_panel_cur_icons.py i gen_panel_crests.py.

Wyjście: art/v3/src/panel_tabs_stare/tab-<id>[-stan].png + podgląd art/previews/panel_tab_icons.png (×3).
Użycie: python3 art/v3/gen_panel_tab_icons.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/v3/src/panel_tabs_stare"  # 22.12.2026: w grze ikony z gen_panel_tab_mono.py
PREVIEW = ROOT / "art/previews/panel_tab_icons.png"
LW, LH = 32, 36  # siatka malarskich pikseli
SS = 8  # nadpróbkowanie
W, H = LW * SS, LH * SS
FIT_BOX = (2, 2, 30, 34)  # x0, y0, x1, y1 (wyłącznie) – prostokąt niepustych pikseli z obrysem na płótnie LW×LH
_XF: tuple | None = None  # bieżące przekształcenie (sx, sy, tx, ty) w px siatki: x' = sx * x + tx
LIGHT = np.array([-0.55, -0.65, 0.75])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
       if t["value"].startswith("#")}


def rgb(name: str) -> tuple:
    v = TOK[name].lstrip("#")
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4))


# Rampy materiałów (ciemny → jasny), tylko tokeny.
RAMPS = {
    "iron": ["iron-shadow", "void-2", "panel", "ash-light", "flesh-dark", "bone-shade"],
    "blood": ["scab-deep", "scab-dark", "scab", "blood"],
    "skin": ["scab-deep", "flesh-dark", "flesh", "bone-shade"],
    "rope": ["scab-deep", "scab-dark", "scab", "flesh-dark"],
    "bone": ["flesh-dark", "flesh", "bone-shade", "bone"],
    "glass": ["void-2", "panel", "ash-light", "flesh-dark", "bone"],
    "crystal": ["scab-dark", "scab", "blood", "flesh", "bone"],
    "stitch": ["void-deep", "iron-shadow", "scab-dark"],
}
GREY = ["iron-shadow", "void-2", "panel", "ash-light"]


class Canvas:
    """Warstwy kształtów: maska nadpróbkowana, materiał, profil bryły (faza w px nadpróbkowania), połysk."""

    def __init__(self) -> None:
        self.parts: list[dict] = []

    def part(self, mat: str, draw_fn, bevel: float = 2.5, gloss: float = 0.0, flat: float = 0.0, bias: float = 0.0):
        m = Image.new("L", (W, H), 0)
        draw_fn(ImageDraw.Draw(m), SS)
        if _XF is not None:  # przerysowanie w nadpróbkowaniu (odwrotne przekształcenie dla Image.transform)
            sx, sy, tx, ty = _XF
            m = m.transform((W, H), Image.AFFINE, (1 / sx, 0, -tx * SS / sx, 0, 1 / sy, -ty * SS / sy),
                            resample=Image.NEAREST)
        self.parts.append({"mask": np.asarray(m) > 127, "mat": mat, "bevel": bevel * SS, "gloss": gloss,
                           "flat": flat, "bias": bias})
        return self

    def render(self, state: str) -> Image.Image:
        """Kolejność rysowania = kolejność części (ostatnia na wierzchu)."""
        n = len(self.parts)
        owner = np.full((H, W), -1, np.int32)
        shade = np.zeros((H, W), np.float32)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        glob = 0.18 * (1.0 - (xx / W + yy / H))  # całe światło z lewej-góry
        for i, p in enumerate(self.parts):
            m = p["mask"]
            d = ndimage.distance_transform_edt(m).astype(np.float32)
            h = np.clip(d / max(p["bevel"], 1.0), 0.0, 1.0)
            h = 1.0 - (1.0 - h) ** 2
            gy, gx = np.gradient(h * p["bevel"] / SS * 1.6)
            nz = np.ones_like(h)
            nrm = np.stack([-gx, -gy, nz], -1)
            nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
            lam = np.clip(nrm @ LIGHT, 0.0, 1.0)
            # płaszczyzna (normalna do widza) = walor środkowy; krawędzie do światła jaśniej, od światła ciemniej
            s = 0.46 + 1.6 * (lam - LIGHT[2]) * (1.0 - p["flat"]) + glob - 0.09 + p["bias"]
            if p["gloss"] > 0:
                r = 2 * (nrm @ LIGHT)[..., None] * nrm - LIGHT
                spec = np.clip(r[..., 2], 0, 1) ** 14
                s = s + p["gloss"] * spec
            shade = np.where(m, s, shade)
            owner = np.where(m, i, owner)
        # zejście do siatki LW×LH: część = większość pokrycia (≥ 45 % – inaczej puste), walor = średnia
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
        # malarski dither: szum skupiony w plamy 2×2 (deterministyczny)
        rng = np.random.default_rng(7)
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
                ramp = GREY if state == "off" else RAMPS[p["mat"]]
                n_r = len(ramp)
                v = cell_shade[y, x] + (0.16 if state == "lit" else 0.0) + (0.06 if state == "off" else 0.0)
                idx = int(np.floor(np.clip(v, 0, 0.999) * n_r + noise[y, x] * 0.55))
                # kontur wewnętrzny: krawędź części leżącej na innej – o stopień ciemniej (czytelne bryły)
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < LW and 0 <= ny < LH and 0 <= cell_owner[ny, nx] < i and \
                            self.parts[cell_owner[ny, nx]]["mat"] != p["mat"]:
                        idx -= 1
                        break
                idx = max(0, min(n_r - 1, idx))
                px[x, y] = rgb(ramp[idx]) + (255,)
        # obrys 1 px `void` na zewnątrz (8-sąsiedztwo)
        a = np.asarray(img)[..., 3] > 0
        ring = ndimage.binary_dilation(a, np.ones((3, 3), bool)) & ~a
        for y, x in zip(*np.nonzero(ring)):
            px[int(x), int(y)] = rgb("void") + (255,)
        return img


def poly(pts, s):
    return [(x * s, y * s) for x, y in pts]


def ell(cx, cy, rx, ry, s):
    return [(cx - rx) * s, (cy - ry) * s, (cx + rx) * s, (cy + ry) * s]


# --- MACHINES: kolczaste koło tortur ---------------------------------------------------------------------------
def machines(extra: bool = False) -> Canvas:
    cx, cy = 16.0, 15.0
    c = Canvas()

    def wheel(d, s):  # 9 ostrych kolców (tortura, nie zwykła zębatka)
        pts = []
        teeth = 9
        for k in range(teeth):
            a0 = k * 2 * np.pi / teeth - np.pi / 2
            for r, da in ((10.6, -0.30), (15.4, -0.06), (15.4, 0.04), (10.6, 0.26)):
                pts.append((cx + r * np.cos(a0 + da), cy + r * np.sin(a0 + da)))
        d.polygon(poly(pts, s), fill=255)
        d.ellipse(ell(cx, cy, 6.4, 6.4, s), fill=0)

    c.part("iron", wheel, bevel=2.2, gloss=0.35, bias=0.08)

    def spokes(d, s):
        for k in range(3):
            a = k * 2 * np.pi / 3 + 0.3
            d.line([(cx * s, cy * s), ((cx + 9.6 * np.cos(a)) * s, (cy + 9.6 * np.sin(a)) * s)], fill=255,
                   width=int(2.2 * s))

    c.part("iron", spokes, bevel=1.0, gloss=0.2, bias=-0.06)

    def hub(d, s):
        d.ellipse(ell(cx, cy, 3.6, 3.6, s), fill=255)

    c.part("iron", hub, bevel=1.8, gloss=0.6, bias=0.05)

    def bolt(d, s):
        d.ellipse(ell(cx - 0.4, cy - 0.4, 1.3, 1.3, s), fill=255)

    c.part("bone", bolt, bevel=0.8, bias=0.05)

    def blood_teeth(d, s):  # krew rozmazana po prawym-dolnym wieńcu, kolec umaczany, ściek i krople
        d.arc(ell(cx, cy, 11.6, 11.6, s), 15, 120, fill=255, width=int(2.6 * s))
        a = (4 / 9) * 2 * np.pi - np.pi / 2
        d.polygon(poly([(cx + 11.0 * np.cos(a - 0.22), cy + 11.0 * np.sin(a - 0.22)),
                        (cx + 15.0 * np.cos(a - 0.04), cy + 15.0 * np.sin(a - 0.04)),
                        (cx + 15.0 * np.cos(a + 0.04), cy + 15.0 * np.sin(a + 0.04)),
                        (cx + 11.0 * np.cos(a + 0.22), cy + 11.0 * np.sin(a + 0.22))], s), fill=255)
        d.polygon(poly([(17.6, 25.0), (20.6, 24.6), (20.0, 30.6), (19.0, 30.8)], s), fill=255)
        d.ellipse(ell(19.5, 31.3, 1.4, 1.7, s), fill=255)
        d.ellipse(ell(15.8, 34.2, 1.0, 1.2, s), fill=255)

    c.part("blood", blood_teeth, bevel=1.2, gloss=0.5, bias=-0.04)
    return c


# --- SHOP: sakiewka demona ---------------------------------------------------------------------------------------
def shop(extra: bool = False) -> Canvas:
    c = Canvas()

    def frill(d, s):
        d.polygon(poly([(10.5, 5.0), (13.5, 7.2), (16.0, 3.6), (18.5, 7.0), (22.0, 4.6), (20.0, 11.5),
                        (12.0, 11.5)], s), fill=255)

    c.part("skin", frill, bevel=1.6, bias=-0.12)

    def body(d, s):
        d.polygon(poly([(12.2, 11.0), (19.8, 11.0), (25.5, 17.0), (28.2, 24.0), (27.0, 30.0), (22.5, 33.0),
                        (9.5, 33.0), (5.0, 30.0), (3.8, 24.0), (6.5, 17.0)], s), fill=255)
        d.ellipse(ell(16, 25.5, 12.2, 7.4, s), fill=255)

    c.part("skin", body, bevel=4.5, bias=-0.12)

    def seam(d, s):  # szew zszytej skóry
        d.line(poly([(14.5, 14.0), (13.2, 20.0), (13.6, 26.0), (12.4, 31.5)], s), fill=255, width=int(0.9 * s))
        for y, x in ((16, 14.1), (19.5, 13.4), (23, 13.4), (26.5, 13.5), (29.5, 12.9)):
            d.line(poly([(x - 1.4, y - 0.6), (x + 1.4, y + 0.6)], s), fill=255, width=int(0.9 * s))

    c.part("stitch", seam, bevel=0.5, flat=0.3)

    def rope(d, s):
        d.rounded_rectangle([10.6 * s, 10.2 * s, 21.4 * s, 13.0 * s], radius=int(1.2 * s), fill=255)
        d.ellipse(ell(19.8, 12.0, 2.0, 1.9, s), fill=255)
        d.line(poly([(20.5, 13.0), (22.6, 17.5), (22.0, 21.0)], s), fill=255, width=int(1.3 * s))

    c.part("rope", rope, bevel=1.0, bias=0.04)

    def token(d, s):  # kościany żeton z klepsydrą
        d.ellipse(ell(23.6, 27.4, 4.6, 4.6, s), fill=255)

    c.part("bone", token, bevel=2.0, gloss=0.25)

    def glass_mark(d, s):
        d.polygon(poly([(21.8, 24.6), (25.4, 24.6), (23.6, 27.4)], s), fill=255)
        d.polygon(poly([(23.6, 27.4), (25.4, 30.2), (21.8, 30.2)], s), fill=255)

    c.part("blood", glass_mark, bevel=0.5, flat=0.2)
    return c


# --- ALEMBIC: kolba z krwią, hełm, rurka, odbieralnik z kryształem -------------------------------------------------
def alembic(ready: bool = False) -> Canvas:
    c = Canvas()
    bx, by, br = 12.5, 24.0, 8.6

    def stand(d, s):  # trójnóg
        d.line(poly([(6.0, 35.0), (8.5, 30.0)], s), fill=255, width=int(1.4 * s))
        d.line(poly([(19.0, 35.0), (16.5, 30.0)], s), fill=255, width=int(1.4 * s))
        d.rectangle([5.0 * s, 31.0 * s, 20.0 * s, 32.6 * s], fill=255)

    c.part("iron", stand, bevel=0.8, gloss=0.3)

    def tube(d, s):  # rurka z hełmu do odbieralnika
        d.line(poly([(14.0, 6.0), (20.0, 7.5), (25.5, 13.5), (26.2, 18.0)], s), fill=255, width=int(1.5 * s),
               joint="curve")

    c.part("glass", tube, bevel=0.6, gloss=0.4, bias=0.05)

    def bulb_glass(d, s):
        d.ellipse(ell(bx, by, br, br, s), fill=255)
        d.rectangle([10.6 * s, 9.0 * s, 14.4 * s, 17.0 * s], fill=255)

    c.part("glass", bulb_glass, bevel=2.2, gloss=0.9, bias=0.05)

    def liquid(d, s):
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).ellipse(ell(bx, by, br - 1.3, br - 1.3, s), fill=255)
        cut = Image.new("L", (W, H), 0)
        ImageDraw.Draw(cut).rectangle([0, (by - 1.2 if ready else by + 0.6) * s, W, H], fill=255)
        d.bitmap((0, 0), Image.fromarray(np.minimum(np.asarray(m), np.asarray(cut))), fill=255)

    c.part("blood", liquid, bevel=3.0, gloss=0.4, bias=0.12 if ready else 0.0)

    if ready:
        def bubbles(d, s):
            for x, y, r in ((10.2, 21.5, 1.0), (14.0, 19.8, 0.8), (12.2, 14.0, 0.7)):
                d.ellipse(ell(x, y, r, r, s), fill=255)

        c.part("bone", bubbles, bevel=0.5, bias=0.25)

    def head(d, s):  # hełm alembiku
        d.ellipse(ell(12.5, 7.4, 4.4, 3.2, s), fill=255)
        d.rectangle([10.0 * s, 8.0 * s, 15.0 * s, 10.0 * s], fill=255)

    c.part("glass", head, bevel=1.6, gloss=0.8, bias=0.04)

    def ring(d, s):  # żelazna obręcz na szyjce
        d.rectangle([9.6 * s, 15.6 * s, 15.4 * s, 17.2 * s], fill=255)

    c.part("iron", ring, bevel=0.6, gloss=0.4)

    def vial(d, s):  # odbieralnik
        d.polygon(poly([(24.2, 18.6), (28.2, 18.6), (28.2, 21.0), (30.0, 24.0), (30.0, 34.0), (22.4, 34.0),
                        (22.4, 24.0), (24.2, 21.0)], s), fill=255)

    c.part("glass", vial, bevel=1.6, gloss=0.8, bias=-0.04)

    def crystal(d, s):  # kryształ w odbieralniku (ścięte fasety)
        d.polygon(poly([(26.2, 23.0), (28.6, 27.0), (28.2, 32.6), (24.2, 32.6), (23.8, 27.4)], s), fill=255)

    c.part("crystal", crystal, bevel=1.2, gloss=0.9, bias=0.16 if ready else 0.02)

    if ready:
        def sparks(d, s):
            for x, y, r in ((29.4, 16.4, 2.2), (20.4, 21.4, 1.7)):
                d.polygon(poly([(x, y - r), (x + 0.7, y), (x, y + r), (x - 0.7, y)], s), fill=255)
                d.polygon(poly([(x - r, y), (x, y - 0.7), (x + r, y), (x, y + 0.7)], s), fill=255)

        c.part("bone", sparks, bevel=0.3, flat=0.6, bias=0.4)
    return c


ICONS = {"machines": machines, "shop": shop, "alembic": alembic}


def _bbox(im: Image.Image) -> tuple:
    a = np.asarray(im)[..., 3] > 0
    ys, xs = np.nonzero(a)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def fit(fn) -> tuple:
    """Przekształcenie, po którym niepuste piksele ikony (z obrysem) = FIT_BOX. Start: geometria kształtów
    (suma masek) wpasowana w FIT_BOX bez obrysu; potem poprawki o różnicę po zejściu do siatki."""
    global _XF
    _XF = None
    c = fn()
    u = np.any([p["mask"] for p in c.parts], axis=0)
    ys, xs = np.nonzero(u)
    gx0, gx1, gy0, gy1 = xs.min() / SS, (xs.max() + 1) / SS, ys.min() / SS, (ys.max() + 1) / SS
    tx0, ty0, tx1, ty1 = FIT_BOX[0] + 1.0, FIT_BOX[1] + 1.0, FIT_BOX[2] - 1.0, FIT_BOX[3] - 1.0
    for _ in range(12):
        sx, sy = (tx1 - tx0) / (gx1 - gx0), (ty1 - ty0) / (gy1 - gy0)
        _XF = (sx, sy, tx0 - sx * gx0, ty0 - sy * gy0)
        b = _bbox(fn().render("normal"))
        err = [FIT_BOX[i] - b[i] for i in range(4)]
        if not any(err):
            break
        tx0 += err[0] * 0.5
        ty0 += err[1] * 0.5
        tx1 += err[2] * 0.5
        ty1 += err[3] * 0.5
    xf = _XF
    _XF = None
    return xf


def main() -> None:
    global _XF
    OUT.mkdir(parents=True, exist_ok=True)
    made: list[tuple[str, Image.Image]] = []
    for name, fn in ICONS.items():
        _XF = fit(fn)
        print(name, "fit", tuple(round(v, 3) for v in _XF), "bbox", _bbox(fn().render("normal")))
        variants = [("", fn(), "normal"), ("-lit", fn(), "lit"), ("-off", fn(), "off")]
        if name == "alembic":
            variants += [("-ready", fn(True), "normal"), ("-ready-lit", fn(True), "lit")]
        for suf, canvas, state in variants:
            im = canvas.render(state)
            im.save(OUT / f"tab-{name}{suf}.png")
            made.append((f"{name}{suf}", im))
    # podgląd ×3 na tle łuku (void-2)
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    k = 3
    cols = len(made)
    pv = Image.new("RGBA", (cols * (LW * k + 12) + 12, LH * k + 24), rgb("void-2") + (255,))
    for i, (_, im) in enumerate(made):
        pv.alpha_composite(im.resize((LW * k, LH * k), Image.NEAREST), (12 + i * (LW * k + 12), 12))
    pv.save(PREVIEW)
    print("ok:", ", ".join(n for n, _ in made))


if __name__ == "__main__":
    main()
