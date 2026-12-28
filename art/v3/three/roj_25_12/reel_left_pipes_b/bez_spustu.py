"""bez_spustu.py – autor 28.12.2026: rurka po lewej stronie zegara wypada, żeby tabliczka czasu stała symetrycznie.
Ostatni krok po pack.py: z taśm w assets/sprites/v3/roj znika kolektor od skrzyni ze spustem i dźwignią, a pod bębnem 1
staje taki sam króciec jak pod bębnami 2 i 3 (kopia piksel w piksel). Prawy koniec progu skrzyni = odbicie lewego.
Uruchomiony drugi raz niczego nie zmienia."""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"
CELL, AT = (384, 230), (6, 460)
X = lambda x: x - AT[0]  # noqa: E731 – px panelu → komórka
Y = lambda y: y - AT[1]  # noqa: E731
CUT_X, KNOB = 111, (90, 606)  # od tej kolumny / pod progiem od tego punktu nic nie zostaje
SILL = (584, 606, 9)  # próg skrzyni: góra, dół, szerokość końca
AXIS = 68  # oś skrzyni
STUB = (229, 291, 570, 612)  # okno króćca bębna 2 (x0, x1, y0, y1)
STEP = 259 - 161  # bęben 2 → bęben 1

for tail in ("", "_spin", "_win"):
    p = OUT / f"reel_left_pipes_b{tail}.png"
    strip = np.array(Image.open(p).convert("RGBA"))
    for i in range(strip.shape[1] // CELL[0]):
        a = strip[:, i * CELL[0]:(i + 1) * CELL[0]]  # widok, więc zapis idzie do taśmy
        stub = a[Y(STUB[2]):Y(STUB[3]), X(STUB[0]):X(STUB[1])].copy()
        a[:, X(CUT_X):X(STUB[0])] = 0
        a[Y(KNOB[1]):, X(KNOB[0]):X(STUB[0])] = 0
        for k in range(SILL[2]):
            x = 2 * AXIS - 25 - k
            a[Y(SILL[0]):Y(SILL[1]), X(x)] = a[Y(SILL[0]):Y(SILL[1]), X(25 + k)]
        a[Y(STUB[2]):Y(STUB[3]), X(STUB[0] - STEP):X(STUB[1] - STEP)] = stub
    Image.fromarray(strip).save(p, optimize=True)
    print(p.name, strip.shape)
