#!/usr/bin/env python3
"""Tykacz (victim_timebomb) – demon z arkusza autora z mechanizmem zegara wrośniętym w klatkę piersiową (27.12.2026).

Uruchom:  python3 art/v3/gen_creature_timebomb.py [--preview DIR] [--fast]
  → assets/sprites/v3/cellar/victim_timebomb.png   sprite (stopy przy dole płótna)
  → assets/anim/victim/victim_timebomb_idle.png    pętla stania 12 kl.: oddech jak u reszty stworów + skok wskazówki
  → assets/anim/victim/timebomb.tres               SpriteFrames: timebomb_idle, timebomb_death (klatki z taśmy `die`)
Chód, atak, trafienie i śmierć robi art/anim_v3/src/creature_states.py z tych samych warstw (`layers()`).

Ciało = grafika autora `fiend_devil_2` (arkusz demony_rangi_20_12), bez zmian. Domalowane kodem w tej samej technice
(płaty tonu, światło z góry-lewej, poszarpana twarda krawędź, tusz pod spodem): rana, zardzewiały mechanizm, pęknięta
kościana tarcza, żebra trzymające obręcz i dwa pęknięte dzwony na garbie.
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art/anim_v3/src"))
import victim_idle  # noqa: E402

BODY = "assets/sprites/v3/cellar/fiends/fiend_devil_2.png"
W, H, S = 200, 228, 4
AT = (10, 7)  # lewy górny róg obrysu ciała w kadrze
FLESH, FLESH_L, FLESH_D = (58, 32, 52), (84, 52, 68), (30, 16, 34)
WOUND, GORE = (34, 6, 16), (78, 10, 24)
IRON, IRON_L, RUST = (48, 42, 54), (92, 84, 90), (72, 32, 34)
BONE, BONE_D, INK = (164, 138, 128), (94, 66, 68), (8, 6, 9)
EMBER, HOT = (226, 74, 40), (255, 214, 168)
DIAL = (95.0, 68.0)
R_DIAL = 35.0
FPS_IDLE, FPS_DEATH, N = 6, 12, 12
LAYERS = ("bells", "clock")


class Canvas:
    def __init__(self, seed: int = 7) -> None:
        self.rgb = np.zeros((H * S, W * S, 3), np.float32)
        self.a = np.zeros((H * S, W * S), np.uint8)
        rng = np.random.default_rng(seed)
        big = cv2.resize(rng.normal(0, 1, (27, 25)).astype(np.float32), (W * S, H * S), interpolation=cv2.INTER_CUBIC)
        mid = cv2.resize(rng.normal(0, 1, (108, 100)).astype(np.float32), (W * S, H * S), interpolation=cv2.INTER_CUBIC)
        self.noise = big * 0.045 + mid * 0.03

    def empty(self) -> np.ndarray:
        return np.zeros((H * S, W * S), np.uint8)

    def limb(self, pts) -> np.ndarray:
        """Łańcuch zwężanych kapsuł: (x, y, promień)."""
        m = self.empty()
        for x, y, r in pts:
            cv2.circle(m, (int(x * S), int(y * S)), int(r * S), 255, -1)
        for (x0, y0, r0), (x1, y1, r1) in zip(pts, pts[1:]):
            d = math.hypot(x1 - x0, y1 - y0) or 1.0
            nx, ny = -(y1 - y0) / d, (x1 - x0) / d
            q = [(x0 + nx * r0, y0 + ny * r0), (x1 + nx * r1, y1 + ny * r1),
                 (x1 - nx * r1, y1 - ny * r1), (x0 - nx * r0, y0 - ny * r0)]
            cv2.fillPoly(m, [np.int32(np.array(q) * S)], 255)
        return m

    def poly(self, pts) -> np.ndarray:
        m = self.empty()
        cv2.fillPoly(m, [np.int32(np.array(pts, float) * S)], 255)
        return m

    def ell(self, x, y, rx, ry, ang=0.0) -> np.ndarray:
        m = self.empty()
        cv2.ellipse(m, (int(x * S), int(y * S)), (int(rx * S), int(ry * S)), ang, 0, 360, 255, -1)
        return m

    def paint(self, m, col, vol=1.0, edge=1.3, shine=0.0) -> None:
        """Plama z bryłą: jasność z pochyłości (światło z góry-lewej), chłodny cień, obrys tuszem pod spodem."""
        if edge > 0:
            k = int(edge * S) * 2 + 1
            rim = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k)))
            rim = np.roll(rim, (S // 2, S // 2), (0, 1))  # tusz mocniejszy od dołu i prawej, miejscami urwany
            on = (rim > 0) & ((self.a > 0) | (self.noise > -0.03))
            self.rgb[on] = INK
            self.a[on] = 255
        d = cv2.distanceTransform(m, cv2.DIST_L2, 5) / S
        r = max(1.0, float(d.max()))
        hgt = np.sqrt(np.clip(r * r - (r - d) ** 2, 0, None)).astype(np.float32)
        hgt = cv2.GaussianBlur(hgt, (0, 0), 1.6 * S)
        gy, gx = np.gradient(hgt * S)
        nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
        lam = (gx * 0.55 + gy * 0.75) * nz * 1.0 + nz * 0.45
        # płaty tonu o rwanych brzegach jak w arkuszu, nie gładki render
        lam = np.round((lam - 0.42 + self.noise * 1.5) * 4) / 4 * 0.8 + (lam - 0.42) * 0.2
        k = 1.0 + vol * 0.40 * lam + self.noise * 1.2
        c = np.array(col, np.float32)[None, None] * np.clip(k, 0.35, 1.5)[..., None]
        sh = np.clip(1.0 - k, 0, 0.6)[..., None]
        c = c * (1 - sh * 0.5) + np.array((26, 14, 34), np.float32) * sh * 0.5
        if shine:
            c += np.clip(lam - 0.18, 0, 1)[..., None] * 255 * shine
        on = m > 0
        self.rgb[on] = c[on]
        self.a[on] = 255

    def flat(self, m, col, k=1.0) -> None:
        on = (m > 0) & (self.a > 0)
        self.rgb[on] = self.rgb[on] * (1 - k) + np.array(col, np.float32) * k

    def line(self, p, q, w, col, k=1.0) -> None:
        m = self.empty()
        cv2.line(m, (int(p[0] * S), int(p[1] * S)), (int(q[0] * S), int(q[1] * S)), 255, max(1, int(w * S)), cv2.LINE_8)
        self.flat(m, col, k)

    def out(self) -> np.ndarray:
        """Do rozmiaru pliku: twarda, lekko poszarpana krawędź (alfa 0/255) i drobne ziarno jak w arkuszu."""
        rng = np.random.default_rng(3)
        yy, xx = np.mgrid[0:H * S, 0:W * S].astype(np.float32)
        wob = [cv2.resize(rng.normal(0, 1, (H // 3, W // 3)).astype(np.float32), (W * S, H * S)) * 0.6 * S for _ in "xy"]
        calm = np.clip((np.hypot(xx / S - DIAL[0], yy / S - DIAL[1]) - 34) / 6, 0, 1)  # tarcza zostaje równa
        mx, my = xx + wob[0] * calm, yy + wob[1] * calm
        self.a = cv2.remap(self.a, mx, my, cv2.INTER_NEAREST)
        self.rgb = cv2.remap(self.rgb, mx, my, cv2.INTER_NEAREST)
        a = cv2.resize(self.a, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        pre = cv2.resize(self.rgb * (self.a[..., None] > 0), (W, H), interpolation=cv2.INTER_AREA)
        rgb = pre / np.maximum(a, 0.05)[..., None]
        jag = np.kron(rng.uniform(-0.28, 0.28, (H // 2, W // 2)), np.ones((2, 2)))
        rgb += rng.normal(0, 1.6, (H, W, 1))
        al = np.where(a > 0.5 + jag, 255, 0)
        return np.dstack([np.clip(rgb, 0, 255), al]).astype(np.uint8)


def ring(c: Canvas, x, y, r, wob, seed) -> np.ndarray:
    """Plama o nierównym brzegu (rana, obręcz)."""
    rng = np.random.default_rng(seed)
    n = 30
    k = rng.uniform(-1, 1, n)
    k = (k + np.roll(k, 1)) * 0.5
    a = np.linspace(0, math.tau, n, endpoint=False)
    return c.poly([(x + math.cos(t) * (r + wob * q), y + math.sin(t) * (r + wob * q)) for t, q in zip(a, k)])


def polar(x, y, deg, r) -> tuple:
    a = math.radians(deg)
    return x + math.cos(a) * r, y + math.sin(a) * r


def bells(c: Canvas) -> None:
    """Dwa pęknięte dzwony wbite w garb za karkiem, między nimi młoteczek z kości."""
    for (bx, by, r, ang, col) in ((60, 21, 15, -26, (58, 40, 46)), (91, 15, 14.5, 8, IRON)):
        c.paint(c.limb([(bx, by, 3), (bx - ang * 0.12, by + 18, 3.4)]), IRON, edge=1.2)
        m = c.ell(bx, by, r, r * 0.86, ang)
        cut = c.ell(bx - ang * 0.16, by + r * 0.95, r * 1.25, r * 0.62, ang)
        m[cut > 0] = 0
        c.paint(m, col, vol=1.5, edge=1.5, shine=0.10)
        lip = c.ell(bx - ang * 0.05, by + r * 0.36, r * 1.08, r * 0.17, ang)
        c.paint(lip, FLESH_D, vol=1.2, edge=1.1, shine=0.08)
        c.flat(c.ell(bx + r * 0.35, by - r * 0.1, r * 0.3, r * 0.24, 20), RUST, 0.55)
        c.line((bx - 2, by - r * 0.8), (bx + 1, by - r * 0.3), 1.3, INK)
        c.line((bx + 1, by - r * 0.3), (bx - 2, by + r * 0.1), 1.0, INK)
    c.paint(c.limb([(77, 30, 1.7), (75, 11, 1.8)]), BONE_D, edge=1.1)
    c.paint(c.ell(75, 9, 4.6, 3.4, -15), BONE_D, vol=1.2, edge=1.2)


def clock(c: Canvas, deg: float, glow: float, burst: float = 0.0) -> None:
    """`deg` – wskazówka minutowa, `glow` 0–1 – żar w wyrwie, `burst` 0–1 – tarcza pęka; > 1 – została pusta obręcz."""
    x, y = DIAL
    # rozdarte ciało: strzępy, wałek skóry, mokra rana
    for k, a in enumerate(range(8, 360, 27)):
        q = 5.0 + (k * 7 % 5)
        c.paint(c.poly([polar(x, y, a - 9, R_DIAL + 2), polar(x, y, a + 3, R_DIAL + 4 + q), polar(x, y, a + 10, R_DIAL + 2)]),
                FLESH if k % 3 else GORE, vol=0.8, edge=0.8)
    c.paint(ring(c, x, y, R_DIAL + 4.0, 2.4, 5), FLESH_L, vol=1.3, edge=1.0)
    c.flat(ring(c, x + 0.6, y + 0.8, R_DIAL + 1.6, 1.8, 9), GORE)
    c.flat(ring(c, x + 0.8, y + 1.2, R_DIAL + 0.2, 1.2, 9), WOUND)
    for dx, ln, w in ((-10, 9, 1.8), (-4, 19, 1.5), (7, 12, 2.0)):  # krew ścieka po brzuchu
        c.paint(c.limb([(x + dx, y + R_DIAL - 1, w), (x + dx * 0.95, y + R_DIAL + ln * 0.6, w * 0.6),
                        (x + dx * 0.95, y + R_DIAL + ln, w * 0.85)]), GORE, vol=0.8, edge=0)
    # obręcz: kuta, zardzewiała, z karbami
    c.paint(ring(c, x, y, R_DIAL - 1.0, 0.9, 2), IRON, vol=1.4, edge=1.4, shine=0.12)
    for a, w in ((15, 15), (100, 24), (205, 18), (290, 11)):
        c.flat(c.poly([polar(x, y, a - w, R_DIAL), polar(x, y, a, R_DIAL + 1), polar(x, y, a + w, R_DIAL),
                       polar(x, y, a + w, R_DIAL - 4), polar(x, y, a - w, R_DIAL - 4)]), RUST, 0.62)
    for a in range(20, 380, 40):
        c.flat(c.ell(*polar(x, y, a, R_DIAL - 3), 1.3, 1.3), INK, 0.8)
        c.flat(c.ell(*polar(x - 0.5, y - 0.6, a, R_DIAL - 3), 0.8, 0.8), IRON_L)
    r = R_DIAL - 5.6
    if burst > 1:
        c.flat(c.ell(x, y, r + 1.4, r + 1.4), INK)
        c.flat(ring(c, x + 1.0, y + 1.4, r - 1.0, 1.6, 21), WOUND)
        for gx, gy, q in ((x - 7, y + 6, 8.5), (x + 8, y - 6, 7.0)):
            for i in range(9):
                c.line((gx, gy), polar(gx, gy, i * 40 + 7, q), 2.4, IRON)
            c.flat(c.ell(gx, gy, q * 0.66, q * 0.66), IRON)
            c.flat(c.ell(gx, gy, 2.2, 2.2), EMBER)
        return
    # tarcza: brudna kość, ciemniejsza ku brzegom i od dołu-prawej
    c.flat(c.ell(x, y, r + 1.4, r + 1.4), INK)
    face = c.ell(x, y, r, r)
    c.paint(face, BONE, vol=0.5, edge=0)
    yy, xx = np.mgrid[0:H * S, 0:W * S].astype(np.float32)
    d = np.hypot(xx / S - x, yy / S - y) / r
    side = np.clip(((xx / S - x) * 0.5 + (yy / S - y) * 0.75) / r, 0, 1)
    dirt = np.clip((d - 0.52) * 1.2 + side * 0.5 + c.noise * 3.2, 0, 0.75)
    dirt = np.round(dirt * 6) / 6
    on = face > 0
    c.rgb[on] = (c.rgb * (1 - dirt[..., None]) + np.array(BONE_D, np.float32) * dirt[..., None])[on]
    c.flat(c.poly([(x - 14, y - 11), (x - 8, y - 15), (x - 3, y - 8), (x - 9, y - 3), (x - 15, y - 5)]), GORE, 0.38)
    # godziny – nacięcia, cztery główne grube
    for i in range(12):
        a = i * 30 - 90
        big = i % 3 == 0
        c.line(polar(x, y, a, r * (0.66 if big else 0.76)), polar(x, y, a, r * 0.93), 3.8 if big else 1.8, INK)
    # wyrwa: pod tarczą mechanizm i żar
    hole = [polar(x, y, 100, r + 1), polar(x, y, 128, r + 1), polar(x, y, 158, r + 1), polar(x, y, 150, r * 0.56),
            polar(x, y, 122, r * 0.40), polar(x, y, 106, r * 0.62)]
    c.flat(c.poly([(px - 0.8, py - 1.0) for px, py in hole]), INK)
    c.flat(c.poly(hole), WOUND)
    hot = tuple(EMBER[i] * (0.45 + 0.55 * glow) for i in range(3))
    gx, gy = polar(x, y, 130, r * 0.80)
    for i in range(8):
        c.line((gx, gy), polar(gx, gy, i * 45 + 12, 6.0), 2.2, IRON_L)
    c.flat(c.ell(gx, gy, 4.2, 4.2), IRON_L)
    c.flat(c.ell(gx, gy, 2.8, 2.8), hot)
    if glow > 0.6:
        c.flat(c.ell(gx - 0.4, gy - 0.4, 1.3, 1.3), HOT)
    # pęknięcia
    for pts in ([hole[4], polar(x, y, 60, 5), polar(x, y, 32, r * 0.55), polar(x, y, 38, r)],
                [polar(x, y, 32, r * 0.55), polar(x, y, 8, r * 0.75)], [hole[3], polar(x, y, 186, r * 0.8)]):
        for p, q in zip(pts, pts[1:]):
            c.line(p, q, 1.0 + 2.6 * burst, INK if burst < 0.3 else EMBER, 1.0)
            if burst >= 0.3:
                c.line(p, q, 1.2 * burst, HOT)
    # wskazówki: ostrza
    for a, ln, w in ((-90 - 52, r * 0.58, 3.4), (deg, r * 0.88, 2.8)):
        c.flat(c.poly([polar(x, y, a + 90, w), polar(x, y, a, ln), polar(x, y, a - 90, w), polar(x, y, a + 180, 4.5)]), INK)
    c.flat(c.ell(x, y, 3.4, 3.4), INK)
    c.flat(c.ell(x - 0.4, y - 0.5, 1.7, 1.7), GORE)
    # żebra zaciśnięte na obręczy
    for a, bend, ln in ((-8, 9, 10), (22, 7, 10), (158, -8, 10), (184, -9, 11)):
        p = [(*polar(x, y, a, R_DIAL + 5), 3.6), (*polar(x, y, a + bend * 0.35, R_DIAL - 1), 3.0),
             (*polar(x, y, a + bend, R_DIAL + 5 - ln), 1.0)]
        c.paint(c.limb(p), BONE_D, vol=1.4, edge=1.2, shine=0.05)


def body() -> np.ndarray:
    """Ciało autora w kadrze Tykacza (piksele bez zmian)."""
    im = Image.open(ROOT / BODY).convert("RGBA")
    im = im.crop(im.getbbox())
    out = Image.new("RGBA", (W, H))
    out.paste(im, AT)
    return np.asarray(out).copy()


def layers(deg=-62.0, glow=1.0, burst=0.0) -> dict[str, np.ndarray]:
    """Kolejność rysowania: dzwony, ciało, zegar (na kościach lalki – ORDER w creature_states.json)."""
    b, k = Canvas(), Canvas()
    bells(b)
    clock(k, deg, glow, burst)
    return {"bells": b.out(), "body": body(), "clock": k.out()}


def shoulder() -> np.ndarray:
    """Bliższy bark wchodzi przed obręcz – ta część ciała leży na zegarze (maska w kadrze Tykacza)."""
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.int32(np.array([(0, 40), (40, 14), (72, 18), (76, 34), (73, 50), (64, 58), (0, 90)]) + AT)], 1)
    return m > 0


def sprite(deg=-62.0, glow=1.0, burst=0.0) -> np.ndarray:
    ls = layers(deg, glow, burst)
    out = np.zeros((H, W, 4), np.uint8)
    top = ls["body"].copy()
    top[~(shoulder() | head())] = 0
    for a in (ls["bells"], ls["body"], ls["clock"], top):
        on = a[..., 3] > 127
        out[on] = a[on]
    return out


def head() -> np.ndarray:
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.int32(np.array(HEAD) + AT)], 1)
    return m > 0


HEAD = [(97, 0), (155, 0), (155, 32), (142, 36), (139, 57), (121, 57), (113, 45), (110, 32), (97, 24)]


def idle_frames() -> list[Image.Image]:
    """Oddech z generatora stworów na klatce k + skok wskazówki co 2 klatki (powrót w pętli = pół sekundy ticku)."""
    tmp = Path(PREVIEW or "/tmp") / "_tb.png"
    out = []
    ch = {"id": "victim_timebomb", "src": str(tmp), "chest": 0.40, "hip": 0.60, "amp": 4, "fps": FPS_IDLE,
          "profile": [0, 0.5, 1, 1, 0.5, 0, 0, 0.5, 1, 1, 0.5, 0], "durations": [2] * N}
    tick = [0, 7, 7, 0, 7, 7, 0, 7, 7, 0, 7, 7]  # wskazówka drga jak zacięty zegar
    for k in range(N):
        Image.fromarray(sprite(-62.0 + tick[k], 1.0 if k % 3 == 0 else 0.35), "RGBA").save(tmp)
        out.append(victim_idle.build_frames(ch, {})[0][k])
    tmp.unlink()
    return out


def strip(frames: list[Image.Image], path: Path) -> None:
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h))
    for i, fr in enumerate(frames):
        s.paste(fr, (i * w, 0))
    s.save(path, optimize=True)


def main() -> None:
    base = sprite()
    if PREVIEW and FAST:
        Image.fromarray(base, "RGBA").save(Path(PREVIEW) / "sprite.png")
        return
    man = json.loads((ROOT / "data/assets.json").read_text(encoding="utf-8"))["assets"]
    if any(e["id"] == "victim_timebomb" and "creatures_mat" in e.get("source", "") for e in man):  # wygląd matowy: pliki prowadzi art/v3/three/creatures_mat/
        raise SystemExit("Tykacz jest matowy – nic nie nadpisuję")
    Image.fromarray(base, "RGBA").save(ROOT / "assets/sprites/v3/cellar/victim_timebomb.png")
    idle = idle_frames()
    assert np.array_equal(np.asarray(idle[0]), base), "klatka 0 ≠ sprite statyczny"
    out = "assets/anim/victim/"
    strip(idle, ROOT / out / "victim_timebomb_idle.png")
    die = next(e for e in json.loads((ROOT / "data/assets.json").read_text(encoding="utf-8"))["assets"]
               if e["id"] == "victim_timebomb_die")
    tres = ROOT / out / "timebomb.tres"
    victim_idle.anim_name = lambda cid: cid
    victim_idle.write_tres(tres, [
        ("timebomb_idle", out + "victim_timebomb_idle.png", {"n": N, "size": [W, H], "durations": [2] * N, "fps": FPS_IDLE}),
        ("timebomb_death", die["file"],
         {"n": die["frames"], "size": die["size"], "durations": die["durations"], "fps": die["fps"]})])
    txt = tres.read_text(encoding="utf-8")
    tres.write_text(txt.replace('"loop": true,\n"name": &"timebomb_death"', '"loop": false,\n"name": &"timebomb_death"'),
                    encoding="utf-8")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview")
    ap.add_argument("--fast", action="store_true", help="tylko sprite do --preview")
    ns = ap.parse_args()
    PREVIEW, FAST = ns.preview, ns.fast
    main()
