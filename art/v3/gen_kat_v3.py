#!/usr/bin/env python3
"""ZASTĄPIONE (19.11.2026): pomocnicy v5 z paczki autora `borrowed-time-pomocnicy-v5` – wynik tego skryptu
(helper_executioner_v4*, icon_helper_v4*, taśmy helper_executioner) usunięty z gry; nie uruchamiać bez decyzji autora.

Z21 (przegląd 13.11, brief 2026-11-14): nowy Kat (pomocnik `executioner`) w stylu v3 – ilustracja tuszem.

Decyzja autora (plan zmian §4 „Kat”): ta sama sylwetka co ofiary v3 (krępa, blokowe kończyny, stopy jak u
Ciężkiego), wyższy o ok. 20%, skórzany fartuch, kaptur z tej samej tkaniny co worek Ciężkiego (różowe płótno,
szwy, sznur na szyi), bez jaskrawych kolorów – jedyny akcent to czerwone ostrze topora. Decyzja autora 14.11:
czerwień ostrza to krew (we wszystkich pozach) → każda klatka i sprite ma wariant `_reduced` (stal bez czerwieni).

Rysunek wektorowy (maski numpy w nadpróbkowaniu ×SS → LANCZOS): obrys tuszem, duże czarne masy cienia od
prawej-dołu (światło z lewej-góry), pas półcienia z kreskowaniem 45°, blik na lewej-górnej krawędzi. Kolory
z ilustracji Ciężkiego (`victim_heavy`) – poza limitem 17 tokenów (D175).

Wynik:
  assets/sprites/v3/helpers/helper_executioner_v4.png        256×384 – sprite statyczny (Lada, wybór klasy,
                                                               zapas HelperView, gdy brak taśmy)
  assets/sprites/v3/helpers/icon_helper_v4.png               128×128 – ikona pomocnika (icon_helper, icon_executioner)
  art/v3/src/kat/kat_<anim>_<n>.png                          256×300 – klatki póz dla Animatora (anim_v3.py
                                                               segment {"images": [...]}), wspólny kadr, stopy
                                                               (x 112, y 288) w każdej klatce
  art/v3/src/kat/kat_execute_reduced_<n>.png,
  art/v3/src/kat/kat_idle_<n>_reduced.png, kat_walk_<n>_reduced.png
                                                             krew ograniczona (F4): ostrze ze stali, bez krwi
  assets/sprites/v3/helpers/*_v4_reduced.png                 sprite statyczny i ikona bez krwi
  art/previews/kat_z21_sheet.png                             arkusz póz obok ofiar v3

Animacje Kata dziś (art/anim_v3/helper_executioner.json, scripts/ui/helper_view.gd): idle (6 kl., pętla),
walk (2 kl. w opisie – tu 4 klatki, Animator wybiera), execute (6 kl., hit_frame 5) + execute_reduced.
`spare` to akcja Spowiednika – Kat jej nie ma.
Klatka 0 `idle` wyznacza w HelperView wysokość postaci (obrys alfa) – topór w idle nie wystaje ponad kaptur.

Użycie (z katalogu repo): python3 art/v3/gen_kat_v3.py [--sheet-only]
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SS = int(os.environ.get("KAT_SS", "4"))  # nadpróbkowanie (KAT_SS=2 – szybki podgląd)
FRAME = (288, 328)
FEET = (112, 310)  # środek stóp (dolna krawędź butów) w kadrze
PAD_Y = 20  # zapas nad zamachem: rysunek w układzie stóp y 288, płótno przesunięte o PAD_Y

# ------------------------------------------------------------------ kolory (z victim_heavy v3)
INK = (0, 0, 0)
SKIN = {"hi": (186, 150, 148), "base": (164, 127, 126), "mid": (126, 91, 92), "dark": (45, 25, 26)}
SACK = {"hi": (178, 141, 141), "base": (156, 118, 118), "mid": (110, 75, 77), "dark": (40, 22, 24)}
LEATHER = {"hi": (112, 82, 74), "base": (78, 54, 50), "mid": (52, 35, 34), "dark": (20, 12, 12)}
PANTS = {"hi": (88, 78, 86), "base": (64, 55, 62), "mid": (40, 32, 38), "dark": (14, 12, 15)}
BOOT = {"hi": (90, 70, 66), "base": (56, 42, 42), "mid": (34, 24, 25), "dark": (8, 5, 6)}
WOOD = {"hi": (128, 96, 84), "base": (92, 66, 58), "mid": (58, 40, 37), "dark": (18, 11, 11)}
IRON = {"hi": (132, 130, 142), "base": (86, 84, 96), "mid": (56, 54, 64), "dark": (16, 15, 19)}
RED = {"hi": (226, 92, 84), "base": (172, 23, 23), "mid": (118, 16, 18), "dark": (62, 8, 10)}
ROPE = {"hi": (196, 160, 156), "base": (160, 122, 122), "mid": (110, 78, 80), "dark": (40, 22, 24)}
BLOOD = (150, 14, 16)
BLOOD_DARK = (90, 10, 12)
SHADOW_A = 150  # cień na posadzce


# ------------------------------------------------------------------ płótno
class Canvas:
    def __init__(self, size, scale=1.0, offset=(0.0, 0.0)):
        self.w, self.h = size[0] * SS, size[1] * SS
        self.k = scale * SS
        self.off = offset
        self.rgb = np.zeros((self.h, self.w, 3), np.float32)
        self.a = np.zeros((self.h, self.w), np.float32)

    # współrzędne rysunku → piksele nadpróbkowane
    def P(self, p):
        return ((p[0] + self.off[0]) * self.k, (p[1] + self.off[1]) * self.k)

    def L(self, v):
        return v * self.k

    def mask(self):
        return Image.new("L", (self.w, self.h), 0)

    def paint(self, m, color, alpha=1.0):
        mm = (np.asarray(m, np.float32) / 255.0 if not isinstance(m, np.ndarray) else m.astype(np.float32)) * alpha
        c = np.array(color, np.float32)
        self.rgb = self.rgb * (1 - mm[..., None]) + c * mm[..., None]
        self.a = self.a * (1 - mm) + mm

    def image(self):
        out = np.dstack([self.rgb, self.a * 255]).clip(0, 255).astype(np.uint8)
        im = Image.fromarray(out)
        return im.resize((self.w // SS, self.h // SS), Image.LANCZOS)


def shifted(m, dx, dy):
    """Maska przesunięta o (dx, dy) px (treść jedzie w prawo/dół przy dodatnich)."""
    out = np.zeros_like(m)
    h, w = m.shape
    xs, xd = (0, dx) if dx >= 0 else (-dx, 0)
    ys, yd = (0, dy) if dy >= 0 else (-dy, 0)
    out[yd:h - ys if ys else h, xd:w - xs if xs else w] = m[ys:h - yd if yd else h, xs:w - xd if xd else w]
    return out


def dilate(m, r):
    if r <= 0:
        return m
    out = m.copy()
    rr = int(round(r))
    for dy in range(-rr, rr + 1, 2):
        for dx in range(-rr, rr + 1, 2):
            if dx * dx + dy * dy <= rr * rr:
                out |= shifted(m, dx, dy)
    return out


# ------------------------------------------------------------------ kształty (współrzędne rysunku)
def smooth(pts, n=10, closed=True):
    """Catmull-Rom przez punkty → gęsty wielokąt (gładkie łukowate kontury v3)."""
    out = []
    m = len(pts)
    rng = range(m) if closed else range(m - 1)
    for i in rng:
        p0 = pts[(i - 1) % m] if closed or i > 0 else pts[i]
        p1, p2 = pts[i], pts[(i + 1) % m]
        p3 = pts[(i + 2) % m] if closed or i + 2 < m else pts[(i + 1) % m]
        for j in range(n):
            t = j / n
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                    + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in (0, 1)))
    if not closed:
        out.append(pts[-1])
    return out


def capsule(a, b, ra, rb, n=14):
    """Kończyna: stożkowa kapsuła a→b (promienie ra, rb)."""
    ax, ay = a
    bx, by = b
    ang = math.atan2(by - ay, bx - ax)
    pts = []
    for i in range(n + 1):
        t = ang + math.pi / 2 + math.pi * i / n
        pts.append((bx + rb * math.cos(t - math.pi), by + rb * math.sin(t - math.pi)))
    for i in range(n + 1):
        t = ang + math.pi / 2 + math.pi * i / n
        pts.append((ax + ra * math.cos(t), ay + ra * math.sin(t)))
    return pts


def ellipse(c, rx, ry, rot=0.0, n=40):
    cr, sr = math.cos(rot), math.sin(rot)
    return [(c[0] + rx * math.cos(2 * math.pi * i / n) * cr - ry * math.sin(2 * math.pi * i / n) * sr,
             c[1] + rx * math.cos(2 * math.pi * i / n) * sr + ry * math.sin(2 * math.pi * i / n) * cr) for i in range(n)]


def poly_mask(cv, polys):
    im = cv.mask()
    d = ImageDraw.Draw(im)
    for pts in polys:
        d.polygon([cv.P(p) for p in pts], fill=255)
    return np.asarray(im) > 127


def stroke_mask(cv, lines, width):
    im = cv.mask()
    d = ImageDraw.Draw(im)
    w = max(1, int(round(cv.L(width))))
    for pts in lines:
        pp = [cv.P(p) for p in pts]
        d.line(pp, fill=255, width=w, joint="curve")
        r = w / 2
        for x, y in (pp[0], pp[-1]):
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    return np.asarray(im) > 127


def hatch_mask(cv, spacing=3.6, width=0.8):
    """Kreskowanie 45° (z prawej-góry w lewo-dół) na całym płótnie."""
    im = cv.mask()
    d = ImageDraw.Draw(im)
    s, w = cv.L(spacing), max(1, int(round(cv.L(width))))
    n = int((cv.w + cv.h) / s) + 2
    for i in range(n):
        x0 = i * s
        d.line([(x0, 0), (x0 - cv.h, cv.h)], fill=255, width=w)
    return np.asarray(im) > 127


# ------------------------------------------------------------------ malowanie części
OL = 2.4  # obrys tuszem (px rysunku)


def part(cv, polys, mat, shade=(10.0, 4.5), hi=2.0, outline=OL, cast=None, hatch=True, flat=False):
    """Część ilustracji: obrys, wypełnienie, cień rzucony na to, co już leży, cień własny, kreskowanie, blik.
    shade = (pas półcienia, czarna masa) w px rysunku, od prawej-dołu."""
    m = poly_mask(cv, polys) if not isinstance(polys, np.ndarray) else polys
    if cast:
        dx, dy = int(cv.L(cast[0])), int(cv.L(cast[1]))
        c = shifted(m, dx, dy) & (cv.a > 0.5) & ~m
        cv.paint(c, (0, 0, 0), 0.55)
    if outline:
        cv.paint(dilate(m, cv.L(outline)), INK)
    cv.paint(m, mat["base"])
    if flat:
        return m
    k1, k2 = shade
    d1 = int(cv.L(k1) * 0.7)
    d2 = int(cv.L(k2) * 0.7)
    mid = m & ~shifted(m, -d1, -d1)
    dark = m & ~shifted(m, -d2, -d2)
    cv.paint(mid, mat["mid"])
    if hatch:
        cv.paint(mid & ~dark & HATCH[id(cv)], mat["dark"], 0.8)
    cv.paint(dark, mat["dark"])
    if hi:
        dh = int(cv.L(hi) * 0.7)
        light = m & ~shifted(m, dh, dh) & ~mid
        cv.paint(light, mat["hi"])
    return m


def line(cv, pts, width=1.2, color=INK, alpha=1.0, clip=None, smooth_n=0):
    if smooth_n:
        pts = smooth(pts, smooth_n, closed=False)
    m = stroke_mask(cv, [pts], width)
    if clip is not None:
        m &= clip
    cv.paint(m, color, alpha)


HATCH = {}


# ------------------------------------------------------------------ geometria
def add(a, b, s=1.0):
    return (a[0] + b[0] * s, a[1] + b[1] * s)


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def ik(s, h, l1, l2, bend):
    """Łokieć/kolano: 2 kości od s do h, bend = +1/−1 (strona zgięcia)."""
    dx, dy = h[0] - s[0], h[1] - s[1]
    d = max(1e-3, math.hypot(dx, dy))
    d2 = min(d, l1 + l2 - 0.01)
    a = (l1 * l1 - l2 * l2 + d2 * d2) / (2 * d2)
    hh = math.sqrt(max(0.0, l1 * l1 - a * a))
    ux, uy = dx / d, dy / d
    return (s[0] + ux * a - uy * hh * bend, s[1] + uy * a + ux * hh * bend)


# ------------------------------------------------------------------ postać
UPPER, FORE = 37.0, 35.0
THIGH, SHIN = 41.0, 39.0


def default_pose():
    return {
        "dy": 0.0,          # oddech / bujanie całego tułowia
        "lean": 0.0,        # przechył tułowia (px w poziomie na górze)
        "head": (0.0, 0.0),  # przesunięcie kaptura względem szyi
        "tilt": 0.0,        # przechył kaptura (rad)
        "hand_l": (66, 226),  # lewa (od widza) dłoń
        "hand_r": (160, 214),  # prawa dłoń
        "bend_l": 1, "bend_r": -1,
        "foot_l": (95, 286), "foot_r": (129, 286),
        "knee_l": 1, "knee_r": -1,
        "axe": {"grip": (160, 214), "ang": -90.0, "behind": False, "len": 124, "at": 34},
        "smear": None,
        "blood": [],         # rozprysk (tylko krew pełna)
        "drip": False,       # krople z ostrza
    }


def axe_geom(ax):
    """Topór: drzewce od końca do głowicy; ang w stopniach (−90 = pionowo w górę)."""
    a = math.radians(ax["ang"])
    u = (math.cos(a), math.sin(a))
    v = (-u[1], u[0])  # strona ostrza: prawa od kierunku drzewca
    if ax.get("flip"):
        v = (-v[0], -v[1])
    butt = add(ax["grip"], u, -ax["at"])
    head = add(butt, u, ax["len"])
    return butt, head, u, v


def draw_axe(cv, pose, blood):
    ax = pose["axe"]
    butt, head, u, v = axe_geom(ax)

    def L(pu, pv):  # lokalnie: pu wzdłuż drzewca od głowicy, pv w stronę ostrza
        return (head[0] + u[0] * pu + v[0] * pv, head[1] + u[1] * pu + v[1] * pv)

    # drzewce
    shaft = capsule(butt, add(head, u, 6), 3.6, 3.2)
    part(cv, [shaft], WOOD, shade=(3.0, 1.6), hi=1.2)
    for t in (0.18, 0.24, 0.30):  # owijka uchwytu (skóra)
        p = lerp(butt, head, t)
        line(cv, [add(p, v, -4.2), add(p, v, 4.2)], 1.4, LEATHER["dark"])
    # głowica: tuleja + szerokie ostrze (sierp topora katowskiego)
    socket = [L(-16, -6), L(6, -6), L(6, 9), L(-16, 9)]
    blade = smooth([L(-12, 7), L(-26, 22), L(-34, 40), L(-28, 48), L(-6, 50), L(16, 49), L(24, 44),
                    L(20, 28), L(8, 9)], 8)
    bm = part(cv, [blade], IRON, shade=(9.0, 3.5), hi=2.0)
    # krawędź tnąca (decyzja autora Z21: czerwień ostrza to KREW – jedyny czerwony akcent Kata)
    if blood:
        # krew oblepia krawędź: poszarpana górna granica, zacieki w stronę żeleźca, połysk mokrej krwi
        edge = smooth([L(-36, 38), L(-28, 48), L(-6, 50), L(16, 49), L(26, 44), L(25, 34), L(19, 38), L(13, 30),
                       L(7, 37), L(0, 33), L(-6, 38), L(-12, 27), L(-17, 35), L(-24, 31), L(-30, 34)], 8)
        em = poly_mask(cv, [edge]) & bm
        cv.paint(em, BLOOD)
        cv.paint(em & ~shifted(em, int(cv.L(-3.5)), int(cv.L(-3.5))), BLOOD_DARK)
        cv.paint(em & ~shifted(em, int(cv.L(-1.4)), int(cv.L(-1.4))), RED["dark"])
        cv.paint(em & ~shifted(em, int(cv.L(1.2)), int(cv.L(1.2))), RED["base"])
        for pu, pv in ((-20, 43), (2, 45), (16, 44)):  # bliki mokrej krwi
            cv.paint(poly_mask(cv, [ellipse(L(pu, pv), 2.2, 0.9, math.atan2(u[1], u[0]))]), RED["hi"], 0.85)
        for pu, pv, r in ((-22, 20, 1.3), (-10, 22, 0.9), (6, 24, 1.1), (14, 18, 0.7)):  # bryzgi na żeleźcu
            cv.paint(poly_mask(cv, [ellipse(L(pu, pv), r, r)]), BLOOD_DARK, 0.9)
        # zacieki: krople spływają w dół ekranu z najniższych punktów krawędzi
        cands = [L(pu, 49) for pu in (-24, -14, -4, 6, 16)]
        cands.sort(key=lambda q: -q[1])
        for q, ln in zip(cands[:2], (7.0, 4.5)):
            line(cv, [q, (q[0], q[1] + ln)], 1.6, BLOOD)
            cv.paint(poly_mask(cv, [ellipse((q[0], q[1] + ln + 0.6), 1.5, 1.9)]), BLOOD)
        line(cv, [L(-30, 34), L(-17, 35), L(-6, 38), L(7, 37), L(19, 38), L(25, 34)], 0.8, INK, 0.7, smooth_n=6)
    else:
        # krew ograniczona (F4): naostrzona stal bez krwi – jaśniejszy pas szlifu i kreska tuszem, bez czerwieni
        edge = smooth([L(-36, 38), L(-28, 48), L(-6, 50), L(16, 49), L(26, 44), L(24, 38), L(4, 41), L(-14, 40),
                       L(-30, 36)], 8)
        em = poly_mask(cv, [edge]) & bm
        cv.paint(em, IRON["hi"])
        cv.paint(em & ~shifted(em, int(cv.L(-2.0)), int(cv.L(-2.0))), IRON["base"])
        cv.paint(em & ~shifted(em, int(cv.L(1.2)), int(cv.L(1.2))), (196, 194, 204))
        line(cv, [L(-30, 36), L(-14, 40), L(4, 41), L(24, 38)], 0.9, INK, 0.85, smooth_n=6)
    # nity i rysa na żeleźcu
    for pu, pv in ((-8, 14), (2, 14)):
        c = L(pu, pv)
        part(cv, [ellipse(c, 1.8, 1.8)], IRON, shade=(1.0, 0.6), hi=0.6, outline=0.8, hatch=False)
    line(cv, [L(-20, 24), L(-6, 30)], 0.7, IRON["dark"], 0.8)
    part(cv, [socket], IRON, shade=(4.0, 2.0), hi=1.2)
    line(cv, [L(-10, -6), L(-10, 9)], 0.9, INK)
    if blood and pose.get("drip"):
        for i, (pu, ln) in enumerate(((-18, 7), (-4, 11), (12, 6))):
            a = L(pu, 49)
            b = (a[0], a[1] + ln)
            line(cv, [a, b], 1.8, BLOOD)
            part(cv, [ellipse(b, 1.6, 2.0)], {"base": BLOOD, "mid": BLOOD_DARK, "dark": BLOOD_DARK, "hi": RED["hi"]},
                 shade=(1.0, 0.5), hi=0.5, outline=0.7, hatch=False)
    if blood and pose.get("smear_blood"):
        line(cv, [L(-24, 46), L(-6, 49), L(12, 47)], 2.2, BLOOD, 0.95, smooth_n=6)


def draw_smear(cv, sm):
    """Smuga ruchu ostrza – jasny łuk tuszem (ilustracja, nie efekt shaderowy)."""
    c, r, a0, a1 = sm
    pts_o = [(c[0] + r * math.cos(math.radians(a)), c[1] + r * math.sin(math.radians(a)))
             for a in np.linspace(a0, a1, 24)]
    pts_i = [(c[0] + (r - 16 * (i / 23)) * math.cos(math.radians(a)), c[1] + (r - 16 * (i / 23)) * math.sin(math.radians(a)))
             for i, a in enumerate(np.linspace(a1, a0, 24))]
    m = poly_mask(cv, [pts_o + pts_i])
    cv.paint(m, (232, 214, 212), 0.42)
    line(cv, pts_o, 1.0, INK, 0.7)
    for k in (5, 10):
        pts = [(c[0] + (r - k) * math.cos(math.radians(a)), c[1] + (r - k) * math.sin(math.radians(a)))
               for a in np.linspace(a0 + (a1 - a0) * 0.35, a1, 12)]
        line(cv, pts, 0.7, INK, 0.45)


def draw_blood_spray(cv, spray):
    for (cx, cy), drops in spray:
        for dx, dy, r in drops:
            p = (cx + dx, cy + dy)
            mat = {"base": BLOOD, "mid": BLOOD_DARK, "dark": BLOOD_DARK, "hi": RED["hi"]}
            if r > 2.5:
                part(cv, [ellipse(p, r, r * 0.8, 0.4)], mat, shade=(r * 0.6, r * 0.3), hi=0.6, outline=0.9,
                     hatch=False)
            else:
                part(cv, [ellipse(p, r, r)], mat, flat=True, outline=0.7)


def draw_leg(cv, hip, foot, bend, front=True):
    knee = ik(hip, (foot[0], foot[1] - 8), THIGH, SHIN, bend)
    ankle = (foot[0], foot[1] - 8)
    thigh = capsule(hip, knee, 13.5, 11.0)
    shin = capsule(knee, ankle, 11.0, 9.0)
    part(cv, [shin], PANTS, shade=(8.0, 4.0))
    part(cv, [thigh], PANTS, shade=(9.0, 4.5))
    # łata i szew na kolanie (spodnie jak u Ciężkiego)
    line(cv, [add(knee, (-8, -2)), add(knee, (7, 1))], 1.0, PANTS["dark"], 0.9)
    # owijki na łydce + but
    for t in (0.55, 0.75):
        p = lerp(knee, ankle, t)
        line(cv, [add(p, (-9, 1)), add(p, (9, -1))], 1.6, ROPE["mid"])
    side = 1 if foot[0] >= hip[0] - 4 else -1
    boot = smooth([(ankle[0] - 10, ankle[1] - 4), (ankle[0] + 10, ankle[1] - 4), (ankle[0] + 12 + 6 * side, foot[1] - 2),
                   (ankle[0] + 14 + 7 * side, foot[1] + 4), (ankle[0] - 12, foot[1] + 4), (ankle[0] - 13, foot[1] - 2)], 6)
    part(cv, [boot], BOOT, shade=(5.0, 2.5), hi=1.4)
    line(cv, [(ankle[0] - 12, foot[1] + 1), (ankle[0] + 13 + 7 * side, foot[1] + 1)], 0.9, BOOT["hi"], 0.6)


def draw_arm(cv, sh, hand, bend, under=False):
    elbow = ik(sh, hand, UPPER, FORE, bend)
    up = capsule(sh, elbow, 13.0, 10.5)
    fo = capsule(elbow, hand, 10.5, 8.5)
    part(cv, [up], SKIN, shade=(9.0, 4.0))
    part(cv, [fo], SKIN, shade=(8.0, 3.6))
    # karwasz skórzany na przedramieniu
    a, b = lerp(elbow, hand, 0.38), lerp(elbow, hand, 0.86)
    part(cv, [capsule(a, b, 11.3, 9.6, 8)], LEATHER, shade=(6.0, 3.0), hi=1.4)
    for t in (0.5, 0.75):
        p = lerp(a, b, t)
        dx, dy = b[0] - a[0], b[1] - a[1]
        d = math.hypot(dx, dy) or 1
        n = (-dy / d, dx / d)
        line(cv, [add(p, n, -9.5), add(p, n, 9.5)], 0.9, LEATHER["dark"])
    # mięsień (kreska tuszem)
    mid = lerp(sh, elbow, 0.5)
    line(cv, [add(mid, (-3, -6)), add(mid, (1, 2)), add(mid, (-1, 8))], 0.9, SKIN["dark"], 0.8, smooth_n=5)
    return elbow


def draw_hand(cv, hand, fist=True):
    part(cv, [ellipse(hand, 8.0, 7.2)], SKIN, shade=(4.0, 2.0), hi=1.4)
    for i in range(3):
        y = hand[1] - 3 + i * 3
        line(cv, [(hand[0] - 2, y), (hand[0] + 5, y + 0.5)], 0.7, SKIN["dark"], 0.8)


def draw_figure(cv, pose, blood=True):
    dy = pose["dy"]
    lean = pose["lean"]
    cx = FEET[0]
    # kotwice ciała
    hip_y = 197 + dy * 0.3
    sh_y = 140 + dy
    up = pose.get("sh_up", 0.0)
    neck = (cx + 2 + lean, 128 + dy)
    sh_l = (cx - 33 + lean, sh_y + 4 - up)
    sh_r = (cx + 35 + lean, sh_y + 2 - up)
    hip_l = (cx - 15 + lean * 0.3, hip_y)
    hip_r = (cx + 17 + lean * 0.3, hip_y)

    # cień na posadzce
    sm = poly_mask(cv, [ellipse((cx + 4, 291), 46, 7.0)])
    cv.paint(sm, (0, 0, 0), SHADOW_A / 255)

    ax = pose["axe"]
    if pose.get("smear"):
        draw_smear(cv, pose["smear"])
    if ax["behind"]:
        draw_axe(cv, pose, blood)

    # nogi
    draw_leg(cv, hip_l, pose["foot_l"], pose["knee_l"])
    draw_leg(cv, hip_r, pose["foot_r"], pose["knee_r"])

    # tułów: krępy jak ofiary – szerokie barki, brzuch
    torso = smooth([sh_l, (cx - 18 + lean, sh_y - 8), (cx + 22 + lean, sh_y - 8), sh_r,
                    (cx + 40 + lean * 0.7, sh_y + 28), (cx + 31 + lean * 0.4, hip_y - 14), (cx + 23 + lean * 0.3, hip_y + 6),
                    (cx - 22 + lean * 0.3, hip_y + 6), (cx - 31 + lean * 0.4, hip_y - 14), (cx - 40 + lean * 0.7, sh_y + 30)], 8)
    tm = part(cv, [torso], SKIN, shade=(16.0, 7.0), hi=2.2)
    # pas spodni
    belt = [(cx - 30 + lean * 0.3, hip_y - 6), (cx + 30 + lean * 0.3, hip_y - 6), (cx + 29 + lean * 0.3, hip_y + 4),
            (cx - 29 + lean * 0.3, hip_y + 4)]
    part(cv, [belt], LEATHER, shade=(3.0, 1.6), hi=1.0)
    # mostek i żebra (kreska) – widoczne po bokach fartucha
    line(cv, [(cx - 38 + lean * 0.6, sh_y + 30), (cx - 31 + lean * 0.5, sh_y + 38)], 0.9, SKIN["dark"], 0.8)
    line(cv, [(cx + 39 + lean * 0.6, sh_y + 30), (cx + 32 + lean * 0.5, sh_y + 38)], 0.9, SKIN["dark"], 0.8)

    # fartuch skórzany: od piersi do kolan, lekko rozszerzony, przeszycia i nity
    at = (cx + 2 + lean * 0.9, sh_y + 12)
    apron = smooth([(at[0] - 19, at[1]), (at[0] + 19, at[1]), (at[0] + 23, at[1] + 32),
                    (cx + 30 + lean * 0.3, hip_y + 4), (cx + 30 + lean * 0.2, 238), (cx + 18, 244), (cx + 2, 241),
                    (cx - 16, 244), (cx - 28 + lean * 0.2, 238), (cx - 28 + lean * 0.3, hip_y + 4), (at[0] - 23, at[1] + 32)], 8)
    am = part(cv, [apron], LEATHER, shade=(14.0, 5.0), hi=2.0, cast=(2.5, 3.5))
    # przeszycie brzegu
    inner = smooth([(at[0] - 18, at[1] + 4), (at[0] + 18, at[1] + 4), (at[0] + 22, at[1] + 34),
                    (cx + 30 + lean * 0.3, hip_y + 4), (cx + 29 + lean * 0.2, 234), (cx + 2, 237), (cx - 27 + lean * 0.2, 234),
                    (cx - 28 + lean * 0.3, hip_y + 4), (at[0] - 22, at[1] + 34)], 6)
    for i in range(0, len(inner) - 1, 3):
        line(cv, [inner[i], inner[i + 1]], 0.8, LEATHER["hi"], 0.65)
    # zagięcia skóry
    line(cv, [(cx - 12, hip_y + 12), (cx - 9, 234)], 1.0, INK, 0.75, smooth_n=0)
    line(cv, [(cx + 14, hip_y + 14), (cx + 17, 236)], 1.0, INK, 0.75)
    line(cv, [(cx - 22 + lean * 0.3, hip_y - 2), (cx + 26 + lean * 0.3, hip_y - 2)], 1.8, LEATHER["dark"])
    for px in (-22, 26):
        c = (cx + px + lean * 0.4, at[1] + 6)
        part(cv, [ellipse(c, 2.0, 2.0)], IRON, shade=(1.0, 0.6), hi=0.6, outline=0.8, hatch=False)
    # paski fartucha przez barki
    line(cv, [(at[0] - 19, at[1] + 2), (neck[0] - 16, neck[1] + 6)], 3.2, LEATHER["dark"])
    line(cv, [(at[0] + 19, at[1] + 2), (neck[0] + 18, neck[1] + 6)], 3.2, LEATHER["dark"])

    # ramiona i dłonie (topór przed tułowiem, między ramionami a dłońmi)
    draw_arm(cv, sh_l, pose["hand_l"], pose["bend_l"])
    draw_arm(cv, sh_r, pose["hand_r"], pose["bend_r"])

    # kaptur: worek z tej samej tkaniny co Ciężki, krótka peleryna z poszarpanym brzegiem
    hx, hy = neck[0] + pose["head"][0], neck[1] + pose["head"][1]
    t = pose["tilt"]

    def R(p):  # obrót wokół szyi (przechył kaptura)
        x, y = p[0] - hx, p[1] - hy
        return (hx + x * math.cos(t) - y * math.sin(t), hy + x * math.sin(t) + y * math.cos(t))

    cape = smooth([R((hx - 24, hy - 6)), R((hx + 24, hy - 6)), R((hx + 40, hy + 12)), R((hx + 34, hy + 20)),
                   R((hx + 27, hy + 15)), R((hx + 20, hy + 23)), R((hx + 12, hy + 16)), R((hx + 3, hy + 24)),
                   R((hx - 6, hy + 16)), R((hx - 15, hy + 23)), R((hx - 23, hy + 15)), R((hx - 31, hy + 21)),
                   R((hx - 39, hy + 12))], 6)
    part(cv, [cape], SACK, shade=(11.0, 5.0), hi=2.0, cast=(2.0, 4.0))
    hood = smooth([R((hx - 23, hy + 2)), R((hx - 26, hy - 20)), R((hx - 21, hy - 40)), R((hx - 7, hy - 50)),
                   R((hx + 5, hy - 53)), R((hx + 12, hy - 60)), R((hx + 21, hy - 57)), R((hx + 19, hy - 46)),
                   R((hx + 26, hy - 34)), R((hx + 27, hy - 15)), R((hx + 24, hy + 2))], 8)
    hm = part(cv, [hood], SACK, shade=(15.0, 7.0), hi=2.2, cast=(2.0, 3.0))
    # szew środkowy i łaty (jak worek Ciężkiego)
    seam = [R((hx + 4, hy - 52)), R((hx + 2, hy - 38)), R((hx + 3, hy - 27))]
    line(cv, seam, 1.0, SACK["dark"], 0.9, smooth_n=5)
    for i in range(5):
        p = lerp(R((hx + 4, hy - 50)), R((hx + 3, hy - 29)), i / 4)
        line(cv, [add(p, (-2.5, -1.2)), add(p, (2.5, 1.2))], 0.8, SACK["dark"], 0.9)
    patch = [R((hx - 20, hy - 25)), R((hx - 10, hy - 28)), R((hx - 8, hy - 16)), R((hx - 18, hy - 14))]
    line(cv, patch + [patch[0]], 0.9, SACK["mid"], 0.9)
    for p in patch:
        line(cv, [add(p, (-1.5, -1.5)), add(p, (1.5, 1.5))], 0.7, SACK["dark"])
    # otwory na oczy – czarne, bez blasku (jedyny czerwony akcent to ostrze)
    for ex, rx in ((-9, 5.2), (12, 4.7)):
        e = R((hx + ex, hy - 25))
        em = poly_mask(cv, [ellipse(e, rx, 3.6, t + (0.15 if ex < 0 else -0.15))])
        cv.paint(dilate(em, cv.L(0.8)), SACK["dark"])
        cv.paint(em, (6, 3, 4))
        line(cv, [add(e, (-rx, -4.6)), add(e, (rx, -4.0 + (1 if ex < 0 else -1)))], 1.0, SACK["dark"], 0.9)
    # sznur na szyi (jak u Ciężkiego)
    rope = smooth([R((hx - 22, hy - 3)), R((hx, hy + 2)), R((hx + 22, hy - 3))], 6, closed=False)
    m = stroke_mask(cv, [rope], 4.6)
    part(cv, m, ROPE, shade=(2.0, 1.2), hi=1.0, hatch=False, outline=1.2)
    for i in range(0, len(rope) - 1, 2):
        a = rope[i]
        line(cv, [add(a, (-1.5, -2)), add(a, (1.5, 2))], 0.7, ROPE["dark"], 0.9)
    knot = R((hx + 10, hy + 1))
    part(cv, [ellipse(knot, 4.0, 3.4)], ROPE, shade=(2.0, 1.0), hi=0.8, outline=1.2, hatch=False)
    line(cv, [knot, add(knot, (3, 10)), add(knot, (1, 16))], 2.6, ROPE["mid"], smooth_n=4)

    if not ax["behind"]:
        draw_axe(cv, pose, blood)
    draw_hand(cv, pose["hand_l"])
    draw_hand(cv, pose["hand_r"])
    if blood and pose.get("blood"):
        draw_blood_spray(cv, pose["blood"])


def render(pose, size=FRAME, scale=1.0, offset=(0.0, PAD_Y), blood=True):
    cv = Canvas(size, scale, offset)
    HATCH[id(cv)] = hatch_mask(cv)
    draw_figure(cv, pose, blood)
    HATCH.pop(id(cv), None)
    return cv.image()


# ------------------------------------------------------------------ pozy
def grip2(g, ang, d=20):
    a = math.radians(ang)
    return (g[0] + math.cos(a) * d, g[1] + math.sin(a) * d)


def pose_idle(i):
    """Spoczynek: topór stoi przy prawej nodze, ręka na drzewcu; oddech (6 klatek)."""
    br = [0, -1, -2, -2, -1, 0][i]
    sway = [0, 0, 0.5, 1, 0.5, 0][i]
    p = default_pose()
    p["dy"] = br
    p["head"] = (sway, br * 0.3)
    p["tilt"] = math.radians([0, 0, 1, 1.5, 1, 0][i])
    p["hand_l"] = (64 + sway * 0.3, 228 + br * 0.6)
    grip = (172, 196 + br * 0.7)
    p["hand_r"] = grip
    p["bend_r"] = -1
    p["axe"] = {"grip": (172, 196 + br * 0.5), "ang": -88.0, "behind": False, "len": 136, "at": 96}
    return p


def pose_walk(i):
    """Chód w prawo (4 klatki: kontakt, przejście, kontakt, przejście), topór na lewym barku."""
    ph = i * math.pi / 2
    s = math.sin(ph)
    p = default_pose()
    bob = -2.5 * abs(math.cos(ph)) + 0.5
    p["dy"] = -bob - 1.5
    p["lean"] = 2.0
    stride = 15
    p["foot_l"] = (95 + stride * math.cos(ph), 286 - (5 if math.cos(ph) < -0.5 else 0) * (1 if i == 2 else 0))
    p["foot_r"] = (129 - stride * math.cos(ph), 286)
    if i == 1:
        p["foot_r"] = (129, 281)
    if i == 3:
        p["foot_l"] = (95, 281)
    p["knee_l"], p["knee_r"] = 1, -1
    # topór na lewym barku: dłoń przy piersi, głowica za plecami w górze z lewej
    g = (84, 170 + p["dy"])
    p["hand_l"] = g
    p["bend_l"] = 1
    p["axe"] = {"grip": g, "ang": -105.0, "behind": True, "len": 124, "at": 52, "flip": True}
    p["hand_r"] = (164 + 7 * math.cos(ph + math.pi), 222 + p["dy"] - 2 * s)
    p["head"] = (1.0, p["dy"] * 0.2)
    return p


EXEC = [
    # (grip, ang, behind, dy, lean, head, smear, hit)
    ((150, 196), -60.0, False, 0, 2, (2, 0), None, False),        # 0 chwyt oburącz, ostrze w górę-prawo
    ((156, 150), -100.0, False, -2, -3, (-1, -1), None, False),    # 1 zamach – topór pionowo przy prawym barku
    ((156, 102), -140.0, True, -4, -7, (-3, -2), None, False),     # 2 nad prawym barkiem, ostrze za głową
    ((150, 98), -152.0, True, -5, -9, (-4, -2), None, False),      # 3 napięcie – szczyt zamachu
    ((152, 140), -28.0, False, 2, 8, (4, 2), ((122, 150), 112, -160, -20), False),  # 4 cios – smuga
    ((158, 190), 28.0, False, 6, 12, (6, 4), None, True),           # 5 uderzenie (hit_frame) – ostrze nisko
]


def pose_execute(i):
    grip, ang, behind, dy, lean, head, smear, hit = EXEC[i]
    p = default_pose()
    p["dy"] = dy
    p["lean"] = lean
    p["head"] = head
    p["tilt"] = math.radians(lean * 0.6)
    g2 = grip2(grip, ang, 22)
    p["hand_r"] = grip
    p["hand_l"] = g2
    p["bend_r"], p["bend_l"] = -1, 1
    if i in (1, 2, 3):
        p["bend_r"], p["bend_l"] = 1, -1
        p["sh_up"] = {1: 4.0, 2: 10.0, 3: 11.0}[i]
    if i >= 4:
        p["foot_r"] = (142, 286)
        p["knee_r"] = -1
    p["axe"] = {"grip": grip, "ang": ang, "behind": behind, "len": 112, "at": 26}
    p["smear"] = smear
    if hit:
        _, head_pt, u, v = axe_geom(p["axe"])
        # rozprysk spod krawędzi tnącej: z obu końców ostrza w górę i na boki (offsety ekranowe), poza żeleźcem
        def LP(pu, pv):
            return (head_pt[0] + u[0] * pu + v[0] * pv, head_pt[1] + u[1] * pu + v[1] * pv)
        p["blood"] = [
            (LP(-30, 44), [(-6, -6, 3.0), (-14, -12, 2.2), (-10, -22, 1.6), (-22, -6, 1.8), (-20, -18, 1.2),
                           (-4, -16, 1.4)]),
            (LP(22, 48), [(8, -4, 3.0), (14, -12, 2.2), (22, -6, 1.6), (10, -22, 1.4), (24, -18, 1.2),
                          (4, -14, 1.3)]),
        ]
        p["drip"] = True
        p["smear_blood"] = True
    if i == 4:
        p["smear_blood"] = False
    return p


ANIMS = {
    "idle": [pose_idle(i) for i in range(6)],
    "walk": [pose_walk(i) for i in range(4)],
    "execute": [pose_execute(i) for i in range(6)],
}


# ------------------------------------------------------------------ wyjście
def save(im, rel):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)
    print(rel, im.size)
    return path


def sheet(frames: dict, victims: list[str], out: str) -> None:
    """Arkusz póz: ofiary v3 w tej samej skali ekranu (wys. postaci jak w grze) + wszystkie klatki Kata."""
    bg = (96, 92, 96)
    # skala ekranu: ofiara = figura × 0.5 (display_scale), Kat = FIG_H 104 (ofiary ×1.2) → ×2 na arkuszu
    zoom = 2.0
    vic = []
    for vid in victims:
        im = Image.open(os.path.join(ROOT, f"assets/sprites/v3/cellar/{vid}.png")).convert("RGBA")
        bb = im.getbbox()
        im = im.crop(bb)
        vic.append(im.resize((round(im.width * 0.5 * zoom), round(im.height * 0.5 * zoom)), Image.LANCZOS))
    ref = frames["idle"][0]
    bb = ref.getbbox()
    vh = max(v.height for v in vic)
    kat_h = 104.0 * zoom  # docelowo FIG_H ≈ 104 px (ofiary 80–87 px na ekranie)
    f = kat_h / (bb[3] - bb[1])
    rows = []
    for name in ("idle", "idle_reduced", "walk", "walk_reduced", "execute", "execute_reduced"):
        ims = [im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS) for im in frames[name]]
        rows.append((name, ims))
    cw = round(FRAME[0] * f)
    ch = round(FRAME[1] * f)
    W = max(len(r[1]) for r in rows) * (cw + 8) + 40
    W = max(W, sum(v.width + 24 for v in vic) + cw + 80)
    H = (ch + 30) * (len(rows) + 1) + 30
    sh = Image.new("RGBA", (W, H), bg + (255,))
    d = ImageDraw.Draw(sh)
    # rząd 1 (skala ekranu ×2): nowy Kat idle 0, ofiary v3, stary Kat (FIG_H 92) – obrysy na jednej linii posadzki
    base = ch + 10
    k0 = frames["idle"][0].crop(bb)
    k0 = k0.resize((round(k0.width * f), round(k0.height * f)), Image.LANCZOS)
    old = Image.open(os.path.join(ROOT, "assets/sprites/v3/cellar/helper_executioner.png")).convert("RGBA")
    old = old.crop(old.getbbox())
    of = 92.0 * zoom / old.height
    old = old.resize((round(old.width * of), round(old.height * of)), Image.LANCZOS)
    items = [("KAT Z21 (104 px)", k0)] + [(f"{vid} ({v.height // 2} px)", v) for vid, v in zip(victims, vic)] + \
        [("stary Kat (92 px)", old)]
    x = 20
    for label, im in items:
        sh.alpha_composite(im, (x, base - im.height))
        d.text((x, base - im.height - 14), label, fill=(240, 220, 220))
        x += im.width + 36
    d.line([(10, base), (W - 10, base)], fill=(150, 60, 60), width=1)
    d.line([(10, base - round(vh)), (W - 10, base - round(vh))], fill=(80, 80, 140), width=1)
    y = base + 20
    for name, ims in rows:
        d.text((20, y), name, fill=(240, 220, 220))
        for i, im in enumerate(ims):
            xx = 20 + i * (cw + 8)
            d.rectangle((xx, y + 14, xx + cw - 1, y + 14 + ch - 1), outline=(70, 66, 70))
            sh.alpha_composite(im, (xx, y + 14))
            d.text((xx + 3, y + 16), str(i), fill=(240, 220, 220))
        y += ch + 30
    save(sh, out)


def main() -> int:
    frames = {}
    for name, poses in ANIMS.items():
        frames[name] = [render(p) for p in poses]
    frames["execute_reduced"] = [render(p, blood=False) for p in ANIMS["execute"]]
    frames["idle_reduced"] = [render(p, blood=False) for p in ANIMS["idle"]]
    frames["walk_reduced"] = [render(p, blood=False) for p in ANIMS["walk"]]
    if "--bbox" in sys.argv:
        for name, ims in frames.items():
            print(name, [im.getbbox() for im in ims])
        return 0
    if "--sheet-only" not in sys.argv:
        names = {"idle": "kat_idle_{i}", "walk": "kat_walk_{i}", "execute": "kat_execute_{i}",
                 "execute_reduced": "kat_execute_reduced_{i}", "idle_reduced": "kat_idle_{i}_reduced",
                 "walk_reduced": "kat_walk_{i}_reduced"}
        for name, ims in frames.items():
            for i, im in enumerate(ims):
                save(im, "art/v3/src/kat/" + names[name].format(i=i) + ".png")
        for blood, suf in ((True, ""), (False, "_reduced")):
            # sprite statyczny 256×384 (jak dotychczasowy helper_executioner): idle 0, topór na całą szerokość
            st = render(ANIMS["idle"][0], size=(256, 384), scale=1.40, offset=(-48.0, -27.0), blood=blood)
            save(st, f"assets/sprites/v3/helpers/helper_executioner_v4{suf}.png")
            # ikona pomocnika 128×128 (popiersie: kaptur, barki, głowica topora z prawej)
            ic = render(ANIMS["idle"][0], size=(128, 128), scale=0.9, offset=(-84.0, -60.0), blood=blood)
            save(ic, f"assets/sprites/v3/helpers/icon_helper_v4{suf}.png")
    sheet(frames, ["victim_heavy", "victim_medium", "victim_light"], "art/previews/kat_z21_sheet.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
