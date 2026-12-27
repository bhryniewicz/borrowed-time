#!/usr/bin/env python3
"""Wpisy battle_a_* w data/assets.json: punktowo – swoje linie podmienia, nowe dopisuje na końcu, reszty pliku nie rusza."""
import json
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
MAN = ROOT / "data/assets.json"
# lampki tarczy co 6° od XII zgodnie z zegarem; pominięte: pod kapturem, łapami okna, obudową wajchy i tabliczką czasu
HIDDEN = {1, 2, 3, 57, 58, 59, 7, 8, 52, 53, 19, 20, 21, 22, 23, 37, 38, 26, 27, 28, 29, 31, 32, 33, 34}
LAMPS = [[round(259 + math.sin(math.radians(k * 6)) * 234, 1), round(405 - math.cos(math.radians(k * 6)) * 234, 1)]
         for k in range(60) if k % 5 and k not in HIDDEN]
E = {
    "frame": (1, {"bridge": [259, 687]}, "góra panelu bez ładunku: tarcza zegara, zębatki, cewki Tesli, zbiorniki; kamienie pól i obudowa wajchy 1:1 z ramy v6"),
    "altar": (1, {"niches": [[64 + 65 * i, 88] for i in range(7)], "bar": [-20, 134, 40, 8], "plaque": [108, 166, 302, 62], "cut": 812},
              "dół panelu: kolektor ektoplazmy, 7 komór zaklęć, tabliczka, manometry; pola jak panel_battle_altar"),
    "fill": (1, {}, "mur pod panelem, gdy okno wyższe niż 1080 (powtarzany w pionie)"),
    "cover": (1, {}, "tabliczka czasu, obudowa wajchy, obejmy zbiorników – nad wskazówkami i cieczą"),
    "light": (1, {}, "światło prądu (szczelina okna, cewki) – alfa = siła"),
    "win": (1, {}, "mocne światło prądu przy trafieniu"),
    "ecto_light": (1, {}, "poświata zbiorników – alfa = ładunek"),
    "altar_ecto": (1, {}, "poświata kolektora i zbiorników na dole panelu"),
    "niche": (1, {"dy": 10}, "komora zaklęcia zapalona; środek grafiki = środek komory, `dy` – góra względem ołtarza"),
    "tank": (12, {"fps": 8, "points": [[17, 633], [442, 633]], "level_y": [768, 644]}, "ektoplazma w zbiorniku, pętla; kod odsłania od dołu, `level_y` – lustro przy 0 i 1"),
    "surface": (12, {"fps": 8}, "lustro ektoplazmy; środek pionowy = poziom"),
    "pipe": (12, {"fps": 10, "at": [0, 8], "rows": True}, "przepływ w kolektorze (klatki jedna pod drugą), `at` – px ołtarza"),
    "lamp": (1, {"points": LAMPS}, "zapalona lampka tarczy (zostało życia bossa / fali), `points` – środki zgodnie z zegarem"),
    "gears_l": (12, {"at": [34, 250]}, "zębatki za szkłem, obrót o jeden ząb"),
    "gears_r": (12, {"at": [421, 250]}, "zębatki za szkłem, obrót o jeden ząb"),
    "arc": (8, {"fps": 14, "at": [40, 0]}, "łuki między cewkami a iskiernikiem"),
    "corona": (8, {"fps": 12, "points": [[4, 28], [395, 28]]}, "drobne wyładowania na cewkach"),
    "slot": (8, {"fps": 14, "at": [88, 222]}, "iskry w szczelinie okna bębnów (kręcenie, wygrana)"),
    "hand_floor": (1, {"offset": [-20, -259]}, "wskazówka zegara piętra, obrót wokół środka tarczy"),
    "hand_sec": (1, {"offset": [-20, -261]}, "wskazówka sekundowa"),
    "needle": (1, {"offset": [-10, -24], "points": [[50, 198], [469, 198]]}, "wskazówka manometru ładunku, `points` – osie (px ołtarza)"),
}


def main():
    s = MAN.read_text(encoding="utf-8")
    raw = json.loads(s)
    for k, (n, extra, note) in E.items():
        f = f"assets/sprites/v3/roj/battle_a_{k}.png"
        w, h = Image.open(ROOT / f).size
        e = {"id": f"battle_a_{k}", "file": f, "size": [w, h], "scale": 1, "frames": n, "category": "Ekrany", "status": "placeholder",
             "source": "three.js: art/v3/three/panel_bojowy_a/ (27.12.2026)", "display_scale": 1, "filter": "linear"}
        if n > 1:
            e["cell_size"] = [w, h // n] if extra.get("rows") else [w // n, h]
        e |= {a: b for a, b in extra.items() if a != "rows"} | {"note": "panel bojowy a: " + note}
        body = json.dumps(e, ensure_ascii=False)
        old = next((a for a in raw["assets"] if a["id"] == e["id"]), None)
        if old is None:
            i = s.rindex("}", 0, s.rindex("]")) + 1
            s = s[:i] + ",\n    " + body + s[i:]
        elif old != e:
            s = s.replace(json.dumps(old, ensure_ascii=False), body)
    assert all(next(a for a in json.loads(s)["assets"] if a["id"] == f"battle_a_{k}") for k in E)
    MAN.write_text(s, encoding="utf-8")


main()
