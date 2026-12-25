#!/usr/bin/env python3
"""Stany klatek → frames.json (czyta je scene.js i pack.py). Klatka idle0 = dzisiejszy sprite spoczynku."""
import json
from math import pi, sin
from pathlib import Path

QI = [[0, .12, .42, .1], [0, .2, -.76, -.2]]          # [pochylenie osi, rx, ry, rz] pierścienia zewn. i wewn.
F = []
for k in range(6):
    t = k / 6; w = sin(2 * pi * t)
    F.append(dict(name=f"idle{k}", t=t, q=[[0, .12, .42 + .1 * w, .1 + t * pi / 2], [0, .2, -.76 + .13 * w, -.2 - t * pi / 2]],
                  green=0, ghost=0, gy=0, eye=1, up=0, flash=0, pulse=[0, .5, 1, .8, .35, -.2][k], fk=[[1, 1], [.2, 1.1], [-.8, .96], [-1, 1.08], [-.2, .94], [.7, 1.05]][k]))
TH = [0, 52, 104, 148, 180, 210, 258, 310]             # pełny obrót; przy zamknięciu (klatka 4) pierścienie stają płasko
for k in range(8):
    t = k / 8; a = (TH[k] - 180) * pi / 180; s = t * pi / 2
    F.append(dict(name=f"work{k}", t=t, q=[[.38, 0, a, .4 + s], [-.55, 0, -a, .1 - s]],
                  green=[.1, .35, .65, .9, 1, 1, .85, .45][k], ghost=[0, 0, .4, .75, 1.08, 1, .72, .35][k], gy=[0, 0, -4, -1.5, 0, .8, 2.5, 5][k],
                  eye=[1, 1, .8, 1, 1.45, 1, .8, .6][k], up=int(k > 5), flash=int(k == 4), pulse=[.6, 1, .8, .4, 0, 0, .2, .4][k],
                  fk=[[1, 1], [-.6, 1.12], [-1, .95], [.5, 1.1], [-.3, 1.2], [1, .98], [-.9, 1.08], [.3, .94]][k]))
F.append(dict(F[0], name="stat", hide=1))               # same części nieruchome – wzorzec cienia
Path(__file__).with_name("frames.json").write_text(json.dumps(F))
