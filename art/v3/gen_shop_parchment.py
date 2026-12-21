#!/usr/bin/env python3
"""Szeroki, niski papirus opisu towaru u dołu Sklepu Demona (20.12.2026, autor: „papirus jak po wyborze ofiary”).

Ten sam papirus co wybór roli Ocalonego (taśmy `reel_scroll_*`, generator Animatora
art/anim_v3/reels_bonus_src/papirusy/gen.py – stąd TYLKO czytany i importowany, nie zmieniany): pergamin w kości
i ciele z ditherem Bayera i plamami, przypalony brzeg `flesh-dark`/`scab-dark`, zacieki krwi spod górnego wałka,
dwa wałki z kościanymi gałkami-czaszkami i żelaznymi obręczami, pieczęć z laku z czaszką demona i dwie wstążki
spod niej, obrys 1 lp `void` z cieniem. Tu rozwinięty szeroko i nisko; pieczęć przy prawym końcu (tekst wyśrodkowany
w polu `TEXT` z meta). Ozdobnik pod nazwą jak pod tytułem roli. Tylko tokeny palety, alfa 0/255.

  assets/ui/shop/shop_parchment.png (id shop_parchment) – W×H lp, na ekranie ×2 NEAREST.
  assets/ui/shop/shop_parchment.json – prostokąty treści w lp: name, desc (dla kodu sondy sklepu).

Użycie: python3 art/v3/gen_shop_parchment.py
"""
import importlib.util
import json
import math
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GEN = os.path.join(ROOT, "art/anim_v3/reels_bonus_src/papirusy/gen.py")
OUT = os.path.join(ROOT, "assets/ui/shop/shop_parchment.png")
META = os.path.join(ROOT, "assets/ui/shop/shop_parchment.json")

_spec = importlib.util.spec_from_file_location("papirusy_gen", GEN)
g0 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(g0)
C, R = g0.C, g0.R

W = 576                      # płótno (lp) – gałki wałków wystają poza pergamin
PAR_X0, PAR_X1 = 18, W - 18  # pergamin
TOP_Y = 11                   # oś górnego wałka (jak w papirusie Ocalonego)
PAR_Y0 = 12
L = 60                       # wysokość rozwiniętego pergaminu
YB = PAR_Y0 + L              # oś dolnego wałka
SEAL = (PAR_X1 - 34, YB - 2)  # pieczęć siedzi na dolnym wałku i go zakrywa (21.12.2026)
H = SEAL[1] + 34             # wstążki wiszą pod dolnym wałkiem
NAME = (80, 19, W - 160, 13)  # nazwa (Silkscreen 24 → 12 lp)
ORN_Y = NAME[1] + NAME[3] + 3
DESC = (80, ORN_Y + 3, W - 160, 28)  # opis (Pixelify 22/28 → 2 wiersze)
DRIPS = [(PAR_X0 + 5, 22), (PAR_X0 + 9, 10), (PAR_X1 - 12, 30), (PAR_X1 - 8, 14), (214, 7), (388, 5)]


def parchment():
    g = np.zeros((H, W), np.uint8)
    y0, y1 = PAR_Y0, YB
    lft = g0._edge_profile(H, 11)
    rgt = g0._edge_profile(H, 23)
    yy, xx = np.mgrid[0:H, 0:W]
    xl = np.array([PAR_X0 + lft[y] for y in range(H)])[:, None]
    xr = np.array([PAR_X1 + rgt[y] for y in range(H)])[:, None]
    S = (yy >= y0) & (yy < y1) & (xx >= xl) & (xx < xr)
    rr = R(5)
    for _ in range(4):  # postrzępione wycięcia na bocznych brzegach
        side = rr.f() < 0.5
        cy = int(rr.u(y0 + 8, y1 - 10))
        d = int(rr.u(2, 4))
        for k in range(d + 2):
            for j in range(d - abs(k - d // 2)):
                x = (PAR_X0 + lft[cy] + j) if side else (PAR_X1 + rgt[cy] - 1 - j)
                if 0 <= cy + k < H:
                    S[cy + k, x] = False
    dist = np.full((H, W), 99)
    cur = S.copy()
    for d in range(5):
        inner = cur & ~g0.dil4(~cur)
        dist[cur & ~inner] = d
        cur = inner
    n = 0.5 + (g0.smooth_noise(H, W, 14, 3) - 0.5) * 0.8 + (g0.smooth_noise(H, W, 5, 4) - 0.5) * 0.35
    by = np.tile(g0.BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]
    # światło z góry-lewa (jak w oryginale; w poziomie łagodniej – pergamin jest 5× szerszy)
    lit = 0.16 * (1 - (yy - y0) / L) + 0.10 * (1 - (xx - PAR_X0) / (PAR_X1 - PAR_X0))
    v = n + lit + (by - 0.5) * 0.22
    g[S] = C("bone-shade")
    g[S & (v > 0.74)] = C("bone")
    g[S & (v < 0.36)] = C("flesh")
    g[S & (v < 0.20)] = C("flesh-dark")
    g[S & (dist <= 1)] = C("flesh-dark")
    g[S & (dist == 0) & (by < 0.5)] = C("scab-dark")
    g[S & (dist == 2) & (by < 0.3)] = C("flesh")
    rr = R(77)
    for _ in range(40):  # wypalone kropki – poza polem tekstu
        x, y = int(rr.u(PAR_X0 + 3, PAR_X1 - 3)), int(rr.u(y0 + 3, y1 - 3))
        if S[y, x] and not (NAME[0] - 4 <= x < NAME[0] + NAME[2] + 4 and NAME[1] - 2 <= y < DESC[1] + DESC[3] + 2):
            g[y, x] = C("flesh-dark")
            if rr.f() < 0.4 and S[y, x + 1]:
                g[y, x + 1] = C("scab-dark")
    # bryzgi krwi przy rogach i wokół pieczęci
    for (cx, cy, n_, sp) in ((PAR_X0 + 9, y1 - 9, 10, 7), (PAR_X1 - 70, y0 + 6, 6, 5), (SEAL[0] - 18, SEAL[1] - 4, 9, 6),
                             (SEAL[0] + 15, SEAL[1] - 10, 6, 5)):
        for k in range(n_):
            a = rr.u(0, 6.283)
            r = rr.u(0, sp)
            x, y = int(round(cx + math.cos(a) * r)), int(round(cy + math.sin(a) * r * 0.8))
            if 0 <= y < H and 0 <= x < W and S[y, x]:
                g[y, x] = C("blood" if k % 3 else "scab")
                if k % 4 == 0 and S[y, x + 1]:
                    g[y, x + 1] = C("scab")
    for (x, ln) in DRIPS:  # zacieki spod górnego wałka
        for y in range(y0, y0 + ln):
            g[y, x] = C("scab")
            if y < y0 + ln * 0.5:
                g[y, x + 1] = C("scab-dark")
        g[y0 + ln, x] = C("blood")
        g[y0 + ln, x + 1] = C("scab")
        g[y0 + ln + 1, x] = C("scab")
        g[y0, x - 1:x + 3] = C("scab")
    # ozdobnik pod nazwą (jak pod tytułem roli): linia flesh-dark z rombem scab/blood na środku
    cx = W // 2
    for x in range(NAME[0] + 60, NAME[0] + NAME[2] - 60):
        if abs(x - cx) > 4:
            g[ORN_Y, x] = C("flesh-dark")
    for k in range(-3, 4):
        g[ORN_Y - (3 - abs(k)) // 2, cx + k] = C("scab")
        g[ORN_Y + (3 - abs(k)) // 2, cx + k] = C("scab")
    g[ORN_Y, cx] = C("blood")
    return g


def main():
    g = parchment()
    g0.roller(g, TOP_Y, 8, W - 8, thick=False)
    g0.roller(g, YB + 1, 10, W - 10, thick=False, small=True)
    # pieczęć i wstążki NA WIERZCHU dolnego wałka (21.12.2026, autor: pieczęć ma zakrywać drążek, nie być pod nim)
    tmp = np.zeros((H, W), np.uint8)
    g0.SEAL = SEAL  # wstążki biorą środek pieczęci z modułu
    g0.ribbons(tmp, 0, 0)
    g[tmp > 0] = tmp[tmp > 0]
    tmp = np.zeros((H, W), np.uint8)
    g0.blit(tmp, g0.seal(), SEAL[0] - 16, SEAL[1] - 16)
    g[tmp > 0] = tmp[tmp > 0]
    o = g0.outline(g)
    rgba = g0.LUT[o]
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(rgba, "RGBA").save(OUT)
    json.dump({"size": [W, H], "scale": 2, "name": list(NAME), "desc": list(DESC),
               "note": "prostokąty treści w lp (×2 = px ekranu); tekst wyśrodkowany, pieczęć przy prawym końcu"},
              open(META, "w"), indent=1)
    print(OUT, W, H)


if __name__ == "__main__":
    main()
