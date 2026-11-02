"""Generator klatek klepsydry HUD (hourglass) – Q-031, M1.

Uruchom: python3 art/anim/hourglass/_gen.py, potem tools/art/anim.py build art/anim/hourglass/*.json.

Źródło: art/src/ui_hourglass.json i ui_hourglass_alarm.json (14×21, ×5 w scenie). Klatka 0 = sprite statyczny.
Pętla `flow` (4 kl. · 4 fps, ping-pong bez skoku): w górnej komorze (wiersz 5) lej pośrodku 0/2/4/2 px,
strużka (kolumna 7, wiersze 11–14) z przerwą wędrującą w dół (brak/12/13/14), kopiec (wiersz 15) 3/3/5/5 px.
`alarm_flow` – to samo w `alarm`. `empty` – górna komora i strużka puste, dół pełny, piasek `alarm` (D58, Q-040).
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def base(name):
    return [list(r) for r in json.loads((ROOT / f"art/src/{name}.json").read_text(encoding="utf-8"))["frames"][0]]


def flow_frames(name, s):
    out = []
    dips = [0, 2, 4, 2]
    gaps = [None, 12, 13, 14]
    mounds = [3, 3, 5, 5]
    for i in range(4):
        g = base(name)
        d = dips[i]
        for x in range(7 - d // 2, 7 + d // 2):
            g[5][x] = "."
        if gaps[i] is not None:
            g[gaps[i]][7] = "."
        m = mounds[i]
        for x in range(7 - m // 2, 7 + m // 2 + 1):
            g[15][x] = s
        out.append(["".join(r) for r in g])
    return out


def empty_frame():
    # D58 (Q16 → Q-040): piasek pustej klepsydry w `alarm` – ciągłość z alarm_flow.
    g = base("ui_hourglass_alarm")
    for y in range(3, 11):
        for x in range(14):
            if g[y][x] == "R":
                g[y][x] = "."
    for y in range(11, 15):
        g[y][7] = "."
    fill = {14: range(5, 9), 15: range(3, 11), 16: range(3, 11), 17: range(3, 11)}
    for y, xs in fill.items():
        for x in xs:
            if g[y][x] == ".":
                g[y][x] = "R"
    return ["".join(r) for r in g]


def write(anim, frames, fps, loop, title, note):
    src = {"id": f"hourglass_{anim}", "character": "hourglass", "animation": anim,
           "out": f"assets/anim/hourglass/hourglass_{anim}.png", "fps": fps, "loop": loop,
           "durations": [1] * len(frames), "gore": "none", "preview_scale": 8,
           "frames": frames, "title": title, "note": note}
    (HERE / f"hourglass_{anim}.json").write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


write("flow", flow_frames("ui_hourglass", "F"), 4, True, "Klepsydra · przesypywanie",
      "Klatka 0 = ui_hourglass. Lej w górnej komorze 0/2/4/2 px, przerwa w strużce wędruje w dół, kopiec 3/3/5/5. "
      "Pauza piasku = zatrzymanie na bieżącej klatce; Ogranicz ruch = klatka 0.")
write("alarm_flow", flow_frames("ui_hourglass_alarm", "R"), 4, True, "Klepsydra · przesypywanie w alarmie",
      "Jak flow, piasek `alarm` (baza ui_hourglass_alarm). Ogranicz ruch = klatka 0.")
write("empty", [empty_frame()], 1, False, "Klepsydra · pusta",
      "Baza ui_hourglass_alarm: górna komora i strużka puste, piasek na dole w `alarm` (D58). 1 klatka.")
