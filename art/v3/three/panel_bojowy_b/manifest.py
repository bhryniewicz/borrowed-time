#!/usr/bin/env python3
"""Wpisy `battle_b_*` w data/assets.json: dopisuje brakujące na końcu, istniejących nie rusza. Reszta pliku bez zmian."""
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
P, DIR = ROOT / "data/assets.json", "assets/sprites/v3/roj/"
PARTS = {
    "frame": ("linear", {"bridge": [259, 685], "note": "góra generatora przy zgaszonym zbiorniku"}),
    "light": ("linear", {"note": "zielone światło ektoplazmy na metalu – nakładka na frame, siła = ładunek"}),
    "win": ("linear", {"note": "trafiona linia: szczeliny ramy i cewki w kolorze prądu"}),
    "altar": ("linear", {"niches": [[64 + 65 * k, 88] for k in range(7)], "bar": [-20, 134, 40, 8], "plaque": [108, 166, 302, 62], "cut": 812,
                         "note": "rozdzielacz z 7 słojami zaklęć; pola jak w panel_battle_altar"}),
    "niche": ("linear", {"dy": 10, "note": "słój zapalony"}),
    "fill": ("linear", {"note": "blacha pod panelem, gdy okno wyższe niż 1080"}),
    "ecto": ("nearest", {"note": "maska płynu dla shaders/ecto_flow.gdshader (R grubość, G obszar, B wysokość)"}),
    "ecto_low": ("nearest", {"note": "maska płynu w słojach"}),
    "glass": ("nearest", {"note": "bliki szkła zbiornika, wzierników i manometrów"}),
    "glass_low": ("nearest", {"note": "bliki szkła słojów"}),
    "noise": ("nearest", {"note": "kafel ektoplazmy: R smugi, G włókna, B bąble"}),
    "stake": ("nearest", {"cell_size": [105, 39], "note": "płytka stawki: zwykła, wskazana, wybrana"}),
    "arc": ("nearest", {"cell_size": [439, 192], "note": "łuk między cewkami nad bębnami; lewy górny róg (40, 44)"}),
    "spark": ("nearest", {"cell_size": [96, 160], "note": "iskry lewej cewki; lewy górny róg (46, 40), prawa = odbicie"}),
    "fuse": ("nearest", {"cell_size": [14, 26], "note": "bezpiecznik: zgaszony, czerwony (zostało), zielony (odesłane)"}),
    "wheel": ("nearest", {"cell_size": [60, 60], "note": "koło zamachowe: 6 klatek na ćwierć obrotu"}),
    "wisp": ("nearest", {"cell_size": [34, 46], "note": "dusza w zbiorniku, pętla"}),
    "needle": ("linear", {"note": "wskazówka manometru, oś (5.5, 28)"}),
}


def main():
    s = P.read_text(encoding="utf-8")
    have = {a["id"] for a in json.loads(s)["assets"]}
    new = []
    for part, (flt, more) in PARTS.items():
        i = f"battle_b_{part}"
        if i in have:
            continue
        w, h = Image.open(ROOT / DIR / f"{i}.png").size
        e = {"id": i, "file": f"{DIR}{i}.png", "size": [w, h], "scale": 1, "frames": w // more["cell_size"][0] if "cell_size" in more else 1,
             "category": "Ekrany", "status": "placeholder", "source": "art/v3/three/panel_bojowy_b/ (27.12.2026)", "display_scale": 1, "filter": flt}
        new.append(json.dumps({**e, **more}, ensure_ascii=False, indent=2).replace("\n", "\n    "))
    if new:
        tail = "\n    }\n  ]\n}"
        k = s.rindex(tail)
        s = s[:k] + "\n    },\n    " + ",\n    ".join(new) + s[k + len("\n    }"):]
        json.loads(s)
        P.write_text(s, encoding="utf-8")
    print(len(new), "nowych wpisów")


main()
