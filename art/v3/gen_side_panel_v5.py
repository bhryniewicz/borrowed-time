#!/usr/bin/env python3
"""Rama prawego panelu Piwnicy v5 z pustego layoutu autora (paczka `panel-boczny`, 30.11.2026,
PANEL_BOCZNY_INSTRUKCJA.md + `layout/panel-pusty-layout.png`).

Źródło: `art/v3/src/side-panel-v5-pusty-layout.png` (= `layout/panel-pusty-layout.png`, ×3 z 313×879: kolumny, łuk,
nisza, gzymsy, puste wnęki, cokół – bez klepsydry, czasu, walut i ikon). Skalowanie do wysokości 1080 (Lanczos,
ilustracja v3 – w manifeście `filter: "linear"`, poza limitem 21 tokenów). Rama ma 385 px i stoi przy prawej
krawędzi panelu 413 px; lewe 28 px jest przezroczyste (widać pole gry, jak w ramie 19.11).

Sloty mierzone w układzie 1× (313×879) i przeliczane na panel: `X0 + x · K`, `K = 1080 / 879`.

Wynik (assets/ui/side_panel/v5/): `side-panel-top.png`, `side-panel-fill.png` (pas powtarzany w pionie, gdy okno
wyższe niż 1080), `side-panel-bottom.png` (cokół przypięty do dołu), `side-panel-frame.png` (podgląd 413×1080),
`side-panel-slots.json`.

Użycie: python3 art/v3/gen_side_panel_v5.py
"""
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "art/v3/src/side-panel-v5-pusty-layout.png")
OUT = os.path.join(ROOT, "assets/ui/side_panel/v5")

W, H = 413, 1080
SRC_W1, SRC_H1 = 313, 879  # układ 1×
K = H / SRC_H1
FW = round(SRC_W1 * K)  # 385
X0 = W - FW  # 28 – przezroczysty pas z lewej

# układ 1× [x0, y0, x1, y1] (pomiary z layout/panel-pusty-layout-1x.png)
L1 = {
    "hourglass": (78, 34, 231, 198),  # wnętrze niszy pod łukiem
    "timer": (66, 206, 246, 266),  # kamień pod niszą – cyfry „wykute”
    "cur_blood": (38, 290, 114, 393),
    "cur_souls": (115, 290, 197, 393),
    "cur_slots": (198, 290, 278, 393),
    "years_strip": (50, 398, 262, 410),  # gzyms pod walutami
    "envelopes": (48, 407, 154, 499),  # korona
    "helpers": (158, 407, 267, 499),  # kaptur
    "build": (48, 501, 154, 589),  # młot
    "schematics": (158, 501, 267, 589),  # zwój
    "perk_tree": (48, 591, 154, 682),  # zębatka
    "demon": (158, 591, 267, 682),  # czaszka
    "backroom": (104, 686, 212, 775),  # latarnia (środek dolnej płyty)
}
TOP_1X = 778  # góra ramy: do cokołu
FILL_1X = (842, 862)  # pas powtarzany (gładki mur cokołu)


def m(v):
    return int(round(v * K))


def main():
    src = Image.open(SRC).convert("RGBA")
    frame = src.resize((FW, H), Image.LANCZOS)
    panel = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    panel.paste(frame, (X0, 0))
    os.makedirs(OUT, exist_ok=True)
    top_h = m(TOP_1X)
    panel.save(os.path.join(OUT, "side-panel-frame.png"))
    panel.crop((0, 0, W, top_h)).save(os.path.join(OUT, "side-panel-top.png"))
    panel.crop((0, top_h, W, H)).save(os.path.join(OUT, "side-panel-bottom.png"))
    panel.crop((0, m(FILL_1X[0]), W, m(FILL_1X[1]))).save(os.path.join(OUT, "side-panel-fill.png"))
    slots = {}
    for k, (x0, y0, x1, y1) in L1.items():
        slots[k] = [X0 + m(x0), m(y0), m(x1) - m(x0), m(y1) - m(y0)]
    slots["_note"] = "wygenerowane przez art/v3/gen_side_panel_v5.py – [x, y, w, h] względem lewego górnego rogu panelu"
    slots["_pieces"] = {"top_h": top_h, "fill_h": m(FILL_1X[1]) - m(FILL_1X[0]), "bottom_h": H - top_h}
    with open(os.path.join(OUT, "side-panel-slots.json"), "w") as f:
        json.dump(slots, f, indent=1, ensure_ascii=False)
    print("ok", OUT, slots["_pieces"])


if __name__ == "__main__":
    main()
