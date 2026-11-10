"""Generator animacji menu głównego (Q-227, M12).

Uruchom: python3 art/anim/menu/_gen.py, potem tools/art/anim.py build art/anim/menu/*.json.

`bulb_flicker` – żarówka `bulb_on` 6×6 (×3 w scenie): 3 klatki · 8 fps · pętla. Klatka 0 = bulb_on (świeci) trzymana
40 tików (5 s), potem przygaszenie (`bone-shade`, żarnik `bone`) 1 tik i prawie zgaszona (`ash-light`, żarnik
`bone-shade`) 1 tik. Wszystkie 6 żarówek startuje razem → czyta się jak spadek napięcia na całym kablu.
`hourglass_idle` – klepsydra `ui_hourglass` 14×21 (×10): 6 klatek · 4 fps · pętla. Lej w górnej komorze
0/2/2/4/4/2 px, przerwa w strużce (kolumna 7) wędruje w dół wierszami 11→14, kopiec (wiersz 15) 3/3/3/5/5/5 px.
Klatka 0 = sprite statyczny (Ogranicz ruch).
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def base(name):
    return [list(r) for r in json.loads((ROOT / f"art/src/{name}.json").read_text(encoding="utf-8"))["frames"][0]]


def bulb_frames():
    on = ["".join(r) for r in base("bulb_on")]
    dim = ["KKKKKK", "KbbbbK", "KbBBbK", "KbBBbK", "KbbbbK", "KKKKKK"]
    low = ["KKKKKK", "KaaaaK", "KabbaK", "KabbaK", "KaaaaK", "KKKKKK"]
    return [on, dim, low]


def hourglass_frames():
    dips = [0, 2, 2, 4, 4, 2]
    gaps = [None, 11, 12, 13, 14, None]
    mounds = [3, 3, 3, 5, 5, 5]
    out = []
    for i in range(6):
        g = base("ui_hourglass")
        d = dips[i]
        for x in range(7 - d // 2, 7 + d // 2):
            g[5][x] = "."
        if gaps[i] is not None:
            g[gaps[i]][7] = "."
        m = mounds[i]
        for x in range(7 - m // 2, 7 + m // 2 + 1):
            g[15][x] = "F"
        out.append(["".join(r) for r in g])
    return out


def write(anim, frames, fps, durations, title, note, scale):
    src = {"id": f"menu_{anim}", "character": "menu", "animation": anim,
           "out": f"assets/anim/menu/menu_{anim}.png", "fps": fps, "loop": True,
           "durations": durations, "gore": "none", "preview_scale": scale,
           "frames": frames, "title": title, "note": note}
    (HERE / f"menu_{anim}.json").write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


write("bulb_flicker", bulb_frames(), 8, [40, 1, 1], "Menu · żarówka migocze",
      "Klatka 0 = bulb_on, 5 s świecenia, potem 2 tiki przygaszenia (bone-shade → ash-light). Poświata bulb-glow "
      "w scenie, nie w klatce. Ogranicz ruch = klatka 0.", 10)
write("hourglass_idle", hourglass_frames(), 4, [1] * 6, "Menu · klepsydra sypie",
      "Klatka 0 = ui_hourglass (×10). Lej 0/2/2/4/4/2 px, przerwa w strużce wędruje w dół, kopiec 3→5 px. "
      "Ogranicz ruch = klatka 0.", 8)
