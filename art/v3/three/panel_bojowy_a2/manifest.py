#!/usr/bin/env python3
"""Wpisy battle_a_* bryły (ołtarz, komory i kamienie zaklęć mają innych właścicieli) w data/assets.json: punktowo – swoje linie podmienia, nowe dopisuje na końcu, reszty pliku nie rusza."""
import json
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
MAN = ROOT / "data/assets.json"
# lampki tarczy zgodnie z zegarem: po dwie na cegłach, których nic nie zasłania
LAMPS = [[round(259 + math.sin(math.radians(a + d)) * 233, 1), round(405 - math.cos(math.radians(a + d)) * 233, 1)]
         for a in (75, 105, 255, 285) for d in (-3.7, 3.7)]
E = {
    "frame": (1, {"bridge": [259, 687]}, "góra panelu bez ładunku: kamienny pierścień zegara, bańki, okienko czasu; kamienie pól i obudowa wajchy 1:1 z ramy v6"),
    "cover": (1, {}, "okienko czasu i obudowa wajchy – nad wskazówkami"),
    "light": (1, {}, "światło ektoplazmy w szczelinie okna i na izolatorach – alfa = siła"),
    "win": (1, {}, "mocne światło przy trafieniu"),
    "ecto_light": (1, {}, "poświata baniek – alfa = ładunek"),
    "altar_ecto": (1, {}, "poświata baniek na górnym brzegu dołu panelu"),
    "tank": (8, {"fps": 5, "points": [[17, 633], [442, 633]], "level_y": [768, 654]}, "ektoplazma w bańce, pętla; kod odsłania od dołu, `level_y` – lustro przy 0 i 1"),
    "surface": (8, {"fps": 5}, "lustro ektoplazmy; środek pionowy = poziom"),
    "ghost": (6, {"fps": 6, "span": [652, 744], "sway": 8, "center_x": [47, 472]}, "duch w bańce (px panelu): `center_x` – osie baniek, `span` – najwyższy i najniższy środek, `sway` – kołysanie na boki"),
    "lamp": (1, {"points": LAMPS}, "zapalona lampka tarczy (zostało życia bossa / fali), `points` – środki zgodnie z zegarem"),
    "gears_l": (12, {"at": [34, 250]}, "zębatka za szkłem, obrót o jeden ząb"),
    "gears_r": (12, {"at": [421, 250]}, "zębatka za szkłem, obrót o jeden ząb"),
    "arc": (8, {"fps": 14, "at": [40, 0]}, "łuki między izolatorami a szczytem"),
    "slot": (8, {"fps": 14, "at": [88, 222]}, "iskry w szczelinie okna bębnów (kręcenie, wygrana)"),
    "hand_floor": (1, {"offset": [-20, -259]}, "wskazówka zegara piętra, obrót wokół środka tarczy"),
    "hand_sec": (1, {"offset": [-20, -261]}, "wskazówka sekundowa"),
}


def main():
    s = MAN.read_text(encoding="utf-8")
    raw = json.loads(s)
    for k, (n, extra, note) in E.items():
        f = f"assets/sprites/v3/roj/battle_a_{k}.png"
        w, h = Image.open(ROOT / f).size
        e = {"id": f"battle_a_{k}", "file": f, "size": [w, h], "scale": 1, "frames": n, "category": "Ekrany", "status": "placeholder",
             "source": "three.js: art/v3/three/panel_bojowy_a2/ (28.12.2026)", "display_scale": 1, "filter": "linear"}
        if n > 1:
            e["cell_size"] = [w // n, h]
        e |= extra | {"note": "panel bojowy a: " + note}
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
