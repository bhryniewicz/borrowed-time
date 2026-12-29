#!/usr/bin/env python3
"""register.py – z katalogu repo: wpisy taśm (tapes.json) w data/spell_fx/<zaklęcie>.json i data/assets.json oraz zielone loty
symboli (_screen.json). `params` w data/spell_fx zostają; manifest dostaje tylko brakujące wpisy, dopisane po reel_sym_<ostatnie zaklęcie>."""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
ROJ = ROOT / "assets/sprites/v3/roj"
SPELL = {"rat": "rat_race", "blame": "shared_blame", "storm": "brainstorm", "bomb": "time_bomb"}
#        fps, klatka uderzenia, klatka „Ogranicz ruch”, warstwa
PLAY = {"rat_claw_a": (18, 1, 3, "ground"), "rat_claw_b": (18, 1, 3, "ground"), "rat_brawl": (14, 0, 2, "board"),
        "rat_slash": (18, 0, 2, "board"), "rat_folder": (14, 0, 6, "board"), "rat_tie": (12, 0, 7, "board"),
        "rat_card": (15, 0, 7, "board"), "rat_lie_folder": (4, 0, 0, "ground"), "rat_lie_tie": (4, 0, 0, "ground"),
        "rat_lie_card": (4, 0, 0, "ground"), "blame_stamp": (20, 5, 8, "board"), "blame_seal": (10, 0, 2, "ground"),
        "blame_link": (1, 0, 0, "ground"), "blame_cuff": (1, 0, 0, "ground"), "blame_jolt": (18, 0, 1, "board"),
        "storm_brain_a": (9, 0, 0, "board"), "storm_brain_b": (9, 0, 0, "board"), "storm_brain_c": (9, 0, 0, "board"),
        "storm_charge": (15, 1, 3, "ground"), "storm_drip": (12, 0, 0, "board"), "storm_splat": (12, 0, 3, "ground"),
        "bomb_body": (8, 0, 0, "board"), "bomb_fall": (18, 0, 0, "board"), "bomb_land": (16, 0, 2, "ground"), "bomb_warn": (12, 0, 0, "ground"),
        "bomb_boom": (20, 0, 12, "board"), "bomb_dust": (14, 0, 4, "ground"), "bomb_gear": (16, 0, 0, "board"), "bomb_cog": (20, 0, 0, "board"),
        "bomb_spring": (18, 0, 0, "board"), "bomb_lie_gear": (3, 0, 0, "ground"), "bomb_lie_cog": (3, 0, 0, "ground"),
        "bomb_lie_spring": (3, 0, 0, "ground"), "bomb_scorch": (3, 0, 7, "ground"), "bomb_jolt": (18, 0, 1, "board")}


def travel(spell):
    """Lot do kamienia: symbol w zieleni panelu, a od 4. klatki wspólny warkocz (z taśmy cleanup)."""
    tok = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
    ramp = np.array([[int(tok[n][i:i + 2], 16) for i in (1, 3, 5)] for n in ("grace-dark", "grace-dark", "grace", "bone")])
    a = np.asarray(Image.open(ROOT / f"assets/ui/reels/sym_{spell}.png").convert("RGBA")).astype(float)
    lum = a[..., :3] @ [.3, .59, .11]
    icon = np.dstack([ramp[np.digitize(lum, (50, 120, 200))], np.where((a[..., 3] > 0) & (lum > 30), 255, 0)]).astype(np.uint8)
    icon = Image.fromarray(icon, "RGBA").resize((42, 42), Image.NEAREST).resize((84, 84), Image.NEAREST)
    out = Image.open(ROJ / "spellfx__screen_travel_cleanup.png").convert("RGBA")
    for i in range(4):
        w = 84 if i < 3 else 52
        out.paste(Image.new("RGBA", (144, 176)), (144 * i, 0))
        im = icon.resize((w, 84), Image.NEAREST)
        out.paste(im, (144 * i + 72 - w // 2, 88 - 42), im)
    out.save(ROJ / f"spellfx__screen_travel_{spell}.png", optimize=True)


def put(path, tapes):
    d = json.loads(path.read_text()) if path.exists() else {"tapes": {}, "params": {}}
    d["tapes"].update(tapes)
    out = json.dumps({**d, "tapes": "@"}, ensure_ascii=False, indent=2)
    rows = ",\n".join(f'    "{k}": {json.dumps(v, ensure_ascii=False)}' for k, v in d["tapes"].items())
    path.write_text(out.replace('"@"', "{\n" + rows + "\n  }", 1) + "\n")


def main():
    tapes, per, lines = json.loads((HERE / "tapes.json").read_text()), {}, []
    base = json.loads((ROOT / "data/spell_fx/_screen.json").read_text())["tapes"]["travel_cleanup"]
    files = {}
    for name, t in tapes.items():
        fps, hit, still, layer = PLAY[name]
        kind, phase = name.split("_", 1)
        files[f"spellfx_{name}"] = (SPELL[kind], phase, {
            "file": f"res://assets/sprites/v3/roj/spellfx_{name}.png", "frame_w": t["w"] * 2, "frame_h": t["h"] * 2, "frames": t["frames"],
            "cols": t["cols"], "fps": fps, "anchor": [v * 2 for v in t["at"]], "hit_frame": hit, "still": still, "scale": 1,
            "layer": layer, "blend": "mix"})
    for s in SPELL.values():
        travel(s)
        files[f"spellfx__screen_travel_{s}"] = ("_screen", f"travel_{s}", {**base, "file": f"res://assets/sprites/v3/roj/spellfx__screen_travel_{s}.png"})
    for spell, phase, e in files.values():
        per.setdefault(spell, {})[phase] = e
    for spell, d in per.items():
        put(ROOT / f"data/spell_fx/{spell}.json", d)
    man = ROOT / "data/assets.json"
    text = man.read_text()
    for ident, (spell, phase, e) in files.items():
        if f'"id": "{ident}"' not in text:
            lines.append("    " + json.dumps({"id": ident, "file": e["file"][6:], "size": [e["frame_w"], e["frame_h"]], "scale": 1, "frames": e["frames"],
                "cols": e["cols"], "fps": e["fps"], "anchor": e["anchor"], "hit_frame": e["hit_frame"], "category": "Maszyny", "status": "placeholder",
                "source": "three.js: art/v3/three/spellfx_unlock/ (28.12.2026 – ROBOCZE)", "display_scale": 1, "filter": "nearest",
                "note": f"efekt zaklęcia {spell}, faza {phase} (data/spell_fx/{spell}.json)"}, ensure_ascii=False) + ",\n")
    m = re.search(r'^ {4}\{"id": "reel_sym_time_bomb".*\n', text, re.M)
    text = text[:m.end()] + "".join(lines) + text[m.end():]
    json.loads(text)
    man.write_text(text)
    print(len(lines), "wpisów")


if __name__ == "__main__":
    sys.exit(main())
