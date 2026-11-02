"""Generator awatara demona w dymku (demon_avatar) – Q-031, M1.

Źródło: art/src/demon_portrait.json (20×20, ×3). `talk` 2 kl. · 4 fps: klatka 0 = portret,
klatka 1 = szczęka opada o 1 px (wiersz 13 = ciemna szpara ust), oczy mrużą się (źrenica `alarm` → `blood`).
Grana tylko, gdy dymek pisze; Ogranicz ruch = klatka 0. Wsuwanie awatara robi scena.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
BASE = json.loads((ROOT / "art/src/demon_portrait.json").read_text(encoding="utf-8"))["frames"][0]


def talk_open():
    g = [list(r) for r in BASE]
    # szczęka opada: wiersze 13–14 w dół o 1, wiersz 13 = szpara ust (void), wiersz 15 zastępuje dół szczęki
    old = [r[:] for r in g]
    for x in range(5, 15):
        g[13][x] = "V"
        g[14][x] = old[13][x]
        g[15][x] = old[14][x] if old[14][x] != "." else old[15][x]
    # oczy: źrenice przygasają (alarm → blood)
    for y in (5,):
        for x in range(20):
            if g[y][x] == "R":
                g[y][x] = "r"
    return ["".join(r) for r in g]


src = {"id": "demon_avatar_talk", "character": "demon_avatar", "animation": "talk",
       "out": "assets/anim/demon_avatar/demon_avatar_talk.png", "fps": 4, "loop": True,
       "durations": [1, 1], "gore": "none", "preview_scale": 8,
       "frames": [BASE, talk_open()], "title": "Demon · mówi",
       "note": "Klatka 0 = demon_portrait; 1 = szczęka w dół o 1 px, źrenice przygasają. Gra tylko podczas pisania dymku."}
(HERE / "demon_avatar_talk.json").write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
