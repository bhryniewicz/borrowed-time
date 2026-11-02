"""Generator awatara demona w dymku (demon_avatar) – Q-031, M1.

Źródło: art/src/demon_portrait.json (20×20, ×3) – wariant B (kozi demon, decyzja autora 2026-11-02).
`talk` 2 kl. · 4 fps: klatka 0 = portret; klatka 1 = szczęka z bródką opada o 1 px
(wiersz 13 = pusta paszcza, kły schodzą do wiersza 14), a piasek z oczodołów przesuwa się
o 1 px w dół (ziarna w wierszu 11 zamiast 10 i 12) – na zmianę klatek piasek „sypie się”.
Grana tylko, gdy dymek pisze; Ogranicz ruch = klatka 0. Wsuwanie awatara robi scena.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
BASE = json.loads((ROOT / "art/src/demon_portrait.json").read_text(encoding="utf-8"))["frames"][0]


def talk_open():
    """Szczęka w dół o 1 px (pusta paszcza w wierszu 13, kły w wierszu 14); piasek o 1 px niżej."""
    g = [list(r) for r in BASE]
    g[13] = list(".....VfVVVVVVDV.....")
    g[14] = list("......VfBVVBDV......")
    for x in (7, 12):           # ziarna piasku pod oczodołami
        g[10][x] = "f"
        g[11][x] = "b"
        g[12][x] = "f"
    return ["".join(r) for r in g]


src = {"id": "demon_avatar_talk", "character": "demon_avatar", "animation": "talk",
       "out": "assets/anim/demon_avatar/demon_avatar_talk.png", "fps": 4, "loop": True,
       "durations": [1, 1], "gore": "none", "preview_scale": 8,
       "frames": [BASE, talk_open()], "title": "Demon · mówi",
       "note": "Wariant B. Klatka 0 = demon_portrait; 1 = szczęka z bródką w dół o 1 px, piasek z oczodołów o 1 px niżej. Gra tylko podczas pisania dymku."}
(HERE / "demon_avatar_talk.json").write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
