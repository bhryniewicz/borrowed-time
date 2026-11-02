"""Sprite'y HUD Piwnicy (M1) → art/src/<id>.json → PNG (tools/art/grid_to_png.py).

Źródło wyglądu (D56): system designu – siatki `GRIDS` z `components/bundle.js` (kopia w art/ui/system_grids.json,
litery = `PALETTE` bundla = art/palette.json → letters) i makieta `views/ScreenCellar.html` (rama v4: żarówki,
złączki rur, ząb Trofeum `TOOTH`). Sprite'y własne M1 (żarówki, złączka, ogon dymka) – wymiary z CSS makiety.

Użycie: python3 art/ui/gen_hud_sprites.py
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LETTERS = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))["letters"]
SYS = json.loads((ROOT / "art/ui/system_grids.json").read_text(encoding="utf-8"))

# id → (siatka, folder wyjścia, notatka)
SPRITES: dict = {}

for sid, grid in SYS.items():
    folder = "characters" if sid == "demon_portrait" else "ui"
    SPRITES[sid] = (grid, folder, "system designu: GRIDS w components/bundle.js")

# Ząb Trofeum z makiety ScreenCellar (TOOTH, X=void, S=bone-shade, R=blood).
TOOTH = [".XXXXX.", "XBBBBSX", "XBBBBSX", "XBBBBSX", ".XBBSX.", ".XBXSX.", ".XBXSX.", ".XRXXRX", "..X.X.."]
SPRITES["icon_trophy"] = ([r.replace("X", "V").replace("S", "b").replace("R", "r") for r in TOOTH], "ui",
                          "makieta ScreenCellar: TOOTH 7×9 (×3)")


def bulb(center: str) -> list:
    """Żarówka ramy: 18×18 px ekranu = 6×6 ×3, krawędź ink 3 px (1 px grafiki), środek 12 px."""
    return ["K" * 6] + ["K" + center * 4 + "K" for _ in range(4)] + ["K" * 6]


SPRITES["bulb_on"] = (bulb("B"), "ui", "makieta .cl-bulb: bone, krawędź ink (×3); poświata bulb-glow w scenie")
SPRITES["bulb_alarm_0"] = (bulb("R"), "ui", "żarówka w alarmie – klatka zapalona (alarm)")
SPRITES["bulb_alarm_1"] = (bulb("D"), "ui", "żarówka w alarmie – klatka zgaszona (scab), miganie 2 kl./s")


def joint() -> list:
    """Złączka rury 22×22 (×1, UI natywnie): ink 3, blik flesh 3 u góry, środek flesh-dark (.cl-joint)."""
    g = []
    for y in range(22):
        row = ""
        for x in range(22):
            if min(x, y, 21 - x, 21 - y) < 3:
                row += "K"
            elif y < 6:
                row += "F"
            else:
                row += "f"
        g.append(row)
    return g


SPRITES["frame_joint"] = (joint(), "ui", "makieta .cl-joint 22×22 (×1)")


def speech_tail() -> list:
    """Ogon dymka demona 16×20 (×1): trójkąt ink w lewo (.cl-speech:before, wariant D)."""
    g = []
    for y in range(20):
        d = abs(y + 0.5 - 10) / 10.0
        w = round(16 * (1.0 - d))
        g.append("." * (16 - w) + "K" * w)
    return g


SPRITES["speech_tail"] = (speech_tail(), "ui", "makieta .cl-speech:before (×1)")


def write() -> list:
    paths = []
    for sid, (grid, folder, note) in SPRITES.items():
        used = sorted({c for row in grid for c in row if c != "."})
        legend = {".": None}
        legend.update({c: LETTERS[c] for c in used})
        src = {"id": sid, "out": f"assets/sprites/{folder}/{sid}.png", "note": note + " (M1, placeholder)",
               "legend": legend, "frames": [grid]}
        p = ROOT / f"art/src/{sid}.json"
        p.write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        paths.append(p)
    return paths


def main() -> int:
    for p in write():
        r = subprocess.run([sys.executable, str(ROOT / "tools/art/grid_to_png.py"), str(p), "--preview", "8"],
                           capture_output=True, text=True)
        if r.returncode:
            print(p, r.stdout, r.stderr, file=sys.stderr)
            return 1
    print(f"HUD M1: {len(SPRITES)} sprite'ów")
    return 0


if __name__ == "__main__":
    sys.exit(main())
